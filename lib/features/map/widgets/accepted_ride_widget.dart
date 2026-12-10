import 'dart:async';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_keyboard_visibility/flutter_keyboard_visibility.dart';
import 'package:get/get.dart';
import 'package:ride_sharing_user_app/common_widgets/button_widget.dart';
import 'package:ride_sharing_user_app/common_widgets/expandable_bottom_sheet.dart';
import 'package:ride_sharing_user_app/common_widgets/ride_slider_button_widget.dart';
import 'package:ride_sharing_user_app/features/dashboard/screens/dashboard_screen.dart';
import 'package:ride_sharing_user_app/features/home/screens/ride_list_screen.dart';
import 'package:ride_sharing_user_app/features/map/controllers/map_controller.dart';
import 'package:ride_sharing_user_app/features/map/controllers/otp_time_count_controller.dart';
import 'package:ride_sharing_user_app/features/map/widgets/parcel_cancelation_list.dart';
import 'package:ride_sharing_user_app/features/map/widgets/parcel_image_proof_widget.dart';
import 'package:ride_sharing_user_app/features/map/widgets/ride_cancelation_list.dart';
import 'package:ride_sharing_user_app/features/map/widgets/otp_verification_widget.dart';
import 'package:ride_sharing_user_app/features/map/widgets/rider_details_widget.dart';
import 'package:ride_sharing_user_app/features/map/widgets/route_widget.dart';
import 'package:ride_sharing_user_app/features/ride/controllers/ride_controller.dart';
import 'package:ride_sharing_user_app/features/splash/controllers/splash_controller.dart';
import 'package:ride_sharing_user_app/features/trip/controllers/trip_controller.dart';
import 'package:ride_sharing_user_app/helper/date_converter.dart';
import 'package:ride_sharing_user_app/helper/pickup_estimate_helper.dart';
import 'package:ride_sharing_user_app/features/ride/domain/models/trip_details_model.dart';
import 'package:ride_sharing_user_app/helper/display_helper.dart';
import 'package:ride_sharing_user_app/helper/price_converter.dart';
import 'package:ride_sharing_user_app/util/dimensions.dart';
import 'package:ride_sharing_user_app/util/images.dart';
import 'package:ride_sharing_user_app/util/styles.dart';
import 'package:ride_sharing_user_app/common_widgets/icon_tap_target_widget.dart';

class AcceptedRiderWidget extends StatefulWidget {
  final GlobalKey<ExpandableBottomSheetState> expandableKey;
  const AcceptedRiderWidget({super.key, required this.expandableKey});

  @override
  State<AcceptedRiderWidget> createState() => _AcceptedRiderWidgetState();
}

class _AcceptedRiderWidgetState extends State<AcceptedRiderWidget> {
  int currentState = 0;

  late final KeyboardVisibilityController _keyboardVisibilityController;
  late StreamSubscription<bool> keyboardSubscription;

  @override
  void initState() {
    Get.find<RiderMapController>().setSheetHeight(250, false);
    _keyboardVisibilityController = KeyboardVisibilityController();
    keyboardSubscription = _keyboardVisibilityController.onChange.listen((isVisible) {
      if (isVisible) {
        widget.expandableKey.currentState?.expand();
      } else {
        widget.expandableKey.currentState?.contract(duration: 500);
      }
    });
    super.initState();
  }

