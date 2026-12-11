import 'package:material_ui/material_ui.dart';
import 'package:ride_sharing_user_app/core/theme/app_colors.dart';
import 'package:ride_sharing_user_app/core/theme/app_radius.dart';
import 'package:ride_sharing_user_app/core/theme/app_shadows.dart';
import 'package:ride_sharing_user_app/core/theme/app_spacing.dart';
import 'package:ride_sharing_user_app/core/theme/app_typography.dart';
import 'package:ride_sharing_user_app/core/widgets/app_icon.dart';

enum AppCardTone {
  /// White surface with a thin border.
  surface,

  /// Soft orange: informative cards and selected states.
  highlight,

  /// Floating surface over the map (with a subtle shadow).
  floating,

  /// Black brand card (balances, earnings summary).
  dark,
}

/// Base card of the design system (radius 16, padding 16).
class AppCard extends StatelessWidget {
  final Widget child;
  final AppCardTone tone;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;

  const AppCard({
    super.key,
    required this.child,
    this.tone = AppCardTone.surface,
    this.padding = const EdgeInsets.all(AppSpacing.md),
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final bool isDark = theme.brightness == Brightness.dark;
    final Color background;
    Border? border;
    List<BoxShadow> shadow = AppShadows.none;
    switch (tone) {
      case AppCardTone.surface:
        background = theme.cardColor;
        border = Border.all(color: theme.dividerColor);
      case AppCardTone.highlight:
        background = isDark ? AppColors.darkPrimarySoft : AppColors.primarySoft;
      case AppCardTone.floating:
        background = theme.cardColor;
        shadow = isDark ? AppShadows.none : AppShadows.floating;
      case AppCardTone.dark:
        // On the dark theme the black card would merge with the background.
        background = isDark ? AppColors.darkSurfaceHigh : AppColors.secondary;
        if (isDark) border = Border.all(color: AppColors.primary.withValues(alpha: 0.35));
    }

    return Container(
      decoration:
          BoxDecoration(color: background, borderRadius: AppRadius.cardRadius, border: border, boxShadow: shadow),
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          borderRadius: AppRadius.cardRadius,
          onTap: onTap,
          child: Padding(padding: padding, child: child),
        ),
      ),
    );
  }
}

/// Compact statistic: icon, label and a value that is easy to read at a glance
/// (trips today, online time, acceptance rate...).
class AppStatCard extends StatelessWidget {
  final String label;
  final String value;
  final String? icon;
  final Color? accent;
  final VoidCallback? onTap;

  const AppStatCard({super.key, required this.label, required this.value, this.icon, this.accent, this.onTap});

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final Color color = accent ?? AppColors.primary;
    return AppCard(
      onTap: onTap,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
        if (icon != null) ...[
          Container(
            padding: const EdgeInsets.all(AppSpacing.xs),
            decoration:
                BoxDecoration(color: color.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(AppRadius.sm)),
            child: AppIcon(icon!, color: color, size: AppIconSize.small),
          ),
          const SizedBox(height: AppSpacing.sm),
        ],
        Text(value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTypography.money.copyWith(color: theme.textTheme.bodyMedium?.color)),
        const SizedBox(height: AppSpacing.xxs),
        Text(label,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: AppTypography.caption.copyWith(color: theme.hintColor)),
      ]),
    );
  }
}

/// Balance / earnings summary: large amount on the brand surface with an
/// optional action (e.g. "Levantar").
class AppBalanceCard extends StatelessWidget {
  final String title;
  final String amount;
  final String? subtitle;
  final Widget? action;
  final String icon;

  const AppBalanceCard({
    super.key,
    required this.title,
    required this.amount,
    this.subtitle,
    this.action,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return AppCard(
      tone: AppCardTone.dark,
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Row(children: [
        Container(
          padding: const EdgeInsets.all(AppSpacing.sm),
          decoration: const BoxDecoration(color: AppColors.primary, shape: BoxShape.circle),
          child: AppIcon(icon, variant: AppIconVariant.white),
        ),
        const SizedBox(width: AppSpacing.md),
        Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
          Text(title, style: AppTypography.caption.copyWith(color: AppColors.white.withValues(alpha: 0.72))),
          const SizedBox(height: AppSpacing.xxs),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: AlignmentDirectional.centerStart,
            child: Text(amount, style: AppTypography.moneyLarge.copyWith(color: AppColors.white)),
          ),
          if (subtitle != null) ...[
            const SizedBox(height: AppSpacing.xxs),
            Text(subtitle!, style: AppTypography.caption.copyWith(color: AppColors.white.withValues(alpha: 0.72))),
          ],
        ])),
        if (action != null) ...[const SizedBox(width: AppSpacing.sm), action!],
      ]),
    );
  }
}

/// Row with an icon, a label and a trailing value or widget, for detail cards
/// (vehicle, passenger, payment method, documents).
class AppInfoRow extends StatelessWidget {
  final String? icon;
  final String label;
  final String? value;
  final Widget? trailing;

  const AppInfoRow({super.key, this.icon, required this.label, this.value, this.trailing});

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
      child: Row(children: [
        if (icon != null) ...[
          AppIcon(icon!, variant: AppIconVariant.muted, size: AppIconSize.small),
          const SizedBox(width: AppSpacing.sm),
        ],
        Expanded(child: Text(label, style: AppTypography.bodyRegular.copyWith(color: theme.hintColor))),
        if (value != null)
          Flexible(
              child: Text(value!,
                  textAlign: TextAlign.end,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.bodyLarge.copyWith(color: theme.textTheme.bodyMedium?.color))),
        if (trailing != null) trailing!,
      ]),
    );
  }
}
