import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_foreground_task/flutter_foreground_task.dart';
import 'package:flutter_polyline_points/flutter_polyline_points.dart';
import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;
import 'package:ride_sharing_user_app/helper/idle_time_tracker.dart';
import 'package:ride_sharing_user_app/util/app_constants.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Sent by the main isolate every few seconds while the app is alive.
const String locationServiceAliveMessage = 'main_isolate_alive';

/// Sent to the main isolate after the service saved a new location, so the app asks for the
/// route only once the server has the new position.
const String locationUploadedMessage = 'driver_location_uploaded';

/// Sent by the main isolate with every heartbeat and on each lifecycle change: whether the app is
/// in front. The service's requests then send `X-App-State` (socket first, push as fallback).
const String appForegroundMessage = 'app_state_foreground';
const String appBackgroundMessage = 'app_state_background';

/// Sent by the main isolate when its route trimming finds the driver off the drawn route: the
/// service uploads its next fix right away, so the route the app then asks for starts from there.
const String driverOffRouteMessage = 'driver_off_route';

/// Whether a new position should be uploaded: every [AppConstants.locationUpdateDistanceInMeter]
/// normally, and during an active trip every [AppConstants.tripLocationUpdateDistanceInMeter] or
/// [AppConstants.tripLocationUpdateIntervalInSeconds], whichever comes first.
bool isLocationUploadDue({required double metersSinceLastUpload, required DateTime? lastUploadAt, required bool isTripActive}) {
  if (!isTripActive) {
    return metersSinceLastUpload >= AppConstants.locationUpdateDistanceInMeter;
  }
  final bool isIntervalPassed = lastUploadAt == null
      || DateTime.now().difference(lastUploadAt).inSeconds >= AppConstants.tripLocationUpdateIntervalInSeconds;
  return metersSinceLastUpload >= AppConstants.tripLocationUpdateDistanceInMeter || isIntervalPassed;
}

/// Entry point of the location foreground service.
///
/// Everything in this file runs in the service's own isolate, which stays alive
/// while the app is in the background or has been killed. GetX controllers are NOT
/// available here, so the handler reads what it needs from SharedPreferences and
/// calls the API directly.
@pragma('vm:entry-point')
void locationServiceCallback() {
  FlutterForegroundTask.setTaskHandler(LocationTaskHandler());
}

/// Mirrors the position listener in `ProfileController.startLocationRecord()`:
///  * always uploads the driver's location (see [isLocationUploadDue]) and tells the app when it is saved;
///  * when the app is killed and a trip is active, also does what `RideController.remainingDistance()`
///    does there: fetch the route and send the "arrived at pickup" / "arrived at destination" calls.
///    The map-only parts (polyline trimming, markers, sound) need the UI and are skipped.
///
/// It also measures the driver's idle time during an ongoing trip and reports it to the server.
/// That runs here in every app state (foreground, background, killed) instead of in the
/// main-isolate listener, so it has exactly one owner and nothing is counted or sent twice.
class LocationTaskHandler extends TaskHandler {
  static const Duration _mainAliveTimeout = Duration(seconds: 15);
  /// During an active trip the last fix is re-sent this often when the driver stands still
  /// (the position stream sends nothing then), so the customer's "last seen" stays fresh.
  static const Duration _tripHeartbeatInterval = Duration(seconds: AppConstants.tripLocationUpdateIntervalInSeconds);

  StreamSubscription<Position>? _positionSubscription;
  Position? _lastProcessedPosition;
  DateTime? _lastProcessedAt;
  /// Latest fix from the stream, uploaded or not; the heartbeat re-sends it.
  Position? _lastKnownPosition;
  Timer? _heartbeatTimer;
  final IdleTimeTracker _idleTimeTracker = IdleTimeTracker();
  /// Shared client so repeated location uploads reuse the same keep-alive connection.
  final http.Client _client = http.Client();
  bool _isProcessing = false;
  bool _isSubscribing = false;
  /// Set by [driverOffRouteMessage]: the next fix is uploaded without waiting for the distance/interval rule.
  bool _isUploadRequested = false;

  DateTime? _lastMainAlive;
  /// Last app state the main isolate reported; until then (or once it stops sending heartbeats,
  /// e.g. the app was killed) the service's requests say `background`.
  bool _isAppForeground = false;

  String get _appStateHeaderValue => _isAppForeground && _isMainIsolateAlive ? 'foreground' : 'background';
  static const double _arrivalRadiusMeters = 100;
  final Set<String> _pickupArrivalSentFor = {};
  String? _destinationArrivalSentFor;

  bool get _isMainIsolateAlive =>
      _lastMainAlive != null && DateTime.now().difference(_lastMainAlive!) < _mainAliveTimeout;

