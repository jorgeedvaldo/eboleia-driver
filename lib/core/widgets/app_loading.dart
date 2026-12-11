import 'package:material_ui/material_ui.dart';
import 'package:ride_sharing_user_app/core/theme/app_colors.dart';
import 'package:ride_sharing_user_app/core/theme/app_radius.dart';
import 'package:ride_sharing_user_app/core/theme/app_spacing.dart';
import 'package:ride_sharing_user_app/core/theme/app_typography.dart';
import 'package:ride_sharing_user_app/theme/custom_theme_colors.dart';
import 'package:shimmer/shimmer.dart';

/// Centred brand progress indicator with an optional message.
class AppLoading extends StatelessWidget {
  final String? message;
  final double size;

  const AppLoading({super.key, this.message, this.size = 32});

  @override
  Widget build(BuildContext context) {
    return Center(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
      SizedBox.square(
          dimension: size, child: const CircularProgressIndicator(strokeWidth: 3, color: AppColors.primary)),
      if (message != null) ...[
        const SizedBox(height: AppSpacing.sm),
        Text(message!,
            textAlign: TextAlign.center, style: AppTypography.bodyRegular.copyWith(color: Theme.of(context).hintColor)),
      ],
    ]));
  }
}

/// Skeleton placeholder block, animated with the theme shimmer colours.
/// Respects "reduce motion" (static block).
class AppSkeleton extends StatelessWidget {
  final double? width;
  final double height;
  final BorderRadius borderRadius;

  const AppSkeleton(
      {super.key,
      this.width,
      this.height = 16,
      this.borderRadius = const BorderRadius.all(Radius.circular(AppRadius.sm))});

  const AppSkeleton.card({super.key, this.width, this.height = 96}) : borderRadius = AppRadius.cardRadius;

  @override
  Widget build(BuildContext context) {
    final CustomThemeColors? colors = Theme.of(context).extension<CustomThemeColors>();
    final Color base = colors?.shimmerBaseColor ?? const Color(0xFFEEEEEE);
    final Color highlight = colors?.shimmerHighlightColor ?? const Color(0xFFFAFAFA);
    final Widget block =
        Container(width: width, height: height, decoration: BoxDecoration(color: base, borderRadius: borderRadius));
    if (MediaQuery.maybeDisableAnimationsOf(context) ?? false) return block;
    return Shimmer.fromColors(baseColor: base, highlightColor: highlight, child: block);
  }
}
