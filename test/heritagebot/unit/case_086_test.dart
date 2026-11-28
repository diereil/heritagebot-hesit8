
// HERITAGEBOT - TEST CASE 086 (REVISED)
// Proponent: James Stephen O. Ramos
// Module: Heritage Site Management
// Unit: Add Heritage Site
// Description: Omit required site name.
// Expected: Show required-field error.
//
// TEST TYPE: Flutter widget test.
// Firebase is mocked using in-memory Firestore.
//
// REAL CODE UNDER TEST:
// AdminHeritageSitesScreen
// -> HeritageSiteEditorScreen
// -> Save Heritage Site
// -> HeritageSiteService.createSite
// -> _validateSite
// -> Validation error.
//
// FIX:
// Open AdminHeritageSitesScreen directly to avoid
// the duplicate FloatingActionButton Hero tag error.
//
// IMPORTANT:
// The editor must stay open.
// The validation message must appear.
// No heritage site must be created or changed.
//
// NO PRODUCTION CODE CHANGES.

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:heritagebot/main.dart' as app;

import '../support/admin_flow.dart';

const String kSiteName = '';

const String kLocation =
    'Osmena Boulevard, Cebu City';

const String kFacts =
    'The Basilica Minore del Santo Nino was '
    'founded in 1565 and is the oldest '
    'Roman Catholic church in the Philippines.';

const String kExpectedError =
    'Please enter a valid heritage site name.';

// Accepts a message explicitly requiring a valid site name.
final RegExp kNameRequired = RegExp(
  r'(site )?name.*(required|enter|provide|missing|empty)'
  r'|(required|enter|provide).*site name',
  caseSensitive: false,
);

late HeritageBotTestBackend backend;