  @override
  void dispose() {
    keyboardSubscription.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GetBuilder<RiderMapController>(builder: (riderController){
      return GetBuilder<RideController>(builder: (rideController){
        return currentState == 0 ?
        rideController.tripDetail != null ?
        _AcceptedTripWidget(
          callBack: (){
            currentState = 1;
            widget.expandableKey.currentState?.expand();
            setState(() {});
          },
          expandBottomSheet: (){
            widget.expandableKey.currentState?.expand();
          },
        ) :
        const SizedBox() :
        rideController.tripDetail?.type != 'parcel' ?
        Padding(padding: const EdgeInsets.symmetric(horizontal:Dimensions.paddingSizeDefault),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const SizedBox(height: Dimensions.paddingSizeSmall),
            Text('your_pickup_time_is_continuing'.tr,
              style: textSemiBold.copyWith(color: Theme.of(context).primaryColor,
                fontSize: Dimensions.fontSizeSmall,
              ),
            ),
            const SizedBox(height: Dimensions.paddingSizeSmall),

            RideCancellationList(isOngoing: false,expandableKey: widget.expandableKey,),

            const SizedBox(height: Dimensions.paddingSizeLarge),
            Row(children: [
              Expanded(child: ButtonWidget(buttonText: 'no_continue_ride'.tr,
                showBorder: true,
                transparent: true,
                backgroundColor: Theme.of(context).primaryColor,
                borderColor: Theme.of(context).primaryColor,
                textColor: Theme.of(context).cardColor,
                radius: Dimensions.paddingSizeSmall,
                onPressed: (){
                  currentState = 0;
                  setState(() {});
                },
              )),
              const SizedBox(width: Dimensions.paddingSizeSmall),

              Expanded(child: ButtonWidget(buttonText: 'submit'.tr,
                showBorder: true,
                transparent: true,
                textColor: Get.isDarkMode ? Colors.white : Colors.black,
                borderColor: Theme.of(context).hintColor,
                radius: Dimensions.paddingSizeSmall,
                onPressed: (){
                  rideController.remainingDistance(rideController.tripDetail!.id!, mapBound: true);
                  rideController.tripStatusUpdate(
                    'cancelled', rideController.tripDetail!.id!,
                    "trip_cancelled_successfully",
                    (Get.find<TripController>().rideAcceptedCancellationReasons.length - 1) == Get.find<TripController>().rideCancellationCurrentIndex ?
                    Get.find<TripController>().othersCancellationController.text :
                    Get.find<TripController>().rideAcceptedCancellationReasons.elementAtOrNull(Get.find<TripController>().rideCancellationCurrentIndex) ?? '', []
                  , tripBookingId: rideController.tripDetail!.bookings![0].bookingId!).then((value) {
                    if(value.statusCode == 200){
                      rideController.ongoingTripList().then((value){
                        if((rideController.ongoingTrip ?? []).isEmpty){
                          Get.find<OtpTimeCountController>().initialCounter();
                          Get.find<RiderMapController>().setRideCurrentState(RideState.initial);
                          Get.offAll(()=> const DashboardScreen());

                        }else{
                          Get.offAll(()=> const RideListScreen());
                        }
                      });
                    }
                  });
                },
              )),
            ])
          ]),
        ) :
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: Dimensions.paddingSizeSmall),
          child: Column( crossAxisAlignment: CrossAxisAlignment.start, children: [
            IconTapTargetWidget(
              label: 'back'.tr,
              onTap: (){
                setState(() {
                  currentState = 0;
                });
              },
              child: const Padding(
                padding: EdgeInsets.only(left: Dimensions.paddingSizeDefault, right: Dimensions.paddingSizeDefault, bottom: Dimensions.paddingSizeSmall),
                child: Icon(Icons.arrow_back_rounded,size: 18),
              ),
            ),

            Padding(
              padding: const EdgeInsets.symmetric(horizontal: Dimensions.paddingSizeDefault),
              child: Text(
                Get.find<TripController>().parcelAcceptedCancellationReasons.length > 1 ?
                'please_select_your_cancel_reason'.tr : 'please_write_your_cancel_reason'.tr,
                style: textBold.copyWith(fontSize: Dimensions.fontSizeDefault),
              ),
            ),
            const SizedBox(height: Dimensions.paddingSizeSmall),

            ParcelCancellationList(isOngoing: false,expandableKey: widget.expandableKey),
            const SizedBox(height: Dimensions.paddingSizeLarge),

            ButtonWidget(
              buttonText: 'submit'.tr,
              showBorder: true,
              transparent: true,
              backgroundColor: Theme.of(context).primaryColor,
              borderColor: Theme.of(context).primaryColor,
              textColor: Theme.of(context).cardColor,
              radius: Dimensions.paddingSizeSmall,
              onPressed: (){
                rideController.tripStatusUpdate(
                  'cancelled', rideController.tripDetail!.id!,
                  "parcel_cancelled_successfully",
                  (Get.find<TripController>().parcelAcceptedCancellationReasons.length - 1) == Get.find<TripController>().parcelCancellationCurrentIndex ?
                  Get.find<TripController>().othersCancellationController.text :
                  Get.find<TripController>().parcelAcceptedCancellationReasons.elementAtOrNull(Get.find<TripController>().parcelCancellationCurrentIndex) ?? '', []
                , tripBookingId: rideController.tripDetail!.bookings![0].bookingId!).then((value) {
                  if(value.statusCode == 200){
                    rideController.ongoingTripList().then((value){
                      if((rideController.ongoingTrip ?? []).isEmpty){
                        Get.find<OtpTimeCountController>().initialCounter();
                        Get.find<RiderMapController>().setRideCurrentState(RideState.initial);
                        Get.offAll(()=> const DashboardScreen());

                      }else{
                        Get.offAll(()=> const RideListScreen());
                      }
                    });
                  }
                });
              },
            )
          ]),
        ) ;
      });
    });
  }
}

