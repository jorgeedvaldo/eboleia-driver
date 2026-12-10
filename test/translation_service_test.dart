import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:ride_sharing_user_app/data/api_client.dart';
import 'package:ride_sharing_user_app/localization/language_model.dart';
import 'package:ride_sharing_user_app/localization/translation_service.dart';
import 'package:ride_sharing_user_app/util/app_constants.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Answers the translations endpoint from [responses] and records the request headers.
class _FakeApiClient extends ApiClient {
  final List<Response> responses;
  final List<Map<String, String>?> sentHeaders = [];
  final List<String> uris = [];
  _FakeApiClient(SharedPreferences prefs, this.responses) : super(appBaseUrl: '', sharedPreferences: prefs);

  @override
  Future<Response> getData(String uri, {Map<String, dynamic>? query, Map<String, String>? headers}) async {
    uris.add(uri);
    sentHeaders.add(headers);
    return responses.removeAt(0);
  }
}

Response _ok(String code, String version, Map<String, String> strings, {String direction = 'ltr'}) => Response(
  statusCode: 200,
  headers: {'etag': '"$version"'},
  body: {'response_code': 'default_200', 'content': {'code': code, 'direction': direction, 'version': version, 'strings': strings}},
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    Get.reset();
    Get.clearTranslations();
    Get.locale = const Locale('en', 'US');
    Get.fallbackLocale = const Locale('en', 'US');
  });

  test('config languages keep the bundled region for en/ar and parse direction', () {
    final LanguageModel ar = LanguageModel.fromConfigJson(
        {'code': 'ar', 'name': 'Arabic', 'direction': 'rtl', 'is_default': false, 'translation_version': 'abc'}, AppConstants.languages);
    expect(ar.translationKey, 'ar_SA');
    expect(ar.imageUrl, isNotNull);
    expect(ar.direction, 'rtl');
    final LanguageModel fr = LanguageModel.fromConfigJson({'code': 'fr', 'name': 'Français', 'direction': 'ltr'}, AppConstants.languages);
    expect(fr.translationKey, 'fr');
    expect(fr.imageUrl, isNull);
    expect(fr.displayLabel, 'FR (Français)');
  });

  test('bundled -> cached -> fresh, English underneath, ETag and version skip', () async {
    SharedPreferences.setMockInitialValues({});
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    final Map<String, Map<String, String>> translations = await TranslationService.loadTranslations(prefs);
    Get.addTranslations(translations);

    // ar bundle has every en key, so nothing falls through to the raw key.
    expect(translations['ar_SA']!.length, greaterThanOrEqualTo(translations['en_US']!.length));

    final LanguageModel fr = LanguageModel.fromConfigJson({'code': 'fr', 'name': 'Français', 'direction': 'ltr', 'translation_version': 'v1'}, AppConstants.languages);
    final _FakeApiClient api = _FakeApiClient(prefs, [
      _ok('fr', 'v1', {'yes': 'Oui'}),
      Response(statusCode: 304, body: ''),
      Response(statusCode: 404, body: {'response_code': 'default_404'}),
    ]);
    Get.put<ApiClient>(api);

    final CachedTranslation? fresh = await TranslationService.fetch(fr, prefs);
    expect(fresh?.version, 'v1');
    expect(api.uris.single, '${AppConstants.translationsUri}fr');
    expect(api.sentHeaders.single, isNull); // nothing cached yet
    Get.locale = const Locale('fr');
    expect('yes'.tr, 'Oui');
    expect('no'.tr, translations['en_US']!['no']); // English underneath

    // Same version as the configuration: no request at all.
    expect(await TranslationService.fetch(fr, prefs), isNull);
    expect(api.uris.length, 1);

    // New version announced: conditional request with the cached ETag; 304 keeps the cache.
    fr.translationVersion = 'v2';
    expect(await TranslationService.fetch(fr, prefs), isNull);
    expect(api.sentHeaders.last?['If-None-Match'], '"v1"');
    expect(TranslationService.readCache(prefs, 'fr')?.strings['yes'], 'Oui');

    // 404 (language deactivated): keep what is there.
    expect(await TranslationService.fetch(fr, prefs), isNull);
    expect('yes'.tr, 'Oui');

    // Next start: the cached fr strings are applied before any network.
    Get.clearTranslations();
    final Map<String, Map<String, String>> reloaded = await TranslationService.loadTranslations(prefs);
    expect(reloaded['fr']?['yes'], 'Oui');
    expect(reloaded['fr']?['no'], reloaded['en_US']!['no']);
  });

  test('server strings cached by an older build are dropped (with their ETag) after an update', () async {
    // What an older build left behind: a stale English text, its version and ETag.
    final String stale = jsonEncode({
      'code': 'en', 'translation_key': 'en_US', 'direction': 'ltr', 'version': 'old', 'etag': '"old"',
      'strings': {'yes': 'Stale yes'},
    });
    SharedPreferences.setMockInitialValues({
      'app_strings_build': 'previous-build',
      'app_strings_codes': ['en'],
      'app_strings_en': stale,
    });
    final SharedPreferences prefs = await SharedPreferences.getInstance();

    final Map<String, Map<String, String>> translations = await TranslationService.loadTranslations(prefs);
    expect(translations['en_US']!['yes'], 'Yes'); // the bundled text, not the stale cache
    expect(TranslationService.readCache(prefs, 'en'), isNull);
    expect(prefs.getStringList('app_strings_codes'), isNull);
    expect(prefs.getString('app_strings_build'), TranslationService.bundleStamp);

    // The server cannot answer (old backend: 404): the bundled strings stay, and no stale ETag is sent.
    Get.addTranslations(translations);
    final _FakeApiClient api = _FakeApiClient(prefs, [Response(statusCode: 404, body: {'response_code': 'default_404'})]);
    Get.put<ApiClient>(api);
    final LanguageModel en = LanguageModel.fromConfigJson({'code': 'en', 'name': 'English', 'direction': 'ltr', 'translation_version': 'new'}, AppConstants.languages);
    expect(await TranslationService.fetch(en, prefs), isNull);
    expect(api.sentHeaders.single, isNull);
    expect('yes'.tr, 'Yes');

    // Same build on the next start: a cache written by this build is kept.
    SharedPreferences.setMockInitialValues({
      'app_strings_build': TranslationService.bundleStamp,
      'app_strings_codes': ['en'],
      'app_strings_en': stale,
    });
    final SharedPreferences samePrefs = await SharedPreferences.getInstance();
    final Map<String, Map<String, String>> kept = await TranslationService.loadTranslations(samePrefs);
    expect(kept['en_US']!['yes'], 'Stale yes');
  });

  test('stableHash is deterministic', () {
    expect(TranslationService.stableHash('abc'), TranslationService.stableHash('abc'));
    expect(TranslationService.stableHash('abc'), isNot(TranslationService.stableHash('abd')));
  });
}
