import 'package:material_ui/material_ui.dart';
import 'package:get/get.dart';
import 'package:ride_sharing_user_app/features/map/controllers/map_controller.dart';
import 'package:ride_sharing_user_app/helper/home_screen_helper.dart';
import 'package:ride_sharing_user_app/features/map/widgets/customer_info_widget.dart';
import 'package:ride_sharing_user_app/features/ride/controllers/ride_controller.dart';
import 'package:ride_sharing_user_app/features/ride/domain/models/trip_details_model.dart';
import 'package:ride_sharing_user_app/features/trip/screens/payment_received_screen.dart';
import 'package:ride_sharing_user_app/features/trip/screens/trip_details_screen.dart';
import 'package:ride_sharing_user_app/util/app_constants.dart';
import 'package:ride_sharing_user_app/util/dimensions.dart';
import 'package:ride_sharing_user_app/util/styles.dart';
import 'route_widget.dart';

class ParcelRequestCardWidget extends StatelessWidget {
  final TripDetail rideRequest;
  final String? pickupTime;
  final int? index;
  const ParcelRequestCardWidget({super.key, required this.rideRequest,  this.pickupTime, this.index});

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

    return
      GetBuilder<RideController>(builder: (rideController) {
        return InkWell(
          // One open at a time (runTripOpen): repeated taps never stack requests or screens.
          onTap: () => Get.find<RideController>().runTripOpen(rideRequest.id!, () async {
            final RideController rideController = Get.find<RideController>();
            if (rideRequest.currentStatus == AppConstants.accepted || rideRequest.currentStatus == AppConstants.outForPickup) {
              final value = await rideController.getRideDetails(rideRequest.id!);
              if (value.statusCode == 200) {
                // Explicitly opening this trip: derive its state, overriding any request preview.
                rideController.enterTripState(rideRequest.currentStatus == AppConstants.accepted ? RideState.accepted : RideState.outForPickup);
                Get.find<RiderMapController>().setMarkersInitialPosition();
                rideController.remainingDistance(rideRequest.id!, mapBound: true);
                rideController.updateRoute(false, notify: true);
                HomeScreenHelper.openMapScreen(fromScreen: 'splash');
              }
            } else if (rideRequest.currentStatus == "completed" && rideRequest.paymentStatus == 'unpaid') {
              final value = await rideController.getFinalFare(rideRequest.id!, tripBookingId: rideRequest.bookings?.firstOrNull?.bookingId ?? '');
              if (value.statusCode == 200) {
                Get.to(() => const PaymentReceivedScreen());
              }
            } else if (rideRequest.currentStatus == "returning") {
              Get.to(() => TripDetailsScreen(tripId: rideRequest.id!));
            } else {
              final value = await rideController.getRideDetails(rideRequest.id!);
              if (value.statusCode == 200) {
                // Explicitly opening this trip: derive its state, overriding any request preview.
                rideController.enterTripState(RideState.ongoing);
                Get.find<RiderMapController>().setMarkersInitialPosition();
                rideController.remainingDistance(rideRequest.id!, mapBound: true);
                rideController.updateRoute(false, notify: true);
                HomeScreenHelper.openMapScreen(fromScreen: 'splash');
              }
            }
          }),
          child: Padding(padding: const EdgeInsets.symmetric(
              horizontal: Dimensions.paddingSizeDefault,
              vertical: Dimensions.paddingSizeExtraSmall),
            child: Container(
              padding: const EdgeInsets.all(Dimensions.paddingSizeSmall),
              decoration: BoxDecoration(
                color: Theme.of(Get.context!).cardColor,
                borderRadius: BorderRadius.circular(Dimensions.paddingSizeDefault),
                border: Border.all(color: Theme.of(Get.context!).primaryColor, width: .35),
                boxShadow: [BoxShadow(
                  color: Theme.of(Get.context!).primaryColor.withValues(alpha: .1),
                  blurRadius: 1, spreadRadius: 1, offset: const Offset(0, 0),
                )],
              ),
              child: Column(children: [
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: Dimensions.paddingSizeDefault),
                  child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                    Text('trip_type'.tr, style: textRegular.copyWith(color: Theme.of(Get.context!).primaryColor)),
                    const SizedBox(width: Dimensions.paddingSizeExtraSmall),

                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: Dimensions.paddingSizeSmall,vertical: Dimensions.paddingSizeExtraSmall,
                      ),
                      decoration: BoxDecoration(
                        color: Theme.of(context).primaryColor,
                        borderRadius: BorderRadius.circular(Dimensions.paddingSizeExtraSmall),
                      ),
                      child: Text(rideRequest.type!.tr, style: textRegular.copyWith(color: Theme.of(Get.context!).cardColor)),
                    )
                  ]),
                ),

                RouteWidget(
                  fromCard: true,
                  pickupAddress: rideRequest.bookings?.firstOrNull?.pickupAddress ?? '',
                  destinationAddress: rideRequest.bookings?.firstOrNull?.destinationAddress ?? '',
                  extraOne: firstRoute,
                  extraTwo: secondRoute,
                  entrance: rideRequest.bookings?.firstOrNull?.entrance ?? '',
                ),

                if(rideRequest.bookings?.firstOrNull?.customer != null)
                  CustomerInfoWidget(
                    fromTripDetails: false,
                    customer: rideRequest.bookings?.firstOrNull?.customer!,
                    fare: rideRequest.bookings?.firstOrNull?.estimatedFare!,
                    customerRating: rideRequest.bookings?.firstOrNull?.customerAvgRating!,
                  ),
              ]),
            ),
          ),
        );
      });
  }
}

