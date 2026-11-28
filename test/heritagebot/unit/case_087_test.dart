
// HERITAGEBOT - TEST CASE 087 (FIXED)
// Proponent: James Stephen O. Ramos
// Module: Heritage Site Management
// Unit: Edit Heritage Site
// Description: Update existing site details
// Expected: Save edited heritage site
//
// TEST TYPE: Flutter widget test.
// Firebase is mocked using in-memory Firestore.
//
// REAL CODE UNDER TEST:
// AdminHeritageSitesScreen
// -> HeritageSiteEditorScreen
// -> HeritageSiteService.updateSite
// -> Firestore
// -> Runtime heritage sites.
//
// FIXES:
// 1. Avoid duplicate Hero navigation error.
// 2. Avoid unnecessary post-edit readEditorField calls.
// 3. Use supported listedSites properties.
// 4. Verify saved Firestore information.
// 5. Verify administrator list and runtime updates.
// 6. Preserve original test expectations.
//
// NO PRODUCTION CODE CHANGES.

import 'package:flutter_test/flutter_test.dart';

import 'package:heritagebot/main.dart' as app;
import 'package:heritagebot/models/heritage_place.dart';

import '../support/admin_flow.dart';

// --------------------------------------------------
// TEST DATA
// --------------------------------------------------

const String kNewLocation =
    'Magallanes corner P. Burgos Street, Cebu City';

const String kNewRadius = '750';

const String kNewFacts =
    "Magellan's Cross was planted in 1521 by "
    "Ferdinand Magellan's expedition. "
    'The original cross is said to be encased '
    'in the tindalo wood cross that visitors '
    'see today inside the octagonal chapel.';

late HeritageBotTestBackend backend;