  @override
  Future<void> onStart(DateTime timestamp, TaskStarter starter) async {
    _lastProcessedPosition = null;
    _lastProcessedAt = null;
    // Started from the app => the app is alive. Started by the system (restart) => it is not.
    _lastMainAlive = starter == TaskStarter.developer ? DateTime.now() : null;
    _heartbeatTimer?.cancel();
    _heartbeatTimer = Timer.periodic(_tripHeartbeatInterval, (_) => _sendTripHeartbeat());
    await _subscribeToPositionStream();
  }

  /// Runs on the interval set in [LocationForegroundService]; re-subscribes if the
  /// position stream was dropped (e.g. GPS was switched off and on again).
  @override
  void onRepeatEvent(DateTime timestamp) {
    if (_positionSubscription == null) {
      _subscribeToPositionStream();
    }
  }

  @override
  void onReceiveData(Object data) {
    if (data == locationServiceAliveMessage) {
      _lastMainAlive = DateTime.now();
    } else if (data == appForegroundMessage || data == appBackgroundMessage) {
      _isAppForeground = data == appForegroundMessage;
    } else if (data == driverOffRouteMessage) {
      _isUploadRequested = true;
    }
  }

  @override
  Future<void> onDestroy(DateTime timestamp, bool isTimeout) async {
    _heartbeatTimer?.cancel();
    _heartbeatTimer = null;
    await _positionSubscription?.cancel();
    _positionSubscription = null;
  }

  Future<void> _subscribeToPositionStream() async {
    if (_isSubscribing || _positionSubscription != null) return;
    _isSubscribing = true;
    try {
      if (!await Geolocator.isLocationServiceEnabled()) return;

      _positionSubscription = Geolocator.getPositionStream(locationSettings: _locationSettings()).listen(
        _onPosition,
        onError: (Object error) {
          _log('Position stream error: $error');
          _positionSubscription?.cancel();
          _positionSubscription = null;
        },
        onDone: () => _positionSubscription = null,
      );
    } finally {
      _isSubscribing = false;
    }
  }

  LocationSettings _locationSettings() {
    if (Platform.isIOS) {
      return AppleSettings(
        accuracy: LocationAccuracy.high,
        distanceFilter: 5,
        activityType: ActivityType.automotiveNavigation,
        pauseLocationUpdatesAutomatically: false,
        showBackgroundLocationIndicator: true,
        allowBackgroundLocationUpdates: true,
      );
    }
    return AndroidSettings(accuracy: LocationAccuracy.high, distanceFilter: 5, intervalDuration: const Duration(seconds: 3));
  }

  Future<void> _onPosition(Position position) async {
    // Needs every position (not only the uploaded ones), so it runs before the filter below.
    unawaited(_trackIdleTime(position));
    _lastKnownPosition = position;

    final Position? lastPosition = _lastProcessedPosition;
    if (lastPosition != null && !_isUploadRequested) {
      final double distance = Geolocator.distanceBetween(
        lastPosition.latitude, lastPosition.longitude, position.latitude, position.longitude,
      );
      final bool isTripActive = await _readActiveTrip() != null;
      if (!isLocationUploadDue(metersSinceLastUpload: distance, lastUploadAt: _lastProcessedAt, isTripActive: isTripActive)) {
        return;
      }
    }

    if (_isProcessing) return;
    _isProcessing = true;
    try {
      final _Session? session = await _readSession();
      if (session == null) {
        // The driver logged out while the service was running.
        await FlutterForegroundTask.stopService();
        return;
      }

      final bool isUploaded = await _storeLastLocation(session, position);
      // Only a saved fix moves the filter on, so a failed upload is retried with the next fix.
      if (isUploaded) {
        _lastProcessedPosition = position;
        _lastProcessedAt = DateTime.now();
        _isUploadRequested = false;
      }

      // While the app is alive it runs the trip handling itself (with the UI), so don't do it twice.
      // It only needs to know the new location is saved, so its route request uses it.
      if (_isMainIsolateAlive) {
        if (isUploaded) {
          FlutterForegroundTask.sendDataToMain(locationUploadedMessage);
        }
      } else {
        final Map<String, dynamic>? trip = await _readActiveTrip();
        if (trip != null) {
          await _handleActiveTrip(session, trip);
        }
      }
    } finally {
      _isProcessing = false;
    }
  }

  /// Re-sends the last fix (stamped now) when a trip is active and nothing was saved for an interval.
  Future<void> _sendTripHeartbeat() async {
    final Position? position = _lastKnownPosition;
    final DateTime? lastUploadAt = _lastProcessedAt;
    if (_isProcessing || position == null) return;
    if (lastUploadAt != null && DateTime.now().difference(lastUploadAt) < _tripHeartbeatInterval) return;
    if (await _readActiveTrip() == null) return;

    _isProcessing = true;
    try {
      final _Session? session = await _readSession();
      if (session == null) return;
      final bool isUploaded = await _storeLastLocation(session, position, recordedAt: DateTime.now());
      if (isUploaded) {
        _lastProcessedPosition = position;
        // Same position, so the route is unchanged: the app is not asked to refresh it.
        _lastProcessedAt = DateTime.now();
      }
    } catch (e) {
      _log('Heartbeat failed: $e');
    } finally {
      _isProcessing = false;
    }
  }

