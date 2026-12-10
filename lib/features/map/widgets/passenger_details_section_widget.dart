import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';
import 'package:get/get.dart';
import 'package:percent_indicator/circular_percent_indicator.dart';
import 'package:pin_code_fields/pin_code_fields.dart';
import 'package:ride_sharing_user_app/common_widgets/confirmation_dialog_widget.dart';
import 'package:ride_sharing_user_app/features/chat/controllers/chat_controller.dart';
import 'package:ride_sharing_user_app/features/dashboard/screens/dashboard_screen.dart';
import 'package:ride_sharing_user_app/features/map/widgets/shared_ride_completed_dialog.dart';
import 'package:ride_sharing_user_app/features/ride/controllers/ride_controller.dart';
import 'package:ride_sharing_user_app/features/ride/domain/models/remaining_distance_model.dart';
import 'package:ride_sharing_user_app/features/ride/domain/models/trip_details_model.dart';
import 'package:ride_sharing_user_app/features/splash/controllers/splash_controller.dart';
import 'package:ride_sharing_user_app/features/trip/controllers/trip_controller.dart';
import 'package:ride_sharing_user_app/features/trip/screens/review_this_customer_screen.dart';
import 'package:ride_sharing_user_app/helper/date_converter.dart';
import 'package:ride_sharing_user_app/helper/display_helper.dart';
import 'package:ride_sharing_user_app/util/app_constants.dart';
import 'package:square_progress_indicator/square_progress_indicator.dart';
import 'package:ride_sharing_user_app/common_widgets/button_widget.dart';
import 'package:ride_sharing_user_app/common_widgets/expandable_bottom_sheet.dart';
import 'package:ride_sharing_user_app/common_widgets/image_widget.dart';
import 'package:ride_sharing_user_app/common_widgets/payment_item_info_widget.dart';
import 'package:ride_sharing_user_app/common_widgets/ride_slider_button_widget.dart';
import 'package:ride_sharing_user_app/features/map/widgets/ride_cancellation_bottom_sheet_widget.dart';
import 'package:ride_sharing_user_app/features/map/widgets/shared_ongoing_widget.dart';
import 'package:ride_sharing_user_app/features/trip/widgets/fare_widget.dart';
import 'package:ride_sharing_user_app/helper/price_converter.dart';
import 'package:ride_sharing_user_app/localization/localization_controller.dart';
import 'package:ride_sharing_user_app/util/dimensions.dart';
import 'package:ride_sharing_user_app/util/images.dart';
import 'package:ride_sharing_user_app/util/styles.dart';
import 'package:ride_sharing_user_app/common_widgets/icon_tap_target_widget.dart';
import 'package:ride_sharing_user_app/helper/remaining_route_helper.dart';
part 'passenger_details_completed_cancelled_part.dart';

class PassengerDetailsSection extends StatelessWidget {
  final Bookings bookings;
  final int index;
  final GlobalKey<ExpandableBottomSheetState> expandableKey;
  const PassengerDetailsSection({super.key, required this.bookings, required this.index, required this.expandableKey});

  @override
  Widget build(BuildContext context) {
    switch(bookings.currentStatus) {
      case AppConstants.cancelled:
        return _CancelledPassengerDetailsSection(booking: bookings);
      case AppConstants.completed:
        return _CompletedPassengerDetailsSection(booking: bookings);
      case AppConstants.ongoing:
        return _OngoingPassengerDetailsSection(booking: bookings, index: index, expandableKey: expandableKey);
      case AppConstants.outForPickup:
        return _OutForPickUpPassengerDetailsSection(booking: bookings, expandableKey: expandableKey);
      default:
        return const SizedBox.shrink();
    }
  }
}

class _OngoingPassengerDetailsSection extends StatelessWidget {
  final Bookings booking;
  final int index;
  final GlobalKey<ExpandableBottomSheetState> expandableKey;
  const _OngoingPassengerDetailsSection({required this.booking, required this.index, required this.expandableKey});