class _AcceptedTripWidget extends StatefulWidget {
  final VoidCallback callBack;
  final VoidCallback expandBottomSheet;

  const _AcceptedTripWidget({required this.callBack, required this.expandBottomSheet});

  @override
  State<_AcceptedTripWidget> createState() => _AcceptedTripWidgetState();
}

class _AcceptedTripWidgetState extends State<_AcceptedTripWidget> {
  String totalDistance = '0', estDistance = '0', removeComma= '0';

  @override
  Widget build(BuildContext context) {
    return GetBuilder<RiderMapController>(builder: (riderController){
      return GetBuilder<RideController>(builder: (rideController){

        if(rideController.tripDetail!.bookings![0].estimatedDistance.toString().contains("km")){
          removeComma = rideController.tripDetail!.bookings![0].estimatedDistance.toString().replaceAll("km", '');
          totalDistance = removeComma.replaceAll(",", '');

        }
        estDistance = double.parse(totalDistance).toStringAsFixed(2);

        return Padding(padding: const EdgeInsets.only(top: Dimensions.paddingSizeDefault),
          child: Column(children: [
            if(rideController.tripDetail?.type == 'parcel')...[
              if(Get.find<SplashController>().config?.otpConfirmationForTrip ?? false)
                (riderController.currentRideState == RideState.outForPickup && riderController.isInside ) ?
                 OtpVerificationWidget(
                   onTap: (){
                     widget.expandBottomSheet();
                   },
                ) :
                Column(children: [
                  const SizedBox(height: Dimensions.paddingSizeDefault),

                  Text('your_pickup_time_is_continuing'.tr,
                    style: textRegular.copyWith(
                      color: Theme.of(context).primaryColor, fontSize: Dimensions.fontSizeDefault,
                    ),
                  ),
                  const SizedBox(height: Dimensions.paddingSizeExtraSmall),

                  Text(
                    'Please_reach_the_pickup_point'.tr,
                    style: textRegular.copyWith(fontSize: Dimensions.fontSizeDefault),
                  ),
                  const SizedBox(height: Dimensions.paddingSizeExtraSmall),

                  Container(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(Dimensions.paddingSizeDefault),
                      border: Border.all(color: Theme.of(context).hintColor.withValues(alpha: 0.25)),
                    ),
                    margin: const EdgeInsets.symmetric(vertical: Dimensions.paddingSizeExtraSmall,
                      horizontal: Dimensions.paddingSizeDefault,
                    ),
                    child: const OtpVerificationWidget(fromOtp: false),
                  )
                ])
            ],

            (riderController.currentRideState == RideState.outForPickup && riderController.isInside ) ?
            const SizedBox() :
            const SizedBox(height: Dimensions.paddingSizeDefault),

            RiderDetailsWidget(rideController: rideController),

            if(rideController.matchedMode != null)...[
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: Dimensions.paddingSizeExtraLarge),
                  child: Text('trip_details'.tr, style: textSemiBold.copyWith(fontSize: Dimensions.fontSizeSmall)),
                ),
              ),
              const SizedBox(height: Dimensions.paddingSizeSmall),

              if(rideController.tripDetail?.type == 'scheduled_request')
                Container(
                  decoration: BoxDecoration(
                      color: Theme.of(context).colorScheme.primaryContainer.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(Dimensions.paddingSizeSmall)
                  ),
                  padding: EdgeInsets.all(Dimensions.paddingSizeSmall),
                  margin: EdgeInsets.symmetric(horizontal: Dimensions.paddingSizeLarge),
                  child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                    Flexible(child: Text('pickup_date_time'.tr, style: textRegular.copyWith(fontSize: Dimensions.fontSizeSmall))),
                    const SizedBox(width: Dimensions.paddingSizeExtraSmall),

                    Flexible(child: Text(DateConverter.tripDetailsShowFormat(rideController.tripDetail?.bookings?[0].scheduledAt ?? ''), style: textSemiBold.copyWith(
                      fontSize: Dimensions.fontSizeSmall,
                    ), textAlign: TextAlign.end))
                  ]),
                )
              else
                Container(
                  decoration: BoxDecoration(
                      color: Theme.of(context).colorScheme.primaryContainer.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(Dimensions.paddingSizeSmall)
                  ),
                  padding: EdgeInsets.all(Dimensions.paddingSizeSmall),
                  margin: EdgeInsets.symmetric(horizontal: Dimensions.paddingSizeLarge),
                  child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                    Flexible(child: Row(mainAxisSize: MainAxisSize.min, spacing: Dimensions.paddingSizeExtraSmall, children: [
                      Image.asset(Images.circularClockIcon, height: 12, width: 12),

                      // The pickup leg from get-routes (not the whole trip's estimated time), or an on-device estimate until it arrives.
                                            Flexible(child: Text('${_pickupEta(rideController)} ${'away'.tr}', style: textRegular.copyWith(fontSize: Dimensions.fontSizeSmall)))
                    ])),
                    const SizedBox(width: Dimensions.paddingSizeExtraSmall),

                    Flexible(child: Text('${'distance'.tr}: ${rideController.matchedMode?.distanceText}', style: textRegular.copyWith(
                      color: Theme.of(context).textTheme.bodyMedium?.color?.withValues(alpha: 0.7), fontSize: Dimensions.fontSizeSmall,
                    ), textAlign: TextAlign.end))
                  ]),
                ),
              const SizedBox(height: Dimensions.paddingSizeSmall),

              if(rideController.tripDetail?.type == 'scheduled_request' && (DateConverter.findTimeDifference(rideController.tripDetail?.bookings?[0].scheduledAt ?? '') > 0))...[
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: Dimensions.paddingSizeDefault),
                  child: Text(
                    '${'your_pickup_time_start'.tr} ${DateConverter.getMinutesToDayHourMinutes(DateConverter.findTimeDifference(rideController.tripDetail?.bookings?[0].scheduledAt ?? ''))} ${'from_now'.tr}',
                    style: textRegular.copyWith(color: Theme.of(context).colorScheme.surfaceContainer),
                  ),
                ),
                const SizedBox(height: Dimensions.paddingSizeSmall),
              ],
              const SizedBox(height: Dimensions.paddingSizeSmall)
            ],

            Padding(
              padding: const EdgeInsets.symmetric(horizontal: Dimensions.paddingSizeDefault),
              child: RouteWidget(
                pickupAddress: rideController.tripDetail?.bookings?[0].pickupAddress ?? '',
                destinationAddress: rideController.tripDetail?.bookings?[0].destinationAddress ?? '',
              ),
            ),
            const SizedBox(height: Dimensions.paddingSizeDefault),

            if(rideController.tripDetail!.type != 'parcel')
              Padding(
                padding: const EdgeInsets.symmetric(horizontal:Dimensions.paddingSizeExtraLarge),
                child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [

                  Flexible(child: Row(children: [
                    SizedBox(width: Dimensions.iconSizeMedium,child: Image.asset(
                      Images.distanceCalculated,
                      color: Theme.of(context).textTheme.bodyMedium?.color,
                    )),
                    const SizedBox(width: Dimensions.paddingSizeSmall),

                    Flexible(child: Text("total_distance".tr, style: textRegular.copyWith(color: Theme.of(context).textTheme.bodyMedium?.color?.withValues(alpha: 0.7)))),
                  ])),
                  const SizedBox(width: Dimensions.paddingSizeSmall),

                  Text(totalDistance.contains('km') ?
                  rideController.tripDetail!.bookings![0].estimatedDistance.toString() :
                  '${double.parse(rideController.tripDetail!.bookings![0].estimatedDistance.toString()).toStringAsFixed(2)} ${'km'.tr}',
                    style: textRegular.copyWith(color: Theme.of(context).textTheme.bodyMedium?.color?.withValues(alpha: 0.7)),
                  ),

                ]),
              ),
            const SizedBox(height: Dimensions.paddingSizeDefault),

            _FareDetailsWidget(rideController: rideController),
            const SizedBox(height: Dimensions.paddingSizeDefault),

            if (rideController.tripDetail?.bookings?[0].pickupNote != null && (rideController.tripDetail?.bookings?[0].pickupNote ?? '').isNotEmpty) ...[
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
                      rideController.tripDetail?.bookings?[0].pickupNote ?? '',
                      style: textRegular.copyWith(fontSize: Dimensions.fontSizeSmall),
                    )),
                  ]),
                ),
              ),

              SizedBox(height: Dimensions.paddingSizeSmall),
            ],

            if(rideController.tripDetail?.type == 'parcel' && (rideController.tripDetail?.bookings?[0].isParcelDeliveryProofEnable ?? false))...[
              Padding(
                padding: EdgeInsets.all(Dimensions.paddingSizeDefault).copyWith(top: 0),
                child: ParcelImageProofWidget(froPickupImage: true),
              ),
              const SizedBox(height: Dimensions.paddingSizeSmall)
            ],

            if(rideController.tripDetail?.type == 'parcel')...[
              if(!(Get.find<SplashController>().config?.otpConfirmationForTrip ?? false))...[
                rideController.isPinVerificationLoading ?
                SizedBox(width: 30,height: 30,child: CircularProgressIndicator(color: Theme.of(context).primaryColor)) :
                Padding(padding: const EdgeInsets.symmetric(horizontal: Dimensions.paddingSizeDefault),
                  child: RideSliderButton(
                    color: Theme.of(context).primaryColor,
                    text: rideController.tripDetail?.type == 'parcel' ? 'start_parcel'.tr : 'start_ride'.tr,
                    onSlideComplete: () {
                      if(
                      rideController.tripDetail?.type == 'parcel' &&
                          (rideController.tripDetail?.bookings?[0].isParcelDeliveryProofEnable  ?? false) &&
                      Get.find<OtpTimeCountController>().parcelReceivingImage.isEmpty
                      ){
                        showCustomSnackBar('add_pickup_proof_image'.tr);
                      }else{
                        rideController.matchOtp(
                            rideController.tripDetail!.id!, '',
                            Get.find<OtpTimeCountController>().parcelReceivingMultiPartImage,
                            tripBookingId: rideController.tripDetail!.bookings![0].bookingId!
                        );
                      }
                    },
                  ),
                ),
                const SizedBox(height: Dimensions.paddingSizeSmall)
              ],
            ]else...[
              rideController.isPinVerificationLoading ?
              SizedBox(width: 30,height: 30,child: CircularProgressIndicator(color: Theme.of(context).primaryColor,)) :
              Padding(padding: const EdgeInsets.symmetric(horizontal: Dimensions.paddingSizeDefault),
                child: RideSliderButton(
                  color: Theme.of(context).primaryColor,
                  text: 'start_for_pickup'.tr,
                  onSlideComplete: () {
                    rideController.startForPickup(rideController.tripDetail!.id!, tripBookingId: rideController.tripDetail!.bookings![0].bookingId!).then((value){
                      if(value.statusCode == 403){
                        showCustomSnackBar('sorry_cannot_start_the'.tr, isError: true, subMessage: 'you_cannot_start_this_trip'.tr);
                      }
                    });
                  },
                ),
              ),
              const SizedBox(height: Dimensions.paddingSizeSmall)

            ],

            Padding(padding: const EdgeInsets.symmetric(horizontal: Dimensions.paddingSizeDefault),
              child: RideSliderButton(
                color: Theme.of(context).colorScheme.error,
                iconColor: Theme.of(context).colorScheme.error,
                text: rideController.tripDetail!.type != "parcel" ? 'cancel_ride'.tr : 'cancel_parcel'.tr,
                onSlideComplete: () => widget.callBack(),
              ),
            )
          ]),
        );
      });
    });
  }
}