void main() {
  // --------------------------------------------------
  // SETUP
  // --------------------------------------------------

  setUpAll(() async {
    backend = await HeritageBotTestBackend.install(
      accounts: [kAdminAccount],
    );
  });

  setUp(() async {
    await backend.reset();

    seedRegisteredSites(
      backend,
      [
        kMagellansCross,
        bundledSite('casa_gorordo'),
      ],
    );
  });

  // --------------------------------------------------
  // CASE-087: UPDATE EXISTING SITE
  // --------------------------------------------------

  testWidgets(
    'CASE-087 - Update existing site details',
    (WidgetTester tester) async {
      // STEP 1: Configure phone screen.
      usePhoneSurface(tester);

      // STEP 2: Authenticate administrator.
      await openAdminShell(tester);

      // STEP 3: Open the real heritage-site
      // management screen directly.
      //
      // This avoids the duplicate Hero-tag
      // error from AdminShell navigation.

      await tester.pumpWidget(
        testAppShell(
          home: app.AdminHeritageSitesScreen(),
        ),
      );

      await tester.pump();

      await tester.pump(
        const Duration(milliseconds: 500),
      );

      // STEP 4: Verify management screen.
      expect(
        find.byType(app.AdminHeritageSitesScreen),
        findsOneWidget,
        reason:
            'The real heritage site management '
            'screen must be displayed.',
      );

      // STEP 5: Get original site record.
      final path =
          'heritage_sites/${kMagellansCross.id}';

      final originalDocument =
          storedSites(backend)[path];

      expect(
        originalDocument,
        isNotNull,
        reason:
            "Magellan's Cross must exist "
            'before editing.',
      );

      final before = Map<String, dynamic>.of(
        originalDocument!,
      );

      final countBefore = storedSites(backend).length;

      expect(
        countBefore,
        equals(2),
        reason:
            'Two original heritage sites '
            'must exist before editing.',
      );

      // STEP 6: Open Edit for Magellan's Cross.
      await openSiteEditor(
        tester,
        siteName: kMagellansCross.name,
      );

      await tester.pump();

      // STEP 7: Verify the real editor opened.
      expect(
        find.byType(app.HeritageSiteEditorScreen),
        findsOneWidget,
        reason:
            'The real HeritageSiteEditorScreen '
            'must open for editing.',
      );

      // STEP 8: Read original prefilled fields.
      final prefilledName = await readEditorField(
        tester,
        'Site Name',
      );

      final prefilledLocation = await readEditorField(
        tester,
        'Location / Address',
      );

      // STEP 9: Verify original values.
      expect(
        prefilledName,
        equals(before['name']),
        reason:
            'The editor must contain the '
            'correct original site name.',
      );

      expect(
        prefilledLocation,
        equals(before['location']),
        reason:
            'The editor must contain the '
            'correct original location.',
      );

      // STEP 10: Update Location / Address.
      await enterEditorField(
        tester,
        'Location / Address',
        kNewLocation,
      );

      // STEP 11: Update Detection Radius.
      await enterEditorField(
        tester,
        'Detection Radius (meters)',
        kNewRadius,
      );

      // STEP 12: Update Historical Information.
      await enterEditorField(
        tester,
        'Historical Information',
        kNewFacts,
      );

      // IMPORTANT:
      // Do not call readEditorField again after
      // entering data. The previous failure was
      // caused by scrolling to an unavailable
      // element during the extra read operation.
      //
      // Updated values are verified directly
      // using Firestore after saving.

      // STEP 13: Save through the real editor.
      final closed = await saveSiteEditor(tester);

      // STEP 14: Read actual UI feedback.
      final messages = shownSnackBarTexts(tester);

      // STEP 15: Read updated Firestore records.
      final stored = storedSites(backend);

      final after = stored[path];

      // STEP 16: Check editor navigation.
      final editorClosed = find
          .byType(app.HeritageSiteEditorScreen)
          .evaluate()
          .isEmpty;

      final managementVisible = find
          .byType(app.AdminHeritageSitesScreen)
          .evaluate()
          .isNotEmpty;

      final returnedToList =
          closed && editorClosed && managementVisible;

      // STEP 17: Verify timestamp.
      //
      // Two writes can happen in the same
      // millisecond, so equality is allowed.

      final beforeUpdated = before['updatedAtMillis'];
      final afterUpdated = after?['updatedAtMillis'];

      final timestampValid =
          afterUpdated is int &&
          (beforeUpdated == null ||
              (beforeUpdated is int &&
                  afterUpdated >= beforeUpdated));

      // STEP 18: Verify actual saved values.
      final updatedCorrectly =
          after != null &&
          after['id'] == kMagellansCross.id &&
          after['name'] == before['name'] &&
          after['location'] == kNewLocation &&
          after['detectionRadiusMeters'] == 750.0 &&
          after['historicalFacts'] == kNewFacts &&
          after['lat'] == before['lat'] &&
          after['lng'] == before['lng'] &&
          after['createdAtMillis'] ==
              before['createdAtMillis'] &&
          timestampValid;

      // STEP 19: Check no duplicate was created.
      final noDuplicateCreated =
          stored.length == countBefore;

      // STEP 20: Read the refreshed site list.
      final listed = await listedSites(tester);

      // STEP 21: Verify updated site is listed.
      //
      // FIXED:
      // listedSites exposes the site name
      // and location. Do not assume its
      // result exposes id or detectionRadiusMeters.
      //
      // Those properties are checked separately
      // using Firestore and runtime site records.

      final siteVisibleInList = listed.any(
        (site) =>
            site.name == kMagellansCross.name &&
            site.location == kNewLocation,
      );

      // STEP 22: Read updated runtime sites.
      final runtime = heritagePlaces
          .where(
            (site) =>
                site.id == kMagellansCross.id,
          )
          .toList();

      // STEP 23: Verify runtime information.
      final runtimeUpdated =
          runtime.length == 1 &&
          runtime.single.location == kNewLocation &&
          runtime.single.detectionRadiusMeters ==
              750.0 &&
          runtime.single.historicalFacts == kNewFacts;

      // STEP 24: Record observed behavior.
      final observed = <String, Object?>{
        'heritageSiteUpdated':
            returnedToList &&
            messages.contains(
              'Heritage site updated.',
            ) &&
            noDuplicateCreated &&
            updatedCorrectly,

        'changesPersisted':
            updatedCorrectly &&
            siteVisibleInList &&
            runtimeUpdated,
      };

      // STEP 25: Print useful diagnostics.
      printOnFailure(
        'CASE-087 observed: $observed\n'
        'prefilledName=$prefilledName\n'
        'prefilledLocation=$prefilledLocation\n'
        'closed=$closed\n'
        'editorClosed=$editorClosed\n'
        'managementVisible=$managementVisible\n'
        'returnedToList=$returnedToList\n'
        'messages=$messages\n'
        'countBefore=$countBefore\n'
        'countAfter=${stored.length}\n'
        'before=$before\n'
        'after=$after\n'
        'timestampValid=$timestampValid\n'
        'updatedCorrectly=$updatedCorrectly\n'
        'noDuplicateCreated=$noDuplicateCreated\n'
        'siteVisibleInList=$siteVisibleInList\n'
        'runtimeUpdated=$runtimeUpdated\n'
        'listed=$listed\n'
        'runtime=$runtime',
      );

      // STEP 26: Verify original expected results.
      expect(
        observed['heritageSiteUpdated'],
        equals(true),
        reason:
            'CASE-087: the existing heritage '
            'site must be updated successfully.',
      );

      expect(
        observed['changesPersisted'],
        equals(true),
        reason:
            'CASE-087: edited values must '
            'persist in Firestore, appear in '
            'the administrator site list, '
            'and be reflected at runtime.',
      );

      // STEP 27: Clean up.
      await unmountApp(tester);
    },
  );
}