  /// While the trip is `ongoing`, counts how long the driver stays at one spot and sends the
  /// idle minutes once the driver moves away. The trip comes from the context the main isolate
  /// saves, so after the app is killed the last saved trip keeps being used.
  Future<void> _trackIdleTime(Position position) async {
    try {
      final Map<String, dynamic>? trip = await _readActiveTrip();
      final bool isOngoing = trip != null && trip['trip_status']?.toString() == AppConstants.ongoing;

      final IdleTimeReport? report = _idleTimeTracker.onPosition(
        ongoingTripId: isOngoing ? trip['trip_id'].toString() : null,
        latitude: position.latitude,
        longitude: position.longitude,
      );
      if (report == null) return;

      final _Session? session = await _readSession();
      if (session == null) return;

      final http.Response? response = await _post(session, AppConstants.idleTimeAPI, {
        'trip_request_id': report.tripId,
        'idle_min': report.minutes,
        "_method" : "put"
      });
      if (response?.statusCode != 200) {
        // Keep the time so it is sent together with the next idle period.
        _idleTimeTracker.onSendFailed(report);
      }
    } catch (e) {
      _log('Idle time tracking failed: $e');
    }
  }

  /// Same as `LocationController.storeLastLocationApi()`: when the server answers with a zone,
  /// it is saved so the next request (and the main isolate) uses the zone the driver is now in.
  /// Returns whether the server saved the location.
  Future<bool> _storeLastLocation(_Session session, Position position, {DateTime? recordedAt}) async {
    final http.Response? response = await _post(session, AppConstants.storeLastLocationAPI, {
      'user_id': session.driverId,
      'type': 'driver',
      'latitude': position.latitude.toString(),
      'longitude': position.longitude.toString(),
      // When the fix was taken (epoch ms): the server ignores a sample older than the saved one.
      'recorded_at': (recordedAt ?? position.timestamp).millisecondsSinceEpoch,
      if (position.heading >= 0 && position.heading <= 360) 'heading': position.heading,
      if (position.speed >= 0) 'speed': position.speed,
    });
    if (response?.statusCode != 200) return false;

    try {
      final dynamic body = jsonDecode(response!.body);
      final String zoneId = (body is Map && body['data'] is Map) ? '${body['data']['zone_id'] ?? ''}' : '';
      if (zoneId.isNotEmpty) {
        final SharedPreferences prefs = await SharedPreferences.getInstance();
        await prefs.setString(AppConstants.zoneId, zoneId);
      }
    } catch (e) {
      _log('Saving zone id failed: $e');
    }
    return true;
  }

  /// Same flow as `RideController.remainingDistance()` minus the map/UI work.
  Future<void> _handleActiveTrip(_Session session, Map<String, dynamic> trip) async {
    final String tripId = trip['trip_id'].toString();
    final String tripStatus = trip['trip_status']?.toString() ?? '';
    final double? completionRadius = double.tryParse('${trip['completion_radius']}');

    final http.Response? response = await _post(session, AppConstants.remainDistance, {'trip_request_id': tripId});
    if (response == null || response.statusCode != 200) return;

    final dynamic body = jsonDecode(response.body);
    if (body is! List || body.isEmpty || body.first is! Map) return;
    final Map<String, dynamic> route = Map<String, dynamic>.from(body.first as Map);

    final double? distanceInKm = double.tryParse('${route['distance']}');
    final bool isPicked = route['is_picked']?.toString() == '1' || route['is_picked']?.toString() == 'true';

    // Arrived at a pickup: reported once per booking; a failed report is retried with the next fix.
    final String pickupBookingId = _arrivedPickupBookingId(route, trip, distanceInKm, tripStatus);
    if (pickupBookingId.isNotEmpty && _pickupArrivalSentFor.add(pickupBookingId)) {
      final http.Response? arrivalResponse = await _post(session, AppConstants.arrivalPickupPoint, {
        'trip_request_id': tripId, 'trip_booking_id': pickupBookingId, '_method': 'put',
      });
      if (arrivalResponse?.statusCode != 200) {
        _pickupArrivalSentFor.remove(pickupBookingId);
      }
    }

    if (tripStatus == 'ongoing' && isPicked && _isInsideCompletionRadius(route['encoded_polyline'], completionRadius)) {
      if (_destinationArrivalSentFor != tripId) {
        _destinationArrivalSentFor = tripId;
        await _post(session, AppConstants.arrivedDestination, {
          'trip_request_id': tripId, 'trip_booking_id': trip['trip_booking_id']?.toString() ?? '',
          'is_reached': 'destination', '_method': 'put',
        });
      }
    }
  }

