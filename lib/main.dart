import 'package:camera/camera.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_downloader/flutter_downloader.dart';
import 'package:flutter_foreground_task/flutter_foreground_task.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:ride_sharing_user_app/common_widgets/material_bridge_widget.dart';
import 'package:ride_sharing_user_app/helper/app_state_helper.dart';
import 'package:ride_sharing_user_app/helper/download_callback_helper.dart';
import 'package:get/get.dart';
import 'package:ride_sharing_user_app/features/splash/screens/splash_screen.dart';
import 'package:ride_sharing_user_app/helper/notification_helper.dart';
import 'package:ride_sharing_user_app/util/dimensions.dart';
import 'package:ride_sharing_user_app/util/images.dart';
import 'package:ride_sharing_user_app/features/ride/controllers/ride_controller.dart';
import 'package:ride_sharing_user_app/features/splash/controllers/splash_controller.dart';
import 'package:ride_sharing_user_app/helper/di_container.dart' as di;
import 'package:ride_sharing_user_app/localization/localization_controller.dart';
import 'package:ride_sharing_user_app/localization/messages.dart';
import 'package:ride_sharing_user_app/core/theme/app_colors.dart';
import 'package:ride_sharing_user_app/theme/dark_theme.dart';
import 'package:ride_sharing_user_app/theme/light_theme.dart';
import 'package:ride_sharing_user_app/theme/theme_controller.dart';
import 'package:ride_sharing_user_app/util/app_constants.dart';


final FlutterLocalNotificationsPlugin flutterLocalNotificationsPlugin = FlutterLocalNotificationsPlugin();
late List<CameraDescription> cameras;

Future<void> main() async {
  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
      statusBarIconBrightness: Brightness.dark, // dark text for status bar
      statusBarColor: Colors.transparent),
  );

  WidgetsFlutterBinding.ensureInitialized();
  // Lets the location foreground service tell the app when it has saved a new location.
  // (Isolate ports do not exist on the web: the foreground service is Android/iOS only.)
  if(!kIsWeb) {
    FlutterForegroundTask.initCommunicationPort();
  }
  // GetPlatform.isAndroid is also true in a phone's browser: the web has its own branch.
  if(!kIsWeb && GetPlatform.isAndroid) {
    await Firebase.initializeApp(
      options: const FirebaseOptions(
        apiKey: "AIzaSyCFGqSEiWMItei_AFIUgdM53PWrvyGmjFY",
        appId: "1:76471554747:android:28346318a6d400326d0f9e",
        messagingSenderId: "76471554747",
        projectId: "drivevalley-fdb7f",
      ),
    );
  } else if(kIsWeb) {
    // Without web options initializeApp() can only fail, after downloading the Firebase JS SDK;
    // when that download is blocked it never returns and the app stays on the splash. So the
    // web starts without Firebase (no push / Firebase OTP) until [_webFirebaseOptions] is set.
    if(_webFirebaseOptions != null) {
      await _webSafe('Firebase', () => Firebase.initializeApp(options: _webFirebaseOptions));
    }
  } else {
    await Firebase.initializeApp();
  }

  // On the web, listing cameras makes the browser ask for camera access on every visit:
  // face verification loads them when it opens instead.
  if(kIsWeb) {
    cameras = <CameraDescription>[];
  } else {
    cameras = await availableCameras();
  }

  Map<String, Map<String, String>> languages = await di.init();
  // X-App-State on every API call + POST /api/user/app-state on lifecycle changes.
  AppStateHelper.init();

  RemoteMessage? remoteMessage;
  if(kIsWeb) {
    await _webSafe('Notifications', () async {
      remoteMessage = await FirebaseMessaging.instance.getInitialMessage();
      await NotificationHelper.initialize(flutterLocalNotificationsPlugin);
    });
  } else {
    remoteMessage = await FirebaseMessaging.instance.getInitialMessage();

    await NotificationHelper.initialize(flutterLocalNotificationsPlugin);

    FirebaseMessaging.onBackgroundMessage(myBackgroundMessageHandler);
  }
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);

  // flutter_downloader has no web implementation (downloads go through the browser there).
  if(!kIsWeb) {
    await FlutterDownloader.initialize(debug: kDebugMode, ignoreSsl: false);
    // Without a registered callback no progress/status reaches the screens' download port.
    FlutterDownloader.registerCallback(downloaderCallback);
  }


  runApp(MyApp(languages: languages, notificationData: remoteMessage?.data));
}

/// Firebase options of the web app (Firebase console > Project settings > Your apps > Web).
/// Null: the web build runs without Firebase.
const FirebaseOptions? _webFirebaseOptions = null;

/// Web start-up step that may fail or hang (plugin without a web implementation, a blocked
/// script): log it and carry on after at most 10 s, so the app always starts.
Future<void> _webSafe(String step, Future<void> Function() action) async {
  try {
    await action().timeout(const Duration(seconds: 10));
  } catch (e) {
    debugPrint('Web start-up: $step unavailable: $e');
  }
}

class MyApp extends StatelessWidget {
  final Map<String, Map<String, String>> languages;
  final Map<String,dynamic>? notificationData;
  const MyApp({super.key, required this.languages, this.notificationData});


