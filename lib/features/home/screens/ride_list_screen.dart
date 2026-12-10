import 'package:material_ui/material_ui.dart';
import 'package:get/get.dart';
import 'package:ride_sharing_user_app/common_widgets/app_bar_widget.dart';
import 'package:ride_sharing_user_app/common_widgets/list_state_widgets.dart';
import 'package:ride_sharing_user_app/common_widgets/no_data_widget.dart';
import 'package:ride_sharing_user_app/features/dashboard/screens/dashboard_screen.dart';
import 'package:ride_sharing_user_app/features/home/widgets/customer_avatar_widget.dart';
import 'package:ride_sharing_user_app/features/map/controllers/map_controller.dart';
import 'package:ride_sharing_user_app/features/map/widgets/customer_info_widget.dart';
import 'package:ride_sharing_user_app/features/map/widgets/route_widget.dart';
import 'package:ride_sharing_user_app/features/ride/controllers/ride_controller.dart';
import 'package:ride_sharing_user_app/features/ride/domain/models/trip_details_model.dart';
import 'package:ride_sharing_user_app/features/safety_setup/controllers/safety_alert_controller.dart';
import 'package:ride_sharing_user_app/features/trip/screens/payment_received_screen.dart';
import 'package:ride_sharing_user_app/features/trip/screens/shared_trip_payment_screen.dart';
import 'package:ride_sharing_user_app/helper/extension_helper.dart';
import 'package:ride_sharing_user_app/helper/home_screen_helper.dart';
import 'package:ride_sharing_user_app/helper/price_converter.dart';
import 'package:ride_sharing_user_app/util/app_constants.dart';
import 'package:ride_sharing_user_app/util/dimensions.dart';
import 'package:ride_sharing_user_app/util/styles.dart';

class RideListScreen extends StatelessWidget {

  const RideListScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: PopScope(
        canPop: Navigator.canPop(context),
        onPopInvokedWithResult: (didPop, _) {
          // Only rebuild the dashboard when there is nothing underneath to pop back to.
          if(!didPop) {
            Future.delayed(const Duration(milliseconds: 50)).then((_) => Get.offAll(()=> const DashboardScreen()));
          }
        },
        child: Scaffold(
            appBar: AppBarWidget(title: 'ride_list'.tr, regularAppbar: true,),
            body: GetBuilder<RideController>(builder: (rideController){
              if((rideController.ongoingRideList ?? []).isEmpty && rideController.ongoingListError) {
                return ListLoadErrorWidget(onRetry: () => rideController.ongoingTripList());
              }
              return rideController.ongoingRideList == null ? const ListShimmerWidget() :
              rideController.ongoingRideList!.isEmpty ?
              const NoDataWidget(title: 'no_trip_found') :
              ListView.builder(
                  padding: EdgeInsets.zero,
                  shrinkWrap: true,
                  itemCount: rideController.ongoingRideList?.length ?? 0,
                  itemBuilder: (context, index){
                    return _TripCardWidget(rideController.ongoingRideList![index]);
                  });
            })
        ),
      ),
    );
  }
}

class _TripCardWidget extends StatelessWidget {
  final TripDetail rideRequest;
  const _TripCardWidget(this.rideRequest);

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

