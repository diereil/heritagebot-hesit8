
// HERITAGEBOT - INTEGRATION TEST INT-032
//
// Proponent: James Stephen O. Ramos
// Module: User Profile + Narrative Translation
// Description: Save language preference
//
// Expected:
// 1. languagePreferenceStored = true
// 2. translationUsesPreference = true
//
// Real ProfileScreen, LanguageService,
// and LanguageController.
// Fake Firebase and SharedPreferences.
// No production lib/ changes.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:heritagebot/main.dart' as app;
import 'package:heritagebot/services/language_service.dart';

import '../support/admin_operations_flow.dart';

const tourist = FakeAuthAccount(
  uid: 'int032-tourist',
  email: 'int032@heritagebot.test',
  password: 'Int032TestPass!',
  displayName: 'INT032 Tourist',
  emailVerified: true,
);

late HeritageBotTestBackend backend;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    backend = await HeritageBotTestBackend.install(
      accounts: [tourist],
    );
  });

  setUp(() async {
    await backend.reset();

    backend.seedTourist(tourist);

    SharedPreferences.setMockInitialValues({});

    await LanguageController.setLanguageCode(
      'en',
      save: false,
    );
  });

  testWidgets(
    'INT-032 - Save language preference',
    (WidgetTester tester) async {
      usePhoneSurface(tester);

      // STEP 1: Authenticate tourist.
      await signInBeforeLaunch(tourist);

      // STEP 2: Open the real ProfileScreen.
      await tester.pumpWidget(
        testAppShell(
          home: app.ProfileScreen(),
        ),
      );

      await tester.pump();

      await tester.pump(
        const Duration(milliseconds: 200),
      );

      // STEP 3: Find real language selector.
      final selector = find.byWidgetPredicate(
        (widget) =>
            widget is DropdownButtonFormField<String> &&
            widget.decoration.labelText ==
                appText('en', 'preferredLanguage'),
      );

      expect(
        selector,
        findsOneWidget,
        reason:
            'INT-032: Profile language selector '
            'must be displayed.',
      );

      final languageSelector =
          tester.widget<DropdownButtonFormField<String>>(
        selector,
      );

      expect(
        languageSelector.onChanged,
        isNotNull,
      );

      // STEP 4: Select Japanese.
      languageSelector.onChanged!('ja');

      await tester.pump();

      await tester.pump(
        const Duration(milliseconds: 200),
      );

      // STEP 5: Read actual stored preference.
      final saved = await LanguageService()
          .getPreferredLanguageCode();

      final narrativeLanguage = await LanguageService()
          .getPreferredLanguage();

      final languagePreferenceStored =
          saved == 'ja';

      final translationUsesPreference =
          narrativeLanguage.code == 'ja' &&
          narrativeLanguage.storyInstruction ==
              languageByCode('ja').storyInstruction &&
          LanguageController.current.value.code ==
              'ja';

      // STEP 6: Observed results.
      final observed = <String, bool>{
        'languagePreferenceStored':
            languagePreferenceStored,
        'translationUsesPreference':
            translationUsesPreference,
      };

      printOnFailure('INT-032 observed=$observed');

      // STEP 7: Assertions.
      expect(
        observed['languagePreferenceStored'],
        equals(true),
        reason:
            'INT-032: Preferred language must '
            'be saved correctly.',
      );

      expect(
        observed['translationUsesPreference'],
        equals(true),
        reason:
            'INT-032: Narrative language selection '
            'must use the saved language.',
      );

      await unmountApp(tester);
    },
  );
}
