
// HERITAGEBOT - TEST CASE 066 (REVISED)
// Proponent: James Stephen O. Ramos
// Module: User Profile Management
// Unit: Manage Profile
// Description: Update valid profile setting.
// Expected: Save updated preferred language.
//
// REVISED SCOPE:
// Tests changing a profile preference, NOT editing the full name.
// Only the test file is changed.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:heritagebot/main.dart' as app;
import 'package:heritagebot/services/language_service.dart';

import '../support/contributor_flow.dart';
import '../support/heritagebot_fixtures.dart';

const FakeAuthAccount kTourist = FakeAuthAccount(
  uid: 'case066-tourist-uid',
  email: 'case066.tourist@heritagebot.test',
  password: 'Case066Pass!',
  displayName: 'Andrea Villanueva',
);

const String kLanguageCode = 'es';
const String kLanguageName = 'Spanish';
const String kProfilePath = 'users/case066-tourist-uid';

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
    'CASE-066 - Update valid profile setting',
    (WidgetTester tester) async {
      usePhoneSurface(tester);

      final before = Map<String, dynamic>.of(
        backend.firestore.documents[kProfilePath]!,
      );

      // STEP 1: Sign in and open Profile.
      await signInBeforeLaunch(kTourist);
      await launchAuthGate(
        tester,
        until: app.MainShell,
      );
      await openProfileTab(tester);

      // STEP 2: Find the real language dropdown.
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

      // STEP 3: Select Spanish.
      await tapVisible(tester, dropdown);
      await pumpFor(
        tester,
        const Duration(milliseconds: 400),
      );

      final spanish = find.text(kLanguageName);

      expect(
        spanish,
        findsWidgets,
        reason:
            'Spanish must be available in the '
            'preferred language dropdown.',
      );

      await tester.tap(spanish.last);

      await pumpFor(
        tester,
        const Duration(milliseconds: 700),
      );

      // STEP 4: Inspect persisted preference.
      final prefs = await SharedPreferences.getInstance();

      final savedGlobal = prefs.getString(
        'heritagebot_preferred_language',
      );

      final savedForUser = prefs.getString(
        'heritagebot_user_language_${kTourist.uid}',
      );

      final currentCode =
          LanguageController.current.value.code;

      final after =
          backend.firestore.documents[kProfilePath];

      final observed = <String, Object?>{
        'profileSettingUpdated':
            savedGlobal == kLanguageCode &&
            savedForUser == kLanguageCode &&
            currentCode == kLanguageCode,

        'accountDetailsPreserved':
            after?['fullName'] == before['fullName'] &&
            after?['email'] == before['email'] &&
            after?['role'] == before['role'],
      };

      printOnFailure(
        'CASE-066 observed: $observed\n'
        'savedGlobal=$savedGlobal\n'
        'savedForUser=$savedForUser\n'
        'currentCode=$currentCode\n'
        'before=$before\n'
        'after=$after',
      );

      expect(
        observed['profileSettingUpdated'],
        equals(true),
        reason:
            'CASE-066: the updated language '
            'preference must be saved.',
      );

      expect(
        observed['accountDetailsPreserved'],
        equals(true),
        reason:
            'CASE-066: updating a preference '
            'must preserve account information.',
      );

      await unmountApp(tester);
    },
  );
}
