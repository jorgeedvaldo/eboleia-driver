import 'package:material_ui/material_ui.dart';
import 'package:get/get.dart';
import 'package:ride_sharing_user_app/common_widgets/expandable_bottom_sheet.dart';
import 'package:ride_sharing_user_app/common_widgets/loader_widget.dart';
import 'package:ride_sharing_user_app/features/leaderboard/screens/leaderboard_screen.dart';
import 'package:ride_sharing_user_app/features/map/controllers/map_controller.dart';
import 'package:ride_sharing_user_app/features/map/widgets/accepted_ride_widget.dart';
import 'package:ride_sharing_user_app/features/map/widgets/out_for_pickup_widget.dart';
import 'package:ride_sharing_user_app/features/map/widgets/custom_icon_card_widget.dart';
import 'package:ride_sharing_user_app/features/map/widgets/customer_ride_request_card_widget.dart';
import 'package:ride_sharing_user_app/features/map/widgets/shared_ongoing_widget.dart';
import 'package:ride_sharing_user_app/features/ride/controllers/ride_controller.dart';
import 'package:ride_sharing_user_app/helper/home_screen_helper.dart';
import 'package:ride_sharing_user_app/util/app_constants.dart';
import 'package:ride_sharing_user_app/util/dimensions.dart';
import 'package:ride_sharing_user_app/util/images.dart';
import 'stay_online_widget.dart';
import 'ride_ongoing_widget.dart';



class RiderBottomSheetWidget extends StatelessWidget {
  final GlobalKey<ExpandableBottomSheetState> expandableKey;
  const RiderBottomSheetWidget({super.key, required this.expandableKey});

  @override
  Widget build(BuildContext context) {
    return GetBuilder<RiderMapController>(builder: (mapController) {
      return GetBuilder<RideController>(builder: (rideController) {
        return Container(
            decoration: BoxDecoration(color: Theme.of(context).cardColor,
              borderRadius : const BorderRadius.only(
                topLeft: Radius.circular(Dimensions.paddingSizeDefault),
                topRight : Radius.circular(Dimensions.paddingSizeDefault),
              ),
              boxShadow: [BoxShadow(
                  color: Theme.of(context).hintColor,
                  blurRadius: 5, spreadRadius: 1, offset: const Offset(0,2)
              )],
            ),
            width: MediaQuery.of(context).size.width,
            child: Padding(
                padding:  const EdgeInsets.symmetric(vertical: Dimensions.paddingSizeDefault),
                child : Column(mainAxisSize: MainAxisSize.min, children: [
                  Container(height: 5, width: 30, decoration: BoxDecoration(
                    color: Theme.of(context).hintColor.withValues(alpha: .25),
                    borderRadius: BorderRadius.circular(Dimensions.paddingSizeExtraSmall),
                  )),

                  if(mapController.currentRideState == RideState.initial)
                    const StayOnlineWidget(),

                  if(mapController.currentRideState == RideState.pending)
                    rideController.tripDetail != null
                        ? CustomerRideRequestCardWidget(rideRequest: rideController.tripDetail!)
                        : const SizedBox(),

                  if(mapController.currentRideState == RideState.accepted)
                    AcceptedRiderWidget(expandableKey: expandableKey),

                  if(mapController.currentRideState == RideState.outForPickup)
                    if(rideController.tripDetail?.type == AppConstants.sharedRequest && ((rideController.tripDetail?.bookings?.length ?? 0) > 1))
                      SharedTripViewWidget(expandableKey: expandableKey)
                    else
                      OutForPickupWidget(expandableKey: expandableKey),

                  if(mapController.currentRideState == RideState.ongoing)
                    if(rideController.tripDetail?.type == AppConstants.sharedRequest && ((rideController.tripDetail?.bookings?.length ?? 0) > 1))
                      SharedTripViewWidget(expandableKey: expandableKey)
                    else
                      RideOngoingWidget(tripId: rideController.tripDetail?.id ?? '',expandableKey: expandableKey),

                  if(mapController.currentRideState == RideState.initial)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(
                        Dimensions.paddingSizeDefault,Dimensions.paddingSizeSmall,
                        Dimensions.paddingSizeDefault,Dimensions.paddingSizeDefault,
                      ),
                      child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children:  [
                        // Equal thirds so the labels wrap instead of overflowing on narrow phones / large fonts.
                        Expanded(child: rideController.isPendingListLoading ?
                        const LoaderWidget() :
                        CustomIconCardWidget(title: 'refresh'.tr,icon: Images.mIcon3,
                          onTap: () {
                            rideController.getPendingRideRequestList(1,isUpdate: true);
                          },
                        )),

                        Expanded(child: CustomIconCardWidget(
                          title: 'leader_board'.tr,
                          icon: Images.mIcon2,
                          onTap: () => Get.to(()=> const LeaderboardScreen()),
                        )),

                        Expanded(child: CustomIconCardWidget(
                          title: 'trip_request'.tr,
                          icon: Images.mIcon1,
                          onTap: () => HomeScreenHelper.openRideRequestScreen(),
                        )),
                      ]),
                    ),
                  const SizedBox(height: Dimensions.paddingSizeExtraSmall),
                ])
            ),
          );
      });
    });
  }
}