import 'dart:async';
import 'dart:convert';
import 'package:audioplayers/audioplayers.dart';
import 'package:dart_pusher_channels/dart_pusher_channels.dart';
import 'package:get/get.dart';
import 'package:ride_sharing_user_app/helper/trip_data_freshness.dart';
import 'package:ride_sharing_user_app/helper/realtime_event_helper.dart';
import 'package:ride_sharing_user_app/features/ride/domain/models/trip_details_model.dart';
import 'package:ride_sharing_user_app/features/auth/controllers/auth_controller.dart';
import 'package:ride_sharing_user_app/features/home/screens/ride_list_screen.dart';
import 'package:ride_sharing_user_app/features/map/controllers/map_controller.dart';
import 'package:ride_sharing_user_app/features/ride/controllers/ride_controller.dart';
import 'package:ride_sharing_user_app/features/safety_setup/controllers/safety_alert_controller.dart';
import 'package:ride_sharing_user_app/features/splash/controllers/splash_controller.dart';
import 'package:ride_sharing_user_app/features/trip/screens/payment_received_screen.dart';
import 'package:ride_sharing_user_app/features/trip/screens/review_this_customer_screen.dart';
import 'package:ride_sharing_user_app/helper/home_screen_helper.dart';
import 'package:ride_sharing_user_app/util/app_constants.dart';
import '../features/dashboard/screens/dashboard_screen.dart';


class PusherHelper {
  static PusherChannelsClient? pusherClient;

  static const String _statusConnected = 'Connected';
  static const String _statusDisconnected = 'Disconnected';
  static const String _mapScreenRoute = '/MapScreen';

  // ---------------------------------------------------------------------------
  // Dependencies
  // ---------------------------------------------------------------------------

  static SplashController get _splash => Get.find<SplashController>();
  static AuthController get _auth => Get.find<AuthController>();
  static RideController get _ride => Get.find<RideController>();
  static RiderMapController get _map => Get.find<RiderMapController>();
  static SafetyAlertController get _safetyAlert => Get.find<SafetyAlertController>();

  // ---------------------------------------------------------------------------
  // Connection
  // ---------------------------------------------------------------------------

  static Future<void> initializePusher() async {
    final config = _splash.config!;

    // Close the previous client first: an old socket would keep its own reconnect loop and
    // channels alive and deliver every event a second time.
    final PusherChannelsClient? previousClient = pusherClient;
    pusherClient = null;
    if (previousClient != null && !previousClient.isDisposed) {
      previousClient.dispose();
    }

    final client = PusherChannelsClient.websocket(
      options: PusherChannelsOptions.fromHost(
        host: config.webSocketUrl ?? '',
        scheme: config.websocketScheme == 'https' ? 'wss' : 'ws',
        key: config.webSocketKey ?? '',
        port: int.parse(config.webSocketPort ?? '6001'),
      ),
      connectionErrorHandler: (exception, trace, refresh) async {
        _splash.setPusherStatus(_statusDisconnected);
        refresh();
      },
    );
    pusherClient = client;
    // A new client starts a new session: channels of the previous client
    // belong to it and must not be re-subscribed here.
    _requiredChannels.clear();
    _sharedRouteChannelsByTrip.clear();

    // Listen before connecting so the first establishment is not missed, and
    // map every state: only an established connection counts as Connected.
    client.lifecycleStream.listen((state) {
      if (pusherClient != client) return; // a newer client replaced this one
      if (state == PusherChannelsClientLifeCycleState.establishedConnection) {
        _splash.setPusherStatus(_statusConnected);
        _resubscribeRequiredChannels();
      } else {
        _splash.setPusherStatus(_statusDisconnected);
      }
    });

    await client.connect();
  }

  /// Pusher does not restore subscriptions after a reconnect, so every
  /// required channel is subscribed again whenever a connection is established.
  static void _resubscribeRequiredChannels() {
    for (final channel in _requiredChannels.values) {
      channel.subscribeIfNotUnsubscribed();
    }
  }

  void pusherDisconnectPusher() {
    pusherClient!.disconnect();
  }

  // ---------------------------------------------------------------------------
  // Public subscriptions
  // ---------------------------------------------------------------------------

