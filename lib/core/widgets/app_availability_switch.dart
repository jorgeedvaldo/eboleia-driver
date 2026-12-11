import 'package:material_ui/material_ui.dart';
import 'package:ride_sharing_user_app/core/constants/app_assets.dart';
import 'package:ride_sharing_user_app/core/theme/app_colors.dart';
import 'package:ride_sharing_user_app/core/theme/app_radius.dart';
import 'package:ride_sharing_user_app/core/theme/app_spacing.dart';
import 'package:ride_sharing_user_app/core/theme/app_typography.dart';
import 'package:ride_sharing_user_app/core/widgets/app_icon.dart';

/// Small availability indicator (green dot when online, neutral when offline).
class AppAvailabilityIndicator extends StatelessWidget {
  final bool isOnline;
  final String onlineLabel;
  final String offlineLabel;

  const AppAvailabilityIndicator(
      {super.key, required this.isOnline, required this.onlineLabel, required this.offlineLabel});

  @override
  Widget build(BuildContext context) {
    final Color color = isOnline ? AppColors.success : AppColors.textSecondary;
    final String label = isOnline ? onlineLabel : offlineLabel;
    if (label.isEmpty) {
      return Container(
          width: 14,
          height: 14,
          decoration: BoxDecoration(
              color: color, shape: BoxShape.circle, border: Border.all(color: AppColors.white, width: 2)));
    }
    return Row(mainAxisSize: MainAxisSize.min, children: [
      Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(
              color: color, shape: BoxShape.circle, border: Border.all(color: AppColors.white, width: 1.5))),
      const SizedBox(width: AppSpacing.xs - 2),
      Text(label, style: AppTypography.caption.copyWith(color: color, fontWeight: FontWeight.w600)),
    ]);
  }
}

/// Large, highly visible Online/Offline control for the driver home.
///
/// Purely presentational: [onChanged] is wired to the existing availability
/// logic (no business rule lives here). While [isLoading] the control is
/// disabled and shows progress.
class AppAvailabilitySwitch extends StatelessWidget {
  final bool isOnline;
  final bool isLoading;
  final ValueChanged<bool>? onChanged;
  final String onlineTitle;
  final String offlineTitle;
  final String onlineSubtitle;
  final String offlineSubtitle;

  const AppAvailabilitySwitch({
    super.key,
    required this.isOnline,
    required this.onChanged,
    required this.onlineTitle,
    required this.offlineTitle,
    required this.onlineSubtitle,
    required this.offlineSubtitle,
    this.isLoading = false,
  });

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final bool isDark = theme.brightness == Brightness.dark;
    final Color accent = isOnline ? AppColors.success : AppColors.textSecondary;
    final Color background = isOnline
        ? (isDark ? const Color(0xFF16301E) : AppColors.successSoft)
        : (isDark ? AppColors.darkSurfaceHigh : AppColors.backgroundSecondary);

    return Semantics(
      toggled: isOnline,
      button: true,
      label: isOnline ? onlineTitle : offlineTitle,
      child: Material(
        color: background,
        borderRadius: AppRadius.cardRadius,
        child: InkWell(
          borderRadius: AppRadius.cardRadius,
          onTap: isLoading || onChanged == null ? null : () => onChanged!(!isOnline),
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Row(children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(color: accent, shape: BoxShape.circle),
                alignment: Alignment.center,
                child: AppIcon(isOnline ? AppIcons.online : AppIcons.offline, variant: AppIconVariant.white),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                  child:
                      Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                Text(isOnline ? onlineTitle : offlineTitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.subtitle
                        .copyWith(color: isOnline ? AppColors.success : theme.textTheme.bodyMedium?.color)),
                const SizedBox(height: 2),
                Text(isOnline ? onlineSubtitle : offlineSubtitle,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.caption.copyWith(color: theme.hintColor)),
              ])),
              const SizedBox(width: AppSpacing.sm),
              isLoading
                  ? const SizedBox.square(
                      dimension: 28, child: CircularProgressIndicator(strokeWidth: 2.5, color: AppColors.primary))
                  : Switch(value: isOnline, onChanged: onChanged, activeTrackColor: AppColors.success),
            ]),
          ),
        ),
      ),
    );
  }
}
