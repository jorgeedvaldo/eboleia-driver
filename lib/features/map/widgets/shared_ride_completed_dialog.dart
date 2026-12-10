import 'package:material_ui/material_ui.dart';
import 'package:flutter_spinkit/flutter_spinkit.dart';
import 'package:get/get.dart';
import 'package:ride_sharing_user_app/features/map/controllers/map_controller.dart';
import 'package:ride_sharing_user_app/features/ride/controllers/ride_controller.dart';
import 'package:ride_sharing_user_app/features/ride/domain/models/remaining_distance_model.dart';
import 'package:ride_sharing_user_app/features/ride/domain/models/trip_details_model.dart';
import 'package:ride_sharing_user_app/features/trip/screens/payment_received_screen.dart';
import 'package:ride_sharing_user_app/util/dimensions.dart';
import 'package:ride_sharing_user_app/util/images.dart';
import 'package:ride_sharing_user_app/util/styles.dart';
import 'package:square_progress_indicator/square_progress_indicator.dart';
import 'package:ride_sharing_user_app/common_widgets/icon_tap_target_widget.dart';


class SharedRideCompletedDialog extends StatelessWidget {
  final Bookings bookings;
  final int index;
  const SharedRideCompletedDialog({super.key, required this.bookings, required this.index});

  @override
  Widget build(BuildContext context) {
    return GetBuilder<RideController>(builder: (rideController){

      int hour = 0, min = 0, sec = 0;
      double remainingPercent = 0;
      final BookingWiseDistance? bookingRoute = rideController.matchedMode?.routeForBooking(bookings.bookingId);
      if(bookingRoute != null){
        int duration = bookingRoute.durationSec ?? 0;
        if(duration>= 3600){
          hour = (duration/3600).floor();
        }
        if(duration>= 60){
          min = ((duration % 3600)/60).floor();
        }
        sec = (duration % 60);
        remainingPercent = (bookingRoute.distance != null && (bookings.estimatedDistance ?? 0) > 0) ?
        bookingRoute.distance! / bookings.estimatedDistance! : 0;
      }

      return Dialog(
        insetPadding: EdgeInsets.symmetric(horizontal: Dimensions.paddingSizeDefault),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(Dimensions.paddingSizeSmall), // Smaller radius
        ),
        surfaceTintColor: Theme.of(context).cardColor,
        child: GetBuilder<RideController>(builder: (rideController){
          return Padding(
            padding: const EdgeInsets.all(Dimensions.paddingSizeSmall),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Align(
                alignment: AlignmentDirectional.topEnd,
                child: IconTapTargetWidget(
                  label: 'close'.tr,
                  onTap: ()=> Get.back(),
                  child: Icon(Icons.highlight_remove_rounded,color: Theme.of(context).hintColor),
                ),
              ),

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
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        mainAxisSize: MainAxisSize.min,crossAxisAlignment: CrossAxisAlignment.center, children: [
                        Text(
                          (bookingRoute?.distanceText ?? '0').replaceAll(" km", ''),
                          style: textSemiBold.copyWith(fontSize: Dimensions.fontSizeLarge,
                          ),
                        ),

                        Text('km'.tr,style: textRegular),
                      ],
                      ),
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
              const SizedBox(height: Dimensions.paddingSizeSmall),

              Image.asset(
                Images.completationDialogIcon,
                height: 60,width: 60,
              ),
              const SizedBox(height: Dimensions.paddingSizeSmall),

              Text(
                '${'seems_you_reached_near_your'.tr} ${'destination'.tr}',
                style: textRegular,
              ),
              const SizedBox(height: Dimensions.paddingSizeSmall),

              Row(mainAxisAlignment:MainAxisAlignment.spaceEvenly, children: [
                InkWell(
                  onTap: () => Get.back(),
                  child: Container(
                    decoration: BoxDecoration(
                      color: Theme.of(context).cardColor,
                      borderRadius: BorderRadius.circular(Dimensions.paddingSizeSmall),
                      border: Border.all(color: Theme.of(context).primaryColor),
                    ),
                    padding: const EdgeInsets.all(Dimensions.paddingSizeSmall),
                    width: Get.width * 0.3,
                    child: Center(child: Text('continue'.tr,style: textRegular.copyWith(color: Theme.of(context).primaryColor))),
                  ),
                ),

                rideController.isStatusUpdating ?
                SpinKitCircle(color: Theme.of(context).primaryColor, size: 40.0) :
                InkWell(
                  onTap: (){
                    rideController.tripStatusUpdate('completed', rideController.tripDetail!.id!, "trip_completed_successfully",'',[], tripBookingId: bookings.bookingId!).then((value) async {
                      if(value.statusCode == 200){
                        if(context.mounted) {
                          Navigator.of(context).pop();
                        }
                        rideController.getRideDetails(rideController.tripDetail!.id ?? '').then((_){
                          if((rideController.tripDetail?.bookings ?? []).length == 1){
                            Get.find<RideController>().getFinalFare(rideController.tripDetail!.id ?? '', tripBookingId: Get.find<RideController>().tripDetail!.bookings![0].bookingId!).then((value) {
                              if (value.statusCode == 200) {
                                Get.find<RiderMapController>().setRideCurrentState(RideState.initial);
                                Get.to(() => const PaymentReceivedScreen());
                              }
                            });
                          }
                        });
                      }
                    });

                  },
                  child: Container(
                    decoration: BoxDecoration(
                      color: Theme.of(context).primaryColor,
                      borderRadius: BorderRadius.circular(Dimensions.paddingSizeSmall),
                      border: Border.all(color: Theme.of(context).primaryColor),
                    ),
                    padding: const EdgeInsets.all(Dimensions.paddingSizeSmall),
                    width: Get.width * 0.3,
                    child: Center(child: Text('end'.tr,style: textRegular.copyWith(color: Theme.of(context).cardColor))),
                  ),
                )
              ]),

              const SizedBox(height: Dimensions.paddingSizeDefault)
            ]),
          );
        }),
      );
    });
  }
}
