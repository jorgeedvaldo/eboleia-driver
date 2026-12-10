import 'package:material_ui/material_ui.dart';
import 'package:get/get.dart';
import 'package:ride_sharing_user_app/common_widgets/button_widget.dart';
import 'package:ride_sharing_user_app/common_widgets/expandable_bottom_sheet.dart';
import 'package:ride_sharing_user_app/features/dashboard/screens/dashboard_screen.dart';
import 'package:ride_sharing_user_app/features/map/controllers/map_controller.dart';
import 'package:ride_sharing_user_app/features/map/widgets/ride_cancelation_list.dart';
import 'package:ride_sharing_user_app/features/ride/controllers/ride_controller.dart';
import 'package:ride_sharing_user_app/features/trip/controllers/trip_controller.dart';
import 'package:ride_sharing_user_app/util/app_constants.dart';
import 'package:ride_sharing_user_app/util/dimensions.dart';
import 'package:ride_sharing_user_app/util/styles.dart';

class RideCancellationBottomSheetWidget extends StatelessWidget {
  final bool isOngoing;
  final String bookingId;
  final GlobalKey<ExpandableBottomSheetState> expandableKey;
  const RideCancellationBottomSheetWidget({super.key, required this.expandableKey, required this.isOngoing, required this.bookingId});

  @override
  Widget build(BuildContext context) {
    return GetBuilder<RideController>(builder: (rideController) {
      return Container(
        padding: const EdgeInsets.symmetric(vertical: Dimensions.paddingSizeDefault),
        decoration: BoxDecoration(
          color: Theme.of(context).cardColor,
          borderRadius: const BorderRadius.only(
            topLeft: Radius.circular(Dimensions.radiusLarge),
            topRight: Radius.circular(Dimensions.radiusLarge),
          ),
        ),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          Center(child: Container(height: 5, width: 30, decoration: BoxDecoration(
            color: Theme.of(context).hintColor.withValues(alpha: 0.25),
            borderRadius: BorderRadius.circular(Dimensions.paddingSizeExtraSmall),
          ))),
          const SizedBox(height: Dimensions.paddingSizeSmall),

          Padding(padding: const EdgeInsets.symmetric(horizontal:Dimensions.paddingSizeDefault),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('your_pickup_time_is_continuing'.tr,
                style: textSemiBold.copyWith(color: Theme.of(context).primaryColor,
                  fontSize: Dimensions.fontSizeSmall,
                ),
              ),
              const SizedBox(height: Dimensions.paddingSizeSmall),

              RideCancellationList(isOngoing: isOngoing, expandableKey: expandableKey),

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
                    Get.back();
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
                        'cancelled', rideController.tripDetail!.id!, "trip_cancelled_successfully",
                        _getCancellationReason(isOngoing), [],
                        tripBookingId: bookingId
                    ).then((value) {
                      if(value.statusCode == 200){

                        if(context.mounted) {
                          Navigator.of(context).pop();
                        }

                        rideController.getRideDetails(value.body['data']['id']).then((response){
                          if(rideController.tripDetail?.currentStatus == AppConstants.outForPickup){
                            Get.find<RiderMapController>().setRideCurrentState(RideState.outForPickup);
                          }
                          if(Get.find<RideController>().isAllSharedRidesCompleted()){
                            Get.offAll(() => const DashboardScreen());
                          }
                        });
                      }
                    });
                  },
                )),
              ])
            ]),
          ),
        ]),
      );
    });
  }
}

String _getCancellationReason(bool isOngoing) {
  final tripController = Get.find<TripController>();
  final reasons = isOngoing ? tripController.rideOngoingCancellationReasons : tripController.rideAcceptedCancellationReasons;
  final selectedIndex = tripController.rideCancellationCurrentIndex;

  final isOtherSelected = selectedIndex == reasons.length - 1;

  return isOtherSelected
      ? tripController.othersCancellationController.text
      : reasons.elementAtOrNull(selectedIndex) ?? '';
}