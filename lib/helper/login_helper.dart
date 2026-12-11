import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:app_links/app_links.dart';
import 'package:get/get.dart';
import 'package:ride_sharing_user_app/features/auth/controllers/auth_controller.dart';
import 'package:ride_sharing_user_app/features/auth/screens/otp_log_in_screen.dart';
import 'package:ride_sharing_user_app/features/realtime_location_trac/screens/live_location_screen.dart';
import 'package:ride_sharing_user_app/localization/language_selection_screen.dart';
import 'package:ride_sharing_user_app/localization/localization_controller.dart';
import 'package:ride_sharing_user_app/features/auth/screens/sign_in_screen.dart';
import 'package:ride_sharing_user_app/features/dashboard/screens/dashboard_screen.dart';
import 'package:ride_sharing_user_app/features/location/controllers/location_controller.dart';
import 'package:ride_sharing_user_app/features/location/screens/access_location_screen.dart';
import 'package:ride_sharing_user_app/features/maintainance_mode/screens/maintainance_screen.dart';
import 'package:ride_sharing_user_app/features/out_of_zone/controllers/out_of_zone_controller.dart';
import 'package:ride_sharing_user_app/features/profile/controllers/profile_controller.dart';
import 'package:ride_sharing_user_app/features/splash/controllers/splash_controller.dart';
import 'package:ride_sharing_user_app/features/splash/domain/models/config_model.dart';
import 'package:ride_sharing_user_app/features/splash/screens/app_version_warning_screen.dart';
import 'package:ride_sharing_user_app/helper/firebase_helper.dart';
import 'package:ride_sharing_user_app/helper/notification_helper.dart';
import 'package:ride_sharing_user_app/util/app_constants.dart';
import 'pusher_helper.dart';

class LoginHelper{

  LoginHelper();

  void handleIncomingLinks(Map<String, dynamic>? notificationData) async {

    Uri? initialLink;
    try {
      initialLink = await AppLinks().getInitialLink();
    } catch (_) {
      // No link plugin available (e.g. some web builds): open the app normally.
    }
    // Only a live tracking link (/locate-driver/<id>) opens the tracking screen. On the web
    // getInitialLink() returns the page address itself (e.g. "/"), which is not a link.
    final String? deepLinkPath = _trackingPath(initialLink);

    Get.find<SplashController>().getConfigData().then((isSuccess) {
      if (!isSuccess) {
        Get.find<SplashController>().setHasError(true);
        return;
      }
      if (_isForceUpdate(Get.find<SplashController>().config)) {
        Get.offAll(() => const AppVersionWarningScreen());
      } else if (deepLinkPath != null) {
        Get.offAll(() => LiveLocationScreen(trackingUrl: deepLinkPath));
      } else {
        if (Get.find<LocalizationController>().haveLocalLanguageCode()) {
          checkLoginRoutes(notificationData);
        } else {
          Get.offAll(() => LanguageSelectionScreen(notificationData: notificationData));
        }
      }
    });
  }

  void checkLoginRoutes(Map<String,dynamic>? notificationData){
    FirebaseHelper().subscribeFirebaseTopic();
    Future<void> pusherInit = Future.value();
    if(Get.find<AuthController>().getUserToken().isNotEmpty){
      pusherInit = PusherHelper.initializePusher();
    }

    if(Get.find<AuthController>().isLoggedIn()){
        if(Get.find<AuthController>().getZoneId() == ''){
          Get.offAll(()=> const AccessLocationScreen());

        }else{
          Get.find<OutOfZoneController>().getZoneList();
          Get.find<ProfileController>().getProfileInfo().then((value){
            if(value.statusCode ==200){
              // Resolve GPS/zone/address in the background; don't block navigation on it.
              Get.find<LocationController>().getCurrentLocation();
              if(notificationData != null){
                NotificationHelper.notificationToRoute(notificationData, formSplash: true, userName: notificationData['user_name']);
              }else{
                Get.offAll(()=> const DashboardScreen());
              }
              final String driverId = value.body['data']['id'];
              pusherInit.then((_) {
                PusherHelper().driverTripRequestSubscribe(driverId);
                PusherHelper().driverSharedTripRequestSubscribe(driverId);
              });
            }else if(value.statusCode != 401){
              Get.offAll(()=> const DashboardScreen());
            }
          });

        }

      }else{
        if(Get.find<SplashController>().config!.maintenanceMode != null &&
            Get.find<SplashController>().config!.maintenanceMode!.maintenanceStatus == 1 &&
            Get.find<SplashController>().config!.maintenanceMode!.selectedMaintenanceSystem!.driverApp == 1
        ){
          Get.offAll(() => const MaintenanceScreen());
        }else{
          checkLoginMedium();
        }
      }
  }

  static final RegExp _trackingLink = RegExp(r'/locate-(driver|user)/[^/]+/?$');

  String? _trackingPath(Uri? link) {
    final String? path = link?.path;
    return (path != null && _trackingLink.hasMatch(path)) ? path : null;
  }

  bool _isForceUpdate(ConfigModel? config) {
    // The web build has no store to force an update from (and dart:io Platform throws there).
    if (kIsWeb) return false;
    double minimumVersion = Platform.isAndroid
        ? config?.androidAppMinimumVersion ?? 0
        : Platform.isIOS
        ? config?.iosAppMinimumVersion ?? 0
        : 0;

    return minimumVersion > 0 && minimumVersion > AppConstants.appVersion;
  }

  static void checkLoginMedium(){
    final bool isManualLogin = Get.find<SplashController>().config?.driverLoginOptions?.manualLogin ?? false;
    if(isManualLogin){
      Get.offAll(()=> const SignInScreen());
    }else{
      Get.offAll(()=> const OtpLoginScreen(fromSignIn: true));
    }
  }
}
