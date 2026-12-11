import 'package:ride_sharing_user_app/core/theme/app_radius.dart';
import 'package:ride_sharing_user_app/core/theme/app_spacing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:ride_sharing_user_app/util/dimensions.dart';
import 'package:ride_sharing_user_app/util/styles.dart';

class ButtonWidget extends StatelessWidget {
  final Function()? onPressed;
  final String buttonText;
  final bool transparent;
  final EdgeInsets margin;
  final double height;
  final double width;
  final double? fontSize;
  final double radius;
  final IconData? icon;
  final bool showBorder;
  final double borderWidth;
  final Color? borderColor;
  final Color? textColor;
  final Color? backgroundColor;
  final bool isLoading;
  const ButtonWidget({
    super.key, this.onPressed, required this.buttonText, this.transparent = false, this.margin = EdgeInsets.zero,
    this.width = Dimensions.webMaxWidth, this.height = AppSpacing.buttonHeight, this.fontSize, this.radius = AppRadius.button, this.icon,this.showBorder = false,this.borderWidth=1,
    this.borderColor, this.textColor, this.backgroundColor, this.isLoading = false,
  });

  @override
  Widget build(BuildContext context) {
    // Design-system button: orange primary, grey when disabled, radius 12, height 52.
    final ButtonStyle flatButtonStyle = TextButton.styleFrom(
      backgroundColor:
      backgroundColor ?? (onPressed == null ? Theme.of(context).disabledColor : transparent ? Colors.transparent : Theme.of(context).primaryColor),
      // Never shorter than the 48 dp touch target, whatever height a caller asks for.
      minimumSize: Size(width, height < Dimensions.minTapTarget ? Dimensions.minTapTarget : height),
      padding: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radius),
          side: showBorder?BorderSide(color: borderColor ?? Theme.of(context).primaryColor,width: borderWidth):const BorderSide(color: Colors.transparent)
      ),

    );

    return Center(child: SizedBox(width: width, child: Padding(
      padding: margin,
      child: TextButton(
        onPressed: isLoading ? null : onPressed,
        style: flatButtonStyle,
        child: isLoading ?
        SizedBox(
          height: 20, width: 20,
          child: CircularProgressIndicator(
            strokeWidth: 2,
            color: textColor ?? (transparent ? Theme.of(context).primaryColor : Colors.white),
          ),
        ) :
        Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          icon != null ?
          Padding(
            padding: const EdgeInsetsDirectional.only(end: Dimensions.paddingSizeExtraSmall),
            child: Icon(icon, size: 20, color: textColor ?? (transparent ? Theme.of(context).primaryColor : Colors.white)),
          ) :
          const SizedBox(),

          Flexible(
            child: Text(
              buttonText, textAlign: TextAlign.center,
              style: textSemiBold.copyWith(
                color: textColor ?? (transparent ? Theme.of(context).primaryColor : Colors.white),
                fontSize: fontSize ?? Dimensions.fontSizeLarge,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ),
        ]),
      ),
    )));
  }
}