import 'package:material_ui/material_ui.dart';
import 'package:get/get.dart';
import 'package:ride_sharing_user_app/common_widgets/ride_slider_button_widget.dart';
import 'package:ride_sharing_user_app/features/map/widgets/route_widget.dart';
import 'package:ride_sharing_user_app/features/ride/controllers/ride_controller.dart';
import 'package:ride_sharing_user_app/features/trip/screens/payment_received_screen.dart' hide SummeryItem;
import 'package:ride_sharing_user_app/features/trip/screens/trip_details_screen.dart';
import 'package:ride_sharing_user_app/features/trip/widgets/customer_details_widget.dart';
import 'package:ride_sharing_user_app/features/trip/widgets/fare_widget.dart';
import 'package:ride_sharing_user_app/features/trip/widgets/parcel_proof_image_view.dart';
import 'package:ride_sharing_user_app/features/trip/widgets/parcel_refund_details_widget.dart';
import 'package:ride_sharing_user_app/features/trip/widgets/payment_details_widget.dart';
import 'package:ride_sharing_user_app/features/trip/widgets/return_dialog_widget.dart';
import 'package:ride_sharing_user_app/features/trip/widgets/sub_total_header.dart';
import 'package:ride_sharing_user_app/helper/date_converter.dart';
import 'package:ride_sharing_user_app/common_widgets/app_bar_widget.dart';
import 'package:ride_sharing_user_app/common_widgets/button_widget.dart';
import 'package:ride_sharing_user_app/util/dimensions.dart';
import 'package:ride_sharing_user_app/util/styles.dart';

class TripDetailsContentWidget extends StatelessWidget {
  final RideController rideController;
  final String tripId;
  const TripDetailsContentWidget({super.key, required this.rideController, required this.tripId});