void main() {
  setUpAll(() async {
    backend = await HeritageBotTestBackend.install(
      accounts: [kAdminAccount],
    );
  });

  setUp(() async {
    await backend.reset();

    // STEP 1: Prepare existing site records.
    seedRegisteredSites(
      backend,
      [
        kMagellansCross,
        bundledSite('casa_gorordo'),
      ],
    );
  });

  testWidgets(
    'CASE-086 - Omit required site name',
    (WidgetTester tester) async {
      // STEP 2: Configure phone display.
      usePhoneSurface(tester);

      // STEP 3: Authenticate administrator.
      await openAdminShell(tester);

      // STEP 4: Open the REAL heritage-site
      // management screen directly.
      //
      // Bypasses the Hero error from the
      // AdminShell -> Sites navigation.

      await tester.pumpWidget(
        testAppShell(
          home: app.AdminHeritageSitesScreen(),
        ),
      );

      await tester.pump();

      await tester.pump(
        const Duration(milliseconds: 500),
      );

      expect(
        find.byType(app.AdminHeritageSitesScreen),
        findsOneWidget,
        reason:
            'The heritage site management '
            'screen must open.',
      );

      // STEP 5: Snapshot existing Firestore data.
      final before = <String, Map<String, dynamic>>{
        for (final entry in storedSites(backend).entries)
          entry.key: Map<String, dynamic>.of(entry.value),
      };

      expect(
        before.length,
        equals(2),
        reason:
            'Two heritage sites must exist '
            'before the invalid submission.',
      );

      // STEP 6: Open the actual Add Site editor.
      await openSiteEditor(tester);

      await tester.pump();

      expect(
        find.byType(app.HeritageSiteEditorScreen),
        findsOneWidget,
        reason:
            'The Add Site editor must be displayed.',
      );

      // STEP 7: Leave the Site Name blank.
      await enterEditorField(
        tester,
        'Site Name',
        kSiteName,
      );

      // STEP 8: Enter VALID values in all
      // other required fields.
      await enterEditorField(
        tester,
        'Location / Address',
        kLocation,
      );

      await enterEditorField(
        tester,
        'Latitude',
        '10.29436',
      );

      await enterEditorField(
        tester,
        'Longitude',
        '123.90207',
      );

      await enterEditorField(
        tester,
        'Detection Radius (meters)',
        '500',
      );

      await enterEditorField(
        tester,
        'Historical Information',
        kFacts,
      );

      // Optional reference field.
      await enterEditorField(
        tester,
        'Wikipedia / Reference Title',
        'Basilica del Santo Nino',
      );

      // STEP 9: Locate the REAL Save button.
      final saveButton = find.text(
        'Save Heritage Site',
      );

      await scrollUntilBuilt(
        tester,
        saveButton,
        screen: app.HeritageSiteEditorScreen,
      );

      expect(
        saveButton,
        findsOneWidget,
        reason:
            'The Save Heritage Site button '
            'must be available.',
      );

      // STEP 10: Attempt to save.
      //
      // IMPORTANT:
      // Do not use saveSiteEditor() here because
      // that helper may wait for the editor to
      // close. For invalid input, it must stay open.

      await tapVisible(
        tester,
        saveButton,
      );

      await tester.pump();

      await tester.pump(
        const Duration(milliseconds: 300),
      );

      // STEP 11: Confirm the editor did NOT close.
      final editorStillOpen = find
          .byType(app.HeritageSiteEditorScreen)
          .evaluate()
          .isNotEmpty;

      // STEP 12: Read the actual UI messages.
      final messages = shownSnackBarTexts(tester);

      // STEP 13: Read any field-level errors.
      final fieldErrors = tester
          .widgetList<InputDecorator>(
            find.descendant(
              of: siteEditorScreen,
              matching: find.byType(
                InputDecorator,
              ),
            ),
          )
          .map(
            (decorator) =>
                decorator.decoration.errorText,
          )
          .whereType<String>()
          .toList();

      // STEP 14: Verify the displayed error
      // specifically identifies the site name.
      final allErrors = [
        ...messages,
        ...fieldErrors,
      ];

      final correctNameError = allErrors.any(
        (message) =>
            message.contains(kExpectedError) ||
            kNameRequired.hasMatch(message),
      );

      // STEP 15: Read Firestore after Save attempt.
      final after = storedSites(backend);

      // STEP 16: Check all original documents
      // are preserved and no new site was added.
      final recordsUnchanged =
          before.length == after.length &&
          before.keys.every(
            (path) =>
                after.containsKey(path) &&
                mapEquals(
                  before[path],
                  after[path],
                ),
          );

      // STEP 17: Verify no blank-name record exists.
      final blankSiteStored = after.values.any(
        (doc) =>
            (doc['name'] ?? '')
                .toString()
                .trim()
                .isEmpty,
      );

      // STEP 18: Record actual observations.
      final observed = <String, Object?>{
        'heritageSiteSaved':
            !recordsUnchanged || blankSiteStored,

        'nameRequiredVisible':
            editorStillOpen && correctNameError,
      };

      // STEP 19: Diagnostic information.
      printOnFailure(
        'CASE-086 observed: $observed\n'
        'editorStillOpen=$editorStillOpen\n'
        'messages=$messages\n'
        'fieldErrors=$fieldErrors\n'
        'correctNameError=$correctNameError\n'
        'recordsUnchanged=$recordsUnchanged\n'
        'blankSiteStored=$blankSiteStored\n'
        'sitesBefore=${before.keys.toList()}\n'
        'sitesAfter=${after.keys.toList()}',
      );

      // STEP 20: Verify original expected results.
      expect(
        observed['heritageSiteSaved'],
        equals(false),
        reason:
            'CASE-086: a heritage site '
            'with an empty name must not '
            'be saved or modify existing data.',
      );

      expect(
        observed['nameRequiredVisible'],
        equals(true),
        reason:
            'CASE-086: the application must '
            'display a site-name validation '
            'error and keep the editor open.',
      );

      // STEP 21: Clean up.
      await unmountApp(tester);
    },
  );
}
