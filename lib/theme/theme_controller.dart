import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:ride_sharing_user_app/util/app_constants.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ThemeController extends GetxController with WidgetsBindingObserver implements GetxService {
  final SharedPreferences sharedPreferences;
  ThemeController({required this.sharedPreferences}) {
    _loadCurrentTheme();
    WidgetsBinding.instance.addObserver(this);
  }

  String _lightMap = '[]';
  String _darkMap = '[]';

  String get lightMap => _lightMap;
  String get darkMap => _darkMap;

  ThemeMode _themeMode = ThemeMode.light;
  /// The driver's choice: follow the system, or always light / dark.
  ThemeMode get themeMode => _themeMode;

  /// Whether the dark theme is showing right now ("system" resolved against the device setting).
  bool get darkTheme => _themeMode == ThemeMode.system
      ? WidgetsBinding.instance.platformDispatcher.platformBrightness == Brightness.dark
      : _themeMode == ThemeMode.dark;

  void toggleTheme() => setThemeMode(darkTheme ? ThemeMode.light : ThemeMode.dark);

  void changeThemeSetting(bool theme) => setThemeMode(theme ? ThemeMode.dark : ThemeMode.light);

  void setThemeMode(ThemeMode mode) {
    _themeMode = mode;
    sharedPreferences.setString(AppConstants.themeMode, mode.name);
    // Kept in sync for code that still reads the old bool.
    sharedPreferences.setBool(AppConstants.theme, darkTheme);
    update();
  }

  @override
  void didChangePlatformBrightness() {
    if (_themeMode == ThemeMode.system) {
      sharedPreferences.setBool(AppConstants.theme, darkTheme);
      update();
    }
  }

  void _loadCurrentTheme() async {
    final String? savedMode = sharedPreferences.getString(AppConstants.themeMode);
    _themeMode = ThemeMode.values.firstWhereOrNull((mode) => mode.name == savedMode)
        ?? ((sharedPreferences.getBool(AppConstants.theme) ?? false) ? ThemeMode.dark : ThemeMode.light);
    update();
    _lightMap = await rootBundle.loadString('assets/map/light_map.json');
    _darkMap = await rootBundle.loadString('assets/map/dark_map.json');
    update();
  }
}
