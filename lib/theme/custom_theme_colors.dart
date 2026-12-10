import 'package:material_ui/material_ui.dart';

class CustomThemeColors extends ThemeExtension<CustomThemeColors> {
  final Color upComingTagColor;
  final Color warningBackGroundColor;
  final Color infoColor;
  /// Loading-placeholder (shimmer) colours.
  final Color shimmerBaseColor;
  final Color shimmerHighlightColor;

  const CustomThemeColors({
    required this.upComingTagColor,
    required this.warningBackGroundColor,
    required this.infoColor,
    required this.shimmerBaseColor,
    required this.shimmerHighlightColor,

  });

  // Predefined themes for light and dark modes
  factory CustomThemeColors.light() => const CustomThemeColors(
    upComingTagColor: Color(0xff5D40B2),
    warningBackGroundColor: Color(0xffFFF1F1),
      infoColor:  Color(0xFF0177CD),
    shimmerBaseColor: Color(0xFFEEEEEE),
    shimmerHighlightColor: Color(0xFFFAFAFA),
  );

  factory CustomThemeColors.dark() => const CustomThemeColors(
      upComingTagColor: Color(0xff5D40B2),
      warningBackGroundColor: Color(0xff3D2A2A),
      infoColor:  Color(0xFF0177CD),
      shimmerBaseColor: Color(0xFF2E2E2E),
      shimmerHighlightColor: Color(0xFF3D3D3D),
  );

  @override
  CustomThemeColors copyWith({
    Color? upComingTagColor,
    Color? warningBackGroundColor,
    Color? infoColor,
    Color? shimmerBaseColor,
    Color? shimmerHighlightColor,
  }) {
    return CustomThemeColors(
      upComingTagColor: upComingTagColor ?? this.upComingTagColor,
      warningBackGroundColor: warningBackGroundColor ?? this.warningBackGroundColor,
      infoColor: infoColor ?? this.infoColor,
      shimmerBaseColor: shimmerBaseColor ?? this.shimmerBaseColor,
      shimmerHighlightColor: shimmerHighlightColor ?? this.shimmerHighlightColor,
    );
  }

  @override
  CustomThemeColors lerp(ThemeExtension<CustomThemeColors>? other, double t) {
    if (other is! CustomThemeColors) return this;

    return CustomThemeColors(
      upComingTagColor: Color.lerp(upComingTagColor, other.upComingTagColor, t)!,
      warningBackGroundColor: Color.lerp(warningBackGroundColor, other.warningBackGroundColor, t)!,
      infoColor: Color.lerp(infoColor, other.infoColor, t)!,
      shimmerBaseColor: Color.lerp(shimmerBaseColor, other.shimmerBaseColor, t)!,
      shimmerHighlightColor: Color.lerp(shimmerHighlightColor, other.shimmerHighlightColor, t)!,
    );
  }
}