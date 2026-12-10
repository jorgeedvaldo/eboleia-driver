import 'package:material_ui/material_ui.dart';
import 'package:ride_sharing_user_app/localization/language_model.dart';
import 'package:ride_sharing_user_app/util/dimensions.dart';
import 'package:ride_sharing_user_app/util/styles.dart';

/// Bundled flag for en/ar; the language code in a circle for a server language without one.
class LanguageFlagWidget extends StatelessWidget {
  final LanguageModel language;
  final double size;
  const LanguageFlagWidget({super.key, required this.language, this.size = 26});

  @override
  Widget build(BuildContext context) {
    if (language.imageUrl != null) {
      return Image.asset(language.imageUrl!, height: size, width: size);
    }
    return Container(
      height: size, width: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: Theme.of(context).primaryColor.withValues(alpha: 0.15),
      ),
      child: Text(
        language.languageCode.toUpperCase(),
        maxLines: 1,
        textScaler: TextScaler.noScaling,
        style: textBold.copyWith(fontSize: Dimensions.fontSizeExtraSmall, color: Theme.of(context).primaryColor),
      ),
    );
  }
}
