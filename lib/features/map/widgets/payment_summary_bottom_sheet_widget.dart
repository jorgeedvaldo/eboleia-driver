import 'package:material_ui/material_ui.dart';
import 'package:get/get.dart';
import 'package:ride_sharing_user_app/common_widgets/payment_item_info_widget.dart';
import 'package:ride_sharing_user_app/features/ride/controllers/ride_controller.dart';
import 'package:ride_sharing_user_app/features/ride/domain/models/trip_details_model.dart';
import 'package:ride_sharing_user_app/util/app_constants.dart';
import 'package:ride_sharing_user_app/util/dimensions.dart';
import 'package:ride_sharing_user_app/util/images.dart';
import 'package:ride_sharing_user_app/util/styles.dart';

class PaymentSummaryBottomSheetWidget extends StatelessWidget {
  const PaymentSummaryBottomSheetWidget({super.key});
  @override
  Widget build(BuildContext context) {
    return GetBuilder<RideController>(builder: (rideController){
      return Container(
        padding: const EdgeInsets.all(Dimensions.paddingSizeLarge),
        decoration: BoxDecoration(
          color: Theme.of(context).cardColor,
          borderRadius: const BorderRadius.only(
            topLeft: Radius.circular(Dimensions.radiusLarge),
            topRight: Radius.circular(Dimensions.radiusLarge),
          ),
        ),
        child: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          Center(child: Container(height: 5, width: 30, decoration: BoxDecoration(
            color: Theme.of(context).hintColor.withValues(alpha: 0.25),
            borderRadius: BorderRadius.circular(Dimensions.paddingSizeExtraSmall),
          ))),
          const SizedBox(height: Dimensions.paddingSizeDefault),

          Center(child: Text('payment_summary'.tr, style: textBold.copyWith(fontSize: Dimensions.fontSizeLarge))),

          const SizedBox(height: Dimensions.paddingSizeLarge),

          for(int index = 0; index < (rideController.tripDetail?.bookings ?? []).length; index++) ...[
            Text('${'passenger'.tr} ${String.fromCharCode(65 + index)}', style: textBold.copyWith(fontSize: Dimensions.fontSizeDefault)),
            const SizedBox(height: Dimensions.paddingSizeSmall),

            Container(
              decoration: BoxDecoration(
                  border: Border.all(color: Theme.of(context).hintColor.withValues(alpha: 0.1)),
                  borderRadius: BorderRadius.circular(Dimensions.radiusSmall)
              ),
              padding: EdgeInsets.all(Dimensions.paddingSizeSmall),
              child: Column(children: [
                PaymentItemInfoWidget(
                  icon: Images.farePrice,
                  title: 'total_fare'.tr,
                  amount: _getTotalFare(rideController.tripDetail?.bookings?[index]),
                  isFromTripDetails: true,
                ),
                PaymentItemInfoWidget(
                  icon: Images.paymentTypeIcon,
                  title: 'payment'.tr,
                  amount: 0,
                  paymentType: rideController.tripDetail?.bookings?[index].paymentMethod,
                )
              ]),
            ),
            const SizedBox(height: Dimensions.paddingSizeSmall),
          ]
        ])),
      );
    });
  }
}

double _getTotalFare(Bookings? booking){
  if(booking == null){
    return 0;
  } else if(booking.paidFare != '0' || booking.currentStatus == AppConstants.completed || booking.currentStatus =='cancelled'){
    return double.tryParse('${booking.paidFare}') ?? 0;
  }else{
    return double.tryParse('${booking.estimatedFare}') ?? 0;
  }
}