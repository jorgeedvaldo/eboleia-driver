import 'package:material_ui/material_ui.dart';
import 'package:get/get.dart';
import 'package:ride_sharing_user_app/common_widgets/swipable_button/slider_buttion_widget.dar.dart';
import 'package:ride_sharing_user_app/localization/localization_controller.dart';
import 'package:ride_sharing_user_app/util/dimensions.dart';

/// Centralized "slide to confirm" action button used across the ride/trip flow
/// (start for pickup, start trip, complete, cancel, parcel returned, etc).
///
/// Every call site only needs to supply the label, the accent [color] and the
/// [onSlideComplete] action - the shared look (translucent track, circular
/// arrow thumb, no shimmer, RTL-aware arrow direction) lives here so it never
/// has to be duplicated again.
class RideSliderButton extends StatelessWidget {
  final String text;
  final Color color;
  final VoidCallback onSlideComplete;
  final TextStyle? textStyle;
  final Color? iconColor;
  final Color? thumbColor;
  final double width;
  final double height;
  final double buttonSize;
  final double radius;
  final double dismissThresholds;

  const RideSliderButton({
    super.key,
    required this.text,
    required this.color,
    required this.onSlideComplete,
    this.textStyle,
    this.iconColor,
    this.thumbColor,
    this.width = 1170,
    this.height = Dimensions.driverActionButtonHeight,
    this.buttonSize = Dimensions.minTapTarget,
    this.radius = 26,
    this.dismissThresholds = 0.5,
  });

  @override
  Widget build(BuildContext context) {
    final bool isLtr = Get.find<LocalizationController>().isLtr;

    return SliderButton(
      action: onSlideComplete,
      // Kept clear of the thumb and on one line, so a long label or a large system font never spills out.
      label: Padding(
        padding: EdgeInsets.symmetric(horizontal: buttonSize),
        child: Text(
          text, maxLines: 1, overflow: TextOverflow.ellipsis, textAlign: TextAlign.center,
          style: textStyle ?? TextStyle(color: color, fontSize: Dimensions.fontSizeLarge),
        ),
      ),
      dismissThresholds: dismissThresholds,
      dismissible: false,
      shimmer: false,
      width: width,
      height: height,
      buttonSize: buttonSize,
      radius: radius,
      isLtr: isLtr,
      boxShadow: const BoxShadow(blurRadius: 0),
      buttonColor: Colors.transparent,
      backgroundColor: color.withValues(alpha: 0.15),
      baseColor: color,
      icon: Center(
        child: Container(
          width: buttonSize - 4,
          height: buttonSize - 4,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: thumbColor ?? Theme.of(context).cardColor,
          ),
          child: Center(
            child: Icon(
              isLtr ? Icons.arrow_forward_ios_rounded : Icons.keyboard_arrow_left,
              color: iconColor ?? Colors.grey,
              size: Dimensions.paddingSizeLarge,
            ),
          ),
        ),
      ),
    );
  }
}