  @override
  Widget build(BuildContext context) {
    return GetBuilder<RideController>(builder: (rideController){

      final BookingWiseDistance? bookingRoute = rideController.matchedMode?.routeForBooking(booking.bookingId);
      // Same source and units as the single-trip sheet (see RemainingRouteHelper).
      final RemainingRoute remaining = RemainingRouteHelper.of(
        routeKm: bookingRoute?.distance,
        routeSec: bookingRoute?.durationSec,
        plannedKm: booking.estimatedDistance,
        plannedMinutes: double.tryParse('${booking.estimatedTime}'),
      );
      final int hour = remaining.hours, min = remaining.minutes, sec = remaining.secs;
      final double remainingPercent = (booking.estimatedDistance ?? 0) > 0 ? remaining.km / booking.estimatedDistance! : 0;

      return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start,children: [
            Text('remaining_time'.tr,style: textBold),
            const SizedBox(height: Dimensions.paddingSizeSmall),

            Container(
              padding: const EdgeInsets.symmetric(
                horizontal : Dimensions.paddingSizeSmall,vertical: Dimensions.paddingSizeExtraSmall,
              ),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(100),
                color: Theme.of(context).colorScheme.primaryContainer.withValues(alpha: .1),
              ),
              child: Text(
                '${hour.toString().padLeft(2, '0')}:${min.toString().padLeft(2, '0')}:${sec.toString().padLeft(2, '0')}',
                style: textBold.copyWith(color: Theme.of(context).textTheme.bodyMedium?.color?.withValues(alpha: 0.8)),
              ),
            ),
          ])),

          const SizedBox(width: Dimensions.paddingSizeExtraLarge),
          if(rideController.matchedMode != null)
            Column(children: [
              SquareProgressIndicator(
                value: 1 - (remainingPercent > 1 ? 1 : remainingPercent),
                height: 50,width: 100,
                borderRadius: Dimensions.paddingSizeDefault,
                strokeWidth: 2,
                emptyStrokeWidth: 2,
                color: Theme.of(context).primaryColor,
                emptyStrokeColor: Theme.of(context).hintColor.withValues(alpha: 0.2),
                strokeAlign: SquareStrokeAlign.center,
                child: FittedBox(fit: BoxFit.scaleDown, child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  mainAxisSize: MainAxisSize.min,crossAxisAlignment: CrossAxisAlignment.center, children: [
                  Text(
                    remaining.km.toStringAsFixed(2),
                    style: textSemiBold.copyWith(fontSize: Dimensions.fontSizeLarge,
                    ),
                  ),

                  Text('km'.tr,style: textRegular),
                ],
                )),
              ),

              Padding(
                padding: EdgeInsets.only(top:(rideController.matchedMode != null) ? 10 : 80),
                child: Text(
                  'destination'.tr,
                  style: textMedium.copyWith(color: Theme.of(context).textTheme.bodyMedium?.color?.withValues(alpha: 0.8)),
                ),
              ),
            ]),
        ]),
        const SizedBox(height: Dimensions.paddingSizeLarge),

        _PassengerContactCard(bookings: booking),
        const SizedBox(height: Dimensions.paddingSizeLarge),

        SectionHeaderRow(title: 'trip_details'.tr, showDetails: false),
        const SizedBox(height: Dimensions.paddingSizeSmall),

        SharedTripRouteWidget(
          pickupAddress: booking.pickupAddress ?? '',
          destinationAddress: booking.destinationAddress ?? '',
        ),
        const SizedBox(height: Dimensions.paddingSizeDefault),

        TotalDistanceRow(distanceKm: booking.estimatedDistance ?? 0),
        const SizedBox(height: Dimensions.paddingSizeLarge),

        SectionHeaderRow(title: 'payment_summary'.tr, showDetails: false),
        const SizedBox(height: Dimensions.paddingSizeSmall),

        PaymentSummaryCard(fare: double.tryParse('${booking.estimatedFare}') ?? 0, paymentMethod: booking.paymentMethod ?? ''),
        const SizedBox(height: Dimensions.paddingSizeLarge),

       // if(!(rideController.tripDetail?.isPaused ?? false))...[
          RideSliderButton(
            color: Theme.of(context).primaryColor,
            text: 'complete'.tr,
            textStyle: textRegular.copyWith(color: Theme.of(context).primaryColor, fontSize: Dimensions.fontSizeLarge),
            onSlideComplete: () {
              Get.dialog(SharedRideCompletedDialog(bookings: booking, index: index),barrierDismissible: false);
            },
          ),
          const SizedBox(height: Dimensions.paddingSizeSmall),

          RideSliderButton(
            color: Theme.of(context).colorScheme.error,
            iconColor: Theme.of(context).colorScheme.error,
            text: 'cancel_ride'.tr,
            textStyle: textRegular.copyWith(color: Theme.of(context).colorScheme.error, fontSize: Dimensions.fontSizeLarge),
            onSlideComplete: () => Get.bottomSheet(
              RideCancellationBottomSheetWidget(
                expandableKey: expandableKey, isOngoing: true,
                bookingId: booking.bookingId ?? '',
              ),
              isScrollControlled: true,
            ),
          ),
          const SizedBox(height: Dimensions.paddingSizeSmall),
     //   ],

      ]);
    });
  }
}

