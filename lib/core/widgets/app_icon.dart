import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';
import 'package:ride_sharing_user_app/core/theme/app_colors.dart';
import 'package:ride_sharing_user_app/core/theme/app_spacing.dart';

/// Colour variants of the eBoleia Motorista icon set.
enum AppIconVariant {
  /// Follows the theme text colour (black in light mode, white in dark mode).
  adaptive,
  black,
  white,
  orange,
  muted,
  success,
  error,
}

/// Standard icon sizes.
enum AppIconSize {
  small(AppSpacing.iconSmall),
  regular(AppSpacing.iconDefault),
  large(AppSpacing.iconLarge);

  const AppIconSize(this.value);
  final double value;
}

/// Renders an SVG icon of the eBoleia Motorista set (see `AppIcons`) with a
/// consistent size and colour.
///
/// ```dart
/// AppIcon(AppIcons.wallet, variant: AppIconVariant.orange)
/// AppIcon(AppIcons.car, size: AppIconSize.large, color: Colors.white)
/// ```
class AppIcon extends StatelessWidget {
  final String asset;
  final AppIconVariant variant;
  final AppIconSize size;

  /// Overrides [variant] with an explicit colour.
  final Color? color;

  /// Overrides [size] with an explicit dimension.
  final double? dimension;

  /// Read by screen readers; leave null for decorative icons.
  final String? semanticLabel;

  const AppIcon(
    this.asset, {
    super.key,
    this.variant = AppIconVariant.adaptive,
    this.size = AppIconSize.regular,
    this.color,
    this.dimension,
    this.semanticLabel,
  });

  static Color resolve(BuildContext context, AppIconVariant variant) {
    final ThemeData theme = Theme.of(context);
    switch (variant) {
      case AppIconVariant.adaptive:
        return theme.textTheme.bodyMedium?.color ?? AppColors.textPrimary;
      case AppIconVariant.black:
        return AppColors.black;
      case AppIconVariant.white:
        return AppColors.white;
      case AppIconVariant.orange:
        return AppColors.primary;
      case AppIconVariant.muted:
        return theme.hintColor;
      case AppIconVariant.success:
        return AppColors.success;
      case AppIconVariant.error:
        return AppColors.error;
    }
  }

  @override
  Widget build(BuildContext context) {
    final double side = dimension ?? size.value;
    return SvgPicture.asset(
      asset,
      width: side,
      height: side,
      fit: BoxFit.contain,
      colorFilter: ColorFilter.mode(color ?? resolve(context, variant), BlendMode.srcIn),
      semanticsLabel: semanticLabel,
      excludeFromSemantics: semanticLabel == null,
    );
  }
}
