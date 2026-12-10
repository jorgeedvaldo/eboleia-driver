import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:ride_sharing_user_app/data/api_client.dart';
import 'package:ride_sharing_user_app/localization/language_model.dart';
import 'package:ride_sharing_user_app/util/app_constants.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Server strings saved for one language (SharedPreferences, one entry per code).
class CachedTranslation {
  final String code;
  final String translationKey;
  final String? direction;
  final String? version;
  final String? etag;
  final Map<String, String> strings;

  const CachedTranslation({required this.code, required this.translationKey, this.direction, this.version, this.etag, required this.strings});

  factory CachedTranslation.fromJson(Map<String, dynamic> json) => CachedTranslation(
    code: json['code'].toString(),
    translationKey: json['translation_key'].toString(),
    direction: json['direction']?.toString(),
    version: json['version']?.toString(),
    etag: json['etag']?.toString(),
    strings: _stringMap(json['strings']),
  );

  Map<String, dynamic> toJson() => {
    'code': code, 'translation_key': translationKey, 'direction': direction, 'version': version, 'etag': etag, 'strings': strings,
  };
}

/// Builds the app strings: bundled `assets/language/<code>.json` (en.json when the language
/// has no bundle), then the cached server strings, then the fresh server strings. English sits
/// underneath every language, so a key missing from a language shows the English text.
class TranslationService {
  static const String _cachePrefix = 'app_strings_';
  static const String _cachedCodesKey = 'app_strings_codes';
  /// The app build the cached server strings belong to (see [bundleStamp]).
  static const String _cacheBuildKey = 'app_strings_build';

  /// Bundled JSON per language code (en, ar), loaded once by [loadTranslations].
  static final Map<String, Map<String, String>> _bundled = {};

  static Map<String, String> get _english => _bundled[AppConstants.languages[0].languageCode] ?? {};

  /// Called once from `di.init()` before `runApp`: bundled strings with any cached server
  /// strings laid on top, keyed like the GetX translations (`en_US`, `ar_SA`, `fr`).
  static Future<Map<String, Map<String, String>>> loadTranslations(SharedPreferences prefs) async {
    final StringBuffer bundleSources = StringBuffer('${AppConstants.appVersion}');
    for (final LanguageModel language in AppConstants.languages) {
      try {
        final String source = await rootBundle.loadString('assets/language/${language.languageCode}.json');
        bundleSources.write(source);
        _bundled[language.languageCode] = _stringMap(json.decode(source));
      } catch (e) {
        debugPrint('Bundled language ${language.languageCode} could not be read: $e');
      }
    }

    bundleStamp = '${AppConstants.appVersion}-${stableHash(bundleSources.toString())}';
    // Server strings cached by an older build (older bundled texts, an ETag for them) must not override
    // the strings this build ships with: drop them when the build changed. A server that cannot answer
    // (404 / offline / old backend) then leaves the bundled strings in place instead of stale ones.
    clearCacheIfBuildChanged(prefs, bundleStamp);

    final Map<String, Map<String, String>> translations = {};
    for (final LanguageModel language in AppConstants.languages) {
      translations[language.translationKey] = baseStrings(language.languageCode, prefs: prefs);
    }
    for (final String code in _cachedCodes(prefs)) {
      final CachedTranslation? cached = readCache(prefs, code);
      if (cached == null) continue;
      translations.putIfAbsent(cached.translationKey, () => baseStrings(code.split(RegExp('[-_]')).first.toLowerCase(), prefs: prefs));
      translations[cached.translationKey]!.addAll(cached.strings);
    }
    return translations;
  }

  /// English (bundled, then cached server English) under the bundled strings of [languageCode].
  static Map<String, String> baseStrings(String languageCode, {SharedPreferences? prefs}) {
    final Map<String, String> strings = Map<String, String>.of(_english);
    if (prefs != null && languageCode != AppConstants.languages[0].languageCode) {
      final CachedTranslation? cachedEnglish = readCache(prefs, AppConstants.languages[0].code);
      if (cachedEnglish != null) strings.addAll(cachedEnglish.strings);
    }
    final Map<String, String>? bundled = _bundled[languageCode];
    if (bundled != null) strings.addAll(bundled);
    return strings;
  }

  static CachedTranslation? readCache(SharedPreferences prefs, String code) {
    final String? raw = prefs.getString('$_cachePrefix$code');
    if (raw == null) return null;
    try {
      return CachedTranslation.fromJson(json.decode(raw));
    } catch (_) {
      prefs.remove('$_cachePrefix$code');
      return null;
    }
  }

