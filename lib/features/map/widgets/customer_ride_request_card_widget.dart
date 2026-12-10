import 'package:ride_sharing_user_app/core/constants/app_assets.dart';
import 'package:ride_sharing_user_app/core/theme/app_colors.dart';
import 'package:ride_sharing_user_app/core/theme/app_typography.dart';
import 'package:ride_sharing_user_app/core/widgets/app_icon.dart';
import 'package:ride_sharing_user_app/core/widgets/app_status_badge.dart';
import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_slidable/flutter_slidable.dart';
import 'package:flutter_spinkit/flutter_spinkit.dart';
import 'package:get/get.dart';
import 'package:ride_sharing_user_app/data/api_checker.dart';
import 'package:ride_sharing_user_app/common_widgets/custom_asset_image_widget.dart';
import 'package:ride_sharing_user_app/features/auth/controllers/auth_controller.dart';
import 'package:ride_sharing_user_app/features/dashboard/controllers/bottom_menu_controller.dart';
import 'package:ride_sharing_user_app/features/map/controllers/otp_time_count_controller.dart';
import 'package:ride_sharing_user_app/features/map/widgets/trip_accept_warning_dialog_widget.dart';
import 'package:ride_sharing_user_app/helper/date_converter.dart';
import 'package:ride_sharing_user_app/helper/display_helper.dart';
import 'package:ride_sharing_user_app/helper/home_screen_helper.dart';
import 'package:ride_sharing_user_app/util/app_constants.dart';
import 'package:ride_sharing_user_app/util/dimensions.dart';
import 'package:ride_sharing_user_app/util/images.dart';
import 'package:ride_sharing_user_app/util/styles.dart';
import 'package:ride_sharing_user_app/features/dashboard/screens/dashboard_screen.dart';
import 'package:ride_sharing_user_app/features/map/controllers/map_controller.dart';
import 'package:ride_sharing_user_app/features/map/widgets/bid_accepting_dialog_widget.dart';
import 'package:ride_sharing_user_app/features/map/widgets/bidding_dialog_widget.dart';
import 'package:ride_sharing_user_app/features/map/widgets/customer_info_widget.dart';
import 'package:ride_sharing_user_app/features/map/widgets/pickup_eta_widget.dart';
import 'package:ride_sharing_user_app/features/map/widgets/route_widget.dart';
import 'package:ride_sharing_user_app/features/ride/controllers/ride_controller.dart';
import 'package:ride_sharing_user_app/features/ride/domain/models/trip_details_model.dart';
import 'package:ride_sharing_user_app/features/splash/controllers/splash_controller.dart';
import 'package:ride_sharing_user_app/features/trip/screens/payment_received_screen.dart';
import 'package:ride_sharing_user_app/features/trip/screens/review_this_customer_screen.dart';
import 'package:ride_sharing_user_app/common_widgets/confirmation_dialog_widget.dart';
import 'package:ride_sharing_user_app/common_widgets/button_widget.dart';

class CustomerRideRequestCardWidget extends StatelessWidget {
  final TripDetail rideRequest;
  final bool fromList;
  final bool fromParcel;
  final int? index;
  const CustomerRideRequestCardWidget({
    super.key, required this.rideRequest,
    this.fromList = false,
    this.fromParcel = false, this.index
  });

