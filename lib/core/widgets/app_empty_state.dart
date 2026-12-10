import 'package:material_ui/material_ui.dart';
import 'package:ride_sharing_user_app/core/constants/app_assets.dart';
import 'package:ride_sharing_user_app/core/theme/app_spacing.dart';
import 'package:ride_sharing_user_app/core/theme/app_typography.dart';
import 'package:ride_sharing_user_app/core/widgets/app_button.dart';

/// Empty, error and offline states with a brand illustration, a title, an
/// optional explanation and an optional action.
class AppEmptyState extends StatelessWidget {
  final String illustration;
  final String title;
  final String? message;
  final String? actionLabel;
  final VoidCallback? onAction;
  final double illustrationSize;

  const AppEmptyState({
    super.key,
    this.illustration = AppAssets.emptyData,
    required this.title,
    this.message,
    this.actionLabel,
    this.onAction,
    this.illustrationSize = 120,
  });

  /// No internet connection.
  const AppEmptyState.offline({super.key, required this.title, this.message, this.actionLabel, this.onAction})
      : illustration = AppAssets.statusWarning,
        illustrationSize = 120;

  /// Generic error with a retry action.
  const AppEmptyState.error({super.key, required this.title, this.message, this.actionLabel, this.onAction})
      : illustration = AppAssets.statusWarning,
        illustrationSize = 120;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Center(
        child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg, vertical: AppSpacing.xl),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Image.asset(illustration,
            width: illustrationSize, height: illustrationSize, fit: BoxFit.contain, excludeFromSemantics: true),
        const SizedBox(height: AppSpacing.md),
        Text(title,
            textAlign: TextAlign.center,
            style: AppTypography.subtitle.copyWith(color: theme.textTheme.bodyMedium?.color)),
        if (message != null) ...[
          const SizedBox(height: AppSpacing.xs),
          Text(message!,
              textAlign: TextAlign.center, style: AppTypography.bodyRegular.copyWith(color: theme.hintColor)),
        ],
        if (actionLabel != null && onAction != null) ...[
          const SizedBox(height: AppSpacing.lg),
          AppButton(label: actionLabel!, onPressed: onAction, expanded: false),
        ],
      ]),
    ));
  }
}