  /// Same as `RideController._checkPickupArrival()`: of the bookings still to be picked up
  /// (accepted / out for pickup, never pending here), the one whose own route (cut at its pickup)
  /// is the shortest and within the radius, matched by booking id, not by list position.
  String _arrivedPickupBookingId(Map<String, dynamic> route, Map<String, dynamic> trip, double? distanceInKm, String tripStatus) {
    final dynamic bookings = route['bookings'];
    if (bookings is List && bookings.isNotEmpty) {
      String arrivedBookingId = '';
      double? arrivedDistanceKm;
      for (final dynamic booking in bookings) {
        if (booking is! Map) continue;
        final String status = booking['current_status']?.toString() ?? '';
        if (status != AppConstants.accepted && status != AppConstants.outForPickup) continue;
        final double? bookingDistanceKm = double.tryParse('${booking['distance']}');
        if (bookingDistanceKm == null || bookingDistanceKm * 1000 > _arrivalRadiusMeters) continue;
        if (arrivedDistanceKm == null || bookingDistanceKm < arrivedDistanceKm) {
          arrivedDistanceKm = bookingDistanceKm;
          arrivedBookingId = booking['booking_id']?.toString() ?? '';
        }
      }
      return arrivedBookingId;
    }

    // A reply without per-booking routes: the trip's route ends at its single pickup.
    final bool isHeadingToPickup = tripStatus == AppConstants.accepted || tripStatus == AppConstants.outForPickup;
    final bool isWithinRadius = distanceInKm != null && distanceInKm * 1000 <= _arrivalRadiusMeters;
    return isHeadingToPickup && isWithinRadius ? trip['pickup_booking_id']?.toString() ?? '' : '';
  }

  /// Same as `RiderMapController.isInsideCircle()`: the route's start and end are within the completion radius.
  bool _isInsideCompletionRadius(dynamic encodedPolyline, double? completionRadius) {
    if (encodedPolyline is! String || encodedPolyline.isEmpty || completionRadius == null) return false;

    final List<PointLatLng> points = PolylinePoints.decodePolyline(encodedPolyline);
    if (points.isEmpty) return false;

    final double distance = Geolocator.distanceBetween(
      points.first.latitude, points.first.longitude, points.last.latitude, points.last.longitude,
    );
    return distance <= completionRadius;
  }

  /// Token, language and zone are owned by the main isolate and may have changed since the
  /// service started, so re-read them. Returns null when there is no logged-in driver.
  Future<_Session?> _readSession() async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.reload();

    final String token = prefs.getString(AppConstants.token) ?? '';
    if (token.isEmpty) return null;

    return _Session(
      token: token,
      languageCode: prefs.getString(AppConstants.languageCode) ?? AppConstants.languages[0].languageCode,
      zoneId: prefs.getString(AppConstants.zoneId) ?? '',
      driverId: await FlutterForegroundTask.getData<String>(key: AppConstants.locationServiceDriverId) ?? '',
    );
  }

  Future<Map<String, dynamic>?> _readActiveTrip() async {
    final String value = await FlutterForegroundTask.getData<String>(key: AppConstants.locationServiceTripContext) ?? '';
    if (value.isEmpty) return null;

    try {
      final dynamic trip = jsonDecode(value);
      return (trip is Map && trip['trip_id'] != null) ? Map<String, dynamic>.from(trip) : null;
    } catch (e) {
      return null;
    }
  }

  Future<http.Response?> _post(_Session session, String path, Map<String, dynamic> body) async {
    try {
      final http.Response response = await _client.post(
        Uri.parse('${AppConstants.baseUrl}$path'),
        headers: {...session.headers, AppConstants.appStateHeader: _appStateHeaderValue},
        body: jsonEncode(body),
      ).timeout(const Duration(seconds: 30));

      _log('$path => ${response.statusCode}');

      if (response.statusCode == 401) {
        await FlutterForegroundTask.stopService();
      }
      return response;
    } catch (e) {
      _log('$path failed: $e');
      return null;
    }
  }

  void _log(String message) {
    if (kDebugMode) {
      debugPrint('[LocationTaskHandler] $message');
    }
  }
}

class _Session {
  final String token;
  final String languageCode;
  final String zoneId;
  final String driverId;

  const _Session({required this.token, required this.languageCode, required this.zoneId, required this.driverId});

  Map<String, String> get headers => {
    'Content-Type': 'application/json; charset=UTF-8',
    'Accept': 'application/json',
    AppConstants.localization: languageCode,
    'zoneId': zoneId,
    'Authorization': 'Bearer $token',
  };
}