  @override
  Widget build(BuildContext context) {
    if(GetPlatform.isWeb) {
      Get.find<SplashController>().initSharedData();

    }

    return GetBuilder<ThemeController>(builder: (themeController) {
      // Inside the builder so the status bar follows a theme change (including "system default").
      SystemChrome.setSystemUIOverlayStyle(SystemUiOverlayStyle.dark.copyWith(
          statusBarColor: themeController.darkTheme ? AppColors.darkBackground : AppColors.primary,
          statusBarIconBrightness: Brightness.light,
          statusBarBrightness: Brightness.dark)
      );
      return GetBuilder<LocalizationController>(builder: (localizeController) {
        return GetBuilder<SplashController>(builder: (configController) {
          // Same start-up on every platform: SplashScreen shows the animated splash, loads the
          // configuration and offers "retry" if it fails. (A web-only gate here waiting for the
          // configuration never ended: SplashScreen, which loads it, was never built.)
          return GetMaterialApp(
            title: AppConstants.appName,
            debugShowCheckedModeBanner: false,
            navigatorKey: Get.key,
            scrollBehavior: const MaterialScrollBehavior().copyWith(
              dragDevices: {PointerDeviceKind.mouse, PointerDeviceKind.touch},
            ),
            // No theme/darkTheme/themeMode here: GetMaterialApp only takes the legacy ThemeData.
            // The material_ui theme is provided in [builder] and mapped down for legacy widgets.
            locale: localizeController.locale,
            // Material/Cupertino strings only exist for some languages: an unsupported one
            // resolves to the first entry (English) while the app strings still come from GetX.
            supportedLocales: localizeController.supportedLocales,
            // material_ui/cupertino_ui localizations (GetMaterialApp only adds the legacy defaults).
            localizationsDelegates: GlobalMaterialLocalizations.delegates,
            // From the language's `direction` (server) rather than the locale Material resolved.
            textDirection: localizeController.isLtr ? TextDirection.ltr : TextDirection.rtl,
            home: SplashScreen(notificationData: notificationData),
            translations: Messages(languages: languages),
            fallbackLocale: Locale(AppConstants.languages[0].languageCode, AppConstants.languages[0].countryCode),
            defaultTransition: Transition.fade,
            transitionDuration: const Duration(milliseconds: 500),
              builder:(context,child){
                return Theme(
                  data: themeController.darkTheme ? darkTheme : lightTheme,
                  // ignore: deprecated_member_use
                  child: MaterialUiCompatibilityBridge(child: MaterialBridgeWidget(child: MediaQuery(
                  // Follow the system font size, clamped so layouts stay intact (1.0x to 1.3x).
                  data: MediaQuery.of(context).copyWith(
                    textScaler: MediaQuery.textScalerOf(context).clamp(minScaleFactor: 1.0, maxScaleFactor: 1.3),
                  ),
                  child: SafeArea(
                    top: false,
                    // Builder: the builder's own context is above the Theme set here, so Theme.of would miss it.
                    child: Builder(builder: (context) => GetBuilder<RideController>(builder: (rideController) {
                      return Stack(children: [
                          child!,
                          if(rideController.notSplashRoute)...[
                            if(!(Get.find<SplashController>().config?.maintenanceMode?.maintenanceStatus == 1 &&
                                Get.find<SplashController>().config?.maintenanceMode?.selectedMaintenanceSystem?.driverApp == 1) || Get.find<SplashController>().haveOngoingRides())...[
                              Positioned(top: Get.height * 0.3, right: 0,
                                  child: Semantics(button: true, label: 'go_to_map'.tr, child: GestureDetector(
                                      // 48 dp tappable strip from the edge (the tab itself is 30 dp, inside the back-gesture zone).
                                      behavior: HitTestBehavior.opaque,
                                      // Tap and drag do the same: reopen the map on the offered request or active trip, if any.
                                      onTap: () => Get.find<RideController>().reopenMapFromHome(),
                                      onHorizontalDragEnd: (DragEndDetails details){
                                        _onHorizontalDrag(details);
                                        Get.find<RideController>().reopenMapFromHome();
                                      },
                                      child: SizedBox(width: Dimensions.minTapTarget, child: Align(alignment: Alignment.centerRight, heightFactor: 1, child: Stack(children: [
                                        SizedBox(width: Dimensions.iconSizeExtraLarge, child: Image.asset(Images.homeToMapIcon, color: Theme.of(context).primaryColor)),
                                        Positioned(top: 0, bottom: 0, left: 5, right: 5, child: SizedBox(width: 15,child: Image.asset(
                                            Images.map,
                                            color: Get.isDarkMode ?
                                            Theme.of(context).textTheme.bodyMedium!.color :
                                            Theme.of(context).colorScheme.shadow
                                        )))
                                      ]))),
                                  )),
                              ),
                            ]
                          ]
                        ],
                      );
                    })),
                  ),
                ))));
              }
          );
        });
      });
    });
  }
  void _onHorizontalDrag(DragEndDetails details) {
    if(details.primaryVelocity == 0) return;

    if (details.primaryVelocity!.compareTo(0) == -1) {
      debugPrint('dragged from left');
    } else {
      debugPrint('dragged from right');
    }
  }
}

