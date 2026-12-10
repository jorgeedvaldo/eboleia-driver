import 'package:material_ui/material_ui.dart';
import 'package:get/get.dart';
import 'package:ride_sharing_user_app/common_widgets/image_widget.dart';
import 'package:ride_sharing_user_app/features/map/controllers/map_controller.dart';
import 'package:ride_sharing_user_app/features/ride/controllers/ride_controller.dart';
import 'package:ride_sharing_user_app/features/trip/screens/shared_trip_payment_screen.dart';
import 'package:ride_sharing_user_app/helper/date_converter.dart';
import 'package:ride_sharing_user_app/helper/home_screen_helper.dart';
import 'package:ride_sharing_user_app/helper/price_converter.dart';
import 'package:ride_sharing_user_app/util/app_constants.dart';
import 'package:ride_sharing_user_app/util/dimensions.dart';
import 'package:ride_sharing_user_app/util/images.dart';
import 'package:ride_sharing_user_app/util/styles.dart';
import 'package:ride_sharing_user_app/features/ride/domain/models/trip_details_model.dart';
import 'package:ride_sharing_user_app/features/trip/screens/trip_details_screen.dart';

import '../screens/payment_received_screen.dart';

class TripCard extends StatelessWidget {
  final TripDetail tripModel;
  const TripCard({super.key, required this.tripModel});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: (){
        if(tripModel.currentStatus == AppConstants.accepted || tripModel.currentStatus == AppConstants.ongoing || tripModel.currentStatus == AppConstants.outForPickup){
          if(tripModel.currentStatus == AppConstants.accepted || tripModel.currentStatus == AppConstants.outForPickup){
            Get.find<RideController>().getRideDetails(tripModel.id!).then((value){
              if(value.statusCode == 200){
                // The ride state is derived from the fetched trip (RideController.applyTripDetail).
                Get.find<RiderMapController>().setMarkersInitialPosition();
                Get.find<RideController>().updateRoute(false, notify: true);
                HomeScreenHelper.openMapScreen(fromScreen: 'splash');
              }
            });
          }else if(tripModel.currentStatus == AppConstants.completed && tripModel.paymentStatus == AppConstants.unPaid){
            if(tripModel.type == AppConstants.sharedRequest){
              Get.to(() => SharedTripPaymentScreen(tripDetail: tripModel));

            }else{
              Get.find<RideController>().getFinalFare(tripModel.id!, tripBookingId: tripModel.bookings?.firstOrNull?.bookingId ?? '').then((value){if(value.statusCode == 200){
                Get.to(()=> const PaymentReceivedScreen());
              }});
            }

          } else{
            // The ride state is derived from the fetched trip (RideController.applyTripDetail).
            Get.find<RideController>().getRideDetails(tripModel.id!).then((value){
              if(value.statusCode == 200){
                Get.find<RiderMapController>().setMarkersInitialPosition();
                Get.find<RideController>().updateRoute(false, notify: true);
                HomeScreenHelper.openMapScreen(fromScreen: 'splash');
              }
            });
          }
        }else{
          Get.to(()=> TripDetailsScreen(tripId: tripModel.id!));
        }
      },
      child: Column(children: [
        Padding(padding: Dimensions.cardPadding,
          child: Row(children: [
            Stack(children: [
              Container(
                width: 90, height: Get.height * 0.11,
                decoration: BoxDecoration(
                    color: Theme.of(context).hintColor.withValues(alpha: .15),
                    borderRadius: BorderRadius.circular(Dimensions.paddingSizeSmall)
                ),
                child: Column(children: [
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.all(Dimensions.paddingSizeExtraSmall),
                      child: tripModel.type == AppConstants.parcel ?
                      Image.asset(height: 50, Images.parcel) :
                      ImageWidget(height: 50, image: '${tripModel.vehicleCategory?.image}'),
                    ),
                  ),

                  const SizedBox(height: Dimensions.paddingSizeExtraSmall),

                  if(tripModel.currentStatus == AppConstants.accepted)
                  Container(
                    width: Get.width,
                    decoration: BoxDecoration(
                      color: Theme.of(context).colorScheme.surfaceContainer,
                      borderRadius: BorderRadius.only(bottomLeft: Radius.circular(Dimensions.paddingSizeSmall), bottomRight: Radius.circular(Dimensions.paddingSizeSmall))
                    ),
                    padding: EdgeInsets.all(Dimensions.paddingSizeExtraSmall),
                    child: Center(child: Text('upcoming'.tr, style: textRegular.copyWith(color: Theme.of(context).cardColor, fontSize: Dimensions.fontSizeExtraSmall))),
                  ),

                  if(tripModel.currentStatus != AppConstants.accepted)...[
                    Text(
                      tripModel.type == AppConstants.parcel ?
                      'parcel'.tr :
                      tripModel.type == AppConstants.sharedRequest ?
                      'shared_trip'.tr :
                      tripModel.type == AppConstants.scheduleRequest ?
                      'schedule_trip'.tr :
                      'regular_trip'.tr,
                      style: textMedium.copyWith(
                        fontSize: Dimensions.fontSizeExtraSmall,
                        color: Theme.of(context).textTheme.bodyMedium!.color!.withValues(alpha: 0.4),
                      ),
                    ),
                    const SizedBox(height: Dimensions.paddingSizeSmall)
                  ]
                ]),
              ),

              PositionedDirectional(
                end: 0,
                child: Container(
                  height: 20,width: 20,
                  padding: const EdgeInsets.all(5),
                  decoration: BoxDecoration(
                      color:  tripModel.currentStatus == AppConstants.cancelled ?
                      Theme.of(context).colorScheme.error.withValues(alpha: 0.15) :
                      tripModel.currentStatus == AppConstants.completed ?
                      Theme.of(context).colorScheme.surfaceTint.withValues(alpha: 0.15) :
                      tripModel.currentStatus == 'returning' ?
                      Theme.of(context).colorScheme.surfaceContainer.withValues(alpha: 0.15) :
                      tripModel.currentStatus == 'returned' ?
                      Theme.of(context).colorScheme.surfaceTint.withValues(alpha: 0.15) :
                      Theme.of(context).colorScheme.primaryContainer.withValues(alpha: 0.15) ,
                      shape: BoxShape.circle
                  ),
                  child: tripModel.currentStatus == AppConstants.cancelled ?
                  Image.asset(Images.crossIcon,color: Theme.of(context).colorScheme.error) :
                  tripModel.currentStatus == AppConstants.completed ?
                  Image.asset(Images.selectedIcon,color: Theme.of(context).colorScheme.surfaceTint) :
                  tripModel.currentStatus == 'returning' ?
                  Image.asset(Images.returnIcon,color: Theme.of(context).colorScheme.surfaceContainer) :
                  tripModel.currentStatus == 'returned' ?
                  Image.asset(Images.returnIcon,color: Theme.of(context).colorScheme.surfaceTint) :
                  Image.asset(Images.ongoingMarkerIcon,color: Theme.of(context).colorScheme.primaryContainer),
                ),
              )
            ]),
            const SizedBox(width: Dimensions.paddingSizeDefault),

            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start,children: [
              Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                Text('${'trip_id'.tr}: ${tripModel.refId}',
                  style: textRegular.copyWith(
                    color: Theme.of(context).textTheme.bodyMedium!.color!.withValues(alpha: .6),
                    fontSize: Dimensions.fontSizeSmall,
                  ),
                ),

                Container(
                  decoration: BoxDecoration(
                    color: Theme.of(context).hintColor.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(Dimensions.paddingSizeThree)
                  ),
                  padding: EdgeInsets.symmetric(horizontal: Dimensions.paddingSizeExtraSmall, vertical: Dimensions.paddingSizeThree),
                  child: Text(DateConverter.isoStringToTripDetailsDateTime(tripModel.createdAt!),
                    style: textRegular.copyWith(
                      color: Theme.of(context).textTheme.bodyMedium?.color,
                      fontSize: Dimensions.fontSizeSmall,
                    ),
                  ),
                )
              ]),
              const SizedBox(height: Dimensions.paddingSizeExtraSmall),

              if(tripModel.type == AppConstants.sharedRequest && ((tripModel.bookings ?? []).length == 2))...[
                Text(
                    '2_pickup_point_and_destination'.tr,overflow: TextOverflow.ellipsis,
                    style: textRegular.copyWith(color: Theme.of(context).textTheme.bodyMedium?.color?.withValues(alpha: 0.7))
                )

              ]else...[
                Row(spacing: Dimensions.paddingSizeThree, children: [
                  Image.asset(
                    Images.currentLocation,
                    color: Theme.of(context).textTheme.bodyMedium?.color?.withValues(alpha: 0.7),
                    height: 14, width: 14,
                  ),

                  Expanded(child: Text(
                      tripModel.type == AppConstants.parcel ?
                      tripModel.parcelInformation?.parcelCategoryName ?? '' :
                      tripModel.bookings?[0].destinationAddress ?? '',overflow: TextOverflow.ellipsis,
                      style: textRegular.copyWith(color: Theme.of(context).textTheme.bodyMedium?.color?.withValues(alpha: 0.7))
                  ))
                ]),
                const SizedBox(height: Dimensions.paddingSizeExtraSmall),

                Row(spacing: Dimensions.paddingSizeThree, children: [
                  Image.asset(
                    Images.customerDestinationIcon,
                    color: Theme.of(context).textTheme.bodyMedium?.color,
                    height: 14, width: 14,
                  ),

                  Expanded(child: Text(
                      tripModel.bookings?[0].pickupAddress ?? '', maxLines: 1, overflow: TextOverflow.ellipsis,
                      style: textRegular.copyWith(color: Theme.of(context).textTheme.bodyMedium?.color?.withValues(alpha: 0.7))
                  ))
                ]),
              ],


              const SizedBox(height: Dimensions.paddingSizeExtraSmall),

              Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                Text(
                  '${'total'.tr} ${PriceConverter.convertPrice(context,  HomeScreenHelper.calculateTotalFare(tripModel))}',
                  style: textRobotoBold.copyWith(color: Theme.of(context).textTheme.bodyMedium?.color),
                ),

                if(tripModel.bookings?[0].driverSafetyAlert != null)
                Image.asset(Images.safelyShieldIcon1,height: 20,width: 20),
              ]),
              const SizedBox(height: Dimensions.paddingSizeExtraSmall),
            ])),

          ]),
        ),
      ]),
    );
  }
}
