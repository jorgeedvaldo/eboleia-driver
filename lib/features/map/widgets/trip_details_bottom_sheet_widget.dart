import 'package:material_ui/material_ui.dart';
import 'package:get/get.dart';
import 'package:ride_sharing_user_app/features/map/widgets/shared_ongoing_widget.dart';
import 'package:ride_sharing_user_app/features/ride/controllers/ride_controller.dart';
import 'package:ride_sharing_user_app/util/dimensions.dart';
import 'package:ride_sharing_user_app/util/styles.dart';

class TripDetailsBottomSheetWidget extends StatelessWidget {
  const TripDetailsBottomSheetWidget({super.key});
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

          Center(child: Text('trip_details'.tr, style: textBold.copyWith(fontSize: Dimensions.fontSizeLarge))),

          const SizedBox(height: Dimensions.paddingSizeLarge),

          for(int index = 0; index < (rideController.tripDetail?.bookings ?? []).length; index++) ...[
            Text('${'passenger'.tr} ${String.fromCharCode(65 + index)}', style: textBold.copyWith(fontSize: Dimensions.fontSizeDefault)),
            const SizedBox(height: Dimensions.paddingSizeSmall),

            SharedTripRouteWidget(
              pickupAddress: rideController.tripDetail!.bookings![index].pickupAddress ?? '',
              destinationAddress: rideController.tripDetail!.bookings![index].destinationAddress ?? '',
              totalDistanceKm: rideController.tripDetail!.bookings![index].estimatedDistance,
            ),
            const SizedBox(height: Dimensions.paddingSizeLarge),
          ],
        ])),
      );
    });
  }
}
