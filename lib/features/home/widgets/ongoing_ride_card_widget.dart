import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_spinkit/flutter_spinkit.dart';
import 'package:get/get.dart';
import 'package:percent_indicator/circular_percent_indicator.dart';
import 'package:ride_sharing_user_app/features/map/controllers/map_controller.dart';
import 'package:ride_sharing_user_app/features/trip/screens/payment_received_screen.dart';
import 'package:ride_sharing_user_app/helper/date_converter.dart';
import 'package:ride_sharing_user_app/helper/home_screen_helper.dart';
import 'package:ride_sharing_user_app/helper/price_converter.dart';
import 'package:ride_sharing_user_app/util/app_constants.dart';
import 'package:ride_sharing_user_app/util/dimensions.dart';
import 'package:ride_sharing_user_app/util/images.dart';
import 'package:ride_sharing_user_app/util/styles.dart';
import 'package:ride_sharing_user_app/features/home/widgets/last_trip_shimmer_widget.dart';
import 'package:ride_sharing_user_app/features/home/widgets/custom_arrow_icon_widget.dart';
import 'package:ride_sharing_user_app/features/home/widgets/custom_menu_driving_status_widget.dart';
import 'package:ride_sharing_user_app/features/ride/controllers/ride_controller.dart';
import 'package:ride_sharing_user_app/features/ride/domain/models/trip_details_model.dart';
import 'package:ride_sharing_user_app/features/trip/screens/trip_details_screen.dart';
import 'package:ride_sharing_user_app/common_widgets/no_data_widget.dart';

class OngoingRideCardWidget extends StatelessWidget {
  const OngoingRideCardWidget({super.key});

  static const List<String> _activeStatuses = [AppConstants.accepted, AppConstants.outForPickup, AppConstants.ongoing];

  @override
  Widget build(BuildContext context) {
    String capitalize(String s) => s[0].toUpperCase() + s.substring(1);
    return GetBuilder<RideController>(builder: (rideController) {
      String tripDayMonth = '', tripYear = '';
      int onGoingHr = 0;
      // Accepted / on the way / ongoing: estimates and the time since the request. Any other status
      // (completed, cancelled, ...): what the trip actually took, with the estimate for comparison.
      bool isActiveTrip = false;
      Bookings? booking;
      if(rideController.lastRideDetails != null && rideController.lastRideDetails!.isNotEmpty){
        final TripDetail lastTrip = rideController.lastRideDetails![0];
        booking = lastTrip.bookings?.firstOrNull;
        isActiveTrip = _activeStatuses.contains(lastTrip.currentStatus);
        // created_at is UTC: shown in local time, in the app language ("22 Oct" / "2026").
        tripDayMonth = DateConverter.dateTimeStringToDayAndMonth(lastTrip.createdAt!);
        tripYear = DateConverter.dateTimeStringToYear(lastTrip.createdAt!);
        onGoingHr = DateTime.now().difference(DateConverter.parseServerDateTime(lastTrip.createdAt!)).inMinutes;
      }
      final double estimatedMinutes = double.tryParse('${booking?.estimatedTime}') ?? 0;
      final int statusIndex = rideController.orderStatusSelectedIndex;

      return rideController.lastRideDetails != null ?
      rideController.lastRideDetails!.isNotEmpty ?
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: Dimensions.paddingSizeDefault),
        child: Container(
          decoration: BoxDecoration(
            border: Border.all(width: .25, color: Theme.of(context).hintColor.withValues(alpha: 0.4)),
            color: Theme.of(context).cardColor,
            borderRadius: BorderRadius.circular(Dimensions.paddingSizeDefault),
          ),
          child: Column(children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: Dimensions.paddingSizeDefault),
              child: Row(children: [
                Padding(
                  padding: const EdgeInsets.only(top: Dimensions.paddingSizeSmall),
                  child: Column(children: [
                    Text(tripDayMonth, style: textBold.copyWith( fontSize: Dimensions.fontSizeLarge)),

                    Text(tripYear, style: textRegular),
                  ]),
                ),
                const Spacer(),

                Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(Dimensions.paddingSizeSmall),
                    border: Border.all(color: Theme.of(context).hintColor.withValues(alpha: 0.3))
                  ),
                  padding: EdgeInsets.symmetric(horizontal: Dimensions.paddingSizeSmall),
                  child: Text(capitalize(rideController.lastRideDetails![0].currentStatus!.tr), style: textRegular.copyWith()),
                ),
              ]),
            ),