class _OutForPickUpPassengerDetailsSection extends StatelessWidget {
  final Bookings booking;
  final GlobalKey<ExpandableBottomSheetState> expandableKey;
  const _OutForPickUpPassengerDetailsSection({required this.booking, required this.expandableKey});

  @override
  Widget build(BuildContext context) {
    return GetBuilder<RideController>(builder: (rideController){
      return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        if(Get.find<SplashController>().config?.otpConfirmationForTrip ?? false)...[
          Text('enter_trip_otp'.tr, style: textBold.copyWith(fontSize: Dimensions.fontSizeLarge)),
          Text('collect_the_otp_from_customer'.tr, style: textRegular.copyWith()),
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
                    child: Listener(
                      onPointerDown: (_) => expandableKey.currentState?.expand(duration: 500),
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
                      ),
                    ),
                  ),
                )),

                IconTapTargetWidget(
                  label: 'submit'.tr,
                  onTap: () async {
                    if(rideController.verificationCode.length == 4){
                      rideController.matchOtp(
                          rideController.tripDetail!.id!,
                          rideController.verificationCode,
                          [],
                          tripBookingId: booking.bookingId!
                      );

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
          const SizedBox(height: Dimensions.paddingSizeLarge)
        ],

        _PassengerContactCard(bookings: booking),
        const SizedBox(height: Dimensions.paddingSizeLarge),

        SectionHeaderRow(title: 'trip_details'.tr, showDetails: false),
        const SizedBox(height: Dimensions.paddingSizeSmall),

        SharedTripRouteWidget(
          pickupAddress: booking.pickupAddress ?? '',
          destinationAddress: booking.destinationAddress ?? '',
        ),
        const SizedBox(height: Dimensions.paddingSizeDefault),

        TotalDistanceRow(distanceKm: booking.estimatedDistance ?? 0),
        const SizedBox(height: Dimensions.paddingSizeLarge),

        SectionHeaderRow(title: 'payment_summary'.tr, showDetails: false),
        const SizedBox(height: Dimensions.paddingSizeSmall),

        PaymentSummaryCard(fare: double.tryParse('${booking.estimatedFare}') ?? 0, paymentMethod: booking.paymentMethod ?? ''),
        const SizedBox(height: Dimensions.paddingSizeLarge),

     //   if(!(rideController.tripDetail?.isPaused ?? false))...[
          if(!(Get.find<SplashController>().config?.otpConfirmationForTrip ?? false))...[
            RideSliderButton(
              color: Theme.of(context).primaryColor,
              text: rideController.tripDetail?.type == 'parcel' ? 'start_parcel'.tr : 'start_ride'.tr,
              textStyle: textRegular.copyWith(color: Theme.of(context).primaryColor, fontSize: Dimensions.fontSizeLarge),
              onSlideComplete: () {
                rideController.matchOtp(
                    rideController.tripDetail!.id!, '',
                    [],
                    tripBookingId: booking.bookingId!
                );
              },
            ),
            const SizedBox(height: Dimensions.paddingSizeSmall),
          ],

          RideSliderButton(
            color: Theme.of(context).colorScheme.error,
            iconColor: Theme.of(context).colorScheme.error,
            text: 'cancel_ride'.tr,
            textStyle: textRegular.copyWith(color: Theme.of(context).colorScheme.error, fontSize: Dimensions.fontSizeLarge),
            onSlideComplete: () => Get.bottomSheet(
              RideCancellationBottomSheetWidget(
                expandableKey: expandableKey, isOngoing: false,
                bookingId: booking.bookingId ?? '',
              ),
              isScrollControlled: true,
            ),
          ),
          const SizedBox(height: Dimensions.paddingSizeSmall),
      //  ],
      ]);
    });
  }
}

