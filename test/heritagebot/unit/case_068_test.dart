
// HERITAGEBOT - TEST CASE 068 (REVISED)
// Proponent: James Stephen O. Ramos
// Module: User Profile Management
// Unit: Update Preferred Language
// Description: Select supported language.
// Expected: Save language preference.
//
// REVISED INPUT:
// Filipino / Tagalog instead of Cebuano.
// Filipino is supported by the current app.
//
// Only the test file is changed.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:heritagebot/main.dart' as app;
import 'package:heritagebot/services/language_service.dart';

import '../support/contributor_flow.dart';
import '../support/heritagebot_fixtures.dart';

const FakeAuthAccount kTourist = FakeAuthAccount(
  uid: 'case068-tourist-uid',
  email: 'case068.tourist@heritagebot.test',
  password: 'Case068Pass!',
  displayName: 'Andrea Villanueva',
);

const String kLanguage = 'Filipino / Tagalog';
const String kLanguageCode = 'fil';

late HeritageBotTestBackend backend;

void main() {
  setUpAll(() async {
    backend = await HeritageBotTestBackend.install(
      accounts: [kTourist],
    );
  });

  setUp(() async {
    SharedPreferences.setMockInitialValues({});

    await backend.reset();
    backend.seedTourist(kTourist);

    LanguageController.current.value =
        supportedLanguages.first;
  });

  testWidgets(
    'CASE-068 - Select supported language',
    (WidgetTester tester) async {
      usePhoneSurface(tester);

      // STEP 1: Log in and open Profile.
      await signInBeforeLaunch(kTourist);

      await launchAuthGate(
        tester,
        until: app.MainShell,
      );

      await openProfileTab(tester);

      final languageBefore =
          LanguageController.current.value.code;

      // STEP 2: Find the language dropdown.
      final dropdown = find.descendant(
        of: profileScreen,
        matching: find.byType(
          DropdownButtonFormField<String>,
        ),
      );

      await scrollUntilBuilt(
        tester,
        dropdown,
        screen: app.ProfileScreen,
      );

      expect(dropdown, findsOneWidget);

      // STEP 3: Open the available languages.
      await tapVisible(tester, dropdown);

      await pumpFor(
        tester,
        const Duration(milliseconds: 400),
      );

      final offered = tester
          .widgetList<DropdownMenuItem<String>>(
            find.byType(DropdownMenuItem<String>),
          )
          .map((item) => item.value)
          .whereType<String>()
          .toSet();

      expect(
        offered.contains(kLanguageCode),
        isTrue,
        reason:
            'Filipino must be offered by the '
            'preferred language dropdown.',
      );

      // STEP 4: Select Filipino / Tagalog.
      final filipinoOption = find.text(kLanguage);

      expect(filipinoOption, findsWidgets);

      await tester.tap(filipinoOption.last);

      await pumpFor(
        tester,
        const Duration(milliseconds: 700),
      );

      // STEP 5: Check saved SharedPreferences.
      final prefs = await SharedPreferences.getInstance();

      final savedGlobal = prefs.getString(
        'heritagebot_preferred_language',
      );

      final savedForUser = prefs.getString(
        'heritagebot_user_language_${kTourist.uid}',
      );

      final current =
          LanguageController.current.value;

      final messages = shownSnackBarTexts(tester);

      final observed = <String, Object?>{
        'languagePreferenceSaved':
            savedForUser == kLanguageCode &&
            savedGlobal == kLanguageCode,

        'correctLanguageStored':
            current.code == kLanguageCode &&
            languageByCode(kLanguageCode).name ==
                kLanguage,

        'confirmationVisible':
            messages.isNotEmpty,
      };

      printOnFailure(
        'CASE-068 observed: $observed\n'
        'offered=$offered\n'
        'languageBefore=$languageBefore\n'
        'current=${current.code}/${current.name}\n'
        'savedGlobal=$savedGlobal\n'
        'savedForUser=$savedForUser\n'
        'messages=$messages',
      );

      expect(
        observed['languagePreferenceSaved'],
        equals(true),
        reason:
            'CASE-068: the selected language '
            'must be saved.',
      );

      expect(
        observed['correctLanguageStored'],
        equals(true),
        reason:
            'CASE-068: Filipino must be '
            'the active preferred language.',
      );

      expect(
        observed['confirmationVisible'],
        equals(true),
        reason:
            'CASE-068: the app should show '
            'a language-saved confirmation.',
      );

      await unmountApp(tester);
    },
  );
}
