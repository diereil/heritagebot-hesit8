
// HERITAGEBOT - TEST CASE 093 (CORRECTED)
// Proponent: Shawn Guillmar C. Morales
// Module: Heritage Site Management
// Unit: Manage Location Coordinates
// Description: Save invalid coordinates
// Expected: Reject out-of-range coordinates
//
// TEST TYPE: Flutter widget test.
// Uses in-memory Firestore. No live Firebase.
//
// REAL CODE UNDER TEST:
// AdminHeritageSitesScreen
// -> HeritageSiteEditorScreen
// -> HeritageSiteService.updateSite
// -> Coordinate validation
// -> Error SnackBar.
//
// FIX:
// Compare runtime state before and after the
// invalid save attempt, even if the target
// site is not loaded into heritagePlaces.
//
// NO PRODUCTION CODE CHANGES.

import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:heritagebot/main.dart' as app;
import 'package:heritagebot/models/heritage_place.dart';

import '../support/admin_flow.dart';

// INVALID COORDINATES
const double kLatitude = 123.0;
const double kLongitude = 240.0;

// ACTUAL ERROR RETURNED BY HERITAGEBOT
const String kExpectedError =
    'Latitude must be between -90 and 90.';

late HeritageBotTestBackend backend;

void main() {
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

  testWidgets(
    'CASE-093 - Save invalid coordinates',
    (WidgetTester tester) async {
      // STEP 1: Configure phone display.
      usePhoneSurface(tester);

      final path =
          'heritage_sites/${kMagellansCross.id}';

      // STEP 2: Snapshot original Firestore.
      final beforeSites = storedSites(backend);

      final originalDoc = beforeSites[path];

      expect(
        originalDoc,
        isNotNull,
        reason: "Magellan's Cross must exist.",
      );

      final before = Map<String, dynamic>.of(
        originalDoc!,
      );

      final beforeSnapshot = {
        for (final entry in beforeSites.entries)
          entry.key: jsonEncode(entry.value),
      };

      final originalLat =
          (before['lat'] as num).toDouble();

      final originalLng =
          (before['lng'] as num).toDouble();

      // STEP 3: Authenticate administrator.
      await openAdminShell(tester);

      // STEP 4: Open real Sites screen directly.
      // Avoid the duplicate Hero tag error.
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
      );

      // STEP 5: Open Edit for Magellan's Cross.
      await openSiteEditor(
        tester,
        siteName: kMagellansCross.name,
      );

      await tester.pump();

      expect(
        find.byType(app.HeritageSiteEditorScreen),
        findsOneWidget,
      );

      // STEP 6: Enter invalid latitude.
      await enterEditorField(
        tester,
        'Latitude',
        kLatitude.toString(),
      );

      // STEP 7: Enter invalid longitude.
      await enterEditorField(
        tester,
        'Longitude',
        kLongitude.toString(),
      );

      // STEP 8: Snapshot runtime BEFORE saving.
      //
      // IMPORTANT FIX:
      // The target site might not be present
      // in the runtime heritagePlaces list.
      //
      // We record what actually exists rather
      // than requiring a runtime record.

      final runtimeBefore = heritagePlaces
          .where(
            (site) =>
                site.id == kMagellansCross.id,
          )
          .map(
            (site) => (
              lat: site.lat,
              lng: site.lng,
            ),
          )
          .toList();

      // STEP 9: Attempt invalid save.
      //
      // Use tapSaveSite instead of saveSiteEditor
      // because validation must keep the
      // editor open.

      await tapSaveSite(tester);

      await pumpFor(
        tester,
        const Duration(milliseconds: 400),
      );

      // STEP 10: Read actual error messages.
      final messages = shownSnackBarTexts(tester);

      // STEP 11: Confirm editor is still open.
      final editorStillOpen = find
          .byType(app.HeritageSiteEditorScreen)
          .evaluate()
          .isNotEmpty;

      // STEP 12: Verify exact validation error.
      final correctErrorVisible = messages.any(
        (message) =>
            message.contains(kExpectedError),
      );

      // STEP 13: Read Firestore AFTER save attempt.
      final afterSites = storedSites(backend);

      final doc = afterSites[path];

      final afterLat =
          (doc?['lat'] as num?)?.toDouble();

      final afterLng =
          (doc?['lng'] as num?)?.toDouble();

      // STEP 14: Verify stored coordinates
      // were not modified.
      final coordinatesUnchanged =
          afterLat == originalLat &&
          afterLng == originalLng;

      // STEP 15: Verify entire Firestore state.
      final afterSnapshot = {
        for (final entry in afterSites.entries)
          entry.key: jsonEncode(entry.value),
      };

      final databaseUnchanged =
          mapEquals(
            beforeSnapshot,
            afterSnapshot,
          );

      // STEP 16: Snapshot runtime AFTER saving.
      final runtimeAfter = heritagePlaces
          .where(
            (site) =>
                site.id == kMagellansCross.id,
          )
          .map(
            (site) => (
              lat: site.lat,
              lng: site.lng,
            ),
          )
          .toList();

      // STEP 17: Compare runtime before/after.
      //
      // FIX FOR THE PREVIOUS FAILURE:
      //
      // If the site is absent before AND after,
      // runtime state is unchanged.
      //
      // If present, its original coordinates
      // must remain exactly the same.
      //
      // This does not require a runtime
      // record to exist in the first place.

      final runtimeUnchanged =
          listEquals(
            runtimeBefore,
            runtimeAfter,
          );

      // STEP 18: Check no success message.
      final successMessageVisible =
          messages.contains(
            'Heritage site updated.',
          );

      // STEP 19: Determine whether anything
      // was incorrectly saved or modified.
      final coordinatesSaved =
          !databaseUnchanged ||
          !coordinatesUnchanged ||
          !runtimeUnchanged ||
          successMessageVisible;

      // STEP 20: Verify validation error UI.
      final coordinateErrorVisible =
          editorStillOpen &&
          correctErrorVisible;

      // STEP 21: Record observations.
      final observed = <String, Object?>{
        'coordinatesSaved':
            coordinatesSaved,

        'coordinateErrorVisible':
            coordinateErrorVisible,
      };

      // STEP 22: Debug output.
      printOnFailure(
        'CASE-093 observed: $observed\n'
        'editorStillOpen=$editorStillOpen\n'
        'messages=$messages\n'
        'correctErrorVisible=$correctErrorVisible\n'
        'successMessageVisible=$successMessageVisible\n'
        'originalLat=$originalLat\n'
        'originalLng=$originalLng\n'
        'invalidLat=$kLatitude\n'
        'invalidLng=$kLongitude\n'
        'afterLat=$afterLat\n'
        'afterLng=$afterLng\n'
        'coordinatesUnchanged=$coordinatesUnchanged\n'
        'databaseUnchanged=$databaseUnchanged\n'
        'runtimeUnchanged=$runtimeUnchanged\n'
        'runtimeBefore=$runtimeBefore\n'
        'runtimeAfter=$runtimeAfter\n'
        'before=$before\n'
        'after=$doc',
      );

      // STEP 23: ORIGINAL EXPECTED RESULT 1.
      expect(
        observed['coordinatesSaved'],
        equals(false),
        reason:
            'CASE-093: invalid coordinates '
            'must not be saved.',
      );

      // STEP 24: ORIGINAL EXPECTED RESULT 2.
      expect(
        observed['coordinateErrorVisible'],
        equals(true),
        reason:
            'CASE-093: validation error must '
            'be shown and editor must stay open.',
      );

      // STEP 25: Clean up.
      await unmountApp(tester);
    },
  );
}
