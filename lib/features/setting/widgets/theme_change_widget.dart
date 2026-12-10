import 'package:material_ui/material_ui.dart';
import 'package:get/get.dart';
import 'package:ride_sharing_user_app/theme/theme_controller.dart';
import 'package:ride_sharing_user_app/util/dimensions.dart';
import 'package:ride_sharing_user_app/util/styles.dart';

/// Theme picker: follow the system, light or dark.
class ThemeChangeWidget extends StatelessWidget {
  const ThemeChangeWidget({super.key});

  static const List<(ThemeMode, String)> _options = [
    (ThemeMode.system, 'system_default'),
    (ThemeMode.light, 'light'),
    (ThemeMode.dark, 'dark'),
  ];

  @override
  Widget build(BuildContext context) {
    return GetBuilder<ThemeController>(builder: (themeController) {
      return Padding(
        padding: const EdgeInsetsDirectional.fromSTEB(
          Dimensions.paddingSizeDefault, 0, Dimensions.paddingSizeDefault, Dimensions.paddingSizeSmall,
        ),
        child: Wrap(spacing: Dimensions.paddingSizeSmall, runSpacing: Dimensions.paddingSizeExtraSmall, children: [
          for (final (ThemeMode mode, String label) in _options)
            ChoiceChip(
              label: Text(label.tr, style: textRegular.copyWith(
                color: themeController.themeMode == mode ? Colors.white : Theme.of(context).textTheme.bodyMedium?.color,
              )),
              selected: themeController.themeMode == mode,
              showCheckmark: false,
              selectedColor: Theme.of(context).primaryColor,
              backgroundColor: Theme.of(context).cardColor,
              side: BorderSide(color: themeController.themeMode == mode ?
                Theme.of(context).primaryColor : Theme.of(context).hintColor.withValues(alpha: 0.5),
              ),
              materialTapTargetSize: MaterialTapTargetSize.padded,
              onSelected: (_) => themeController.setThemeMode(mode),
            ),
        ]),
      );
    });
  }
}