  @override
  Widget build(BuildContext context) {

    return !fromList ?
    GetBuilder<RideController>(builder: (rideController) {
      return InkWell(
        onTap: (){
          if(fromParcel){
            Get.find<RideController>().getRideDetails(rideRequest.id!).then((value){
              if(value.statusCode == 200){
                // Explicitly opening this trip: derive its state, overriding any request preview.
                Get.find<RideController>().enterTripState(RideState.ongoing);
                Get.find<RideController>().updateRoute(false, notify: true);
                HomeScreenHelper.openMapScreen(fromScreen: 'splash');
              }
            });
          }
        },
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: Dimensions.paddingSizeDefault, vertical: Dimensions.paddingSizeExtraSmall),
          child: Container(
            padding: const EdgeInsets.all(Dimensions.paddingSizeSmall),
            decoration: BoxDecoration(color: Theme.of(Get.context!).cardColor,
              borderRadius: BorderRadius.circular(Dimensions.paddingSizeDefault),
              border: Border.all(color: Theme.of(Get.context!).primaryColor,width: .35),
              boxShadow:[BoxShadow(
                color: Theme.of(Get.context!).primaryColor.withValues(alpha: .1),
                blurRadius: 1, spreadRadius: 1, offset: const Offset(0,0),
              )],
            ),
            child: Column(children: [
              _CommonDesignPart(rideRequest: rideRequest, fromList: fromList),

              fromParcel ?
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  Dimensions.paddingSizeDefault, Dimensions.paddingSizeSmall,
                  Dimensions.paddingSizeDefault,Dimensions.paddingSizeDefault,
                ),
                child: SizedBox(width: 250,
                  child: Row(children: [
                    Expanded(child: rideController.isCompleting ?
                    SpinKitCircle(color: Theme.of(context).primaryColor, size: 40.0) :
                    ButtonWidget(
                      buttonText: 'complete'.tr,
                      radius: Dimensions.paddingSizeSmall, height: Dimensions.driverActionButtonHeight,
                      onPressed: () async{
                        if(rideController.isCompleting) return;
                        if(rideRequest.paymentStatus == 'paid'){
                          Get.dialog(barrierDismissible: false,
                              ConfirmationDialogWidget(
                                icon: Images.logOutIcon,
                                description: 'are_you_sure'.tr,
                                onYesPressed: () {
                                  if(Get.find<RideController>().matchedMode != null &&
                                      (Get.find<RideController>().matchedMode!.distance! * 1000)
                                          <= Get.find<SplashController>().config!.completionRadius!){
                                    Get.find<RideController>().runTripCompletion(() async {
                                      final value = await Get.find<RideController>().tripStatusUpdate(
                                        'completed', rideRequest.id!,
                                        "trip_completed_successfully", '', []
                                      , tripBookingId: rideRequest.bookings?.firstOrNull?.bookingId ?? '');
                                      if(value.statusCode == 200){
                                        if(Get.find<SplashController>().config!.reviewStatus!){
                                          Get.offAll(()=> ReviewThisCustomerScreen(tripId: rideRequest.id!, tripBookingId: rideRequest.bookings?.firstOrNull?.bookingId ?? ''));
                                        }else{
                                          Get.find<RiderMapController>().setRideCurrentState(RideState.initial);
                                          Get.off(()=> const DashboardScreen());
                                        }
                                      }
                                    });
                                  }else{
                                    Get.back();
                                    showCustomSnackBar("you_are_not_reached_destination".tr,);
                                  }
                                },
                              ));
                        }else{
                          if(rideRequest.parcelInformation!.payer == 'sender') {
                            rideController.runTripCompletion(() async {
                              final value = await rideController.tripStatusUpdate(
                                'completed', rideRequest.id!,
                                "trip_completed_successfully",'', Get.find<OtpTimeCountController>().parcelDeliveryMultiPartImage
                              , tripBookingId: rideRequest.bookings?.firstOrNull?.bookingId ?? '');
                              if(value.statusCode != 200) return;
                              final fareResponse = await rideController.getFinalFare(rideRequest.id!, tripBookingId: rideRequest.bookings?.firstOrNull?.bookingId ?? '');
                              if(fareResponse.statusCode == 200){
                                if(Get.find<SplashController>().config!.reviewStatus!){
                                  Get.offAll(()=>  ReviewThisCustomerScreen(
                                    tripId: rideController.tripDetail!.id!,
                                    tripBookingId: rideController.tripDetail?.bookings?.firstOrNull?.bookingId ?? '',
                                  ));
                                }else{
                                  Get.offAll(()=> const DashboardScreen());
                                }
                              }
                            });
                          }
                          else{
                            if(Get.find<RideController>().matchedMode != null &&
                                (Get.find<RideController>().matchedMode!.distance! * 1000) <=
                                    Get.find<SplashController>().config!.completionRadius!){
                              rideController.runTripCompletion(() async {
                                final value = await rideController.tripStatusUpdate(
                                  'completed', rideRequest.id!,
                                  "trip_completed_successfully",'', Get.find<OtpTimeCountController>().parcelDeliveryMultiPartImage
                                , tripBookingId: rideRequest.bookings?.firstOrNull?.bookingId ?? '');
                                if(value.statusCode == 200){
                                  final fareResponse = await Get.find<RideController>().getFinalFare(rideRequest.id!, tripBookingId: rideRequest.bookings?.firstOrNull?.bookingId ?? '');
                                  if(fareResponse.statusCode == 200){
                                    Get.find<RiderMapController>().setRideCurrentState(RideState.initial);
                                    Get.to(()=> const PaymentReceivedScreen());
                                  }
                                }
                              });
                            }else{
                              showCustomSnackBar("you_are_not_reached_destination".tr,);
                            }
                          }
                        }
                      },
                    )),
                  ]),
                ),
              ) :
              GetBuilder<RideController>(builder: (rideController) {
                return Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: Dimensions.paddingSizeDefault,
                    vertical: Dimensions.paddingSizeDefault,
                  ),
                  child: rideController.accepting ?
                  SpinKitCircle(color: Theme.of(context).primaryColor, size: 40.0) :
                  Row(children: [
                    Expanded(child: ButtonWidget(
                      buttonText:  _isShowBidButton(rideRequest) ?
                      'bid'.tr :
                      'reject'.tr,
                      transparent: true,
                      borderWidth: 1.5,
                      showBorder: true,
                      icon: _isShowBidButton(rideRequest) ? null : Icons.close_rounded,
                      radius: Dimensions.radiusDefault, height: Dimensions.driverActionButtonHeight,
                      borderColor: _isShowBidButton(rideRequest) ? Theme.of(Get.context!).primaryColor : Theme.of(context).colorScheme.error,
                      backgroundColor: _isShowBidButton(rideRequest) ? null : Theme.of(context).colorScheme.error.withValues(alpha: 0.08),
                      textColor: _isShowBidButton(rideRequest) ? null : Theme.of(context).colorScheme.error,
                      onPressed: (){
                        if(_isShowBidButton(rideRequest)){
                          showDialog(
                            context: Get.context!,
                            builder: (_)=>  BiddingDialogWidget(rideRequest: rideRequest),
                          );
                        }else{
                          rideController.tripAcceptOrRejected(
                            tripId: rideRequest.id!,
                            bookingId: rideRequest.bookings?.firstOrNull?.bookingId ?? '',
                            action: 'rejected',
                            type: rideRequest.type ?? '',
                            parcelWeight:rideRequest.parcelInformation?.weight ?? '0',
                          ).then((value) async {
                            if(value.statusCode == 200){
                              Get.offAll(()=> const DashboardScreen());
                              Get.find<RiderMapController>().setRideCurrentState(RideState.initial);
                            }else if(value.statusCode == 403){
                              if(ApiChecker.bodyField(value, 'response_code') == 'maximum_amount_to_hold_cash_exceeds'){
                                _customSnackBar();
                              }else{
                                Get.dialog(TripAcceptWarningDialogWidget(errorText: ApiChecker.bodyField(value, 'message') ?? value.statusText));
                              }
                            }
                          });
                        }
                      },
                    )),
                    const SizedBox(width : Dimensions.paddingSizeSmall),

                    Expanded(child:  ButtonWidget(
                      buttonText: 'accept'.tr,
                      icon: Icons.check_rounded,
                      backgroundColor: AppColors.success,
                      radius: Dimensions.radiusDefault, height: Dimensions.driverActionButtonHeight,
                      onPressed: () async{
                        rideController.tripAcceptOrRejected(
                          tripId: rideRequest.id!,
                          bookingId: rideRequest.bookings?.firstOrNull?.bookingId ?? '',
                          action: 'accepted',
                          type: rideRequest.type ?? '',
                          parcelWeight: rideRequest.parcelInformation?.weight ?? '0',
                        ).then((value) async {
                          if(value.statusCode == 200){
                            Get.find<AuthController>().saveRideCreatedTime();
                            if(rideRequest.type == AppConstants.scheduleRequest){
                              Get.find<RiderMapController>().setRideCurrentState(RideState.accepted);
                            }else{
                              Get.find<RiderMapController>().setRideCurrentState(RideState.outForPickup);
                            }

                            Get.find<RideController>().updateRoute(false, notify: true);
                            // A shared request can be merged into the driver's running trip, so use the trip id the server returns.
                            Get.find<RideController>().showAcceptedRoute(value.body['data']?['trip_id']?.toString() ?? rideRequest.id!);
                            Get.find<RideController>().getPendingRideRequestList(1);
                            HomeScreenHelper.openMapScreen();
                          }else{
                            if(ApiChecker.bodyField(value, 'response_code') == 'maximum_amount_to_hold_cash_exceeds'){
                              _customSnackBar();
                            }else{
                              Get.dialog(TripAcceptWarningDialogWidget(errorText: ApiChecker.bodyField(value, 'message') ?? value.statusText));
                            }

                          }
                        });
                      },
                    )),
                  ]),
                );
              }),
            ]),
          ),
        ),
      );
    }) :
    Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: Dimensions.paddingSizeDefault, vertical: Dimensions.paddingSizeExtraSmall,
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(Dimensions.paddingSizeDefault),
        clipBehavior: Clip.antiAlias,
        child: Slidable(
          key: const ValueKey(0),
          endActionPane: ActionPane(
            motion: const ScrollMotion(),
            children: [
              Expanded(child: InkWell(
                  onTap: () {
                    Get.find<RideController>().tripAcceptOrRejected(
                      tripId: rideRequest.id!,
                      bookingId: rideRequest.bookings?.firstOrNull?.bookingId ?? '',
                      action: 'rejected',
                      type: rideRequest.type ?? '',
                      parcelWeight: rideRequest.parcelInformation?.weight ?? '0',
                    ).then((value) {
                      if (value.statusCode == 200) {
                        Get.find<RideController>().getPendingRideRequestList(1);
                        if (fromList) {
                          Get.find<RiderMapController>().setRideCurrentState(RideState.initial);
                        }
                      }else if(value.statusCode == 403){
                        if(ApiChecker.bodyField(value, 'response_code') == 'maximum_amount_to_hold_cash_exceeds'){
                          _customSnackBar();
                        }else{
                          Get.dialog(TripAcceptWarningDialogWidget(errorText: ApiChecker.bodyField(value, 'message') ?? value.statusText));
                        }
                      }
                    });
                  },
                  child: Container(
                    color: Theme.of(context).hintColor.withValues(alpha: 0.2),
                    child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [

                      Container(
                          padding: EdgeInsets.all(Dimensions.paddingSizeSeven),
                          decoration: BoxDecoration(color: Theme.of(context).colorScheme.error, shape: BoxShape.circle),
                          child: CustomAssetImageWidget(Images.deleteIcon),
                      ),
                      const SizedBox(height: Dimensions.paddingSizeExtraSmall),

                      Text('reject'.tr, style: textRobotoMedium.copyWith(
                        color: Theme.of(context).colorScheme.error,
                        fontSize: Dimensions.fontSizeLarge,
                      )),

                    ]),
                  ),
                )),
            ],
          ),
          child: ColoredBox(
            color: Theme.of(context).hintColor.withValues(alpha: 0.2),
            child: Container(
              padding: const EdgeInsets.all(Dimensions.paddingSizeSmall),
              decoration: BoxDecoration(color: Theme.of(Get.context!).cardColor,
                borderRadius: BorderRadius.circular(Dimensions.paddingSizeDefault),
                border: Border.all(color: Theme.of(Get.context!).primaryColor,width: .35),
                boxShadow:[BoxShadow(
                  color: Theme.of(Get.context!).primaryColor.withValues(alpha: .1),
                  blurRadius: 1, spreadRadius: 1, offset: const Offset(0,0),
                )],
              ),
              child: Column(children: [
                _CommonDesignPart(rideRequest: rideRequest, fromList: fromList),

                GetBuilder<RideController>(builder: (rideController) {
                  return Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: Dimensions.paddingSizeDefault,
                      vertical: Dimensions.paddingSizeDefault,
                    ),
                    child: rideController.pendingRideRequestModel!.data![index!].id == rideController.onPressedTripId && rideController.accepting ?
                    SpinKitCircle(color: Theme.of(context).primaryColor, size: 40.0) :
                    Row(children: [
                      Expanded(child: ButtonWidget(
                        buttonText: _isShowBidButton(rideRequest)  ?
                        'bid'.tr : 'reject'.tr,
                        transparent: true,
                        borderWidth: 1.5,
                        showBorder: true,
                        icon: _isShowBidButton(rideRequest) ? null : Icons.close_rounded,
                        radius: Dimensions.radiusDefault, height: Dimensions.driverActionButtonHeight,
                        borderColor: _isShowBidButton(rideRequest) ? Theme.of(Get.context!).primaryColor : Theme.of(context).colorScheme.error,
                        backgroundColor: _isShowBidButton(rideRequest) ? null : Theme.of(context).colorScheme.error.withValues(alpha: 0.08),
                        textColor: _isShowBidButton(rideRequest) ? null : Theme.of(context).colorScheme.error,
                        onPressed: (){
                          if(_isShowBidButton(rideRequest) ){
                            showDialog(
                              context: Get.context!,
                              builder: (_)=> BiddingDialogWidget(rideRequest: rideRequest),
                            );
                          }else{
                            Get.find<RideController>().tripAcceptOrRejected(
                              tripId: rideRequest.id!,
                              bookingId: rideRequest.bookings?.firstOrNull?.bookingId ?? '',
                              action: 'rejected',
                              type: rideRequest.type ?? '',
                              parcelWeight: rideRequest.parcelInformation?.weight ?? '0',
                            ).then((value){
                              if(value.statusCode == 200){
                                Get.find<RideController>().getPendingRideRequestList(1);
                                if(fromList){
                                  Get.find<RideController>().ongoingTripList().then((value) async {
                                    if((Get.find<RideController>().ongoingTrip ?? []).isEmpty){
                                      Get.find<RiderMapController>().setRideCurrentState(RideState.initial);
                                    }else{
                                      Get.back(closeOverlays: true);
                                    }

                                  });

                                }
                              }else if(value.statusCode == 403){
                                if(ApiChecker.bodyField(value, 'response_code') == 'maximum_amount_to_hold_cash_exceeds'){
                                  _customSnackBar();
                                }else{
                                  Get.dialog(TripAcceptWarningDialogWidget(errorText: ApiChecker.bodyField(value, 'message') ?? value.statusText));
                                }
                              }
                            });
                          }
                        },
                      )),
                      const SizedBox(width: Dimensions.paddingSizeSmall),

                      Expanded(child: ButtonWidget(
                        buttonText: 'accept'.tr,
                        icon: Icons.check_rounded,
                        backgroundColor: AppColors.success,
                        radius: Dimensions.radiusDefault, height: Dimensions.driverActionButtonHeight,
                        onPressed: () async{
                          Get.find<RideController>().tripAcceptOrRejected(
                              tripId: rideRequest.id!,
                              bookingId: rideRequest.bookings?.firstOrNull?.bookingId ?? '',
                              action: 'accepted',
                              type: rideRequest.type ?? '',
                              parcelWeight: rideRequest.parcelInformation?.weight ?? '0',
                              showSuccess: false, holdAccepting: true,
                          ).then((tripValue) {
                            if(tripValue.statusCode == 200){
                              // accepting stays true (spinner, no second accept) until the navigation below finishes or fails.
                              Get.find<RideController>().ongoingTripList().then((value) async {
                                if((Get.find<RideController>().ongoingTrip ?? []).length <= 1){
                                  if(value.statusCode == 200){
                                    Get.find<AuthController>().saveRideCreatedTime();
                                    if(fromList){
                                      final String acceptedTripId = '${tripValue.body['data']?['trip_id'] ?? rideRequest.id}';
                                      final RideController controller = Get.find<RideController>();
                                      // The accept response usually carries the trip already; load it only when it did not.
                                      final bool hasTrip = controller.acceptedTripDetailId == acceptedTripId;
                                      final int detailsStatus = hasTrip ? 200 : (await controller.getRideDetails(acceptedTripId)).statusCode ?? 0;
                                      if(detailsStatus == 200){
                                        if(rideRequest.type == AppConstants.scheduleRequest){
                                          Get.find<RiderMapController>().setRideCurrentState(RideState.accepted);
                                        }else{
                                          Get.find<RiderMapController>().setRideCurrentState(RideState.outForPickup);
                                        }
                                        controller.updateRoute(false, notify: true);
                                        HomeScreenHelper.openMapScreen();
                                        controller.showAcceptedRoute(acceptedTripId);
                                      }
                                    }else{
                                      Get.dialog(const BidAcceptingDialogueWidget(), barrierDismissible: false);
                                      await Future.delayed( const Duration(seconds: 5));
                                      Get.back();
                                      if(rideRequest.type == AppConstants.scheduleRequest){
                                        Get.find<RiderMapController>().setRideCurrentState(RideState.accepted);
                                      }else{
                                        Get.find<RiderMapController>().setRideCurrentState(RideState.outForPickup);
                                      }
                                      HomeScreenHelper.openMapScreen();
                                    }
                                  }

                                }else{
                                  Get.back();
                                  showCustomSnackBar('you_accept_the_request'.tr, isError: false, subMessage: 'after_complete_the_ongoing_trip'.tr);
                                  Get.find<RideController>().getPendingRideRequestList(1);
                                }

                              }).whenComplete(Get.find<RideController>().clearAccepting);

                            }else{
                              if(ApiChecker.bodyField(tripValue, 'response_code') == 'maximum_amount_to_hold_cash_exceeds'){
                                _customSnackBar();
                              }else{
                                Get.dialog(TripAcceptWarningDialogWidget(errorText: ApiChecker.bodyField(tripValue, 'message') ?? tripValue.statusText));
                              }
                            }

                          });
                        },
                      )),
                    ]),
                  );
                }),
              ]),
            ),
          ),
        ),
      ),
    );
  }
}