  /// One entry per code: saving a new version replaces (drops) the older one.
  static Future<void> _writeCache(SharedPreferences prefs, CachedTranslation cached) async {
    await prefs.setString('$_cachePrefix${cached.code}', json.encode(cached.toJson()));
    final List<String> codes = _cachedCodes(prefs);
    if (!codes.contains(cached.code)) {
      await prefs.setStringList(_cachedCodesKey, [...codes, cached.code]);
    }
  }

  static List<String> _cachedCodes(SharedPreferences prefs) => prefs.getStringList(_cachedCodesKey) ?? [];

  /// Identifies this build's bundled strings: the app version plus a hash of the bundled language files,
  /// so an update that changes any bundled text invalidates the server strings cached before it.
  static String bundleStamp = '${AppConstants.appVersion}';

  /// Removes every cached server language (strings, version and ETag) when [currentBuild] differs from
  /// the build that cached them, then records [currentBuild]. Returns whether anything was dropped.
  static bool clearCacheIfBuildChanged(SharedPreferences prefs, String currentBuild) {
    final String? cachedBuild = prefs.getString(_cacheBuildKey);
    if (cachedBuild == currentBuild) return false;
    final List<String> codes = _cachedCodes(prefs);
    for (final String code in codes) {
      prefs.remove('$_cachePrefix$code');
    }
    prefs.remove(_cachedCodesKey);
    prefs.setString(_cacheBuildKey, currentBuild);
    return codes.isNotEmpty;
  }

  /// FNV-1a (32 bit): unlike String.hashCode it is the same on every run and Dart version.
  static String stableHash(String text) {
    int hash = 0x811c9dc5;
    for (final int unit in text.codeUnits) {
      hash ^= unit;
      hash = (hash * 0x01000193) & 0xffffffff;
    }
    return hash.toRadixString(16);
  }

  /// Makes sure [language] has strings in the GetX translations, so a language picked for
  /// the first time shows English (never raw keys) until its server strings arrive.
  static void ensureRegistered(LanguageModel language, SharedPreferences prefs) {
    if (Get.translations.containsKey(language.translationKey)) return;
    final Map<String, String> strings = baseStrings(language.languageCode, prefs: prefs);
    final CachedTranslation? cached = readCache(prefs, language.code);
    if (cached != null) strings.addAll(cached.strings);
    Get.translations[language.translationKey] = strings;
  }

  /// Fetches the server strings of [language] and lays them over the current ones.
  /// Skips the call when the cached copy already has the configuration's version; sends the
  /// cached ETag so an unchanged set answers 304. Returns the fresh set, or null when nothing
  /// changed or the server had none (404, offline, old backend).
  static Future<CachedTranslation?> fetch(LanguageModel language, SharedPreferences prefs) async {
    final CachedTranslation? cached = readCache(prefs, language.code);
    if (cached != null && language.translationVersion != null && cached.version == language.translationVersion) {
      return null;
    }

    final ApiClient apiClient = Get.find<ApiClient>();
    final String? etag = cached?.etag ?? (cached?.version != null ? '"${cached!.version}"' : null);
    final Response response = await apiClient.getData(
      '${AppConstants.translationsUri}${Uri.encodeComponent(language.code)}',
      headers: etag != null ? apiClient.headersWith({'If-None-Match': etag}) : null,
    );
    if (response.statusCode != 200 || response.body is! Map) return null;

    final dynamic content = response.body['content'];
    if (content is! Map || content['strings'] is! Map) return null;
    final String? version = content['version']?.toString();
    final String? headerEtag = response.headers?['etag'];
    final String? direction = content['direction']?.toString().toLowerCase();
    final CachedTranslation fresh = CachedTranslation(
      code: language.code,
      translationKey: language.translationKey,
      direction: direction == 'rtl' || direction == 'ltr' ? direction : language.direction,
      version: version,
      etag: (headerEtag != null && headerEtag.isNotEmpty) ? headerEtag : (version != null ? '"$version"' : null),
      strings: _stringMap(content['strings']),
    );
    await _writeCache(prefs, fresh);

    // bundled -> cached (already in the map) -> fresh
    ensureRegistered(language, prefs);
    Get.translations[language.translationKey]!.addAll(fresh.strings);
    return fresh;
  }
}

Map<String, String> _stringMap(dynamic source) {
  final Map<String, String> strings = {};
  if (source is Map) {
    source.forEach((key, value) {
      if (value != null) strings[key.toString()] = value.toString();
    });
  }
  return strings;
}
