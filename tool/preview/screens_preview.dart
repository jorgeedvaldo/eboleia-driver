// Renders real app screens (unchanged widgets and controllers) without Firebase
// or a backend, so the redesign can be checked visually on web.
//
// Development tool only: it is not part of the app bundle. Build it with
//   flutter build web -t tool/preview/screens_preview.dart -o build/screens --no-web-resources-cdn
// and open build/screens/index.html#<screen> (sign_in, otp_login, forgot_password,
// sign_up, maintenance, help). Append `-dark` for the dark theme.
//
// The configuration below is a local preview fixture (only the switches these
// screens read); no API is called and nothing is persisted on a server.
import 'package:material_ui/material_ui.dart';
import 'package:get/get.dart';
import 'package:ride_sharing_user_app/common_widgets/material_bridge_widget.dart';
import 'package:ride_sharing_user_app/features/auth/screens/forgot_password_screen.dart';
import 'package:ride_sharing_user_app/features/auth/screens/otp_log_in_screen.dart';
import 'package:ride_sharing_user_app/features/auth/screens/sign_in_screen.dart';
import 'package:ride_sharing_user_app/features/auth/screens/sign_up_screen.dart';
import 'package:ride_sharing_user_app/features/auth/domain/enums/verification_from_enum.dart';
import 'package:ride_sharing_user_app/features/help_and_support/screens/help_and_support_screen.dart';
import 'package:ride_sharing_user_app/features/maintainance_mode/screens/maintainance_screen.dart';
import 'package:ride_sharing_user_app/features/splash/controllers/splash_controller.dart';
import 'package:ride_sharing_user_app/features/splash/domain/models/config_model.dart';
import 'package:ride_sharing_user_app/helper/di_container.dart' as di;
import 'package:ride_sharing_user_app/localization/messages.dart';
import 'package:ride_sharing_user_app/theme/dark_theme.dart';
import 'package:ride_sharing_user_app/theme/light_theme.dart';
import 'package:ride_sharing_user_app/util/app_constants.dart';

class _PreviewSplashController extends SplashController {
  final ConfigModel _fixture;

  _PreviewSplashController(this._fixture) : super(splashServiceInterface: Get.find());

  @override
  ConfigModel? get config => _fixture;
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final Map<String, Map<String, String>> languages = await di.init();
  Get.replace<SplashController>(_PreviewSplashController(ConfigModel.fromJson(<String, dynamic>{
    'business_name': AppConstants.appName,
    'country_code': 'AO',
    'self_registration': true,
    'currency_symbol': 'Kz',
    'app_minimum_version_for_android': 1.0,
    'app_minimum_version_for_ios': 1.0,
    'fuel_types': <String>[],
    'driver_login_options': <String, dynamic>{'manual_login': true, 'otp_login': true, 'biometric_login': false},
  })));

  final String fragment = Uri.base.fragment;
  final bool dark = fragment.endsWith('-dark');
  final String name = fragment.replaceAll('-dark', '');

  runApp(GetMaterialApp(
    debugShowCheckedModeBanner: false,
    title: AppConstants.appName,
    translations: Messages(languages: languages),
    localizationsDelegates: GlobalMaterialLocalizations.delegates,
    supportedLocales: [Locale(AppConstants.defaultLanguage.languageCode, AppConstants.defaultLanguage.countryCode)],
    locale: Locale(AppConstants.defaultLanguage.languageCode, AppConstants.defaultLanguage.countryCode),
    fallbackLocale: Locale(AppConstants.languages[0].languageCode, AppConstants.languages[0].countryCode),
    // Same theme bridge as lib/main.dart: legacy widgets read the mapped theme.
    builder: (context, child) => Theme(
      data: dark ? darkTheme : lightTheme,
      // ignore: deprecated_member_use
      child: MaterialUiCompatibilityBridge(child: MaterialBridgeWidget(child: child!)),
    ),
    home: switch (name) {
      'otp_login' => const OtpLoginScreen(),
      'forgot_password' => const ForgotPasswordScreen(from: VerificationForm.resetPassword),
      'sign_up' => const SignUpScreen(),
      'maintenance' => const MaintenanceScreen(),
      'help' => const HelpAndSupportScreen(),
      _ => const SignInScreen(),
    },
  ));
}