bool _isShowBidButton(TripDetail rideRequest){
  bool bidOn = Get.find<SplashController>().config!.bidOnFare!;

  return (bidOn && rideRequest.type == 'ride_request' &&
      rideRequest.bookings?.firstOrNull?.fareBiddings != null &&
      (rideRequest.bookings?.firstOrNull?.fareBiddings ?? []).isEmpty);
}

void _customSnackBar() {
  if (Get.isSnackbarOpen) {
    Get.closeCurrentSnackbar();
  }
  Get.showSnackbar(GetSnackBar(
    dismissDirection: DismissDirection.horizontal,
    margin: const EdgeInsets.all(Dimensions.paddingSizeSmall).copyWith(right: Dimensions.paddingSizeSmall),
    duration: Duration(seconds: 5),
    backgroundColor: Get.isDarkMode ? Colors.white : Theme.of(Get.context!).textTheme.titleMedium!.color!,
    borderRadius: Dimensions.paddingSizeSmall,
    messageText: Row(children: [
      Image.asset(Images.errorMessageIcon, height: 20,width: 20),
      const SizedBox(width: Dimensions.paddingSize),

      Expanded(child: SizedBox(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('sorry_you_canot_accept_this_trip'.tr, style: textMedium.copyWith(color: Get.isDarkMode ? Theme.of(Get.context!).textTheme.bodySmall!.color : Colors.white)),

        RichText(text: TextSpan(
          text: '${'your_account_is_on_hold_so_you_cannot_start_trip'.tr} ',
          style: textMedium.copyWith(color: Get.isDarkMode ? Theme.of(Get.context!).textTheme.bodySmall!.color!.withValues(alpha: 0.75) : Colors.white.withValues(alpha: 0.75)),
          children: [
            TextSpan(
                recognizer: TapGestureRecognizer()..onTap = (){
                  Get.closeCurrentSnackbar();
                  Get.find<BottomMenuController>().setTabIndex(3);
                  Get.offAll(() => const DashboardScreen());

                },
                text: 'pay_now'.tr, style: textRegular.copyWith(
              fontSize: Dimensions.fontSizeSmall,
              color: Theme.of(Get.context!).colorScheme.surfaceContainer,
              decoration: TextDecoration.underline,
            )),
          ],
        )),

      ]))),

    ]),

  ));
}