    return GetBuilder<RideController>(builder: (rideController) {
      return InkWell(
        onTap: () => rideController.runTripOpen(rideRequest.id!, () async {
          if ((rideRequest.currentStatus == AppConstants.completed || rideRequest.currentStatus == AppConstants.cancelled)
              && ((rideRequest.paymentStatus == AppConstants.unPaid) || (rideRequest.paymentStatus == AppConstants.partialPaid))) {
            final value = await rideController.getRideDetails(rideRequest.id!);
            if(value.statusCode != 200) return;
            if(rideRequest.type == AppConstants.sharedRequest){
              Get.to(() => SharedTripPaymentScreen(tripDetail: rideController.tripDetail ?? rideRequest));

            }else{
              final fareResponse = await rideController.getFinalFare(rideRequest.id!, tripBookingId: rideRequest.bookings![0].bookingId!);
              if (fareResponse.statusCode == 200) {
                Get.to(() => const PaymentReceivedScreen());
              }
            }

          } else {
            final bool isBeforePickup = rideRequest.currentStatus == AppConstants.accepted || rideRequest.currentStatus == AppConstants.outForPickup;
            if(!isBeforePickup) {
              _checkDriverNeedSafety(rideRequest);
            }
            final value = await rideController.getRideDetails(rideRequest.id!);
            if (value.statusCode == 200) {
              // Explicitly opening this trip: derive its state, overriding any request preview.
              rideController.enterTripState(!isBeforePickup ? RideState.ongoing
                  : rideRequest.currentStatus == AppConstants.accepted ? RideState.accepted : RideState.outForPickup);
              if(isBeforePickup) {
                Get.find<SafetyAlertController>().cancelDriverNeedSafetyStream();
              }
              Get.find<RiderMapController>().setMarkersInitialPosition();
              rideController.remainingDistance(rideRequest.id!,mapBound: true);
              rideController.updateRoute(false, notify: true);
              HomeScreenHelper.openMapScreen(fromScreen: 'splash');
            }
          }
        }),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: Dimensions.paddingSizeDefault,
            vertical: Dimensions.paddingSizeExtraSmall,
          ),
          child: Container(padding: const EdgeInsets.all(Dimensions.paddingSizeSmall),
            decoration: BoxDecoration(
              color: Theme.of(Get.context!).cardColor,
              borderRadius: BorderRadius.circular(Dimensions.paddingSizeDefault),
              border: Border.all(color: Theme.of(Get.context!).primaryColor,width: .35),
              boxShadow:[BoxShadow(
                color: Theme.of(Get.context!).primaryColor.withValues(alpha: .1),
                blurRadius: 1, spreadRadius: 1, offset: const Offset(0,0),
              )],
            ),
            child: Column(children: [
              if(rideController.loadingId.isNotEmpty && rideController.loadingId == rideRequest.id)
                Padding(
                  padding: EdgeInsets.only(top: Dimensions.paddingSizeExtraSmall),
                  child: LinearProgressIndicator(minHeight: 2, color: Theme.of(context).primaryColor, backgroundColor: Theme.of(context).primaryColor.withValues(alpha: 0.5)),
                ),

              Padding(
                padding: const EdgeInsets.symmetric(vertical: Dimensions.paddingSizeDefault),
                child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                  Text(
                    'trip_type'.tr,
                    style: textRegular,
                  ),
                  const SizedBox(width: Dimensions.paddingSizeExtraSmall),

                  Row(children: [
                    if (rideRequest.currentStatus == AppConstants.accepted)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: Dimensions.paddingSizeSmall,
                        vertical: Dimensions.paddingSizeExtraSmall,
                      ),
                      decoration: BoxDecoration(color: context.customThemeColors.upComingTagColor,
                        borderRadius: BorderRadius.circular(Dimensions.paddingSizeExtraSmall),
                      ),
                      child: Text(
                        'upcoming'.tr,
                        style: textRegular.copyWith(color: Theme.of(Get.context!).cardColor),
                      ),
                    ),
                    const SizedBox(width: Dimensions.paddingSizeExtraSmall),

                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: Dimensions.paddingSizeSmall,
                        vertical: Dimensions.paddingSizeExtraSmall,
                      ),
                      decoration: BoxDecoration(
                        color: Theme.of(context).colorScheme.surfaceContainer,
                        borderRadius: BorderRadius.circular(Dimensions.paddingSizeExtraSmall),
                      ),
                      child: Text(
                        rideRequest.type!.tr,
                        style: textRegular.copyWith(color: Theme.of(Get.context!).cardColor),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ]),
                ]),
              ),

              RouteWidget(
                fromCard: true,
                pickupAddress: rideRequest.type == AppConstants.sharedRequest ? rideRequest.overview?.pickupAddress ?? '' : rideRequest.bookings![0].pickupAddress ?? '',
                destinationAddress: rideRequest.type == AppConstants.sharedRequest ? rideRequest.overview?.destinationAddress ?? '' : rideRequest.bookings![0].destinationAddress ?? '',
                extraOne: firstRoute, extraTwo: secondRoute, entrance: rideRequest.bookings?[0].entrance ?? '',
              ),

              if(rideRequest.type == AppConstants.sharedRequest)...[
                const SizedBox(height: Dimensions.paddingSizeSmall),

                Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                  Row(children: [
                    for(final booking in rideRequest.bookings ?? [])
                      Padding(
                        padding: const EdgeInsetsDirectional.only(end: Dimensions.paddingSizeSmall),
                        child: CustomerAvatarWidget(profileImage: booking.customer?.profileImage),
                      ),
                  ]),

                  Column(children: [
                    Text('estimated_fare'.tr, style: textMedium.copyWith(color: Theme.of(Get.context!).primaryColor)),

                    Text(
                      PriceConverter.convertPrice(
                        Get.context!,
                        (rideRequest.bookings ?? []).fold<double>(0, (sum, booking) => sum + (double.tryParse(booking.estimatedFare ?? '') ?? 0)),
                      ),
                      style: textRobotoMedium.copyWith(color: Theme.of(Get.context!).primaryColor),
                    ),
                  ])

                ])

              ]
              else...[
                if(rideRequest.bookings?[0].customer != null)
                  CustomerInfoWidget(
                    fromTripDetails: false,
                    customer: rideRequest.bookings?[0].customer!,
                    fare: rideRequest.bookings?[0].estimatedFare!,
                    customerRating: rideRequest.bookings?[0].customerAvgRating!,
                  ),
              ]

            ]),
          ),
        ),
      );
    });
  }
}

 void _checkDriverNeedSafety(TripDetail tripDetails){
  if(tripDetails.bookings?[0].driverSafetyAlert != null){
    Get.find<SafetyAlertController>().updateSafetyAlertState(SafetyAlertState.afterSendAlert);
  }else{
    Get.find<SafetyAlertController>().checkDriverNeedSafety();
  }
 }