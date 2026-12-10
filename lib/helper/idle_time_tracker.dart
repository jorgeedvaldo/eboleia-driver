import 'package:geolocator/geolocator.dart';
import 'package:ride_sharing_user_app/util/app_constants.dart';

/// Idle minutes that are ready to be sent to the server for [tripId].
class IdleTimeReport {
  final String tripId;
  final int minutes;
  final int seconds;

  const IdleTimeReport({required this.tripId, required this.minutes, required this.seconds});
}

/// Measures how long the driver stands still during an ongoing trip.
///
/// GPS keeps reporting slightly different positions even when the vehicle is parked, so the
/// driver counts as standing still while every position stays within [radiusInMeters] of the
/// spot where the idle period started. Once a position falls outside that radius the idle
/// period is over: [onPosition] returns the time to send, and a new idle period starts at the
/// new position.
///
/// Pure Dart with no I/O, so it can live inside the foreground service isolate.
class IdleTimeTracker {
  IdleTimeTracker({this.radiusInMeters = AppConstants.idleRadiusInMeter});

  final double radiusInMeters;

  String? _tripId;
  double? _anchorLatitude;
  double? _anchorLongitude;
  DateTime? _idleSince;

  /// Idle seconds that could not be sent earlier (see [onSendFailed]).
  int _unsentSeconds = 0;

  /// Feed every position received from the location stream.
  ///
  /// [ongoingTripId] is the trip while its status is `ongoing`, otherwise `null`. Leaving the
  /// ongoing state (trip completed, cancelled, ...) resets the idle time to 0 without sending it.
  ///
  /// Returns the idle time to send when the driver has just moved away, otherwise `null`.
  IdleTimeReport? onPosition({
    required String? ongoingTripId,
    required double latitude,
    required double longitude,
    DateTime? now,
  }) {
    if (ongoingTripId == null) {
      reset();
      return null;
    }

    final DateTime time = now ?? DateTime.now();

    if (_tripId != ongoingTripId) {
      reset();
      _tripId = ongoingTripId;
    }

    final double? anchorLatitude = _anchorLatitude;
    final double? anchorLongitude = _anchorLongitude;
    final DateTime? idleSince = _idleSince;
    if (anchorLatitude == null || anchorLongitude == null || idleSince == null) {
      _startIdlePeriod(latitude, longitude, time);
      return null;
    }

    final double distance = Geolocator.distanceBetween(anchorLatitude, anchorLongitude, latitude, longitude);
    if (distance <= radiusInMeters) return null;

    // The driver moved away: close the idle period and start a new one right here.
    _unsentSeconds += time.difference(idleSince).inSeconds;
    _startIdlePeriod(latitude, longitude, time);

    final int minutes = _roundToMinutes(_unsentSeconds);
    final int seconds = _unsentSeconds;
    _unsentSeconds = 0;
    if (minutes == 0) return null;

    return IdleTimeReport(tripId: ongoingTripId, minutes: minutes, seconds: seconds);
  }

  /// Puts the idle time back when sending [report] failed, so it is sent with the next one
  /// instead of being lost. Ignored when the trip has changed in the meantime.
  void onSendFailed(IdleTimeReport report) {
    if (report.tripId == _tripId) {
      _unsentSeconds += report.seconds;
    }
  }

  void reset() {
    _tripId = null;
    _anchorLatitude = null;
    _anchorLongitude = null;
    _idleSince = null;
    _unsentSeconds = 0;
  }

  void _startIdlePeriod(double latitude, double longitude, DateTime time) {
    _anchorLatitude = latitude;
    _anchorLongitude = longitude;
    _idleSince = time;
  }

  /// 5 min 42 sec => 6 min, 5 min 25 sec => 5 min.
  int _roundToMinutes(int seconds) => (seconds + 30) ~/ 60;
}