class _CommonDesignPart extends StatelessWidget {
  final TripDetail rideRequest;
  /// List cards show an on-device pickup estimate; the request sheet asks the server for the route.
  final bool fromList;
  const _CommonDesignPart({required this.rideRequest, this.fromList = false});

  @override
  Widget build(BuildContext context) {

    String firstRoute = '';
    String secondRoute = '';
    List<dynamic> extraRoute = [];
    extraRoute = rideRequest.bookings?.firstOrNull?.intermediateAddressList ?? [];
    if (extraRoute.isNotEmpty) {
      if(extraRoute.isNotEmpty){
        firstRoute = extraRoute[0];
      }
      if(extraRoute.isNotEmpty && extraRoute.length>1){
        secondRoute = extraRoute[1];
      }
    }

    return Column(children: [
      Padding(
        padding: const EdgeInsets.symmetric(vertical: Dimensions.paddingSizeDefault),
        child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          Flexible(child: Text(
            'trip_type'.tr,
            style: AppTypography.subtitle.copyWith(color: Theme.of(context).textTheme.bodyMedium?.color), maxLines: 1, overflow: TextOverflow.ellipsis,
          )),
          const SizedBox(width: Dimensions.paddingSizeExtraSmall),

          AppStatusBadge(label: rideRequest.type!.tr, status: AppStatus.info, showDot: false),
        ]),
      ),

      if(rideRequest.type == 'scheduled_request')
        Container(
          decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.primaryContainer.withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(Dimensions.paddingSizeSmall)
          ),
          padding: EdgeInsets.all(Dimensions.paddingSizeSmall),
          child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            Flexible(child: Text('pickup_date_time'.tr, style: textRegular.copyWith(fontSize: Dimensions.fontSizeSmall))),
            const SizedBox(width: Dimensions.paddingSizeExtraSmall),

            Flexible(child: Text(DateConverter.tripDetailsShowFormat(rideRequest.bookings?.firstOrNull?.scheduledAt ?? ''), style: textSemiBold.copyWith(
              fontSize: Dimensions.fontSizeSmall,
            ), textAlign: TextAlign.end))
          ]),
        )
      else
        // Trip time and distance: large figures, readable at a glance.
        Container(
          decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.primary,
              borderRadius: BorderRadius.circular(Dimensions.radiusDefault)
          ),
          padding: const EdgeInsets.all(Dimensions.paddingSize),
          child: Row(children: [
            Expanded(child: Row(spacing: Dimensions.paddingSizeSmall, children: [
              const AppIcon(AppIcons.clock, variant: AppIconVariant.orange, size: AppIconSize.small),
              Flexible(child: Text.rich(TextSpan(children: [
                TextSpan(text: '${rideRequest.bookings?.firstOrNull?.estimatedTime}', style: AppTypography.metric.copyWith(color: Theme.of(context).textTheme.bodyMedium?.color)),
                TextSpan(text: ' ${'min_trip_time'.tr}', style: AppTypography.caption.copyWith(color: Theme.of(context).hintColor)),
              ]), maxLines: 2, overflow: TextOverflow.ellipsis)),
            ])),
            Container(width: 1, height: 24, color: Theme.of(context).dividerColor, margin: const EdgeInsets.symmetric(horizontal: Dimensions.paddingSizeSmall)),
            Expanded(child: Row(spacing: Dimensions.paddingSizeSmall, children: [
              const AppIcon(AppIcons.distance, variant: AppIconVariant.orange, size: AppIconSize.small),
              Flexible(child: Text.rich(TextSpan(children: [
                TextSpan(text: '${rideRequest.bookings?.firstOrNull?.estimatedDistance?.toStringAsFixed(2)}', style: AppTypography.metric.copyWith(color: Theme.of(context).textTheme.bodyMedium?.color)),
                TextSpan(text: ' ${'km'.tr}', style: AppTypography.caption.copyWith(color: Theme.of(context).hintColor)),
              ]), maxLines: 2, overflow: TextOverflow.ellipsis)),
            ])),
          ]),
        ),
      const SizedBox(height: Dimensions.paddingSizeSmall),

      if(rideRequest.type == 'scheduled_request' && (DateConverter.findTimeDifference(rideRequest.bookings?.firstOrNull?.scheduledAt ?? '') > 0))...[
        Text(
          '${'your_pickup_time_start'.tr} ${DateConverter.getMinutesToDayHourMinutes(DateConverter.findTimeDifference(rideRequest.bookings?.firstOrNull?.scheduledAt ?? ''))} ${'from_now'.tr}',
          style: textRegular.copyWith(color: Theme.of(context).colorScheme.surfaceContainer),
        ),
        const SizedBox(height: Dimensions.paddingSizeSmall),
      ],

      RouteWidget(
        fromCard: true,
        pickupAddress: rideRequest.bookings?.firstOrNull?.pickupAddress ?? '',
        destinationAddress: rideRequest.bookings?.firstOrNull?.destinationAddress ?? '',
        extraOne: firstRoute, extraTwo: secondRoute, entrance: rideRequest.bookings?.firstOrNull?.entrance ?? '',
      ),

      if(rideRequest.bookings?.firstOrNull?.customer != null)
        CustomerInfoWidget(
          fromTripDetails: false,
          customer: rideRequest.bookings!.first.customer!, fare: rideRequest.bookings?.firstOrNull?.estimatedFare!,
          customerRating: rideRequest.bookings?.firstOrNull?.customerAvgRating!,
        ),

      // This request's own driver → pickup preview (not the route of the trip on the map).
      if(rideRequest.currentStatus == AppConstants.pending && (rideRequest.id ?? '').isNotEmpty)
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: Dimensions.paddingSizeDefault),
          child: PickupEtaWidget(trip: rideRequest, useServerPreview: !fromList),
        ),

      if (rideRequest.bookings?.firstOrNull?.pickupNote != null && (rideRequest.bookings?.firstOrNull?.pickupNote ?? '').isNotEmpty) ...[
        SizedBox(height: Dimensions.paddingSizeSmall),

        Padding(
          padding: const EdgeInsets.symmetric(horizontal: Dimensions.paddingSizeDefault),
          child: Container(
            padding: const EdgeInsets.all(Dimensions.paddingSizeSmall),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surfaceContainer.withValues(alpha: 0.05),
              borderRadius: BorderRadius.circular(Dimensions.radiusSmall),
            ),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(
                  '${'pickup_note'.tr}: ',
                  style: textRegular.copyWith(
                    fontSize: Dimensions.fontSizeSmall,
                    color: Theme.of(context).colorScheme.surfaceContainer,
                  ),
                ),

                Expanded(child: Text(
                  rideRequest.bookings?.firstOrNull?.pickupNote ?? '',
                  style: textRegular.copyWith(fontSize: Dimensions.fontSizeSmall),
                )),
            ]),
          ),
        ),
      ],
     ]
    );
  }
}


