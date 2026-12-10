import 'package:material_ui/material_ui.dart';
import 'package:ride_sharing_user_app/core/theme/app_colors.dart';
import 'package:ride_sharing_user_app/core/theme/app_radius.dart';
import 'package:ride_sharing_user_app/core/theme/app_spacing.dart';
import 'package:ride_sharing_user_app/core/theme/app_typography.dart';
import 'package:ride_sharing_user_app/theme/custom_theme_colors.dart';

/// Builds the light and dark [ThemeData] of eBoleia Motorista from the
/// design tokens. `lib/theme/light_theme.dart` and `dark_theme.dart` expose
/// these to the rest of the app under their historical names.
///
/// The legacy screens read many `colorScheme` roles with a fixed meaning
/// (e.g. `surfaceContainer` is the "info" blue, `surfaceTint` the "success"
/// green, `primaryContainer` the "warning" amber). Those meanings are kept and
/// mapped to the new palette so every colour keeps its function.
class AppTheme {
  AppTheme._();

  static ThemeData get light => _build(
        brightness: Brightness.light,
        background: AppColors.background,
        surface: AppColors.surface,
        surfaceSecondary: AppColors.backgroundSecondary,
        text: AppColors.textPrimary,
        textSecondary: AppColors.textSecondary,
        border: AppColors.border,
        primarySoft: AppColors.primarySoft,
        customColors: CustomThemeColors.light(),
      );

  static ThemeData get dark => _build(
        brightness: Brightness.dark,
        background: AppColors.darkBackground,
        surface: AppColors.darkSurface,
        surfaceSecondary: AppColors.darkSurfaceHigh,
        text: AppColors.darkTextPrimary,
        textSecondary: AppColors.darkTextSecondary,
        border: AppColors.darkBorder,
        primarySoft: AppColors.darkPrimarySoft,
        customColors: CustomThemeColors.dark(),
      );