            Padding(
              padding: const EdgeInsets.symmetric(horizontal: Dimensions.paddingSizeDefault),
              child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween,children: [

                CustomArrowIconWidget(
                  onTap: (){
                    if(rideController.orderStatusSelectedIndex != 0){
                      rideController.setOrderStatusTypeIndex(rideController.orderStatusSelectedIndex-1);
                    }
                  },
                  color: rideController.orderStatusSelectedIndex == 0 ?
                  Theme.of(context).hintColor.withValues(alpha: .35) :
                  Theme.of(context).primaryColor.withValues(alpha: .25),
                  icon: CupertinoIcons.left_chevron,
                  iconColor: rideController.orderStatusSelectedIndex == 0 ?
                  Theme.of(context).hintColor.withValues(alpha: .7) : Theme.of(context).primaryColor,
                ),

                InkWell(
                    onTap: (){
                      if(rideController.lastRideDetails![0].currentStatus == AppConstants.outForPickup ||
                          rideController.lastRideDetails![0].currentStatus == AppConstants.ongoing ||
                          rideController.lastRideDetails![0].currentStatus == AppConstants.accepted ||
                          (rideController.lastRideDetails![0].currentStatus == AppConstants.completed && rideController.lastRideDetails![0].paymentStatus == AppConstants.unPaid)){
                        final String tripId = rideController.lastRideDetails![0].id!;
                        rideController.runTripOpen(tripId, () => _moveToMapScreen(tripId));
                      }else{
                        Get.to(()=> TripDetailsScreen(tripId: rideController.lastRideDetails![0].id!));
                      }
                    },
                    child: CircularPercentIndicator(
                      radius: 80.0,
                      lineWidth: 10.0,
                      percent: rideController.orderStatusSelectedIndex == 0
                          ? 0.70 : rideController.orderStatusSelectedIndex == 1
                          ? 0.90 :  0.70,
                      circularStrokeCap: CircularStrokeCap.round,
                      center: rideController.loadingId.isNotEmpty && rideController.loadingId == rideController.lastRideDetails![0].id ?
                      SpinKitCircle(color: Theme.of(context).primaryColor, size: 40.0) :
                      Column(mainAxisSize: MainAxisSize.min, children: [
                        Text(
                          isActiveTrip ? 'estimated'.tr :
                          statusIndex == 0 ? 'trip_time'.tr : statusIndex == 1 ? 'distance'.tr : 'total_fare'.tr,
                          style: textRegular.copyWith(color: Theme.of(context).hintColor),
                        ),

                        Padding(
                          padding: const EdgeInsets.symmetric(vertical : Dimensions.paddingSizeExtraSmall),
                          child: SizedBox(width: 130, child: FittedBox(fit: BoxFit.scaleDown, child: Text(
                            statusIndex == 0 ?
                            DateConverter.formatMinutesDuration(isActiveTrip ? estimatedMinutes : (booking?.actualTime ?? estimatedMinutes)) :
                            statusIndex == 1 ?
                            '${((isActiveTrip ? null : booking?.actualDistance) ?? booking?.estimatedDistance ?? 0).toStringAsFixed(2)} ${'km'.tr}' :
                            PriceConverter.convertPrice(context, isActiveTrip ?
                              (double.tryParse('${booking?.estimatedFare}') ?? 0) :
                              (double.tryParse('${booking?.paidFare}') ?? double.tryParse('${booking?.estimatedFare}') ?? 0)),
                            style: textRobotoBold.copyWith(fontSize: Dimensions.fontSizeOverLarge),
                          ))),
                        ),

                        if(isActiveTrip || statusIndex == 2)
                        Text(
                          statusIndex == 0 ?
                          "driving".tr : statusIndex == 1 ?
                          "derived".tr : "for_this_trip".tr,
                          style: textRegular.copyWith(color:Get.isDarkMode? Theme.of(context).hintColor : Theme.of(context).primaryColor),
                        ),
                      ]),
                      progressColor: Theme.of(context).primaryColor,
                      backgroundColor: Theme.of(context).hintColor.withValues(alpha: .18),
                    )
                ),

                CustomArrowIconWidget(
                    onTap: (){
                      if(rideController.orderStatusSelectedIndex != 2){
                        rideController.setOrderStatusTypeIndex(rideController.orderStatusSelectedIndex+1);
                      }},
                    color : rideController.orderStatusSelectedIndex != 2 ?
                    Theme.of(context).primaryColor.withValues(alpha: .25):
                    Theme.of(context).hintColor.withValues(alpha: .35),
                    icon: CupertinoIcons.right_chevron,
                    iconColor: rideController.orderStatusSelectedIndex != 2 ?
                    Theme.of(context).primaryColor:Theme.of(context).hintColor.withValues(alpha: .7)),
              ]),
            ),

            Padding(
              padding: const EdgeInsets.only(top:Dimensions.paddingSizeSmall),
              child: !isActiveTrip ?
              // A finished trip: the estimate, next to the actual value shown above.
              Text(
                statusIndex == 0 ? '${'estimated'.tr}: ${DateConverter.formatMinutesDuration(estimatedMinutes)}' :
                statusIndex == 1 ? '${'estimated'.tr}: ${(booking?.estimatedDistance ?? 0).toStringAsFixed(2)} ${'km'.tr}' : '',
                style: textRegular.copyWith(color: Get.isDarkMode ? Theme.of(context).hintColor : Theme.of(context).textTheme.bodyMedium?.color?.withValues(alpha: 0.6)),
              ) :
              Row(mainAxisAlignment: MainAxisAlignment.center,children: [
                Text(
                  rideController.orderStatusSelectedIndex == 0 ?
                  '${'ongoing_trip_time'.tr}:':
                  rideController.orderStatusSelectedIndex == 1 ? '' :
                  '${'ongoing_trip_distance'.tr}:',
                  style: textRegular.copyWith(color: Get.isDarkMode ? Theme.of(context).hintColor : Theme.of(context).textTheme.bodyMedium?.color?.withValues(alpha: 0.6),
                  ),
                ),

                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: Dimensions.paddingSizeExtraSmall),
                  child: Text(
                    rideController.orderStatusSelectedIndex == 0 ?
                    DateConverter.convertFromMinute(onGoingHr, returnValue: true) :
                    rideController.orderStatusSelectedIndex == 1 ? '' :
                    rideController.lastRideDetails![0].bookings![0].estimatedDistance!.toStringAsFixed(2),
                    style: textBold.copyWith(fontSize: Dimensions.fontSizeLarge),
                  ),
                ),

                Text(
                  rideController.orderStatusSelectedIndex == 0 ?
                  DateConverter.convertFromMinute(onGoingHr, returnType: true) :
                  rideController.orderStatusSelectedIndex == 1 ? '' :
                  'km'.tr,
                  style: textRegular.copyWith(
                    color:Get.isDarkMode ?
                    Theme.of(context).hintColor :
                    Theme.of(context).textTheme.bodyMedium?.color?.withValues(alpha: 0.6),
                  ),
                ),
              ]),
            ),
            const SizedBox(height: Dimensions.paddingSizeDefault),

            SizedBox(
              height: Dimensions.orderStatusIconHeight,
              child: Row(mainAxisAlignment: MainAxisAlignment.center,children: [
                CustomMenuDrivingStatusWidget( index: 0, selectedIndex: rideController.orderStatusSelectedIndex,icon: Images.drivingIcon),

                CustomMenuDrivingStatusWidget( index: 1, selectedIndex: rideController.orderStatusSelectedIndex,icon: Images.drivedIcon),

                CustomMenuDrivingStatusWidget( index: 2, selectedIndex: rideController.orderStatusSelectedIndex,icon: Images.paymentIcon),

              ]),
            )
          ]),
        ),
      ) :
      const NoDataWidget(title: 'no_trip_found', fromHome: true) :
      const Padding(
        padding: EdgeInsets.only(top: 60.0),
        child: LastTripShimmerWidget(),
      );
    });
  }
}

Future<void> _moveToMapScreen(String tripId) async {
  final RideController rideController = Get.find<RideController>();
  final value = await rideController.getRideDetails(tripId);
  if(value.statusCode != 200) return;

  if(rideController.tripDetail?.currentStatus == AppConstants.completed && rideController.tripDetail?.paymentStatus == AppConstants.unPaid){
    final fareResponse = await rideController.getFinalFare(tripId, tripBookingId: rideController.tripDetail!.bookings![0].bookingId!);
    if (fareResponse.statusCode == 200) {
      Get.to(() => const PaymentReceivedScreen());
    }

  }else{
    // Explicitly opening this trip: derive its state, overriding any request preview.
    rideController.enterTripState(RideState.ongoing);
    Get.find<RiderMapController>().setMarkersInitialPosition();
    rideController.remainingDistance(tripId,mapBound: true);
    rideController.updateRoute(false, notify: true);
    HomeScreenHelper.openMapScreen(fromScreen: 'splash');
  }
}
