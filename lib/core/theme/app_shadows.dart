import 'package:material_ui/material_ui.dart';

/// Flat design: shadows are subtle and only used to separate floating
/// surfaces (cards over the map, bottom sheets, the bottom bar).
class AppShadows {
  AppShadows._();

  static const List<BoxShadow> none = [];

  static const List<BoxShadow> card = [
    BoxShadow(color: Color(0x14111111), blurRadius: 12, offset: Offset(0, 2)),
  ];

  static const List<BoxShadow> floating = [
    BoxShadow(color: Color(0x1F111111), blurRadius: 20, offset: Offset(0, 6)),
  ];

  static const List<BoxShadow> bottomBar = [
    BoxShadow(color: Color(0x14111111), blurRadius: 16, offset: Offset(0, -2)),
  ];
}
