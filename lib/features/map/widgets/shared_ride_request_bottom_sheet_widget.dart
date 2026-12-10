import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_spinkit/flutter_spinkit.dart';
import 'package:get/get.dart';
import 'package:ride_sharing_user_app/data/api_checker.dart';
import 'package:ride_sharing_user_app/common_widgets/button_widget.dart';
import 'package:ride_sharing_user_app/common_widgets/custom_alart_dialog_shape.dart';
import 'package:ride_sharing_user_app/features/dashboard/controllers/bottom_menu_controller.dart';
import 'package:ride_sharing_user_app/features/dashboard/screens/dashboard_screen.dart';
import 'package:ride_sharing_user_app/features/map/controllers/map_controller.dart';
import 'package:ride_sharing_user_app/features/map/widgets/customer_info_widget.dart';
import 'package:ride_sharing_user_app/features/map/widgets/pickup_eta_widget.dart';
import 'package:ride_sharing_user_app/features/map/widgets/route_widget.dart';
import 'package:ride_sharing_user_app/features/map/widgets/trip_accept_warning_dialog_widget.dart';
import 'package:ride_sharing_user_app/features/ride/controllers/ride_controller.dart';
import 'package:ride_sharing_user_app/util/dimensions.dart';
import 'package:ride_sharing_user_app/util/images.dart';
import 'package:ride_sharing_user_app/util/styles.dart';

class SharedRideRequestBottomSheetWidget extends StatelessWidget {
  const SharedRideRequestBottomSheetWidget({super.key});

  @override
  Widget build(BuildContext context) {
    return GetBuilder<RideController>(builder: (rideController) {
      final trip = rideController.sharedTripDetails;
      final booking = (trip?.bookings ?? []).isNotEmpty ? trip!.bookings![0] : null;

      if(trip == null || booking == null) {
        return const SizedBox();
      }

      return SafeArea(
        top: false,
        child: CustomAlertDialogShape(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Text('shared_ride_request'.tr, style: textBold.copyWith(fontSize: Dimensions.fontSizeLarge)),
            const SizedBox(height: Dimensions.paddingSizeDefault),

            Container(
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.primaryContainer.withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(Dimensions.paddingSizeSmall),
              ),
              padding: const EdgeInsets.all(Dimensions.paddingSizeSmall),
              child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                Row(spacing: Dimensions.paddingSizeExtraSmall, children: [
                  Image.asset(Images.circularClockIcon, height: 12, width: 12),
                  Text('${booking.estimatedTime} ${'min_trip_time'.tr}', style: textRegular.copyWith(fontSize: Dimensions.fontSizeSmall)),
                ]),
                Text(
                  '${'distance'.tr}: ${booking.estimatedDistance?.toStringAsFixed(2)} Km',
                  style: textRegular.copyWith(
                    color: Theme.of(context).textTheme.bodyMedium?.color?.withValues(alpha: 0.7),
                    fontSize: Dimensions.fontSizeSmall,
                  ),
                ),
              ]),
            ),
            const SizedBox(height: Dimensions.paddingSizeSmall),

            if((trip.id ?? '').isNotEmpty)
              PickupEtaWidget(trip: trip, useServerPreview: true),
            const SizedBox(height: Dimensions.paddingSizeSmall),

            Flexible(child: SingleChildScrollView(child: Column(children: [
              RouteWidget(
                fromCard: true,
                pickupAddress: booking.pickupAddress ?? '',
                destinationAddress: booking.destinationAddress ?? '',
                entrance: booking.entrance ?? '',
              ),

              if(booking.customer != null)
                CustomerInfoWidget(
                  customer: booking.customer!,
                  fare: booking.estimatedFare,
                  customerRating: booking.customerAvgRating,
                ),
            ]))),

            rideController.accepting ?
            SpinKitCircle(color: Theme.of(context).primaryColor, size: 40.0) :
            Row(children: [
              Expanded(child: ButtonWidget(
                buttonText: 'reject'.tr,
                transparent: true,
                borderWidth: 1,
                showBorder: false,
                radius: Dimensions.paddingSizeSmall,
                backgroundColor: Theme.of(context).colorScheme.error.withValues(alpha: 0.1),
                textColor: Theme.of(context).colorScheme.error,
                onPressed: () => _respond(context, rideController, 'rejected'),
              )),
              const SizedBox(width: Dimensions.paddingSizeLarge),

              Expanded(child: ButtonWidget(
                buttonText: 'accept'.tr,
                radius: Dimensions.paddingSizeSmall,
                onPressed: () => _respond(context, rideController, 'accepted'),
              )),
            ]),
            const SizedBox(height: Dimensions.paddingSizeSmall),
          ]),
        ),
      );
    });
  }

  void _respond(BuildContext context, RideController rideController, String action) {
    final trip = rideController.sharedTripDetails!;
    final sheetRoute = ModalRoute.of(context);
    final navigator = Navigator.of(context);
    rideController.tripAcceptOrRejected(
      tripId: trip.id!,
      bookingId: trip.bookings?[0].bookingId ?? '',
      action: action,
      type: trip.type ?? '',
      parcelWeight: trip.parcelInformation?.weight ?? '0',
    ).then((value) {
      if(value.statusCode == 200 && sheetRoute != null) {
        navigator.removeRoute(sheetRoute);
        Get.find<RideController>().getPendingRideRequestList(1);
        if(action == 'accepted'){
          final RideController controller = Get.find<RideController>();
          final dynamic data = value.body is Map ? value.body['data'] : null;
          final String mergedTripId = '${(data is Map ? data['trip_id'] : null) ?? controller.tripDetail?.id ?? trip.id}';
          // The accept response already carried the merged trip; only load it when it did not.
          final Future<void> tripLoaded = controller.acceptedTripDetailId == mergedTripId
              ? Future.value()
              : controller.getRideDetails(mergedTripId);
          tripLoaded.then((_){
            // Show the merged trip with its new route, fitted to the camera.
            Get.find<RiderMapController>().setMarkersInitialPosition();
            controller.showAcceptedRoute(mergedTripId);
            controller.updateRoute(false, notify: true);
          });
        }
      }else{
        if(ApiChecker.bodyField(value, 'response_code') == 'maximum_amount_to_hold_cash_exceeds'){
          _customSnackBar();
        }else{
          Get.dialog(TripAcceptWarningDialogWidget(errorText: ApiChecker.bodyField(value, 'message') ?? value.statusText));
        }
      }
    });
  }
}


