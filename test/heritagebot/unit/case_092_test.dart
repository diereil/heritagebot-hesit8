
// HERITAGEBOT - TEST CASE 092 (REVISED)
// Proponent: Shawn Guillmar C. Morales
// Module: Heritage Site Management
// Unit: Manage Location Coordinates
// Description: Save valid site coordinates.
// Expected: Store site latitude and longitude.
//
// TEST TYPE: Flutter widget test.
// Host VM only. No physical device or live Firebase.
//
// REAL CODE UNDER TEST:
// AdminHeritageSitesScreen
// -> HeritageSiteEditorScreen
// -> HeritageSiteService.updateSite
// -> Firestore
// -> Runtime heritage sites.
//
// FIXES:
// 1. Avoid AdminShell -> Sites Hero navigation error.
// 2. Use real Edit and Save functionality.
// 3. Avoid unnecessary readEditorField calls.
// 4. Verify latitude and longitude in Firestore.
// 5. Verify coordinates displayed in site list.
// 6. Verify runtime coordinates.
// 7. Verify another site remains unchanged.
//
// NO PRODUCTION CODE CHANGES.

import 'package:flutter_test/flutter_test.dart';

import 'package:heritagebot/main.dart' as app;
import 'package:heritagebot/models/heritage_place.dart';

import '../support/admin_flow.dart';

// --------------------------------------------------
// TEST DATA
// --------------------------------------------------

const double kLatitude = 10.2964;
const double kLongitude = 123.9025;

late HeritageBotTestBackend backend;

