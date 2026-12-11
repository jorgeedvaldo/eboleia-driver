/// Spacing scale (multiples of 4/8). `Dimensions` in `lib/util/dimensions.dart`
/// keeps its historical names but is aligned to this scale.
class AppSpacing {
  AppSpacing._();

  static const double xxs = 4;
  static const double xs = 8;
  static const double sm = 12;
  static const double md = 16;
  static const double lg = 24;
  static const double xl = 32;
  static const double xxl = 48;

  /// Side margins of a screen.
  static const double screenHorizontal = 16;
  static const double screenHorizontalWide = 24;

  static const double buttonHeight = 52;
  static const double fieldHeight = 52;
  static const double minTapTarget = 48;

  static const double iconSmall = 16;
  static const double iconDefault = 24;
  static const double iconLarge = 32;
}