class _PassengerContactCard extends StatelessWidget {
  final Bookings bookings;
  const _PassengerContactCard({required this.bookings});

  @override
  Widget build(BuildContext context) {
    final bool showReview = bookings.currentStatus == AppConstants.completed
        && bookings.paymentStatus == AppConstants.paid
        && (Get.find<SplashController>().config?.reviewStatus ?? false)
        && bookings.isReviewed == false;

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(Dimensions.paddingSizeSmall),
        border: Border.all(width: .75, color: Theme.of(context).hintColor.withValues(alpha: 0.25)),
      ),
      padding: const EdgeInsets.all(Dimensions.paddingSizeSmall),
      child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
        Expanded(child: Row(children: [
          Stack(children: [
            Container(
              transform: Matrix4.translationValues(Get.find<LocalizationController>().isLtr ? -3 : 3, -3, 0),
              child: CircularPercentIndicator(radius: 28, percent: .75, lineWidth: 1,
                backgroundColor: Colors.transparent,
                progressColor: Theme.of(context).primaryColor,
              ),
            ),

            ClipRRect(
              borderRadius: BorderRadius.circular(100),
              child: ImageWidget(width: 50, height: 50, image: '${Get.find<SplashController>().config!.imageBaseUrl!.profileImageCustomer}/${bookings.customer?.profileImage ?? ''}'),
            ),
          ]),
          const SizedBox(width: Dimensions.paddingSizeSmall),

          Flexible(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text((bookings.customer?.firstName ?? '') + (bookings.customer?.lastName ?? ''), style: textMedium, maxLines: 1, overflow: TextOverflow.ellipsis),

            Row(children: [
              Icon(Icons.star_rate_rounded, color: Theme.of(context).colorScheme.primaryContainer, size: Dimensions.iconSizeMedium),
              Text(bookings.customerAvgRating ?? '', style: textRegular),
            ]),
          ])),
        ])),

        if(showReview)
          InkWell(
            onTap: ()=> Get.to(()=> ReviewThisCustomerScreen(
              tripId: Get.find<RideController>().tripDetail?.id ?? '',
              tripBookingId: bookings.bookingId ?? '',
            )),
            child: Container(
              padding: const EdgeInsets.symmetric(
                vertical: Dimensions.paddingSizeSmall, horizontal: Dimensions.paddingSizeDefault,
              ),
              decoration: BoxDecoration(color: Colors.orange, borderRadius: BorderRadius.circular(5)),
              child: Text('give_review'.tr, style: textRegular.copyWith(color: Theme.of(context).cardColor)),
            ),
          )
        else if(bookings.currentStatus == AppConstants.outForPickup || bookings.currentStatus == AppConstants.ongoing)...[
        Container(width: 1, height: 25, color: Theme.of(context).textTheme.bodyMedium?.color?.withValues(alpha: 0.15)),

        IconTapTargetWidget(
          label: 'message'.tr,
          onTap: ()=> Get.find<ChatController>().createChannel(
            bookings.customer!.id!, tripId: Get.find<RideController>().tripDetail!.id,
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: Dimensions.paddingSizeSmall),
            child: SizedBox(width: Dimensions.iconSizeLarge, child: Image.asset(Images.customerMessage, color: Theme.of(context).primaryColor)),
          ),
        ),

        Container(width: 1, height: 25, color: Theme.of(context).textTheme.bodyMedium?.color?.withValues(alpha: 0.15)),

        IconTapTargetWidget(
          label: 'call'.tr,
          onTap: ()=> Get.find<SplashController>().sendMailOrCall(
            "tel:${bookings.customer!.phone}", false,
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: Dimensions.paddingSizeSmall),
            child: SizedBox(width: Dimensions.iconSizeLarge, child: Image.asset(Images.customerCall, color: Theme.of(context).primaryColor)),
          ),
        ),
        ],
      ]),
    );
  }
}
