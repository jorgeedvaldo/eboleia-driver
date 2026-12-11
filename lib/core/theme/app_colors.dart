import 'package:material_ui/material_ui.dart';

/// Official eBoleia Motorista palette.
///
/// The single source of truth for colour. Screens should read colours through
/// `Theme.of(context)` (which is built from these values in [AppTheme]) and only
/// use [AppColors] directly for brand surfaces that must not change with the
/// theme (splash, logo backgrounds) or for semantic states (success, error...).
class AppColors {
  AppColors._();

  // Brand
  static const Color primary = Color(0xFFFF7900);
  static const Color primaryDark = Color(0xFFE65100);
  static const Color primarySoft = Color(0xFFFFF0E0);
  static const Color secondary = Color(0xFF111111);

  // Surfaces
  static const Color background = Color(0xFFFFFFFF);
  static const Color backgroundSecondary = Color(0xFFF5F5F5);
  static const Color surface = Color(0xFFFFFFFF);

  // Text & lines
  static const Color textPrimary = Color(0xFF111111);
  static const Color textSecondary = Color(0xFF757575);
  static const Color border = Color(0xFFE0E0E0);
  static const Color disabled = Color(0xFFBDBDBD);

  // Semantic states
  static const Color success = Color(0xFF28A745);
  static const Color error = Color(0xFFE53935);
  static const Color warning = Color(0xFFFFB300);
  static const Color info = Color(0xFF2196F3);

  // Soft backgrounds for the semantic states (cards, badges).
  static const Color successSoft = Color(0xFFE8F6EC);
  static const Color errorSoft = Color(0xFFFDECEC);
  static const Color warningSoft = Color(0xFFFFF6E0);
  static const Color infoSoft = Color(0xFFE6F3FE);

  /// Text/icons placed on [primary]. White matches the brand references;
  /// keep it for bold/large text (buttons, headers).
  static const Color onPrimary = Color(0xFFFFFFFF);
  static const Color white = Color(0xFFFFFFFF);
  static const Color black = Color(0xFF111111);

  // Dark theme
  static const Color darkBackground = Color(0xFF121212);
  static const Color darkSurface = Color(0xFF1E1E1E);
  static const Color darkSurfaceHigh = Color(0xFF2A2A2A);
  static const Color darkTextPrimary = Color(0xFFF5F5F5);
  static const Color darkTextSecondary = Color(0xFFA6A6A6);
  static const Color darkBorder = Color(0xFF3A3A3A);
  static const Color darkPrimarySoft = Color(0xFF3A2410);
}