  /// New (non-shared) trip request addressed to [driverId]. The same per-driver channel also
  /// says when an offered trip is cancelled or taken by another driver, so no channel per
  /// pending trip is needed.
  ///
  /// The server sends a request under the legacy per-driver name and/or the batched name
  /// `new-trip-request` (no `id` field, same `trip_id`); both copies share one `event_id`.
  void driverTripRequestSubscribe(String driverId) {
    _listenOnPrivateChannel(
      eventName: 'customer-trip-request.$driverId',
      subscribeIfNotUnsubscribed: true,
      onEvent: _onTripRequestEvent,
      extraEvents: {
        'new-trip-request': _onTripRequestEvent,
        'trip-cancelled': (data) => _handleOfferedTripCancelled(data),
        'trip-accepted-by-other': (data) => _handleOfferedTripTakenByOther(data),
      },
    );
  }

  /// New shared trip request addressed to [driverId] (legacy name, or the batched
  /// `new-shared-trip-request` without `id`).
  void driverSharedTripRequestSubscribe(String driverId) {
    _listenOnPrivateChannel(
      eventName: 'customer-shared-trip-request.$driverId',
      subscribeIfNotUnsubscribed: true,
      onEvent: _onSharedTripRequestEvent,
      extraEvents: {
        'new-shared-trip-request': _onSharedTripRequestEvent,
      },
    );
  }

  static void _onTripRequestEvent(Map<String, dynamic> data) {
    final String tripId = '${data['trip_id'] ?? ''}';
    if (tripId.isEmpty) return;
    unawaited(_handleTripRequest(tripId));
  }

  static void _onSharedTripRequestEvent(Map<String, dynamic> data) {
    final String tripId = '${data['trip_id'] ?? ''}';
    if (tripId.isEmpty) return;
    _playNotificationSound();
    _ride.getPendingRideRequestList(1);
    unawaited(_handleSharedTripRequest(tripId));
  }

  /// Channels of the shared route updates, per trip id: their names hold booking ids, so
  /// [unsubscribeTripChannels] cannot find them by the trip id.
  static final Map<String, Set<String>> _sharedRouteChannelsByTrip = {};

  static const List<String> _activeTripStatuses = [AppConstants.accepted, AppConstants.outForPickup, AppConstants.ongoing];

  /// RT5: while [trip] is an active shared trip, listens on
  /// `shared-trip-route-updated.{bookingId}.{driverId}` for each of its active bookings (the server
  /// pushes this event only when nobody listens). On the event the trip route is refreshed the way
  /// the push did it. Once the trip is over its channels are dropped.
  static void syncSharedTripRouteChannels(TripDetail trip, String driverId) {
    final String tripId = trip.id ?? '';
    if (tripId.isEmpty || driverId.isEmpty || trip.type != AppConstants.sharedRequest) return;

    if (!_activeTripStatuses.contains(trip.currentStatus)) {
      _unsubscribeSharedRouteChannels(tripId);
      return;
    }

    for (final Bookings booking in trip.bookings ?? []) {
      final String bookingId = booking.bookingId ?? '';
      if (bookingId.isEmpty || !_activeTripStatuses.contains(booking.currentStatus)) continue;
      final String eventName = 'shared-trip-route-updated.$bookingId.$driverId';
      if (_requiredChannels.containsKey(eventName)) continue;
      _listenOnPrivateChannel(
        eventName: eventName,
        onEvent: (data) {
          final String routeTripId = '${data['id'] ?? tripId}';
          unawaited(_ride.refreshSharedTripRoute(routeTripId));
        },
      );
      if (_requiredChannels.containsKey(eventName)) {
        _sharedRouteChannelsByTrip.putIfAbsent(tripId, () => <String>{}).add(eventName);
      }
    }
  }

  static void _unsubscribeSharedRouteChannels(String tripId) {
    final Set<String>? eventNames = _sharedRouteChannelsByTrip.remove(tripId);
    for (final String eventName in eventNames ?? const <String>{}) {
      final PrivateChannel? channel = _requiredChannels.remove(eventName);
      try {
        channel?.unsubscribe();
      } catch (_) {}
    }
  }

