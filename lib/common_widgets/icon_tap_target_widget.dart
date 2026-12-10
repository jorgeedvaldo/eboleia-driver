import 'package:material_ui/material_ui.dart';
import 'package:ride_sharing_user_app/util/dimensions.dart';

/// An icon-only tap target.
///
/// The icon keeps its look, but the touch area is at least [minSize] square
/// (48 dp by default), long-press shows [label] as a tooltip, and screen
/// readers announce [label] as a button.
class IconTapTargetWidget extends StatelessWidget {
  final String label;
  final VoidCallback? onTap;
  final Widget child;
  final double minSize;

  const IconTapTargetWidget({
    super.key,
    required this.label,
    required this.onTap,
    required this.child,
    this.minSize = Dimensions.minTapTarget,
  });

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: label,
      excludeFromSemantics: true,
      child: Semantics(
        button: true,
        enabled: onTap != null,
        label: label,
        onTap: onTap,
        excludeSemantics: true,
        child: InkResponse(
          onTap: onTap,
          radius: minSize / 2,
          highlightColor: Colors.transparent,
          child: ConstrainedBox(
            constraints: BoxConstraints(minWidth: minSize, minHeight: minSize),
            child: Center(widthFactor: 1, heightFactor: 1, child: child),
          ),
        ),
      ),
    );
  }
}
