import 'dart:async';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:material_ui/material_ui.dart';
import 'package:get/get.dart';
import 'package:ride_sharing_user_app/helper/login_helper.dart';
import 'package:ride_sharing_user_app/common_widgets/button_widget.dart';
import 'package:ride_sharing_user_app/util/dimensions.dart';
import 'package:ride_sharing_user_app/util/images.dart';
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

class _SplashScreenState extends State<SplashScreen> with SingleTickerProviderStateMixin {
  StreamSubscription<List<ConnectivityResult>>? _onConnectivityChanged;
  late AnimationController _controller;
  late Animation<double> _animation;

  @override
  void initState() {
    super.initState();
    if(!GetPlatform.isIOS){
      _checkConnectivity();
    }
    _controller = AnimationController(vsync: this, duration: const Duration(milliseconds: 2500));
    _animation = Tween<double>(begin: 0.0, end: 1.0).animate(_controller);
    _controller.forward();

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
    _controller.dispose();// you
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
      body: GetBuilder<RideController>(builder: (rideController) {
        return GetBuilder<ProfileController>(builder: (profileController) {
          return GetBuilder<LocationController>(builder: (locationController) {
            return Stack(children: [
              Container(
                decoration: BoxDecoration(color: Theme.of(context).primaryColorDark),
                alignment: Alignment.bottomCenter,
                child: Column(mainAxisSize: MainAxisSize.min,
                    mainAxisAlignment: MainAxisAlignment.end, children: [
                      AnimatedBuilder(animation: _animation, builder: (context, _) {
                        final double value = _animation.value;
                        return Stack(alignment: AlignmentDirectional.bottomCenter, children: [
                        Container(transform: Matrix4.translationValues(
                            0, 320 - (320 * value),
                            0),
                          child: Column(children: [
                            Opacity(opacity: value,
                              child: Padding(
                                padding: EdgeInsetsDirectional.only(
                                  start: 120 - (120 * value),
                                ),
                                child: Image.asset(Images.splashLogo, width: 160),
                              ),
                            ),
                            const SizedBox(height: 50),

                            Image.asset(
                              Images.splashBackgroundOne, width: Get.width,
                              height: Get.height / 2,
                              fit: BoxFit.cover,
                            ),
                          ]),
                        ),

                        Container(
                          transform: Matrix4.translationValues(0, 20, 0),
                          child: Padding(
                            padding: EdgeInsets.symmetric(
                              horizontal: (70 * value),
                            ),
                            child: Image.asset(Images.splashBackgroundTwo, width: Get.size.width),
                          ),
                        )
                      ]);
                      }),
                    ]),
              ),

              GetBuilder<SplashController>(builder: (splashController) {
                if (!splashController.hasError) return const SizedBox();
                return Positioned(
                  left: 0, right: 0, bottom: Dimensions.paddingSizeExtraLarge,
                  child: SafeArea(child: Center(child: ButtonWidget(
                    width: 160,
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
