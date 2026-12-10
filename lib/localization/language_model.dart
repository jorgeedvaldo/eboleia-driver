/// One language the driver can pick.
///
/// Kept free of Flutter and GetX imports: [AppConstants] imports this file, and the
/// background location isolate imports [AppConstants].
class LanguageModel {
  /// Bundled flag asset; null for a server language that has no bundled flag.
  String? imageUrl;
  String languageName;
  String languageCode;
  /// Empty for a server language without a region.
  String countryCode;
  /// The code as the server knows it (`/api/driver/translations/{code}`).
  String code;
  /// 'ltr' or 'rtl' from the server; null for a bundled-only language.
  String? direction;
  bool isDefault;
  /// Hash of the server strings (`translation_version`); null when unknown.
  String? translationVersion;

  LanguageModel({
    this.imageUrl, required this.languageName, required this.countryCode, required this.languageCode,
    String? code, this.direction, this.isDefault = false, this.translationVersion,
  }) : code = code ?? languageCode;

  /// Key of this language in the GetX translations map: `en_US`, or just `fr` without a region.
  String get translationKey => countryCode.isEmpty ? languageCode : '${languageCode}_$countryCode';

  /// Label in the language pickers, e.g. `US (English)` or `FR (Français)`.
  String get displayLabel => '${countryCode.isNotEmpty ? countryCode : languageCode.toUpperCase()} ($languageName)';

  /// A language from the configuration's `languages` list. A code bundled with the app
  /// (en, ar) keeps the bundled region and flag, so saved choices and translation keys stay the same.
  factory LanguageModel.fromConfigJson(Map<String, dynamic> json, List<LanguageModel> bundled) {
    final String code = (json['code'] ?? '').toString().trim();
    final List<String> parts = code.split(RegExp('[-_]'));
    final String languageCode = parts.first.toLowerCase();
    LanguageModel? bundledMatch;
    for (final LanguageModel model in bundled) {
      if (model.languageCode == languageCode) {
        bundledMatch = model;
        break;
      }
    }
    final String countryCode = parts.length > 1 ? parts[1].toUpperCase() : (bundledMatch?.countryCode ?? '');
    final String? direction = json['direction']?.toString().toLowerCase();
    final String name = json['name']?.toString() ?? '';
    return LanguageModel(
      imageUrl: bundledMatch != null && bundledMatch.countryCode == countryCode ? bundledMatch.imageUrl : null,
      languageName: name.isNotEmpty ? name : (bundledMatch?.languageName ?? code),
      countryCode: countryCode,
      languageCode: languageCode,
      code: code,
      direction: direction == 'rtl' || direction == 'ltr' ? direction : null,
      isDefault: json['is_default'] == true || json['is_default']?.toString() == '1',
      translationVersion: json['translation_version']?.toString(),
    );
  }
}
