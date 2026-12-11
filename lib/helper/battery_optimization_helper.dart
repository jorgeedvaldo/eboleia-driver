import 'package:disable_battery_optimization/disable_battery_optimization.dart';
import 'package:flutter/foundation.dart';
import 'package:get/get.dart';
import 'package:ride_sharing_user_app/common_widgets/confirmation_dialog_widget.dart';
import 'package:ride_sharing_user_app/util/app_constants.dart';
import 'package:ride_sharing_user_app/util/images.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Asks the driver (Android only) to exempt the app from battery optimization / OEM
/// auto-start restrictions, which would otherwise kill the location foreground service.
class BatteryOptimizationHelper {
  BatteryOptimizationHelper._();

  static bool _isChecking = false;

  /// Shows the prompt at most once per install, and only if some restriction is still active.
  static Future<void> requestIfNeeded() async {
    if (kIsWeb || !GetPlatform.isAndroid || _isChecking) return;

    _isChecking = true;
    try {
      final SharedPreferences prefs = Get.find<SharedPreferences>();
      if (prefs.getBool(AppConstants.batteryOptimizationAsked) ?? false) return;

      final bool allDisabled = await DisableBatteryOptimization.isAllBatteryOptimizationDisabled ?? true;
      if (allDisabled) return;

      await prefs.setBool(AppConstants.batteryOptimizationAsked, true);
      Get.dialog(ConfirmationDialogWidget(
        icon: Images.location,
        description: 'battery_optimization_description'.tr,
        onYesPressed: () {
          Get.back();
          DisableBatteryOptimization.showDisableAllOptimizationsSettings(
            'auto_start_title'.tr, 'auto_start_description'.tr,
            'manufacturer_battery_title'.tr, 'manufacturer_battery_description'.tr,
          );
        },
      ), barrierDismissible: false);
    } catch (e) {
      debugPrint('Battery optimization check failed: $e');
    } finally {
      _isChecking = false;
    }
  }
}
