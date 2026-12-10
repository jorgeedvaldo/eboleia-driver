import 'package:material_ui/material_ui.dart';
import 'package:get/get.dart';
import 'package:percent_indicator/circular_percent_indicator.dart';
import 'package:ride_sharing_user_app/common_widgets/image_widget.dart';
import 'package:ride_sharing_user_app/features/chat/controllers/chat_controller.dart';
import 'package:ride_sharing_user_app/features/ride/controllers/ride_controller.dart';
import 'package:ride_sharing_user_app/features/splash/controllers/splash_controller.dart';
import 'package:ride_sharing_user_app/localization/localization_controller.dart';
import 'package:ride_sharing_user_app/util/dimensions.dart';
import 'package:ride_sharing_user_app/util/images.dart';
import 'package:ride_sharing_user_app/util/styles.dart';
import 'package:ride_sharing_user_app/common_widgets/icon_tap_target_widget.dart';



class RiderDetailsWidget extends StatelessWidget {
  final RideController rideController;
  const RiderDetailsWidget({super.key, required this.rideController});

  @override
  Widget build(BuildContext context) {
    return Container(width: Get.width,
      margin: const EdgeInsets.only(
        left: Dimensions.paddingSizeLarge,
        right: Dimensions.paddingSizeLarge,
        bottom: Dimensions.paddingSizeLarge,
      ),
      decoration: BoxDecoration(borderRadius: BorderRadius.circular(Dimensions.paddingSizeSmall),
        border: Border.all(width: .75, color: Theme.of(context).hintColor.withValues(alpha: 0.25)),
      ),
      child: Padding(padding: const EdgeInsets.all(Dimensions.paddingSizeSmall),
        child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          Row(children: [
            Stack(children: [
              Container(
                transform: Matrix4.translationValues(
                  Get.find<LocalizationController>().isLtr ? -3 : 3, -3, 0,
                ),
                child: CircularPercentIndicator(radius: 28, percent: .75,lineWidth: 1,
                  backgroundColor: Colors.transparent,
                  progressColor: Theme.of(Get.context!).primaryColor,
                ),
              ),

              ClipRRect(borderRadius : BorderRadius.circular(100),
                child: ImageWidget(width: 50,height: 50,
                  image: rideController.tripDetail!.bookings?[0].customer?.profileImage != null ?
                  '${Get.find<SplashController>().config!.imageBaseUrl!.profileImageCustomer}'
                      '/${rideController.tripDetail!.bookings?[0].customer?.profileImage??''}' :
                  '',
                ),
              ),
            ]),

            Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              if(rideController.tripDetail!.bookings?[0].customer!.firstName != null )
                SizedBox(width:100 ,
                  child: Text('${rideController.tripDetail!.bookings?[0].customer!.firstName!} '
                      '${rideController.tripDetail!.bookings?[0].customer!.lastName ?? ''}',
                    maxLines: 2, overflow: TextOverflow.ellipsis,
                  ),
                ),

              if(rideController.tripDetail!.bookings?[0].customer != null)
                Row(children: [
                  Icon(
                    Icons.star_rate_rounded, color: Theme.of(context).colorScheme.primaryContainer,
                    size: Dimensions.iconSizeMedium,
                  ),

                  Text(
                    double.parse(rideController.tripDetail!.bookings![0].customerAvgRating!).toStringAsFixed(1),
                    style: textRegular,
                  ),
                ]),
            ]),
          ]),

          Container(width: 1,height: 25, color: Theme.of(context).textTheme.bodyMedium?.color?.withValues(alpha: 0.15)),

          IconTapTargetWidget(
            label: 'message'.tr,
            onTap: () => Get.find<ChatController>().createChannel(
              rideController.tripDetail!.bookings![0].customer!.id!,tripId: rideController.tripDetail!.id,
            ),
            child: SizedBox(width: Dimensions.iconSizeLarge,
              child: Image.asset(Images.customerMessage, color: Theme.of(context).primaryColor),
            ),
          ),

          Container(width: 1,height: 25, color: Theme.of(context).textTheme.bodyMedium?.color?.withValues(alpha: 0.15)),

          IconTapTargetWidget(
            label: 'call'.tr,
            onTap: ()=> Get.find<SplashController>().sendMailOrCall(
              "tel:${rideController.tripDetail!.bookings?[0].customer!.phone}", false,
            ),
            child: SizedBox(width: Dimensions.iconSizeLarge,
              child: Image.asset(Images.customerCall, color: Theme.of(context).primaryColor),
            ),
          ),

          const SizedBox()
        ]),
      ),
    );
  }
}