  /// Live chat messages of the ride booking [bookingId].
  void driverRideChatSubscribe(String bookingId, void Function(Map<String, dynamic> data) onEvent) {
    _listenOnPrivateChannel(
      eventName: 'driver-ride-chat.$bookingId',
      onEvent: onEvent,
    );
  }

  // The legacy per-trip channels customer-trip-cancelled.{tripId}.{driverId} and
  // another-driver-trip-accepted.{tripId}.{driverId} are not subscribed: the same events (same
  // event_id) arrive as `trip-cancelled` / `trip-accepted-by-other` on the driver's own channel
  // (driverTripRequestSubscribe), and the server stops the per-trip copies with its legacy switch.

  /// A cancel / taken event without `event_id` (older server) may still arrive twice; handle it once.
  static final Map<String, DateTime> _recentTripRemovals = {};

  static bool _isRepeatRemoval(String key) {
    final DateTime now = DateTime.now();
    _recentTripRemovals.removeWhere((_, at) => now.difference(at).inSeconds > 10);
    if (_recentTripRemovals.containsKey(key)) return true;
    _recentTripRemovals[key] = now;
    return false;
  }

  static void _handleOfferedTripCancelled(Map<String, dynamic> data) {
    final String tripId = '${data['trip_id'] ?? data['id'] ?? ''}';
    if (tripId.isEmpty || _isRepeatRemoval('cancelled-$tripId-${data['booking_count']}')) return;
    if (data['booking_count'] == 0) {
      _leaveTripOrRefreshLists(tripId);
    } else {
      _closeBottomSheetOnMapScreen();
      _ride.getRideDetails(tripId);
    }
  }

  static void _handleOfferedTripTakenByOther(Map<String, dynamic> data) {
    final String tripId = '${data['trip_id'] ?? data['id'] ?? ''}';
    if (tripId.isEmpty || _isRepeatRemoval('taken-$tripId-${data['booking_count']}')) return;
    if (data['booking_count'] == 0) {
      _leaveTripOrRefreshLists(tripId);
    } else {
      _closeBottomSheetOnMapScreen();
    }
  }

  /// The customer cancelled after the trip was already ongoing.
  void tripCancelAfterOngoing(String tripId) {
    _listenOnPrivateChannel(
      eventName: 'customer-trip-cancelled-after-ongoing.$tripId',
      onEvent: (data) => _handleTripCancelledAfterOngoing(data),
    );
  }

  /// The customer's payment for the trip went through.
  void tripPaymentSuccessful(String tripId) {
    _listenOnPrivateChannel(
      eventName: 'customer-trip-payment-successful.$tripId',
      onEvent: (data) {
        // This driver collected the payment and its own flow already moved on; skip the echo.
        if (data['paid_by'] == 'driver') return;
        final String id = data['id'];
        if (data['type'] == AppConstants.parcel) {
          _handleParcelPaid(id);
        } else if (data['booking_count'] == 1) {
          _handleRidePaid(id);
        } else {
          _handleSharedRidePaid(id);
        }
      },
    );
  }

  // ---------------------------------------------------------------------------
  // Channel plumbing
  // ---------------------------------------------------------------------------

  /// Whether the socket currently has an established connection.
  static bool get _isConnected => _splash.pusherConnectionStatus == _statusConnected;

  /// Channels this session needs, keyed by event name. They are re-subscribed
  /// on every reconnect.
  static final Map<String, PrivateChannel> _requiredChannels = {};

  static EndpointAuthorizableChannelAuthorizationDelegate<PrivateChannelAuthorizationData> _privateChannelAuthorizationDelegate() {
    return EndpointAuthorizableChannelTokenAuthorizationDelegate.forPrivateChannel(
      authorizationEndpoint: Uri.parse('${AppConstants.baseUrl}/broadcasting/auth'),
      headers: {
        "Accept": "application/json",
        "Authorization": "Bearer ${_auth.getUserToken()}",
        "Access-Control-Allow-Origin": "*",
        'Access-Control-Allow-Methods': "PUT, GET, POST, DELETE, OPTIONS"
      },
    );
  }

