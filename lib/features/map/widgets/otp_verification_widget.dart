import 'package:material_ui/material_ui.dart';
import 'package:get/get.dart';
import 'package:pin_code_fields/pin_code_fields.dart';
import 'package:ride_sharing_user_app/features/map/controllers/otp_time_count_controller.dart';
import 'package:ride_sharing_user_app/features/ride/controllers/ride_controller.dart';
import 'package:ride_sharing_user_app/helper/display_helper.dart';
import 'package:ride_sharing_user_app/localization/localization_controller.dart';
import 'package:ride_sharing_user_app/util/dimensions.dart';
import 'package:ride_sharing_user_app/util/images.dart';
import 'package:ride_sharing_user_app/util/styles.dart';
import 'dart:math' as math;
import 'package:ride_sharing_user_app/common_widgets/icon_tap_target_widget.dart';



class OtpVerificationWidget extends StatefulWidget {
  final bool fromOtp;
  final VoidCallback? onTap;
  const OtpVerificationWidget({super.key,this.fromOtp = true, this.onTap});

  @override
  State<OtpVerificationWidget> createState() => _OtpVerificationWidgetState();
}

class _OtpVerificationWidgetState extends State<OtpVerificationWidget> {
  /// Instances can overlap when a parent swaps one OtpVerificationWidget for another (the new initState
  /// runs before the old dispose), so the shared timer is only stopped once the last instance is gone.
  static int _mountedCount = 0;

  @override
  void initState() {
    _mountedCount++;
    Get.find<OtpTimeCountController>().startCountingState();
    super.initState();
  }

  @override
  void dispose() {
    _mountedCount--;
    if(_mountedCount <= 0) {
      _mountedCount = 0;
      Get.find<OtpTimeCountController>().stopCounting();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GetBuilder<RideController>(builder: (rideController) {
      return GetBuilder<OtpTimeCountController>(builder: (otpTimeController){
        return Column(children: [
          widget.fromOtp ?
          Align(alignment: AlignmentDirectional.topEnd,
            child: Container(
              padding: const EdgeInsets.symmetric(
                horizontal : Dimensions.paddingSizeSmall,
                vertical: Dimensions.paddingSizeExtraSmall,
              ),
              margin: const EdgeInsets.symmetric(horizontal: Dimensions.paddingSizeLarge),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(100),
                color: Theme.of(context).hintColor.withValues(alpha: .085),
              ),

              child: Row(mainAxisSize: MainAxisSize.min, children: [
                GetBuilder<OtpTimeCountController>(
                  id: OtpTimeCountController.otpTimerId,
                  builder: (timerController) => Text(
                    '${timerController.min.toString().padLeft(2, '0')}:${timerController.sec.toString().padLeft(2, '0')}',
                    style: textBold,
                  ),
                ),
                const SizedBox(width: Dimensions.paddingSizeSmall),

                Image.asset(Images.clockIcon,height: 17,width: 17),
              ]),
            ),
          ) :
          const SizedBox(height: Dimensions.paddingSizeExtraSmall),

          Container(
            padding: const EdgeInsets.symmetric(horizontal: Dimensions.paddingSizeLarge),
            decoration: BoxDecoration(
              color: Theme.of(context).cardColor,
              borderRadius: BorderRadius.circular(Dimensions.paddingSizeDefault),
            ),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              otpTimeController.currentState == 0 ?
              Text('enter_trip_otp'.tr, style: textBold.copyWith(fontSize: Dimensions.fontSizeLarge), textAlign: TextAlign.center) :
              Text('did_customer_arrived'.tr, style: textBold.copyWith(fontSize: Dimensions.fontSizeDefault), textAlign: TextAlign.center),

              otpTimeController.currentState == 0 ?
              Text('collect_the_otp_from_customer'.tr, style: textRegular.copyWith(),textAlign: TextAlign.center) :
              Text('please_hold_on_a_little_more'.tr, textAlign: TextAlign.center, style: textBold.copyWith(
                color: Theme.of(context).primaryColor, fontSize: Dimensions.fontSizeDefault,
              )),

              Padding(
                padding: const EdgeInsets.symmetric(horizontal: Dimensions.paddingSizeExtraSmall),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Expanded(child: Padding(
                      padding: const EdgeInsets.fromLTRB(
                        Dimensions.paddingSizeDefault,Dimensions.paddingSizeDefault,
                        Dimensions.paddingSizeDefault,Dimensions.paddingSizeDefault,
                      ),
                      child: Center(
                        child: MaterialPinField(
                          length: 4,
                          theme: MaterialPinTheme(
                            cellSize: const Size(44, 48),
                            borderWidth: 1,
                            borderRadius: BorderRadius.all(Radius.circular(Dimensions.radiusDefault)),
                            cursorColor: Theme.of(context).textTheme.bodyMedium?.color,
                            cursorHeight: 20,
                            animationDuration: const Duration(milliseconds: 300),
                            borderColor: Theme.of(context).hintColor.withValues(alpha:0.2),
                            filledBorderColor: Theme.of(context).primaryColor.withValues(alpha: 0.5),
                            fillColor: Theme.of(context).cardColor,
                            filledFillColor: Theme.of(context).cardColor,
                            focusedFillColor: Theme.of(context).cardColor,
                            focusedBorderColor: Theme.of(context).hintColor.withValues(alpha:0.2),
                          ),
                          autoFocus: false,
                          keyboardType: TextInputType.number,
                          onChanged: rideController.updateVerificationCode,
                          onTap: widget.onTap,
                        ),
                      ),
                    )),

                    IconTapTargetWidget(
                      label: 'submit'.tr,
                      onTap: () async {
                        if(rideController.verificationCode.length == 4){
                          if(
                          rideController.tripDetail?.type == 'parcel' &&
                              (rideController.tripDetail?.bookings?[0].isParcelDeliveryProofEnable ?? false) &&
                              Get.find<OtpTimeCountController>().parcelReceivingImage.isEmpty
                          ){
                            showCustomSnackBar('add_pickup_proof_image'.tr);
                          }else{
                            rideController.matchOtp(
                              rideController.tripDetail!.id!,
                              rideController.verificationCode,
                                Get.find<OtpTimeCountController>().parcelReceivingMultiPartImage,
                                tripBookingId: rideController.tripDetail!.bookings![0].bookingId!
                            );
                          }

                        }else{
                          showCustomSnackBar("pin_code_is_required".tr);
                        }
                      },
                      child: rideController.isPinVerificationLoading ?
                      SizedBox(width: 30,height: 30,child: CircularProgressIndicator(color: Theme.of(context).primaryColor)):
                      Padding(
                        padding: const EdgeInsetsDirectional.fromSTEB(
                          0, Dimensions.paddingSizeDefault,
                          Dimensions.paddingSizeDefault, Dimensions.paddingSizeDefault,
                        ),
                        child: SizedBox(width: Dimensions.iconSizeLarge,child: Transform(
                          alignment: Alignment.center,
                          transform: Get.find<LocalizationController>().isLtr ?
                          Matrix4.rotationY(0) :
                          Matrix4.rotationY(math.pi),
                          child: Image.asset(Images.arrowRight),
                        )),
                      ),
                    )
                  ],
                ),
              ),
            ]),
          ),
        ]);
      });
    });
  }
}
