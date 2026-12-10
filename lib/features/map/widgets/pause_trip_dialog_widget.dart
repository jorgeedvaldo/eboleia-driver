import 'package:material_ui/material_ui.dart';
import 'package:get/get.dart';
import 'package:ride_sharing_user_app/common_widgets/button_widget.dart';
import 'package:ride_sharing_user_app/util/dimensions.dart';
import 'package:ride_sharing_user_app/util/styles.dart';
import 'package:ride_sharing_user_app/common_widgets/icon_tap_target_widget.dart';

class PauseTripDialogWidget extends StatelessWidget {
  final VoidCallback onYesPressed;
  const PauseTripDialogWidget({super.key, required this.onYesPressed});

  @override
  Widget build(BuildContext context) {
    return Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: Dimensions.paddingSizeLarge),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(Dimensions.radiusLarge)),
      surfaceTintColor: Theme.of(context).cardColor,
      backgroundColor: Theme.of(context).cardColor,
      child: Padding(
        padding: const EdgeInsets.all(Dimensions.paddingSizeLarge),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Align(
            alignment: AlignmentDirectional.topEnd,
            child: IconTapTargetWidget(
              label: 'close'.tr,
              onTap: () => Get.back(),
              child: Container(
                padding: const EdgeInsets.all(Dimensions.paddingSizeExtraSmall),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Theme.of(context).hintColor.withValues(alpha: 0.12),
                ),
                child: Icon(Icons.close_rounded, size: Dimensions.iconSizeMedium, color: Theme.of(context).hintColor),
              ),
            ),
          ),
          const SizedBox(height: Dimensions.paddingSizeSmall),

          Container(
            width: 60, height: 60,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Theme.of(context).colorScheme.surfaceContainer,
            ),
            child: Icon(Icons.pause_rounded, color: Colors.white, size: Dimensions.iconSizeExtraLarge),
          ),
          const SizedBox(height: Dimensions.paddingSizeDefault),

          Text('want_to_pause_this_trip'.tr,
            textAlign: TextAlign.center,
            style: textBold.copyWith(fontSize: Dimensions.fontSizeLarge),
          ),
          const SizedBox(height: Dimensions.paddingSizeSmall),

          Text('the_trip_will_be_temporarily_paused'.tr,
            textAlign: TextAlign.center,
            style: textRegular.copyWith(
              fontSize: Dimensions.fontSizeSmall,
              color: Theme.of(context).textTheme.bodyMedium?.color?.withValues(alpha: 0.7),
            ),
          ),
          const SizedBox(height: Dimensions.paddingSizeLarge),

          Row(children: [
            Expanded(child: ButtonWidget(
              buttonText: 'no'.tr,
              backgroundColor: Theme.of(context).hintColor.withValues(alpha: 0.15),
              textColor: Theme.of(context).textTheme.bodyMedium?.color,
              radius: Dimensions.radiusExtraLarge,
              onPressed: () => Get.back(),
            )),
            const SizedBox(width: Dimensions.paddingSizeSmall),

            Expanded(child: ButtonWidget(
              buttonText: 'yes'.tr,
              radius: Dimensions.radiusExtraLarge,
              onPressed: () {
                Get.back();
                onYesPressed();
              },
            )),
          ]),
        ]),
      ),
    );
  }
}