class _FareDetailsWidget extends StatefulWidget {
  final RideController rideController;
  const _FareDetailsWidget({required this.rideController});

  @override
  State<_FareDetailsWidget> createState() => _FareDetailsWidgetState();
}

class _FareDetailsWidgetState extends State<_FareDetailsWidget> {

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(Dimensions.radiusLarge),
          color: Theme.of(context).cardColor,
          border: Border.all(color: Theme.of(context).hintColor.withValues(alpha: 0.2))
      ),
      margin: const EdgeInsets.symmetric(horizontal: Dimensions.paddingSizeDefault),
      padding: const EdgeInsets.all(Dimensions.paddingSizeDefault),
      child: Column(children: [
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          Expanded(child: Row(children: [
            Image.asset(Images.farePrice,
              height: Dimensions.paddingSizeDefault,
              width: Dimensions.paddingSizeDefault,
              color: Theme.of(context).textTheme.bodyMedium?.color,
            ),
            const SizedBox(width: Dimensions.paddingSizeSmall),

            Flexible(child: Text('fare_price'.tr,
              style: textRegular.copyWith(fontSize: Dimensions.fontSizeDefault),
            )),
            const SizedBox(width: Dimensions.paddingSizeSmall),

            if(widget.rideController.tripDetail?.type == 'parcel')
              Flexible(child: Container(
                decoration: BoxDecoration(
                    color: Theme.of(context).primaryColor.withValues(alpha: 0.25),
                    borderRadius: BorderRadius.circular(Dimensions.paddingSizeExtraSmall)
                ),
                padding: const EdgeInsets.symmetric(horizontal: Dimensions.paddingSizeSmall),
                child: Text(
                  (widget.rideController.tripDetail?.parcelInformation?.payer ?? 'sender') == 'sender' ?
                  'sender_will_pay'.tr : 'receiver_will_pay'.tr,
                  style: textRegular.copyWith(fontSize: Dimensions.fontSizeSmall),
                ),
              )),
          ])),
          const SizedBox(width: Dimensions.paddingSizeExtraSmall),

          Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(Dimensions.radiusSmall),
              color:  Theme.of(context).primaryColor.withValues(alpha: 0.2),
            ),
            padding: const EdgeInsets.symmetric(
              horizontal: Dimensions.paddingSizeSmall,
              vertical: Dimensions.paddingSizeExtraSmall,
            ),
            child: Text(
              PriceConverter.convertPrice(
                context,double.parse(widget.rideController.tripDetail!.bookings![0].estimatedFare!),
              ),
              style: textRobotoBold.copyWith(
                fontSize: Dimensions.fontSizeSmall, color: Theme.of(context).primaryColor,
              ),
            ),
          )
        ]),
        const SizedBox(height: Dimensions.paddingSizeSmall),

        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          Expanded(child: Row(children: [
            Image.asset(Images.paymentTypeIcon,
              height: Dimensions.paddingSizeDefault,
              width: Dimensions.paddingSizeDefault,
              color: Theme.of(context).textTheme.bodyMedium?.color,
            ),
            const SizedBox(width: Dimensions.paddingSizeSmall),

            Flexible(child: Text('payment_method'.tr,
              style: textRegular.copyWith(fontSize: Dimensions.fontSizeDefault),
            )),

          ])),

          Text(
            widget.rideController.tripDetail?.bookings?[0].paymentMethod?.replaceAll(
                RegExp('[\\W_]+'),' ').capitalize ?? 'cash'.tr,
            style: TextStyle(color: Theme.of(context).primaryColor),
          )
        ]),

        // Parcels: who pays and when, as a plain line under Payment (a tooltip that opened by itself
        // covered the drop-off address and came back after every rebuild).
        if(widget.rideController.tripDetail?.type == 'parcel')...[
          const SizedBox(height: Dimensions.paddingSizeExtraSmall),
          Align(alignment: AlignmentDirectional.centerStart, child: Text(
            _paymentToolTipText(
              widget.rideController.tripDetail?.parcelInformation?.payer ?? 'sender',
              widget.rideController.tripDetail?.bookings?[0].paymentMethod ?? 'cash',
            ),
            style: textRegular.copyWith(fontSize: Dimensions.fontSizeSmall, color: Theme.of(context).hintColor),
          )),
        ],
      ]),
    );
  }
}


String _paymentToolTipText(String whoPay,String paymentMethod){
  if(whoPay == 'sender'){
    return paymentMethod == 'cash' ?
    'before_start_trip_collect_payment'.tr :
    'customer_paid_the_amount_digitally'.tr;
  }else{
    return 'the_receiver_pay_the_bill'.tr;
  }
}

/// Time to the pickup: get-routes (the driver → pickup leg while not yet picked up), else the
/// on-device estimate, else '…'.
String _pickupEta(RideController rideController) {
  final int? seconds = rideController.matchedMode?.durationInTrafficSec ?? rideController.matchedMode?.durationSec;
  if (seconds != null && (rideController.matchedMode?.distance ?? 0) > 0) return DateConverter.formatEta(seconds);
  final TripDetail? trip = rideController.tripDetail;
  final PickupEstimate? estimate = trip == null ? null : PickupEstimateHelper.estimate(trip);
  return estimate != null ? DateConverter.formatEta(estimate.minutes * 60) : '…';
}
