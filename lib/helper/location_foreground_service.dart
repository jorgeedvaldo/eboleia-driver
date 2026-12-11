import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_foreground_task/flutter_foreground_task.dart';
import 'package:get/get.dart';
import 'package:ride_sharing_user_app/helper/location_task_handler.dart';
import 'package:ride_sharing_user_app/util/app_constants.dart';

/// Main-isolate API for the foreground service that keeps handling the driver's location
/// (upload + active-trip arrival checks) while the app is in the background or has been killed.
/// The work itself happens in [LocationTaskHandler].
class LocationForegroundService {
  LocationForegroundService._();

  static const int _serviceId = 1001;
  static bool _isStarting = false;

  /// While the app is alive it keeps handling the active trip itself. The service only takes
  /// over once these heartbeats stop (app killed), so nothing is sent twice.
  static const Duration _heartbeatInterval = Duration(seconds: 5);
  static Timer? _heartbeatTimer;

  static String? _lastSyncedTripContext;

  static VoidCallback? _onLocationUploaded;

  /// Whether the app is in front (see AppStateHelper). Sent to the service with every heartbeat,
  /// so its uploads carry the right `X-App-State` header.
  static bool _isAppForeground = true;

  static void setAppForeground(bool isForeground) {
    _isAppForeground = isForeground;
    _sendAppState();
  }

  static void _sendAppState() {
    if (kIsWeb) return;
    try {
      FlutterForegroundTask.sendDataToTask(_isAppForeground ? appForegroundMessage : appBackgroundMessage);
    } catch (_) {}
  }

  /// Calls [onLocationUploaded] each time the service has saved a new location on the server.
  /// Needs `FlutterForegroundTask.initCommunicationPort()` in `main()`.
  static void listenForLocationUploads(VoidCallback onLocationUploaded) {
    _onLocationUploaded = onLocationUploaded;
    if (kIsWeb) return;
    FlutterForegroundTask.removeTaskDataCallback(_onTaskData);
    FlutterForegroundTask.addTaskDataCallback(_onTaskData);
  }

  static void _onTaskData(Object data) {
    if (data == locationUploadedMessage) {
      _onLocationUploaded?.call();
    }
  }

  /// The web has no foreground service: the app uploads the location itself while open.
  static Future<bool> get isRunning async => !kIsWeb && await FlutterForegroundTask.isRunningService;

  /// Asks the service to upload its next fix right away (the driver left the drawn route), so the
  /// route refreshed after that upload is rebuilt from the driver's new position.
  static void requestUpload() {
    if (kIsWeb) return;
    FlutterForegroundTask.sendDataToTask(driverOffRouteMessage);
  }

  /// Starts the service (no-op if it is already running). Returns whether it is running afterwards.
  static Future<bool> start({required String driverId}) async {
    if (kIsWeb) return false;
    // The handler runs in another isolate and has no access to the controllers.
    await FlutterForegroundTask.saveData(key: AppConstants.locationServiceDriverId, value: driverId);

    if (await isRunning) {
      _startHeartbeat();
      return true;
    }
    if (_isStarting) return false;

    _isStarting = true;
    try {
      _init();
      final ServiceRequestResult result = await FlutterForegroundTask.startService(
        serviceId: _serviceId,
        serviceTypes: [ForegroundServiceTypes.location],
        notificationTitle: 'location_service_notification_title'.tr,
        notificationText: 'location_service_notification_text'.tr,
        notificationIcon: const NotificationIcon(metaDataName: 'com.sixamtech.hexariderider.service.LOCATION_ICON'),
        callback: locationServiceCallback,
      );
      if (result is ServiceRequestFailure) {
        debugPrint('Location service failed to start: ${result.error}');
        return false;
      }
      _startHeartbeat();
      return true;
    } finally {
      _isStarting = false;
    }
  }

  static Future<void> stop() async {
    if (kIsWeb) return;
    _heartbeatTimer?.cancel();
    _heartbeatTimer = null;
    await syncTripContext(null);
    if (await isRunning) {
      await FlutterForegroundTask.stopService();
    }
  }

  /// Saves the active trip (or clears it with `null`) so the service can continue the trip
  /// handling after the app is killed. Only writes when the value changed.
  static Future<void> syncTripContext(Map<String, dynamic>? tripContext) async {
    if (kIsWeb) return;
    final String value = tripContext == null ? '' : jsonEncode(tripContext);
    if (value == _lastSyncedTripContext) return;
    _lastSyncedTripContext = value;
    await FlutterForegroundTask.saveData(key: AppConstants.locationServiceTripContext, value: value);
  }

  static void _startHeartbeat() {
    _heartbeatTimer ??= Timer.periodic(_heartbeatInterval, (_) {
      FlutterForegroundTask.sendDataToTask(locationServiceAliveMessage);
      _sendAppState();
    });
    FlutterForegroundTask.sendDataToTask(locationServiceAliveMessage);
    _sendAppState();
  }

  static void _init() {
    FlutterForegroundTask.init(
      androidNotificationOptions: AndroidNotificationOptions(
        channelId: 'location_foreground_service',
        channelName: 'Location Service',
        channelDescription: 'Shown while your location is shared to receive ride requests.',
        onlyAlertOnce: true,
      ),
      iosNotificationOptions: const IOSNotificationOptions(showNotification: false, playSound: false),
      foregroundTaskOptions: ForegroundTaskOptions(
        eventAction: ForegroundTaskEventAction.repeat(30000),
        allowWakeLock: true,
        allowAutoRestart: true,
        stopWithTask: false,
      ),
    );
  }
}