  static ThemeData _build({
    required Brightness brightness,
    required Color background,
    required Color surface,
    required Color surfaceSecondary,
    required Color text,
    required Color textSecondary,
    required Color border,
    required Color primarySoft,
    required CustomThemeColors customColors,
  }) {
    final bool isDark = brightness == Brightness.dark;
    final TextTheme textTheme = AppTypography.textTheme(text, textSecondary);

    final ColorScheme scheme = (isDark ? const ColorScheme.dark() : const ColorScheme.light()).copyWith(
      // "Soft primary": selected chips, message bubbles, tinted cards.
      primary: primarySoft,
      onPrimary: AppColors.primary,
      primaryContainer: AppColors.warning,
      onPrimaryContainer: primarySoft,
      secondary: AppColors.primaryDark,
      onSecondary: AppColors.onPrimary,
      secondaryContainer: AppColors.error,
      onSecondaryContainer: AppColors.disabled,
      tertiary: AppColors.success,
      onTertiary: border,
      tertiaryContainer: AppColors.warning,
      onTertiaryContainer: isDark ? const Color(0xFFBDBDBD) : const Color(0xFF424242),
      error: AppColors.error,
      onError: AppColors.white,
      errorContainer: surfaceSecondary,
      onErrorContainer: isDark ? const Color(0xFF4A3A10) : AppColors.warningSoft,
      surface: surfaceSecondary,
      onSurface: text,
      surfaceTint: AppColors.success,
      surfaceContainer: AppColors.info,
      outline: border,
      shadow: isDark ? AppColors.darkSurfaceHigh : const Color(0xFFFFE2C4),
      secondaryFixedDim: textSecondary,
    );

    final OutlineInputBorder fieldBorder = OutlineInputBorder(
      borderRadius: AppRadius.fieldRadius,
      borderSide: BorderSide(color: border),
    );

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      fontFamily: AppTypography.fontFamily,
      primaryColor: AppColors.primary,
      primaryColorDark: AppColors.primaryDark,
      primaryColorLight: isDark ? AppColors.primary : primarySoft,
      scaffoldBackgroundColor: background,
      canvasColor: background,
      cardColor: surface,
      dividerColor: border,
      disabledColor: AppColors.disabled,
      hintColor: textSecondary,
      highlightColor: AppColors.primary.withValues(alpha: 0.08),
      splashColor: AppColors.primary.withValues(alpha: 0.12),
      hoverColor: AppColors.primary.withValues(alpha: 0.06),
      secondaryHeaderColor: primarySoft,
      colorScheme: scheme,
      textTheme: textTheme,
      extensions: <ThemeExtension<dynamic>>[customColors],
      appBarTheme: AppBarTheme(
        backgroundColor: background,
        foregroundColor: text,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: AppTypography.subtitle.copyWith(color: text),
        iconTheme: IconThemeData(color: text),
      ),
      iconTheme: IconThemeData(color: text, size: AppSpacing.iconDefault),
      textButtonTheme: TextButtonThemeData(
          style: TextButton.styleFrom(
        foregroundColor: AppColors.primary,
        textStyle: AppTypography.button,
        shape: const RoundedRectangleBorder(borderRadius: AppRadius.buttonRadius),
      )),
      elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
        backgroundColor: AppColors.primary,
        foregroundColor: AppColors.onPrimary,
        disabledBackgroundColor: AppColors.disabled,
        disabledForegroundColor: AppColors.white,
        elevation: 0,
        minimumSize: const Size(AppSpacing.minTapTarget, AppSpacing.buttonHeight),
        textStyle: AppTypography.button,
        shape: const RoundedRectangleBorder(borderRadius: AppRadius.buttonRadius),
      )),
      outlinedButtonTheme: OutlinedButtonThemeData(
          style: OutlinedButton.styleFrom(
        foregroundColor: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
        side: const BorderSide(color: AppColors.primary, width: 1.5),
        minimumSize: const Size(AppSpacing.minTapTarget, AppSpacing.buttonHeight),
        textStyle: AppTypography.button,
        shape: const RoundedRectangleBorder(borderRadius: AppRadius.buttonRadius),
      )),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: surface,
        contentPadding: const EdgeInsets.symmetric(horizontal: AppSpacing.md, vertical: AppSpacing.md),
        hintStyle: AppTypography.bodyRegular.copyWith(color: textSecondary),
        labelStyle: AppTypography.bodyRegular.copyWith(color: textSecondary),
        floatingLabelStyle: AppTypography.bodyRegular.copyWith(color: AppColors.primary),
        errorStyle: AppTypography.caption.copyWith(color: AppColors.error),
        border: fieldBorder,
        enabledBorder: fieldBorder,
        disabledBorder: fieldBorder,
        focusedBorder: fieldBorder.copyWith(borderSide: const BorderSide(color: AppColors.primary, width: 1.5)),
        errorBorder: fieldBorder.copyWith(borderSide: const BorderSide(color: AppColors.error)),
        focusedErrorBorder: fieldBorder.copyWith(borderSide: const BorderSide(color: AppColors.error, width: 1.5)),
      ),
      cardTheme: CardThemeData(
        color: surface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(borderRadius: AppRadius.cardRadius, side: BorderSide(color: border)),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: surface,
        surfaceTintColor: Colors.transparent,
        modalBackgroundColor: surface,
        showDragHandle: false,
        shape: const RoundedRectangleBorder(borderRadius: AppRadius.modalTopRadius),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: surface,
        surfaceTintColor: Colors.transparent,
        shape: const RoundedRectangleBorder(borderRadius: AppRadius.modalRadius),
        titleTextStyle: AppTypography.heading3.copyWith(color: text),
        contentTextStyle: AppTypography.bodyRegular.copyWith(color: text),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppColors.secondary,
        contentTextStyle: AppTypography.bodyRegular.copyWith(color: AppColors.white),
        shape: const RoundedRectangleBorder(borderRadius: AppRadius.buttonRadius),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((states) => AppColors.white),
        trackColor: WidgetStateProperty.resolveWith(
            (states) => states.contains(WidgetState.selected) ? AppColors.primary : AppColors.disabled),
        trackOutlineColor: WidgetStateProperty.all(Colors.transparent),
      ),
      checkboxTheme: CheckboxThemeData(
        fillColor: WidgetStateProperty.resolveWith(
            (states) => states.contains(WidgetState.selected) ? AppColors.primary : Colors.transparent),
        checkColor: WidgetStateProperty.all(AppColors.white),
        side: BorderSide(color: textSecondary, width: 1.5),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.xs)),
      ),
      radioTheme: RadioThemeData(
        fillColor: WidgetStateProperty.resolveWith(
            (states) => states.contains(WidgetState.selected) ? AppColors.primary : textSecondary),
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: AppColors.primary,
        linearTrackColor: primarySoft,
        circularTrackColor: primarySoft,
      ),
      floatingActionButtonTheme: const FloatingActionButtonThemeData(
        backgroundColor: AppColors.primary,
        foregroundColor: AppColors.onPrimary,
        elevation: 2,
      ),
      tabBarTheme: TabBarThemeData(
        labelColor: AppColors.primary,
        unselectedLabelColor: textSecondary,
        indicatorColor: AppColors.primary,
        labelStyle: AppTypography.bodyLarge.copyWith(fontWeight: FontWeight.w600),
        unselectedLabelStyle: AppTypography.bodyLarge,
      ),
      chipTheme: ChipThemeData(
        backgroundColor: surfaceSecondary,
        selectedColor: primarySoft,
        labelStyle: AppTypography.caption.copyWith(color: text, fontWeight: FontWeight.w500),
        side: BorderSide(color: border),
        shape: const StadiumBorder(),
      ),
      dividerTheme: DividerThemeData(color: border, thickness: 1, space: 1),
      textSelectionTheme: TextSelectionThemeData(
        cursorColor: AppColors.primary,
        selectionColor: AppColors.primary.withValues(alpha: 0.25),
        selectionHandleColor: AppColors.primary,
      ),
    );
  }
}
