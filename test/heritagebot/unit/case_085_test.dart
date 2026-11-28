
// HERITAGEBOT - TEST CASE 085 (REVISED)
// Proponent: James Stephen O. Ramos
// Module: Heritage Site Management
// Unit: Add Heritage Site
// Description: Enter valid site information.
// Expected: Save new heritage site.
//
// TEST TYPE: Flutter widget test.
// Firebase is mocked using in-memory Firestore.
//
// REAL CODE UNDER TEST:
// AdminHeritageSitesScreen
// -> HeritageSiteEditorScreen
// -> Save Heritage Site
// -> HeritageSiteService.createSite
// -> Firestore
// -> Runtime heritage sites.
//
// FIX:
// Open AdminHeritageSitesScreen directly to avoid
// the duplicate FloatingActionButton Hero error.
//
// The actual Add Site form, Save action,
// Firestore persistence, and runtime updates
// are still tested.
//
// NO PRODUCTION CODE CHANGES.

import 'package:flutter_test/flutter_test.dart';

import 'package:heritagebot/main.dart' as app;
import 'package:heritagebot/models/heritage_place.dart';

import '../support/admin_flow.dart';

const String kName = 'Basilica del Santo Nino';

const String kLocation =
    'Osmena Boulevard, Cebu City';

const String kFacts =
    'The Basilica Minore del Santo Nino was '
    'founded in 1565 and is the oldest '
    'Roman Catholic church in the Philippines, '
    'built on the spot where the image '
    'of the Santo Nino was found.';

const String kExpectedId =
    'basilica_del_santo_nino';

late HeritageBotTestBackend backend;

void main() {
  setUpAll(() async {
    backend = await HeritageBotTestBackend.install(
      accounts: [kAdminAccount],
    );
  });

  setUp(() async {
    await backend.reset();

    // STEP 1: Prepare existing heritage sites.
    seedRegisteredSites(
      backend,
      [
        kMagellansCross,
        bundledSite('casa_gorordo'),
      ],
    );
  });

  testWidgets(
    'CASE-085 - Enter valid site information',
    (WidgetTester tester) async {
      // STEP 2: Configure phone display.
      usePhoneSurface(tester);

      // STEP 3: Authenticate administrator.
      await openAdminShell(tester);

      // STEP 4: Open REAL heritage site
      // management screen directly.
      //
      // Avoids the Hero animation issue
      // from the AdminShell navigation.

      await tester.pumpWidget(
        testAppShell(
          home: app.AdminHeritageSitesScreen(),
        ),
      );

      await tester.pump();

      await tester.pump(
        const Duration(milliseconds: 500),
      );

      // STEP 5: Verify the real screen opened.
      expect(
        find.byType(app.AdminHeritageSitesScreen),
        findsOneWidget,
        reason:
            'The real heritage site management '
            'screen must be displayed.',
      );

      // STEP 6: Read existing database records.
      final countBefore =
          storedSites(backend).length;

      expect(
        countBefore,
        equals(2),
        reason:
            'Two existing heritage sites '
            'must be seeded before the test.',
      );

      // STEP 7: Confirm the new site does not
      // already exist in Firestore.
      final existing = storedSites(backend);

      expect(
        existing.containsKey(
          'heritage_sites/$kExpectedId',
        ),
        isFalse,
        reason:
            'The new heritage site must not '
            'exist before submission.',
      );

      // STEP 8: Open actual Add Site form.
      await openSiteEditor(tester);

      await tester.pump();

      expect(
        find.byType(app.HeritageSiteEditorScreen),
        findsOneWidget,
        reason:
            'Tapping Add Site must open '
            'the real heritage site editor.',
      );

      // STEP 9: Enter valid heritage site data.
      await enterEditorField(
        tester,
        'Site Name',
        kName,
      );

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

      await enterEditorField(
        tester,
        'Wikipedia / Reference Title',
        kName,
      );

      // STEP 10: Confirm editor is still open.
      expect(
        find.byType(app.HeritageSiteEditorScreen),
        findsOneWidget,
      );

      // STEP 11: Save using the REAL
      // Save Heritage Site button.
      final closed =
          await saveSiteEditor(tester);

      // STEP 12: Read actual UI feedback.
      final messages =
          shownSnackBarTexts(tester);

      // STEP 13: Read persisted Firestore data.
      final stored = storedSites(backend);

      final doc = stored[
        'heritage_sites/$kExpectedId'
      ];

      // STEP 14: Check all saved fields.
      final savedCorrectly =
          doc != null &&
          doc['id'] == kExpectedId &&
          doc['name'] == kName &&
          doc['location'] == kLocation &&
          doc['lat'] == 10.29436 &&
          doc['lng'] == 123.90207 &&
          doc['detectionRadiusMeters'] == 500.0 &&
          doc['historicalFacts'] == kFacts &&
          doc['wikipediaTitle'] == kName &&
          doc['isActive'] == true &&
          doc['isTesting'] == false &&
          doc['createdAtMillis'] is int;

      // STEP 15: Read the real heritage-site list.
      final listed =
          await listedSites(tester);

      // STEP 16: Check the new site appears
      // in the displayed list.
      final visibleInList = listed.any(
        (site) =>
            site.name == kName &&
            site.location == kLocation,
      );

      // STEP 17: Check runtime heritage sites.
      final visibleInRuntime =
          heritagePlaces.any(
        (site) => site.id == kExpectedId,
      );

      // STEP 18: Confirm return to the site list.
      final returnedToList =
          closed &&
          find
              .byType(app.AdminHeritageSitesScreen)
              .evaluate()
              .isNotEmpty &&
          find
              .byType(app.HeritageSiteEditorScreen)
              .evaluate()
              .isEmpty;

      // STEP 19: Record actual observations.
      final observed = <String, Object?>{
        'heritageSiteSaved':
            returnedToList &&
            messages.contains(
              'Heritage site added.',
            ) &&
            stored.length == countBefore + 1 &&
            savedCorrectly,

        'siteVisibleInRecords':
            visibleInList &&
            visibleInRuntime,
      };

      // STEP 20: Diagnostic output.
      printOnFailure(
        'CASE-085 observed: $observed\n'
        'closed=$closed\n'
        'returnedToList=$returnedToList\n'
        'messages=$messages\n'
        'storedDoc=$doc\n'
        'countBefore=$countBefore\n'
        'countAfter=${stored.length}\n'
        'savedCorrectly=$savedCorrectly\n'
        'visibleInList=$visibleInList\n'
        'visibleInRuntime=$visibleInRuntime\n'
        'listed=$listed\n'
        'runtimeSites=${heritagePlaces.map(
          (site) => site.id,
        ).toList()}',
      );

      // STEP 21: Original expected results.
      expect(
        observed['heritageSiteSaved'],
        equals(true),
        reason:
            'CASE-085: valid heritage site '
            'information must be saved '
            'successfully in Firestore.',
      );

      expect(
        observed['siteVisibleInRecords'],
        equals(true),
        reason:
            'CASE-085: the new heritage site '
            'must appear in the administrator '
            'list and runtime heritage sites.',
      );

      // STEP 22: Clean up.
      await unmountApp(tester);
    },
  );
}
