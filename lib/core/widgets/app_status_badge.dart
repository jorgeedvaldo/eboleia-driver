import 'package:material_ui/material_ui.dart';
import 'package:ride_sharing_user_app/core/theme/app_colors.dart';
import 'package:ride_sharing_user_app/core/theme/app_radius.dart';
import 'package:ride_sharing_user_app/core/theme/app_spacing.dart';
import 'package:ride_sharing_user_app/core/theme/app_typography.dart';

enum AppStatus { success, warning, error, info, neutral, brand }

/// Small pill that labels a state (Online, Pendente, Concluída, Cancelada...).
class AppStatusBadge extends StatelessWidget {
  final String label;
  final AppStatus status;
  final bool showDot;

  const AppStatusBadge({super.key, required this.label, this.status = AppStatus.neutral, this.showDot = true});

  static Color colorOf(AppStatus status) {
    switch (status) {
      case AppStatus.success:
        return AppColors.success;
      case AppStatus.warning:
        return const Color(0xFFB07A00);
      case AppStatus.error:
        return AppColors.error;
      case AppStatus.info:
        return AppColors.info;
      case AppStatus.neutral:
        return AppColors.textSecondary;
      case AppStatus.brand:
        return AppColors.primaryDark;
    }
  }

  static Color backgroundOf(AppStatus status) {
    switch (status) {
      case AppStatus.success:
        return AppColors.successSoft;
      case AppStatus.warning:
        return AppColors.warningSoft;
      case AppStatus.error:
        return AppColors.errorSoft;
      case AppStatus.info:
        return AppColors.infoSoft;
      case AppStatus.neutral:
        return AppColors.backgroundSecondary;
      case AppStatus.brand:
        return AppColors.primarySoft;
    }
  }

  @override
  Widget build(BuildContext context) {
    final Color color = colorOf(status);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm, vertical: AppSpacing.xxs + 2),
      decoration: BoxDecoration(color: backgroundOf(status), borderRadius: BorderRadius.circular(AppRadius.pill)),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        if (showDot) ...[
          Container(width: 8, height: 8, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
          const SizedBox(width: AppSpacing.xs - 2),
        ],
        Flexible(
            child: Text(label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.caption.copyWith(color: color, fontWeight: FontWeight.w600))),
      ]),
    );
  }
}