void _customSnackBar() {
  if (Get.isSnackbarOpen) {
    Get.closeCurrentSnackbar();
  }
  Get.showSnackbar(GetSnackBar(
    dismissDirection: DismissDirection.horizontal,
    margin: const EdgeInsets.all(Dimensions.paddingSizeSmall).copyWith(right: Dimensions.paddingSizeSmall),
    duration: Duration(seconds: 5),
    backgroundColor: Get.isDarkMode ? Colors.white : Theme.of(Get.context!).textTheme.titleMedium!.color!,
    borderRadius: Dimensions.paddingSizeSmall,
    messageText: Row(children: [
      Image.asset(Images.errorMessageIcon, height: 20,width: 20),
      const SizedBox(width: Dimensions.paddingSize),

      Expanded(child: SizedBox(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('sorry_you_canot_accept_this_trip'.tr, style: textMedium.copyWith(color: Get.isDarkMode ? Theme.of(Get.context!).textTheme.bodySmall!.color : Colors.white)),

        RichText(text: TextSpan(
          text: '${'your_account_is_on_hold_so_you_cannot_start_trip'.tr} ',
          style: textMedium.copyWith(color: Get.isDarkMode ? Theme.of(Get.context!).textTheme.bodySmall!.color!.withValues(alpha: 0.75) : Colors.white.withValues(alpha: 0.75)),
          children: [
            TextSpan(
                recognizer: TapGestureRecognizer()..onTap = (){
                  Get.closeCurrentSnackbar();
                  Get.find<BottomMenuController>().setTabIndex(3);
                  Get.offAll(() => const DashboardScreen());

                },
                text: 'pay_now'.tr, style: textRegular.copyWith(
              fontSize: Dimensions.fontSizeSmall,
              color: Theme.of(Get.context!).colorScheme.surfaceContainer,
              decoration: TextDecoration.underline,
            )),
          ],
        )),

      ]))),

    ]),

  ));
}