void main() {
  // --------------------------------------------------
  // TEST SETUP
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
  // TEST CASE 092
  // --------------------------------------------------

  testWidgets(
    'CASE-092 - Save valid site coordinates',
    (WidgetTester tester) async {
      // STEP 1: Configure phone screen.
      usePhoneSurface(tester);

      // STEP 2: Identify Firestore records.
      final path =
          'heritage_sites/${kMagellansCross.id}';

      const otherPath =
          'heritage_sites/casa_gorordo';

      // STEP 3: Read original records.
      final originalSites = storedSites(backend);

      final originalSite = originalSites[path];

      expect(
        originalSite,
        isNotNull,
        reason:
            "Magellan's Cross must exist "
            'before editing.',
      );

      final before = Map<String, dynamic>.of(
        originalSite!,
      );

      final otherBefore =
          '${originalSites[otherPath]}';

      final countBefore = originalSites.length;

      // STEP 4: Authenticate administrator.
      await openAdminShell(tester);

      // STEP 5: Open the real heritage site
      // management screen directly.
      //
      // This avoids the duplicate Hero-tag
      // navigation error from AdminShell.

      await tester.pumpWidget(
        testAppShell(
          home: app.AdminHeritageSitesScreen(),
        ),
      );

      await tester.pump();

      await tester.pump(
        const Duration(milliseconds: 500),
      );

      // STEP 6: Verify management screen.
      expect(
        find.byType(app.AdminHeritageSitesScreen),
        findsOneWidget,
        reason:
            'The real heritage site management '
            'screen must be displayed.',
      );

      // STEP 7: Open Edit for Magellan's Cross.
      await openSiteEditor(
        tester,
        siteName: kMagellansCross.name,
      );

      await tester.pump();

      // STEP 8: Verify the real editor opened.
      expect(
        find.byType(app.HeritageSiteEditorScreen),
        findsOneWidget,
        reason:
            'The real heritage site editor '
            'must open for Magellan\'s Cross.',
      );

      // STEP 9: Enter valid latitude.
      await enterEditorField(
        tester,
        'Latitude',
        kLatitude.toString(),
      );

      // STEP 10: Enter valid longitude.
      await enterEditorField(
        tester,
        'Longitude',
        kLongitude.toString(),
      );

      // STEP 11: Save through the real button.
      //
      // No extra readEditorField calls are used,
      // avoiding the previous scrolling problem.

      final closed = await saveSiteEditor(tester);

      // STEP 12: Allow the UI to refresh.
      await tester.pump();

      await tester.pump(
        const Duration(milliseconds: 400),
      );

      // STEP 13: Read application messages.
      final messages = shownSnackBarTexts(tester);

      // STEP 14: Verify editor closed.
      final editorClosed = find
          .byType(app.HeritageSiteEditorScreen)
          .evaluate()
          .isEmpty;

      // STEP 15: Verify return to site list.
      final managementVisible = find
          .byType(app.AdminHeritageSitesScreen)
          .evaluate()
          .isNotEmpty;

      final returnedToList =
          closed && editorClosed && managementVisible;

      // STEP 16: Read updated Firestore records.
      final stored = storedSites(backend);

      final doc = stored[path];

      final lat = (doc?['lat'] as num?)?.toDouble();
      final lng = (doc?['lng'] as num?)?.toDouble();

      // STEP 17: Verify saved coordinates.
      final correctFirestoreCoordinates =
          doc != null &&
          doc['id'] == kMagellansCross.id &&
          lat == kLatitude &&
          lng == kLongitude;

      // STEP 18: Verify unrelated site unchanged.
      final otherSiteUnchanged =
          '${stored[otherPath]}' == otherBefore;

      // STEP 19: Verify no duplicate site created.
      final recordCountPreserved =
          stored.length == countBefore;

      // STEP 20: Verify original fields
      // remain unchanged.
      final otherFieldsPreserved =
          doc != null &&
          doc['name'] == before['name'] &&
          doc['location'] == before['location'] &&
          doc['historicalFacts'] ==
              before['historicalFacts'] &&
          doc['detectionRadiusMeters'] ==
              before['detectionRadiusMeters'] &&
          doc['createdAtMillis'] ==
              before['createdAtMillis'];

      // STEP 21: Read the refreshed site list.
      final listed = await listedSites(tester);

      // STEP 22: Find Magellan's Cross.
      final matchingCards = listed
          .where(
            (site) =>
                site.name == kMagellansCross.name,
          )
          .toList();

      // STEP 23: Verify formatted coordinates
      // shown on the site list card.
      final expectedLat =
          'Lat ${kLatitude.toStringAsFixed(5)}';

      final expectedLng =
          'Lng ${kLongitude.toStringAsFixed(5)}';

      final coordinatesVisible =
          matchingCards.length == 1 &&
          matchingCards.single.coordinates.contains(
            expectedLat,
          ) &&
          matchingCards.single.coordinates.contains(
            expectedLng,
          );

      // STEP 24: Read runtime heritage sites.
      final runtimeMatches = heritagePlaces
          .where(
            (site) =>
                site.id == kMagellansCross.id,
          )
          .toList();

      // STEP 25: Verify runtime coordinates.
      final runtimeUpdated =
          runtimeMatches.length == 1 &&
          runtimeMatches.single.lat == kLatitude &&
          runtimeMatches.single.lng == kLongitude;

      // STEP 26: Verify coordinate ranges.
      final coordinatesInValidRange =
          lat != null &&
          lng != null &&
          lat >= -90 &&
          lat <= 90 &&
          lng >= -180 &&
          lng <= 180;

      // STEP 27: Record actual observations.
      final observed = <String, Object?>{
        'coordinatesSaved':
            returnedToList &&
            messages.contains(
              'Heritage site updated.',
            ) &&
            correctFirestoreCoordinates &&
            otherSiteUnchanged &&
            recordCountPreserved &&
            otherFieldsPreserved &&
            coordinatesVisible &&
            runtimeUpdated,

        'coordinatesInValidRange':
            coordinatesInValidRange,
      };

      // STEP 28: Print diagnostics on failure.
      printOnFailure(
        'CASE-092 observed: $observed\n'
        'closed=$closed\n'
        'editorClosed=$editorClosed\n'
        'managementVisible=$managementVisible\n'
        'messages=$messages\n'
        'storedLat=$lat\n'
        'storedLng=$lng\n'
        'expectedLat=$expectedLat\n'
        'expectedLng=$expectedLng\n'
        'correctFirestoreCoordinates='
        '$correctFirestoreCoordinates\n'
        'coordinatesVisible=$coordinatesVisible\n'
        'runtimeUpdated=$runtimeUpdated\n'
        'otherSiteUnchanged=$otherSiteUnchanged\n'
        'recordCountPreserved=$recordCountPreserved\n'
        'otherFieldsPreserved=$otherFieldsPreserved\n'
        'before=$before\n'
        'after=$doc\n'
        'matchingCards=$matchingCards\n'
        'runtimeMatches=$runtimeMatches',
      );

      // STEP 29: Original expected result 1.
      expect(
        observed['coordinatesSaved'],
        equals(true),
        reason:
            'CASE-092: valid site latitude '
            'and longitude must be saved '
            'in Firestore and reflected '
            'in the displayed and runtime sites.',
      );

      // STEP 30: Original expected result 2.
      expect(
        observed['coordinatesInValidRange'],
        equals(true),
        reason:
            'CASE-092: saved coordinates '
            'must be within the valid '
            'latitude and longitude ranges.',
      );

      // STEP 31: Clean up.
      await unmountApp(tester);
    },
  );
}
