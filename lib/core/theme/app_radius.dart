import 'package:material_ui/material_ui.dart';

/// Corner radii of the design system.
class AppRadius {
  AppRadius._();

  static const double xs = 4;
  static const double sm = 8;
  static const double button = 12;
  static const double field = 12;
  static const double card = 16;
  static const double modal = 24;
  static const double pill = 100;

  static const BorderRadius buttonRadius = BorderRadius.all(Radius.circular(button));
  static const BorderRadius fieldRadius = BorderRadius.all(Radius.circular(field));
  static const BorderRadius cardRadius = BorderRadius.all(Radius.circular(card));
  static const BorderRadius modalTopRadius = BorderRadius.vertical(top: Radius.circular(modal));
  static const BorderRadius modalRadius = BorderRadius.all(Radius.circular(modal));
}
