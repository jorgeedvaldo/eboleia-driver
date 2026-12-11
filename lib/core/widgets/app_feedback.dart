import 'package:material_ui/material_ui.dart';
import 'package:ride_sharing_user_app/core/theme/app_colors.dart';
import 'package:ride_sharing_user_app/core/theme/app_spacing.dart';
import 'package:ride_sharing_user_app/core/theme/app_typography.dart';

enum AppFeedbackType { success, error, warning, info }

/// Snackbar/toast styles of the design system.
class AppFeedback {
  AppFeedback._();

  static Color colorOf(AppFeedbackType type) {
    switch (type) {
      case AppFeedbackType.success:
        return AppColors.success;
      case AppFeedbackType.error:
        return AppColors.error;
      case AppFeedbackType.warning:
        return AppColors.secondary;
      case AppFeedbackType.info:
        return AppColors.secondary;
    }
  }

  static IconData iconOf(AppFeedbackType type) {
    switch (type) {
      case AppFeedbackType.success:
        return Icons.check_circle_rounded;
      case AppFeedbackType.error:
        return Icons.error_rounded;
      case AppFeedbackType.warning:
        return Icons.warning_amber_rounded;
      case AppFeedbackType.info:
        return Icons.info_rounded;
    }
  }

  /// Floating snackbar with icon. Returns the controller so callers can
  /// dismiss it.
  static ScaffoldFeatureController<SnackBar, SnackBarClosedReason> show(
    BuildContext context,
    String message, {
    AppFeedbackType type = AppFeedbackType.info,
    Duration duration = const Duration(seconds: 3),
  }) {
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();
    return messenger.showSnackBar(SnackBar(
      backgroundColor: colorOf(type),
      duration: duration,
      behavior: SnackBarBehavior.floating,
      margin: const EdgeInsets.all(AppSpacing.md),
      content: Row(children: [
        Icon(iconOf(type), color: type == AppFeedbackType.warning ? AppColors.warning : AppColors.white, size: 20),
        const SizedBox(width: AppSpacing.sm),
        Expanded(child: Text(message, style: AppTypography.bodyRegular.copyWith(color: AppColors.white))),
      ]),
    ));
  }
}
