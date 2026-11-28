
// HERITAGEBOT - TEST CASE 117
//
// Proponent: AI Knowledge Base / System Team
// Module: System Settings
// Unit: Save Settings
//
// Description:
// Administrator attempts to disable English,
// the required fallback language.
//
// Expected:
// The change is rejected, English remains enabled,
// and the invalid configuration is not saved.
//
// EXPECTED RESULTS:
// 1. englishDisableRejected = true
// 2. englishRemainsEnabled = true
// 3. invalidConfigurationNotSaved = true
// 4. settingsValidationVisible = true
//
// TEST TYPE:
// Flutter widget test (host VM).
//
// REAL CODE UNDER TEST:
// AdminSystemSettingsScreen
// SystemSettingsService
//
// TEST ENVIRONMENT:
// Fake Firebase
// No physical Android device
// No live Firebase
// No production lib/ changes.
//
// IMPORTANT:
// English is HeritageBot's required
// fallback language and cannot be disabled.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:heritagebot/services/system_settings_service.dart';

import '../support/admin_operations_flow.dart';

// --------------------------------------------------
// TEST BACKEND
// --------------------------------------------------

late HeritageBotTestBackend backend;

// --------------------------------------------------
// MAIN TEST
// --------------------------------------------------

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    backend = await HeritageBotTestBackend.install(
      accounts: [kAdminAccount],
    );
  });

  setUp(() async {
    await backend.reset();

    // Initial valid language configuration.
    seedSystemSettings(
      backend,
      enabledLanguageCodes: const [
        'en',
        'fil',
      ],
      notificationsEnabled: true,
    );
  });

  testWidgets(
    'CASE-117 - Administrator cannot disable '
    'English fallback language',
    (WidgetTester tester) async {
      usePhoneSurface(tester);

      // --------------------------------------------
      // STEP 1: AUTHENTICATE ADMINISTRATOR
      // --------------------------------------------

      await openAdminShell(tester);

      // --------------------------------------------
      // STEP 2: OPEN SYSTEM SETTINGS
      // --------------------------------------------

      await openSettingsTab(tester);

      // --------------------------------------------
      // STEP 3: VERIFY INITIAL CONFIGURATION
      // --------------------------------------------

      final settingsService =
          SystemSettingsService();

      final initialSettings =
          await settingsService.getSettings();

      final initialCodes = Set<String>.from(
        initialSettings.enabledLanguageCodes,
      );

      expect(
        initialCodes.contains('en'),
        isTrue,
        reason:
            'CASE-117: English must initially '
            'be enabled as the fallback language.',
      );

      // --------------------------------------------
      // STEP 4: FIND ENGLISH LANGUAGE CONTROL
      // --------------------------------------------

      final englishFinder =
          languageCheckbox('English');

      expect(
        englishFinder,
        findsOneWidget,
        reason:
            'CASE-117: English language '
            'control must exist.',
      );

      final englishBefore =
          tester.widget<CheckboxListTile>(
        englishFinder,
      );

      // --------------------------------------------
      // STEP 5: VERIFY ENGLISH IS REQUIRED
      // --------------------------------------------

      final englishInitiallyEnabled =
          englishBefore.value == true;

      final englishControlLocked =
          englishBefore.onChanged == null;

      final englishSubtitle =
          labelOf(englishBefore.subtitle);

      final settingsValidationVisible =
          englishInitiallyEnabled &&
          englishControlLocked &&
          englishSubtitle ==
              'Required fallback language';

      // --------------------------------------------
      // STEP 6: ATTEMPT TO DISABLE ENGLISH
      // --------------------------------------------

      // Use the real English language control.
      // Because the control is disabled,
      // tapping it must not change its value.

      await tapLanguageCheckbox(
        tester,
        'English',
      );

      await pumpFor(
        tester,
        const Duration(milliseconds: 200),
      );

      // --------------------------------------------
      // STEP 7: VERIFY ENGLISH REMAINS CHECKED
      // --------------------------------------------

      final englishAfter =
          tester.widget<CheckboxListTile>(
        englishFinder,
      );

      final englishDisableRejected =
          englishAfter.value == true &&
          englishAfter.onChanged == null;

      // --------------------------------------------
      // STEP 8: SAVE SETTINGS
      // --------------------------------------------

      await tapSettingsButton(
        tester,
        'Save Settings',
      );

      await pumpFor(
        tester,
        const Duration(milliseconds: 800),
      );

      // --------------------------------------------
      // STEP 9: RELOAD STORED SETTINGS
      // --------------------------------------------

      final savedSettings =
          await settingsService.getSettings();

      final savedCodes = Set<String>.from(
        savedSettings.enabledLanguageCodes,
      );

      // --------------------------------------------
      // STEP 10: VERIFY ENGLISH REMAINS ENABLED
      // --------------------------------------------

      final englishRemainsEnabled =
          savedCodes.contains('en');

      // --------------------------------------------
      // STEP 11: VERIFY INVALID CONFIGURATION
      // WAS NOT SAVED
      // --------------------------------------------

      final invalidConfigurationNotSaved =
          savedCodes.contains('en') &&
          savedCodes.containsAll(initialCodes);

      // --------------------------------------------
      // STEP 12: READ UI FEEDBACK
      // --------------------------------------------

      final uiMessages =
          shownSnackBarTexts(tester);

      // --------------------------------------------
      // STEP 13: OBSERVED RESULTS
      // --------------------------------------------

      final observed = <String, bool>{
        'englishDisableRejected':
            englishDisableRejected,
        'englishRemainsEnabled':
            englishRemainsEnabled,
        'invalidConfigurationNotSaved':
            invalidConfigurationNotSaved,
        'settingsValidationVisible':
            settingsValidationVisible,
      };

      // --------------------------------------------
      // STEP 14: PRINT RESULTS
      // --------------------------------------------

      print(
        '\n========== CASE-117 RESULT ==========\n'
        'Description=Administrator attempts '
        'to disable English fallback language\n'
        'Initial Languages=$initialCodes\n'
        'Saved Languages=$savedCodes\n'
        'English Initially Enabled='
        '$englishInitiallyEnabled\n'
        'English Control Locked='
        '$englishControlLocked\n'
        'English Subtitle=$englishSubtitle\n'
        'English After Attempt='
        '${englishAfter.value}\n'
        'UI Messages=$uiMessages\n'
        'Observed=$observed\n'
        '====================================\n',
      );

      // --------------------------------------------
      // STEP 15: REQUIRED ASSERTIONS
      // --------------------------------------------

      expect(
        observed['englishDisableRejected'],
        equals(true),
        reason:
            'CASE-117: Administrator must '
            'not be able to disable English.',
      );

      expect(
        observed['englishRemainsEnabled'],
        equals(true),
        reason:
            'CASE-117: English must remain '
            'enabled after saving settings.',
      );

      expect(
        observed['invalidConfigurationNotSaved'],
        equals(true),
        reason:
            'CASE-117: System settings must '
            'not store a configuration '
            'without the English fallback.',
      );

      expect(
        observed['settingsValidationVisible'],
        equals(true),
        reason:
            'CASE-117: English must be '
            'locked and labeled as the '
            'required fallback language.',
      );

      // --------------------------------------------
      // STEP 16: CLEANUP
      // --------------------------------------------

      await unmountApp(tester);
    },
  );
}