  /// Subscribes to `private-<eventName>` and calls [onEvent] with the decoded
  /// payload of every `<eventName>` event.
  ///
  /// A channel is registered (and bound) once per session, so repeated calls
  /// are skipped. If the socket is not connected yet, the subscription is made
  /// as soon as the connection is established.
  static void _listenOnPrivateChannel({
    required String eventName,
    required void Function(Map<String, dynamic> data) onEvent,
    bool subscribeIfNotUnsubscribed = false,
    Map<String, void Function(Map<String, dynamic> data)> extraEvents = const {},
  }) {
    final client = pusherClient;
    if (client == null || _requiredChannels.containsKey(eventName)) return;

    final channel = client.privateChannel(
      'private-$eventName',
      authorizationDelegate: _privateChannelAuthorizationDelegate(),
    );
    _requiredChannels[eventName] = channel;
    channel.bind(eventName).listen((event) => _dispatch(event.data, onEvent));
    extraEvents.forEach((name, handler) {
      channel.bind(name).listen((event) => _dispatch(event.data, handler));
    });

    if (!_isConnected) return;
    if (subscribeIfNotUnsubscribed) {
      channel.subscribeIfNotUnsubscribed();
    } else {
      channel.subscribe();
    }
  }

  /// Decodes the payload and runs [handler] once per `event_id`: the same change can arrive on two
  /// channels (or event names). A handled event is acked so the server skips the fallback push.
  /// Payloads without `event_id` (older backend) are handled as before.
  static void _dispatch(String? payload, void Function(Map<String, dynamic> data) handler) {
    // Any socket event may be about a trip, so Home must not reuse its trip lists.
    TripDataFreshness.invalidate();
    if (payload == null) return;
    Map<String, dynamic> data;
    try {
      final dynamic decoded = jsonDecode(payload);
      if (decoded is! Map) return;
      data = Map<String, dynamic>.from(decoded);
    } catch (_) {
      return;
    }

    final String eventId = RealtimeEventHelper.eventIdOf(data);
    if (!RealtimeEventHelper.markHandled(eventId)) return;
    try {
      handler(data);
    } catch (_) {}
    RealtimeEventHelper.ack(eventId);
  }

  /// Drops every channel of [tripId] (cancel, payment, chat of a finished or removed trip),
  /// so channels do not pile up over a shift.
  static void unsubscribeTripChannels(String tripId) {
    if (tripId.isEmpty) return;
    _unsubscribeSharedRouteChannels(tripId);
    final List<String> keys = _requiredChannels.keys.where((eventName) => eventName.contains(tripId)).toList();
    for (final String key in keys) {
      final PrivateChannel? channel = _requiredChannels.remove(key);
      try {
        channel?.unsubscribe();
      } catch (_) {}
    }
  }

  // ---------------------------------------------------------------------------
  // Trip request handlers
  // ---------------------------------------------------------------------------

  /// Shows a new request right away, deciding from the ongoing-trip list already loaded;
  /// the list is refreshed in the background instead of before the sound and the details.
  static Future<void> _handleTripRequest(String tripId) async {
    final bool hasOngoingTrip = _hasOngoingTrip;
    unawaited(_ride.ongoingTripList());

    if (!hasOngoingTrip) {
      _playNotificationSound();
      _ride.getPendingRideRequestList(1);
      await _openPendingRideOnMap(tripId);
    } else if (_isMapScreenOpen) {
      _ride.getPendingRideRequestList(1);
    } else {
      HomeScreenHelper.openRideRequestScreen();
    }
  }

  static Future<void> _handleSharedTripRequest(String tripId) async {
    final bool hasOngoingTrip = _hasOngoingTrip;
    unawaited(_ride.ongoingTripList());
    if (!hasOngoingTrip) {
      await _openPendingRideOnMap(tripId);
    } else if (_isMapScreenOpen) {
      await HomeScreenHelper.showSharedRideRequest(tripId);
    } else {
      HomeScreenHelper.openRideRequestScreen();
    }
  }

  static Future<void> _openPendingRideOnMap(String tripId) async {
    _ride.setRideId(tripId);
    final response = await _ride.getRideDetailBeforeAccept(tripId);

    if (response.statusCode == 200) {
      // getRideDetailBeforeAccept already drew the request's route.
      _map.setRideCurrentState(RideState.pending);
      _ride.updateRoute(false, notify: true);
      HomeScreenHelper.openMapScreen();
    }
  }

