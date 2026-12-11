import 'package:material_ui/material_ui.dart';
import 'package:ride_sharing_user_app/core/theme/app_colors.dart';
import 'package:ride_sharing_user_app/core/theme/app_radius.dart';
import 'package:ride_sharing_user_app/core/theme/app_spacing.dart';
import 'package:ride_sharing_user_app/core/theme/app_typography.dart';
import 'package:ride_sharing_user_app/core/widgets/app_icon.dart';

enum AppButtonVariant {
  /// Orange background: the main action of a screen.
  primary,

  /// Black background, white text.
  secondary,

  /// Transparent with an orange (or [AppButton.outlineColor]) border.
  outline,

  /// Green: positive actions (accept, complete, go online).
  success,

  /// Red: destructive actions (decline, cancel, delete).
  destructive,

  /// Text only.
  text,
}

/// Button of the eBoleia Motorista design system.
///
/// Height 52-56, radius 12, Montserrat SemiBold 16. A null [onPressed]
/// renders the disabled (grey) state; [isLoading] shows an inline progress
/// indicator and ignores taps.
class AppButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final AppButtonVariant variant;
  final bool isLoading;
  final String? icon;
  final IconData? iconData;
  final bool expanded;
  final double height;
  final Color? outlineColor;

  const AppButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.variant = AppButtonVariant.primary,
    this.isLoading = false,
    this.icon,
    this.iconData,
    this.expanded = true,
    this.height = AppSpacing.buttonHeight,
    this.outlineColor,
  });

  const AppButton.secondary(
      {super.key,
      required this.label,
      required this.onPressed,
      this.isLoading = false,
      this.icon,
      this.iconData,
      this.expanded = true,
      this.height = AppSpacing.buttonHeight})
      : variant = AppButtonVariant.secondary,
        outlineColor = null;

  const AppButton.outline(
      {super.key,
      required this.label,
      required this.onPressed,
      this.isLoading = false,
      this.icon,
      this.iconData,
      this.expanded = true,
      this.height = AppSpacing.buttonHeight,
      this.outlineColor})
      : variant = AppButtonVariant.outline;

  const AppButton.success(
      {super.key,
      required this.label,
      required this.onPressed,
      this.isLoading = false,
      this.icon,
      this.iconData,
      this.expanded = true,
      this.height = AppSpacing.buttonHeight})
      : variant = AppButtonVariant.success,
        outlineColor = null;

  const AppButton.destructive(
      {super.key,
      required this.label,
      required this.onPressed,
      this.isLoading = false,
      this.icon,
      this.iconData,
      this.expanded = true,
      this.height = AppSpacing.buttonHeight})
      : variant = AppButtonVariant.destructive,
        outlineColor = null;

  ({Color background, Color foreground, BorderSide side}) _colors(BuildContext context) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final Color text = isDark ? AppColors.darkTextPrimary : AppColors.textPrimary;
    if (onPressed == null && !isLoading) {
      return (
        background: variant == AppButtonVariant.text ? Colors.transparent : AppColors.disabled,
        foreground: AppColors.white,
        side: BorderSide.none
      );
    }
    switch (variant) {
      case AppButtonVariant.primary:
        return (background: AppColors.primary, foreground: AppColors.onPrimary, side: BorderSide.none);
      case AppButtonVariant.secondary:
        return (
          background: isDark ? AppColors.white : AppColors.secondary,
          foreground: isDark ? AppColors.black : AppColors.white,
          side: BorderSide.none
        );
      case AppButtonVariant.outline:
        return (
          background: Colors.transparent,
          foreground: text,
          side: BorderSide(color: outlineColor ?? AppColors.primary, width: 1.5)
        );
      case AppButtonVariant.success:
        return (background: AppColors.success, foreground: AppColors.white, side: BorderSide.none);
      case AppButtonVariant.destructive:
        return (background: AppColors.error, foreground: AppColors.white, side: BorderSide.none);
      case AppButtonVariant.text:
        return (background: Colors.transparent, foreground: AppColors.primary, side: BorderSide.none);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = _colors(context);
    final Widget child = isLoading
        ? SizedBox.square(
            dimension: 22,
            child: CircularProgressIndicator(strokeWidth: 2.4, color: colors.foreground),
          )
        : Row(mainAxisSize: MainAxisSize.min, mainAxisAlignment: MainAxisAlignment.center, children: [
            if (icon != null) ...[
              AppIcon(icon!, color: colors.foreground, size: AppIconSize.small),
              const SizedBox(width: AppSpacing.xs),
            ] else if (iconData != null) ...[
              Icon(iconData, color: colors.foreground, size: 20),
              const SizedBox(width: AppSpacing.xs),
            ],
            Flexible(
                child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: AppTypography.button.copyWith(color: colors.foreground),
            )),
          ]);

    final Widget button = Semantics(
      button: true,
      enabled: onPressed != null && !isLoading,
      child: Material(
        color: colors.background,
        shape: RoundedRectangleBorder(borderRadius: AppRadius.buttonRadius, side: colors.side),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: isLoading ? null : onPressed,
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: height < AppSpacing.minTapTarget ? AppSpacing.minTapTarget : height),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
              child: Center(widthFactor: 1, child: child),
            ),
          ),
        ),
      ),
    );

    return expanded ? SizedBox(width: double.infinity, child: button) : button;
  }
}
