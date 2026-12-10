

import 'package:material_ui/material_ui.dart';
import 'package:get/get.dart';
import 'package:ride_sharing_user_app/util/dimensions.dart';
import 'package:ride_sharing_user_app/util/images.dart';
import 'package:ride_sharing_user_app/util/styles.dart';
import 'package:ride_sharing_user_app/features/ride/controllers/ride_controller.dart';
import 'package:ride_sharing_user_app/common_widgets/divider_widget.dart';

class RouteWidget extends StatelessWidget {
  final String pickupAddress;
  final String destinationAddress;
  final String? extraOne;
  final String? extraTwo;
  final String? entrance;
  final bool fromCard;
  const RouteWidget({super.key,
    required this.pickupAddress,
    required this.destinationAddress,
    this.extraOne, this.extraTwo,
    this.entrance,
    this.fromCard = false});

  @override
  Widget build(BuildContext context) {
    return GetBuilder<RideController>(builder: (riderController) {
      return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: Dimensions.paddingSizeExtraSmall),
          child: Column(children:  [
            SizedBox(width: Dimensions.iconSizeMedium,child: Image.asset(
              Images.currentLocation,
              color: Theme.of(context).textTheme.bodyMedium?.color?.withValues(alpha: 0.7),
            )),

            if((extraOne != null && extraOne!.isNotEmpty) || (extraTwo != null && extraTwo!.isNotEmpty))
              SizedBox(height: 40 ,width: 10,child: DividerWidget(
                height: 2,dashWidth: 1,axis: Axis.vertical,
                color: Theme.of(context).textTheme.bodyMedium!.color!,
              )),

            if((extraOne != null && extraOne!.isNotEmpty) || (extraTwo != null && extraTwo!.isNotEmpty))
              SizedBox(width: Dimensions.iconSizeMedium,child: Image.asset(
                Images.customerRouteIcon,
                color: Theme.of(context).textTheme.bodyMedium?.color,
              )),

            SizedBox(height: 45 ,width: 10,child: DividerWidget(
              height: 2,dashWidth: 1,axis: Axis.vertical,
              color: Theme.of(context).textTheme.bodyMedium!.color!,
            )),

            SizedBox(width: Dimensions.iconSizeMedium,child: Image.asset(
              Images.customerDestinationIcon,
              color: Theme.of(context).textTheme.bodyMedium?.color?.withValues(alpha: 0.7),
            )),
          ]),
        ),

        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          ConstrainedBox(constraints: const BoxConstraints(minHeight: 40), child: Text(
            pickupAddress,
            style: textRegular.copyWith(color: Theme.of(context).textTheme.bodyMedium?.color?.withValues(alpha: 0.7)),
            maxLines: 2,overflow: TextOverflow.ellipsis,
          )),
          const SizedBox(height: Dimensions.paddingSizeExtraSmall),

          if(extraOne != null && extraOne!.isNotEmpty)
            Padding(
              padding: const EdgeInsetsDirectional.only(start: Dimensions.paddingSizeSmall),
              child: Text(extraOne!, style: textRegular.copyWith(
                color: Theme.of(context).textTheme.bodyMedium?.color?.withValues(alpha: 0.7),
                fontSize: Dimensions.fontSizeSmall,
              ), maxLines: 1, overflow: TextOverflow.ellipsis),
            ),

          if((extraOne != null && extraOne!.isNotEmpty) || (extraTwo != null && extraTwo!.isNotEmpty))
            const Padding(
              padding: EdgeInsetsDirectional.only(start: Dimensions.paddingSizeExtraSmall),
              child: SizedBox(
                height:20 ,width: 10,
                child: DividerWidget(height: 2,dashWidth: 1,axis: Axis.vertical),
              ),
            ),

          if(extraTwo != null && extraTwo!.isNotEmpty)
            Padding(
              padding: const EdgeInsetsDirectional.only(start: Dimensions.paddingSizeSmall),
              child: Text(extraTwo!, style: textRegular.copyWith(
                color: Theme.of(context).textTheme.bodyMedium?.color?.withValues(alpha: 0.7),
                fontSize: Dimensions.fontSizeSmall,
              ), maxLines: 1, overflow: TextOverflow.ellipsis),
            ),

          if(extraOne != null || extraTwo != null)
            const SizedBox(height: Dimensions.paddingSizeSmall),

          Padding(
            padding: EdgeInsets.only(
              top: Dimensions.paddingSizeSmall,
            ),
            child: Text(destinationAddress,  style: textRegular.copyWith(color: Theme.of(context).textTheme.bodyMedium?.color?.withValues(alpha: 0.7)), maxLines: 2, overflow: TextOverflow.ellipsis),
          ),

          if(entrance != null && entrance!.isNotEmpty)
            Divider(color: Theme.of(context).hintColor),

          if(entrance != null && entrance!.isNotEmpty)
            Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
              SizedBox(height: 25, child: Image.asset(Images.curvedArrow, matchTextDirection: true)),
              const SizedBox(width: Dimensions.paddingSizeSmall),

              Expanded(child: Container(
                transform: Matrix4.translationValues(0, 10, 0),
                child: Text(entrance!, style: textRegular.copyWith(
                  color: Theme.of(context).textTheme.bodyMedium?.color?.withValues(alpha: 0.7),
                  fontSize: Dimensions.fontSizeDefault,
                ), maxLines: 2, overflow: TextOverflow.ellipsis),
              )),
            ]),
        ])),
      ]);
    });
  }
}
