import 'package:material_ui/material_ui.dart';

/// Montserrat type scale of eBoleia Motorista.
///
/// Styles carry no colour so they adapt to light/dark themes; add one with
/// `copyWith(color: ...)` or read them from `Theme.of(context).textTheme`.
class AppTypography {
  AppTypography._();

  static const String fontFamily = 'Montserrat';

  static const TextStyle display =
      TextStyle(fontFamily: fontFamily, fontWeight: FontWeight.w700, fontSize: 32, height: 1.2);
  static const TextStyle heading1 =
      TextStyle(fontFamily: fontFamily, fontWeight: FontWeight.w700, fontSize: 28, height: 1.25);
  static const TextStyle heading2 =
      TextStyle(fontFamily: fontFamily, fontWeight: FontWeight.w700, fontSize: 24, height: 1.25);
  static const TextStyle heading3 =
      TextStyle(fontFamily: fontFamily, fontWeight: FontWeight.w600, fontSize: 20, height: 1.3);
  static const TextStyle subtitle =
      TextStyle(fontFamily: fontFamily, fontWeight: FontWeight.w600, fontSize: 18, height: 1.3);
  static const TextStyle bodyLarge =
      TextStyle(fontFamily: fontFamily, fontWeight: FontWeight.w500, fontSize: 16, height: 1.4);
  static const TextStyle bodyRegular =
      TextStyle(fontFamily: fontFamily, fontWeight: FontWeight.w400, fontSize: 14, height: 1.4);
  static const TextStyle caption =
      TextStyle(fontFamily: fontFamily, fontWeight: FontWeight.w400, fontSize: 12, height: 1.35);
  static const TextStyle button =
      TextStyle(fontFamily: fontFamily, fontWeight: FontWeight.w600, fontSize: 16, height: 1.2);

  /// Figures that a driver reads at a glance: fares, earnings, balances.
  /// Tabular figures keep digits aligned while values update.
  static const TextStyle moneyLarge = TextStyle(
    fontFamily: fontFamily,
    fontWeight: FontWeight.w700,
    fontSize: 28,
    height: 1.15,
    fontFeatures: [FontFeature.tabularFigures()],
  );
  static const TextStyle money = TextStyle(
    fontFamily: fontFamily,
    fontWeight: FontWeight.w700,
    fontSize: 20,
    height: 1.2,
    fontFeatures: [FontFeature.tabularFigures()],
  );

  /// Distances and trip times (km, min).
  static const TextStyle metric = TextStyle(
    fontFamily: fontFamily,
    fontWeight: FontWeight.w600,
    fontSize: 16,
    height: 1.2,
    fontFeatures: [FontFeature.tabularFigures()],
  );

  static TextTheme textTheme(Color primaryText, Color secondaryText) => TextTheme(
        displayLarge: display.copyWith(color: primaryText),
        displayMedium: heading1.copyWith(color: primaryText),
        displaySmall: heading2.copyWith(color: primaryText),
        headlineLarge: heading1.copyWith(color: primaryText),
        headlineMedium: heading2.copyWith(color: primaryText),
        headlineSmall: heading3.copyWith(color: primaryText),
        titleLarge: heading3.copyWith(color: primaryText),
        titleMedium: subtitle.copyWith(color: primaryText),
        titleSmall: bodyLarge.copyWith(color: primaryText),
        bodyLarge: bodyLarge.copyWith(color: primaryText),
        bodyMedium: bodyRegular.copyWith(color: primaryText),
        bodySmall: caption.copyWith(color: secondaryText),
        labelLarge: button.copyWith(color: primaryText),
        labelMedium: caption.copyWith(color: primaryText, fontWeight: FontWeight.w500),
        labelSmall: caption.copyWith(color: secondaryText, fontSize: 11),
      );
}
