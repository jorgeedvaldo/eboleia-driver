import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:get/get.dart';
import 'package:ride_sharing_user_app/data/api_client.dart';
import 'package:ride_sharing_user_app/helper/location_foreground_service.dart';
import 'package:ride_sharing_user_app/util/app_constants.dart';

/// Tracks whether the app is in front, for the server's "socket first, push as fallback" policy
/// (backend docs/realtime-contract.md):
///  * every API call sends `X-App-State: foreground|background` ([headerValue], see ApiClient);
///  * each change is reported at once with `POST /api/user/app-state` (fire and forget; an older
///    backend answers 404, which is ignored);
///  * the location service isolate is told too, so its uploads send the same header.
class AppStateHelper with WidgetsBindingObserver {
  AppStateHelper._();

  static final AppStateHelper _instance = AppStateHelper._();
  static bool _isInitialized = false;
  static bool _isForeground = true;

  static bool get isForeground => _isForeground;

  static String get headerValue => _isForeground ? 'foreground' : 'background';

  /// Call once after the dependencies (ApiClient) are registered.
  static void init() {
    if (_isInitialized) return;
    _isInitialized = true;
    final AppLifecycleState? state = WidgetsBinding.instance.lifecycleState;
    _isForeground = state == null || state == AppLifecycleState.resumed;
    WidgetsBinding.instance.addObserver(_instance);
    LocationForegroundService.setAppForeground(_isForeground);
  }

  /// resumed => foreground; inactive, paused, hidden, detached => background (contract mapping).
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final bool isForeground = state == AppLifecycleState.resumed;
    if (isForeground == _isForeground) return;
    _isForeground = isForeground;
    LocationForegroundService.setAppForeground(isForeground);
    unawaited(_report(isForeground));
  }

  static Future<void> _report(bool isForeground) async {
    try {
      if (!Get.isRegistered<ApiClient>()) return;
      final ApiClient apiClient = Get.find<ApiClient>();
      if ((apiClient.sharedPreferences.getString(AppConstants.token) ?? '').isEmpty) return;
      await apiClient.postData(AppConstants.appStateUri, {'state': isForeground ? 'resumed' : 'paused'});
    } catch (_) {
      // Fire and forget: the header on the next request carries the state as well.
    }
  }
}
