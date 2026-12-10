import 'package:material_ui/material_ui.dart';
import 'package:ride_sharing_user_app/util/dimensions.dart';
import 'package:ride_sharing_user_app/util/styles.dart';

class CustomIconCardWidget extends StatefulWidget {
  final String icon;
  final String title;
  final Color? iconColor;
  final Color? backGroundColor;
  final Function()? onTap;
  /// Read out by screen readers; defaults to [title] (needed when the card has no title).
  final String? semanticLabel;
  const CustomIconCardWidget({
    super.key, required this.icon, this.onTap, required this.title,
    this.iconColor,this.backGroundColor, this.semanticLabel,
  });

  @override
  State<CustomIconCardWidget> createState() => _CustomIconCardWidgetState();
}

class _CustomIconCardWidgetState extends State<CustomIconCardWidget> with SingleTickerProviderStateMixin{

  @override
  Widget build(BuildContext context) {
    return Semantics(button: true, label: widget.semanticLabel ?? widget.title, excludeSemantics: true, onTap: widget.onTap, child: GestureDetector(
      onTap: widget.onTap,
      child: Column(children: [
        Padding(
          padding: const EdgeInsets.all(Dimensions.paddingSizeSmall),
          child: Container(
            decoration: BoxDecoration(
              border: Border.all(width: .25, color: Theme.of(context).cardColor),
              borderRadius: BorderRadius.circular(100),
              color: widget.backGroundColor ?? Theme.of(context).cardColor
            ),
            child: Padding(
              padding: const EdgeInsets.all(Dimensions.paddingSizeSmall),
              child: SizedBox(
                width: Dimensions.iconSizeLarge,
                child: Image.asset(widget.icon, color: widget.iconColor),
              ),
            ),
          ),
        ),

        Text(widget.title, style: textRegular, textAlign: TextAlign.center, maxLines: 2, overflow: TextOverflow.ellipsis),
      ]),
    ));
  }

}