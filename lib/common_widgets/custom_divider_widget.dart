import 'package:material_ui/material_ui.dart';

class CustomDivider extends StatelessWidget {
  final double height;
  final double dashWidth;
  /// Defaults to black, or the hint grey in dark mode (black dashes vanish on a dark background).
  final Color? color;
  final Axis axis;
  const CustomDivider({super.key, this.height = 1, this.dashWidth = 5, this.color, this.axis = Axis.horizontal});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final boxWidth = constraints.constrainWidth();
        final dashHeight = height;
        final dashCount = (boxWidth / (2 * dashWidth)).floor();
        return Flex(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          direction: axis,
          children: List.generate(dashCount, (_) {
            return SizedBox(
              width: dashWidth,
              height: dashHeight,
              child: DecoratedBox(
                decoration: BoxDecoration(color: color ?? (Theme.of(context).brightness == Brightness.dark ? Theme.of(context).hintColor : Colors.black)),
              ),
            );
          }),
        );
      },
    );
  }
}