  // ---------------------------------------------------------------------------
  // Trip removed (cancelled / accepted by another driver)
  // ---------------------------------------------------------------------------

  /// If [tripId] is the trip currently on screen, drops back to the dashboard;
  /// otherwise just refreshes the ongoing and pending lists.
  static Future<void> _leaveTripOrRefreshLists(String tripId) async {
    unsubscribeTripChannels(tripId);
    if (_ride.tripDetail?.id == tripId) {
      _safetyAlert.cancelDriverNeedSafetyStream();
      final response = await _ride.getPendingRideRequestList(1);

      if (response.statusCode == 200) {
        _map.setRideCurrentState(RideState.initial);
        _goToDashboard();
      }
    } else {
      _ride.ongoingTripList();
      _ride.getPendingRideRequestList(1);
    }
  }

  // ---------------------------------------------------------------------------
  // Ongoing trip handlers
  // ---------------------------------------------------------------------------

  static Future<void> _handleTripCancelledAfterOngoing(
      Map<String, dynamic> data) async {
    final String tripId = data['id'];
    _safetyAlert.cancelDriverNeedSafetyStream();

    final response = await _ride.getRideDetails(tripId);
    if (response.statusCode != 200) return;

    if (data['booking_count'] == 1) {
      await _showCancelledTripOutcome(tripId);
    } else {
      _goToDashboardIfAllSharedRidesCompleted();
    }
  }

  /// Parcels go straight back to the dashboard; rides show the final fare.
  static Future<void> _showCancelledTripOutcome(String tripId) async {
    if (_ride.tripDetail?.type == AppConstants.parcel) {
      _goToDashboard();
      return;
    }

    final response = await _ride.getFinalFare(tripId, tripBookingId: _firstBookingId);

    if (response.statusCode == 200) {
      _map.setRideCurrentState(RideState.initial);
      Get.to(() => const PaymentReceivedScreen());
    }
  }

  static Future<void> _handleParcelPaid(String tripId) async {
    unsubscribeTripChannels(tripId);
    final response = await _ride.getRideDetails(tripId);

    if (response.statusCode == 200) {
      _ride.getOngoingParcelList();
      Get.back();
    }
  }

  static Future<void> _handleRidePaid(String tripId) async {
    unsubscribeTripChannels(tripId);
    await _ride.ongoingTripList();

    if (_hasOngoingTrip) {
      Get.offAll(() => const RideListScreen());
      return;
    }

    final response = await _ride.getRideDetails(tripId);
    if (response.statusCode != 200) return;

    if (_splash.config!.reviewStatus!) {
      Get.offAll(() => ReviewThisCustomerScreen(
            tripId: tripId,
            tripBookingId: _firstBookingId,
          ));
    } else {
      _goToDashboard();
    }
  }

  static Future<void> _handleSharedRidePaid(String tripId) async {
    await _ride.getRideDetails(tripId);
    if (_ride.isAllSharedRidesCompleted()) {
      unsubscribeTripChannels(tripId);
    }
    _goToDashboardIfAllSharedRidesCompleted();
  }

  // ---------------------------------------------------------------------------
  // Shared helpers
  // ---------------------------------------------------------------------------

  static bool get _hasOngoingTrip => (_ride.ongoingTrip ?? []).isNotEmpty;

  static bool get _isMapScreenOpen => Get.currentRoute == _mapScreenRoute;

  static String get _firstBookingId =>
      _ride.tripDetail?.bookings?.firstOrNull?.bookingId ?? '';

  static void _closeBottomSheetOnMapScreen() {
    if (_isMapScreenOpen && Get.isBottomSheetOpen == true) {
      Get.back();
    }
  }

  static void _goToDashboard() => Get.offAll(() => const DashboardScreen());

  static void _goToDashboardIfAllSharedRidesCompleted() {
    if (_ride.isAllSharedRidesCompleted()) {
      _goToDashboard();
    }
  }

  static final AudioPlayer _notificationPlayer = AudioPlayer();

  static void _playNotificationSound() {
    _notificationPlayer.play(AssetSource('notification.wav'));
  }
}