  @override
  Widget build(BuildContext context) {
    if(rideController.tripDetail == null || (rideController.tripDetail!.bookings?.isEmpty ?? false)) {
      return const SizedBox();
    }
    String firstRoute = '';
    String secondRoute = '';
    

    List<dynamic> extraRoute = [];
    extraRoute = rideController.tripDetail?.bookings?.firstOrNull?.intermediateAddressList ?? [];
    if (extraRoute.isNotEmpty) {

      if(extraRoute.isNotEmpty){
        firstRoute = extraRoute[0];
      }
      if(extraRoute.isNotEmpty && extraRoute.length>1){
        secondRoute = extraRoute[1];
      }
    }

    String? pickUpTime = rideController.tripDetail?.type == 'parcel' ? rideController.tripDetail?.bookings![0].parcelStartTime : rideController.tripDetail?.bookings?[0].rideStartTime;
    String? dropOffTime = rideController.tripDetail?.type == 'parcel' ? rideController.tripDetail?.bookings![0].parcelCompleteTime : rideController.tripDetail?.bookings?[0].rideCompleteTime;

    return Column(children: [
        Flexible(child: SingleChildScrollView(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start,children: [
              AppBarWidget(title: 'trip_details'.tr),

              SubTotalHeaderTitle(
                title: '${'your_trip'.tr} #${rideController.tripDetail!.refId} ${'is'.tr} '
                    '${rideController.tripDetail!.currentStatus!.tr}',
                color: Theme.of(context).textTheme.bodyMedium!.color,
              ),

              Padding(padding: const EdgeInsets.symmetric(horizontal: Dimensions.paddingSizeExtraLarge),
                child: Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly,children: [
                  if(rideController.tripDetail!.bookings?[0].actualTime != null)
                    SummeryItem(
                      title: DateConverter.formatMinutesDuration(rideController.tripDetail!.bookings![0].actualTime),
                      subTitle: 'time'.tr,
                    ),

                  SummeryItem(
                    title: '${rideController.tripDetail!.bookings?[0].actualDistance} ${'km'.tr}',
                    subTitle: 'distance'.tr,
                  ),

                ]),
              ),

              Padding(
                padding: const EdgeInsets.symmetric(horizontal: Dimensions.paddingSizeDefault,
                  vertical: Dimensions.paddingSizeSmall,
                ),
                child: Text('trip_details'.tr,style: textRegular.copyWith(color: Theme.of(context).textTheme.bodyMedium?.color)),
              ),

              if(pickUpTime != null || dropOffTime != null)
                Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(Dimensions.radiusLarge),
                  color: Theme.of(context).hintColor.withValues(alpha:0.08),
                ),
                padding: const EdgeInsets.all(Dimensions.paddingSizeSmall),
                margin: const EdgeInsets.symmetric(vertical: Dimensions.paddingSizeSmall, horizontal: Dimensions.paddingSizeDefault),
                child: Column(spacing: Dimensions.paddingSizeExtraSmall, children: [
                  Center(child: Text(
                    DateConverter.stringToLocalDateOnly(rideController.tripDetail!.createdAt!),
                    style: textRegular.copyWith(
                      fontSize: Dimensions.fontSizeSmall,
                      color: Theme.of(context).textTheme.bodyMedium?.color?.withValues(alpha: 0.7) ,
                    ),
                  )),

                  IntrinsicHeight(
                    child: Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
                      if(pickUpTime != null)...[
                        FareWidget(title: 'pickup_time'.tr, value: DateConverter.stringDateTimeToTimeOnly(pickUpTime)),

                        if(dropOffTime != null)
                        VerticalDivider(color: Theme.of(context).hintColor.withValues(alpha: 0.5)),
                      ],

                      if(dropOffTime != null)
                        FareWidget(title: 'drop_off_time'.tr, value: DateConverter.stringDateTimeToTimeOnly(dropOffTime)),
                    ]),
                  ),
                ]),
              ),
              const SizedBox(height: Dimensions.paddingSizeSmall),

              Padding(padding: const EdgeInsets.symmetric(horizontal: Dimensions.paddingSizeDefault),
                child: RouteWidget(
                  pickupAddress: rideController.tripDetail?.bookings?[0].pickupAddress ?? '',
                  destinationAddress: rideController.tripDetail?.bookings?[0].destinationAddress ?? '',
                  extraOne: firstRoute,
                  extraTwo: secondRoute,
                  entrance: rideController.tripDetail?.bookings?[0].entrance,
                ),
              ),
              const SizedBox(height: Dimensions.paddingSizeLarge),

              if(rideController.tripDetail?.bookings?[0].cancellationReason != null)...[
                Container(
                  width: Get.width,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(Dimensions.radiusDefault),
                    color: Theme.of(context).colorScheme.error.withValues(alpha:0.08),
                  ),
                  padding: const EdgeInsets.all(Dimensions.paddingSizeSmall),
                  margin: const EdgeInsets.symmetric(horizontal: Dimensions.paddingSizeDefault),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text('${'cancelled_by'.tr} ${rideController.tripDetail?.bookings?[0].cancelledBy}', style: textSemiBold),
                    const SizedBox(height: Dimensions.paddingSizeSmall),
                    RichText(text: TextSpan(text: 'cancellation_reason'.tr, style: textRegular.copyWith(fontSize: Dimensions.fontSizeSmall, color: Theme.of(context).colorScheme.error), children: [
                      TextSpan(text: ' : ', style: textRegular.copyWith(fontSize: Dimensions.fontSizeSmall, color: Theme.of(context).colorScheme.error)),
                      TextSpan(text: rideController.tripDetail?.bookings?[0].cancellationReason ?? '', style: textRegular.copyWith(fontSize: Dimensions.fontSizeSmall, color: Theme.of(context).textTheme.bodyMedium?.color))
                    ]))
                  ]),
                ),
                const SizedBox(height: Dimensions.paddingSizeLarge),
              ],

              CustomerDetailsWidget(
                rideController: rideController,
                showReviewButton: true,
                tripId: tripId,
                isReviewed: rideController.tripDetail!.bookings?[0].isReviewed,
                paymentStatus: rideController.tripDetail!.paymentStatus,
                type: rideController.tripDetail!.type,
              ),

              Padding(padding: const EdgeInsets.all(Dimensions.paddingSizeDefault).copyWith(top: 0),
                child: PaymentDetailsWidget(tripDetail: rideController.tripDetail),
              ),

              if(rideController.tripDetail!.paymentStatus == 'unpaid' && rideController.tripDetail!.bookings?[0].paidFare != '0')
                Padding(
                  padding: const EdgeInsets.only(
                      top: Dimensions.paddingSizeExtraSmall,bottom: Dimensions.paddingSizeLarge,
                    left: Dimensions.paddingSizeDefault, right: Dimensions.paddingSizeDefault
                  ),
                  child: ButtonWidget(buttonText: 'request_for_payment'.tr, onPressed: (){
                    Get.find<RideController>().getFinalFare(rideController.tripDetail!.id!, tripBookingId: rideController.tripDetail!.bookings![0].bookingId!).then((value){if(value.statusCode == 200){
                      Get.to(()=> const PaymentReceivedScreen());
                    }});
                  },),
                ),

              if(rideController.tripDetail?.parcelRefund != null)...[
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: Dimensions.paddingSizeDefault),
                  child: Text('refund_details'.tr,style: textSemiBold.copyWith(color: Theme.of(context).textTheme.bodyMedium!.color!.withValues(alpha: 0.5))),
                ),

                ParcelRefundDetailsWidget()
              ],

              if(((rideController.tripDetail?.pickupProofImages ?? []).isNotEmpty) && rideController.tripDetail?.type == 'parcel')...[
                ParcelProofImageView(proofImages: rideController.tripDetail?.pickupProofImages ?? [], isPickupProofImage: true),

                const SizedBox(height: Dimensions.paddingSizeSmall)
              ],

              if(((rideController.tripDetail?.deliveryProofImages ?? []).isNotEmpty) && rideController.tripDetail?.type == 'parcel')...[
                ParcelProofImageView(proofImages: rideController.tripDetail?.deliveryProofImages ?? [], isPickupProofImage: false),

                const SizedBox(height: Dimensions.paddingSizeSmall)
              ]

            ]),
          )),

      if(rideController.tripDetail?.currentStatus == 'returning' && rideController.tripDetail?.type == 'parcel')...[
        Padding(
          padding: const EdgeInsets.symmetric(vertical : Dimensions.paddingSizeSmall, horizontal: Dimensions.paddingSizeLarge),
          child: RideSliderButton(
            color: Theme.of(context).primaryColor,
            text: 'parcel_returned'.tr,
            textStyle: textSemiBold.copyWith(color: Theme.of(context).primaryColor, fontSize: Dimensions.fontSizeLarge),
            onSlideComplete: (){
              if(rideController.tripDetail?.bookings?[0].returnFee != null && (rideController.tripDetail?.bookings?[0].returnFee ?? 0) > 0){
                Get.bottomSheet(ReturnBottomSheetWidget(), isDismissible: false);
              }else{
                Get.dialog(const ReturnDialogWidget(),barrierDismissible: false);
              }
            },
          ),
        ),
        const SizedBox(height: Dimensions.paddingSizeSmall)
      ]

    ]);
  }
}
