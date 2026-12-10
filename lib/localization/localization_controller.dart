import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:ride_sharing_user_app/data/api_client.dart';
import 'package:ride_sharing_user_app/localization/language_model.dart';
import 'package:ride_sharing_user_app/localization/translation_service.dart';
import 'package:ride_sharing_user_app/util/app_constants.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:intl/intl.dart' as intl;

class LocalizationController extends GetxController  implements GetxService{
  final SharedPreferences sharedPreferences;

  /// 'ltr'/'rtl' of the saved language, so the layout is right before the configuration loads.
  static const String _directionKey = 'app_language_direction';
  /// The saved language's code as the server knows it (may differ from the locale's language code).
  static const String _serverCodeKey = 'app_language_server_code';

  LocalizationController({required this.sharedPreferences}) {
    loadCurrentLanguage();
  }

  Locale _locale = localeOf(AppConstants.defaultLanguage);
  bool _isLtr = true;
  int _selectIndex = AppConstants.languages.indexOf(AppConstants.defaultLanguage);
  List<LanguageModel> _languages = [];
  bool isLoading = false;
  Locale get locale => _locale;
  bool get isLtr => _isLtr;
  int get selectIndex => _selectIndex;
  List<LanguageModel> get languages => _languages;

  /// The language picker list, from [AppConstants.languages].
  List<LanguageModel> get availableLanguages => AppConstants.languages;

  /// The picker's highlighted language (the first one when the index is out of range).
  LanguageModel get selectedLanguage {
    final List<LanguageModel> list = availableLanguages;
    return list[(_selectIndex >= 0 && _selectIndex < list.length) ? _selectIndex : 0];
  }

  static Locale localeOf(LanguageModel language) =>
      Locale(language.languageCode, language.countryCode.isEmpty ? null : language.countryCode);

  /// The saved language, from the picker list when it is there.
  LanguageModel get currentLanguage {
    final LanguageModel? listed = _find(availableLanguages, _locale);
    if (listed != null) return listed;
    return LanguageModel(
      languageName: _locale.languageCode, languageCode: _locale.languageCode, countryCode: _locale.countryCode ?? '',
      code: sharedPreferences.getString(_serverCodeKey), direction: sharedPreferences.getString(_directionKey),
    );
  }

  /// English first (what an unsupported locale resolves to), then every listed language that
  /// Material and Cupertino have strings for.
  List<Locale> get supportedLocales {
    final List<Locale> locales = [localeOf(AppConstants.languages[0])];
    void add(Locale locale) {
      if (!locales.contains(locale) && GlobalMaterialLocalizations.delegate.isSupported(locale)
          && GlobalCupertinoLocalizations.delegate.isSupported(locale)) {
        locales.add(locale);
      }
    }
    for (final LanguageModel language in availableLanguages) {
      add(localeOf(language));
    }
    add(_locale);
    return locales;
  }

  void setLanguage(LanguageModel language) {
    TranslationService.ensureRegistered(language, sharedPreferences);
    _locale = localeOf(language);
    _isLtr = _isLtrFor(language);
    saveLanguage(language);
    Get.updateLocale(_locale);
    isLoading = true;
    update();
    Get.find<ApiClient>().updateHeader(sharedPreferences.getString(AppConstants.token)??'', sharedPreferences.getString(AppConstants.languageCode),  sharedPreferences.getString(AppConstants.zoneId)??'');
    backendLanguageUpdate();
    refreshStrings().whenComplete(() {
      isLoading = false;
      update();
    });
  }

  /// Lays the server strings of the current language over the bundled/cached ones and
  /// redraws the app when they changed. Never blocks: offline or old backend keeps what is shown.
  Future<void> refreshStrings() async {
    final LanguageModel language = currentLanguage;
    try {
      final CachedTranslation? fresh = await TranslationService.fetch(language, sharedPreferences);
      if (fresh == null || currentLanguage.translationKey != language.translationKey) return;
      if (fresh.direction != null) {
        _isLtr = fresh.direction == 'ltr';
        sharedPreferences.setString(_directionKey, fresh.direction!);
      }
      update();
      await Get.forceAppUpdate();
    } catch (e) {
      debugPrint('Server strings for ${language.code} not applied: $e');
    }
  }

  void loadCurrentLanguage() async {
    if(sharedPreferences.containsKey(AppConstants.languageCode)){
      final String? countryCode = sharedPreferences.getString(AppConstants.countryCode);
      _locale = Locale(sharedPreferences.getString(AppConstants.languageCode)!,
          (countryCode == null || countryCode.isEmpty) ? null : countryCode);
      final String? direction = sharedPreferences.getString(_directionKey);
      _isLtr = direction != null ? direction == 'ltr' : !intl.Bidi.isRtlLanguage(_locale.languageCode);
      update();
    }
  }

  void saveLanguage(LanguageModel language) async {
    sharedPreferences.setString(AppConstants.languageCode, language.languageCode);
    sharedPreferences.setString(AppConstants.countryCode, language.countryCode);
    sharedPreferences.setString(_serverCodeKey, language.code);
    sharedPreferences.setString(_directionKey, _isLtr ? 'ltr' : 'rtl');
  }

  void setSelectIndex(int index) {
    _selectIndex = index;
    update();
  }

  void searchLanguage(String query, BuildContext context) {
    if (query.isEmpty) {
      _languages.clear();
      _languages = availableLanguages;
      update();
    } else {
      _selectIndex = -1;
      _languages = [];
      for (LanguageModel language in availableLanguages) {
        if (language.languageName.toLowerCase().contains(query.toLowerCase())) {
          _languages.add(language);
        }
      }
      update();
    }
  }

  void initializeAllLanguages(BuildContext context) {
    if (_languages.isEmpty) {
      _languages.clear();
      _languages = availableLanguages;
    }
  }

  void setInitialIndex(){
    final List<LanguageModel> list = availableLanguages;
    final LanguageModel? current = _find(list, _locale);
    if(current != null) {
      _selectIndex = list.indexOf(current);
    } else if(_selectIndex < 0 || _selectIndex >= list.length) {
      _selectIndex = 0;
    }
  }

  void backendLanguageUpdate(){
    Get.find<ApiClient>().postData(AppConstants.changeLanguage, {});
  }

  bool haveLocalLanguageCode() {
    if(sharedPreferences.containsKey(AppConstants.languageCode)) {
      return true;
    }else{
      return false;
    }
  }

  bool _isLtrFor(LanguageModel language) {
    if (language.direction != null) return language.direction == 'ltr';
    final String? cachedDirection = TranslationService.readCache(sharedPreferences, language.code)?.direction;
    if (cachedDirection != null) return cachedDirection == 'ltr';
    return !intl.Bidi.isRtlLanguage(language.languageCode);
  }

  static LanguageModel? _find(List<LanguageModel> list, Locale locale) {
    final String key = (locale.countryCode == null || locale.countryCode!.isEmpty)
        ? locale.languageCode : '${locale.languageCode}_${locale.countryCode}';
    return list.firstWhereOrNull((language) => language.translationKey == key)
        ?? list.firstWhereOrNull((language) => language.languageCode == locale.languageCode);
  }
}
