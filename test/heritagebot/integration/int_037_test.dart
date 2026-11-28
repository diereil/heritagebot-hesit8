
// HERITAGEBOT - INTEGRATION TEST INT-037
//
// Module: System Settings + Tourist Language Options
// Description: Apply language configuration
//
// Expected:
// 1. languageConfigSaved = true
// 2. touristOptionsUpdated = true
//
// Real production services and ProfileScreen.
// Fake Firebase only.
// No production lib/ changes.

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:heritagebot/main.dart' as app;
import 'package:heritagebot/models/user_profile.dart';
import 'package:heritagebot/services/language_service.dart';
import 'package:heritagebot/services/system_settings_service.dart';
import 'package:heritagebot/services/user_service.dart';

import '../support/admin_operations_flow.dart';

const tourist = FakeAuthAccount(
  uid: 'int037-tourist',
  email: 'int037.tourist@heritagebot.test',
  password: 'Int037TestPassword!',
  displayName: 'INT-037 Tourist',
  emailVerified: true,
);

late HeritageBotTestBackend backend;

void main() {
  setUpAll(() async {
    backend = await HeritageBotTestBackend.install(
      accounts: [kAdminAccount, tourist],
    );
  });

  setUp(() async {
    await backend.reset();
    backend.seedTourist(tourist);
  });

  testWidgets(
    'INT-037 - Apply language configuration',
    (tester) async {
      usePhoneSurface(tester);

      // STEP 1: Authenticate administrator.
      await signInBeforeLaunch(kAdminAccount);

      final settingsService = SystemSettingsService();

      // STEP 2: Save actual administrator settings.
      final saved = await settingsService.saveSettings(
        enabledLanguageCodes: {'en', 'fil'},
        notificationsEnabled: true,
      );

      // STEP 3: Reload persisted settings.
      final reloaded = await settingsService.getSettings();

      final savedCodes = Set<String>.from(
        reloaded.enabledLanguageCodes,
      );

      final languageConfigSaved =
          saved.enabledLanguageCodes.contains('en') &&
          saved.enabledLanguageCodes.contains('fil') &&
          savedCodes.contains('en') &&
          savedCodes.contains('fil') &&
          !savedCodes.contains('ja') &&
          !savedCodes.contains('ko');

      // STEP 4: Apply runtime settings.
      await settingsService.loadRuntimeSettings();

      // STEP 5: Authenticate tourist.
      await FirebaseAuth.instance.signOut();
      await signInBeforeLaunch(tourist);

      await UserService().savePublicProfile(
        firebaseUser: FirebaseAuth.instance.currentUser!,
        fullName: 'INT-037 Tourist',
        role: UserRoles.tourist,
        preferredLanguage: 'en',
      );

      await LanguageController.setLanguageCode(
        'en',
        save: false,
      );

      // STEP 6: Open actual ProfileScreen.
      await tester.pumpWidget(
        testAppShell(
          home: app.ProfileScreen(),
        ),
      );

      await pumpFor(
        tester,
        const Duration(milliseconds: 350),
      );

      // STEP 7: Find the language selector.
      final selector = find.byType(
        DropdownButtonFormField<String>,
      );

      await tester.scrollUntilVisible(
        selector,
        180,
        scrollable: find.byType(Scrollable).first,
        maxScrolls: 15,
      );

      await tester.pump();

      expect(
        selector,
        findsOneWidget,
        reason: 'Tourist language selector must exist.',
      );

      // STEP 8: Access the actual inner DropdownButton.
      //
      // FIX: DropdownButtonFormField does not expose
      // a public items getter. Its underlying
      // DropdownButton does.

      final dropdownFinder = find.descendant(
        of: selector,
        matching: find.byType(DropdownButton<String>),
      );

      expect(
        dropdownFinder,
        findsOneWidget,
        reason:
            'The language field must contain '
            'a DropdownButton<String>.',
      );

      final dropdown = tester.widget<DropdownButton<String>>(
        dropdownFinder,
      );

      final visibleCodes = dropdown.items
              ?.map((item) => item.value)
              .whereType<String>()
              .toSet() ??
          <String>{};

      // STEP 9: Verify actual tourist options.
      final touristOptionsUpdated =
          visibleCodes.contains('en') &&
          visibleCodes.contains('fil') &&
          !visibleCodes.contains('ko') &&
          !visibleCodes.contains('ja');

      final observed = <String, Object?>{
        'languageConfigSaved': languageConfigSaved,
        'touristOptionsUpdated': touristOptionsUpdated,
      };

      print(
        'INT-037 observed=$observed\n'
        'Saved Codes=$savedCodes\n'
        'Tourist Dropdown Codes=$visibleCodes',
      );

      // STEP 10: Original expected results.
      expect(
        observed['languageConfigSaved'],
        equals(true),
        reason:
            'INT-037: Admin language settings '
            'must be saved.',
      );

      expect(
        observed['touristOptionsUpdated'],
        equals(true),
        reason:
            'INT-037: Tourist language dropdown '
            'must reflect enabled languages.',
      );

      await unmountApp(tester);
    },
  );
}
