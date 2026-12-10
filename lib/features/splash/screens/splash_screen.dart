import 'dart:async';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:material_ui/material_ui.dart';
import 'package:get/get.dart';
import 'package:ride_sharing_user_app/helper/login_helper.dart';
import 'package:ride_sharing_user_app/common_widgets/button_widget.dart';
import 'package:ride_sharing_user_app/util/dimensions.dart';
import 'package:ride_sharing_user_app/core/animations/splash_animation.dart';
import 'package:ride_sharing_user_app/core/theme/app_colors.dart';
import 'package:ride_sharing_user_app/features/auth/controllers/auth_controller.dart';
import 'package:ride_sharing_user_app/features/location/controllers/location_controller.dart';
import 'package:ride_sharing_user_app/features/profile/controllers/profile_controller.dart';
import 'package:ride_sharing_user_app/features/ride/controllers/ride_controller.dart';
import 'package:ride_sharing_user_app/features/splash/controllers/splash_controller.dart';

class SplashScreen extends StatefulWidget {
  final Map<String,dynamic>? notificationData;
  const SplashScreen({super.key, this.notificationData});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  StreamSubscription<List<ConnectivityResult>>? _onConnectivityChanged;

  @override
  void initState() {
    super.initState();
    if(!GetPlatform.isIOS){
      _checkConnectivity();
    }
    Get.find<SplashController>().initSharedData();
    // Cancellation reasons are loaded when the trip map opens (TripController.loadCancellationReasonsIfNeeded).
    Get.find<AuthController>().remainingTime();
    // Payment gateways are lazy-loaded by PaymentMethodBottomSheetWidget when first opened.
    LoginHelper().handleIncomingLinks(widget.notificationData);

  }


  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
  }

  @override
  void dispose() {
    _onConnectivityChanged?.cancel();
    super.dispose();
  }

  void _checkConnectivity(){
    bool isFirst = true;
    _onConnectivityChanged = Connectivity().onConnectivityChanged.listen((List<ConnectivityResult> result) {
      bool isConnected = result.contains(ConnectivityResult.wifi) || result.contains(ConnectivityResult.mobile);
      if((isFirst && !isConnected) || !isFirst && context.mounted) {
        ScaffoldMessenger.of(Get.context!).removeCurrentSnackBar();
        ScaffoldMessenger.of(Get.context!).hideCurrentSnackBar();
        ScaffoldMessenger.of(Get.context!).showSnackBar(SnackBar(
          backgroundColor: isConnected ? Colors.green : Colors.red,
          duration: Duration(seconds: isConnected ? 3 : 6000),
          content: Text(
            isConnected ? 'connected'.tr : 'no_connection'.tr,
            textAlign: TextAlign.center,
          ),
        ));

        if(isConnected) {
          LoginHelper().handleIncomingLinks(widget.notificationData);
        }
      }
      isFirst = false;
    });
  }


  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.primary,
      body: GetBuilder<RideController>(builder: (rideController) {
        return GetBuilder<ProfileController>(builder: (profileController) {
          return GetBuilder<LocationController>(builder: (locationController) {
            return Stack(children: [
              // Animated brand splash; navigation is triggered by the initialisation above.
              const Positioned.fill(child: SplashAnimation()),

              GetBuilder<SplashController>(builder: (splashController) {
                if (!splashController.hasError) return const SizedBox();
                return Positioned(
                  left: 0, right: 0, bottom: Dimensions.paddingSizeExtraLarge,
                  child: SafeArea(child: Center(child: ButtonWidget(
                    width: 160,
                    backgroundColor: AppColors.secondary,
                    buttonText: 'retry'.tr,
                    onPressed: () {
                      splashController.setHasError(false);
                      LoginHelper().handleIncomingLinks(widget.notificationData);
                    },
                  ))),
                );
              }),
            ]);
          });
        });
      }),
    );
  }

}
