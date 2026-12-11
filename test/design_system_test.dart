import 'dart:convert';
import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ride_sharing_user_app/core/animations/splash_animation.dart';
import 'package:ride_sharing_user_app/core/theme/app_colors.dart';
import 'package:ride_sharing_user_app/core/theme/app_theme.dart';
import 'package:ride_sharing_user_app/core/widgets/app_availability_switch.dart';
import 'package:ride_sharing_user_app/core/widgets/app_button.dart';
import 'package:ride_sharing_user_app/util/app_constants.dart';

Widget _host(Widget child, {bool disableAnimations = false}) => MaterialApp(
      theme: AppTheme.light,
      home: MediaQuery(
        data: MediaQueryData(size: const Size(414, 896), disableAnimations: disableAnimations),
        child: Scaffold(body: child),
      ),
    );

void main() {
  group('translations', () {
    final Map<String, dynamic> en = json.decode(File('assets/language/en.json').readAsStringSync());
    final Map<String, dynamic> pt = json.decode(File('assets/language/pt.json').readAsStringSync());

    test('pt.json has every English key, with a text for each', () {
      expect(pt.keys.toSet(), en.keys.toSet());
      for (final MapEntry<String, dynamic> entry in pt.entries) {
        expect((entry.value as String).trim(), isNotEmpty, reason: entry.key);
      }
    });

    test('Portuguese is bundled and is the default language', () {
      expect(AppConstants.defaultLanguage.languageCode, 'pt');
      expect(AppConstants.languages.first.languageCode, 'en', reason: 'English stays the fallback base');
    });
  });

  group('AppButton', () {
    testWidgets('calls onPressed when enabled', (tester) async {
      int taps = 0;
      await tester.pumpWidget(_host(AppButton(label: 'Aceitar', onPressed: () => taps++)));
      await tester.tap(find.text('Aceitar'));
      expect(taps, 1);
    });

    testWidgets('ignores taps and shows progress while loading', (tester) async {
      int taps = 0;
      await tester.pumpWidget(_host(AppButton(label: 'Aceitar', isLoading: true, onPressed: () => taps++)));
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      await tester.tap(find.byType(AppButton));
      expect(taps, 0);
    });
  });

  testWidgets('AppAvailabilitySwitch reports the new state', (tester) async {
    bool? value;
    await tester.pumpWidget(_host(AppAvailabilitySwitch(
      isOnline: false,
      onChanged: (v) => value = v,
      onlineTitle: 'Está online',
      offlineTitle: 'Está offline',
      onlineSubtitle: '',
      offlineSubtitle: '',
    )));
    expect(find.text('Está offline'), findsOneWidget);
    await tester.tap(find.byType(Switch));
    expect(value, isTrue);
  });

  group('SplashAnimation', () {
    testWidgets('runs the intro and keeps looping without errors', (tester) async {
      await tester.pumpWidget(_host(const SplashAnimation()));
      for (int i = 0; i < 30; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(tester.takeException(), isNull);
      expect(find.byType(SplashAnimation), findsOneWidget);
    });

    testWidgets('shows the final frame at once with reduced motion', (tester) async {
      await tester.pumpWidget(_host(const SplashAnimation(), disableAnimations: true));
      await tester.pump();
      expect(tester.takeException(), isNull);
      expect(tester.hasRunningAnimations, isFalse);
    });
  });

  test('brand palette', () {
    expect(AppColors.primary, const Color(0xFFFF7900));
    expect(AppColors.primaryDark, const Color(0xFFE65100));
    expect(AppTheme.light.primaryColor, AppColors.primary);
  });
}
