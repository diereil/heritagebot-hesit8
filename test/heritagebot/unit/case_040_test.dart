
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:heritagebot/main.dart' as app;
import 'package:heritagebot/models/heritage_place.dart';
import 'package:heritagebot/services/heritage_site_service.dart';

import '../support/heritagebot_fixtures.dart';

// =====================================================
// HERITAGEBOT - UNIT TEST CASE 040
// =====================================================
//
// Proponent: Reil Esdrelon
// Module: Tourist Heritage Access
// Unit: Bookmark Heritage Site
//
// Description:
// Bookmark a heritage site.
//
// Expected Result:
// Save site to tourist bookmarks.
//
// Real Application Flow:
// Home -> Explore Heritage -> Site Details
// -> Save -> BookmarkService
// -> Firestore tourist bookmarks.
//
// Test Environment:
// Flutter widget test (Windows host VM).
// Fake Firebase Firestore and Authentication.
//
// No production lib/ modifications.
//
// IMPORTANT:
// This test verifies saving a bookmark.
// Displaying bookmarks in a separate screen
// is outside this test's expected result.
//
// =====================================================

const FakeAuthAccount kTourist = FakeAuthAccount(
  uid: 'case040-tourist-uid',
  email: 'case040.tourist@heritagebot.test',
  password: 'Case040Pass!',
  displayName: 'Case 040 Tourist',
);

const HeritagePlace kSite = kMagellansCross;

final String kBookmarkPath =
    'users/${kTourist.uid}/bookmarks/${kSite.id}';

late HeritageBotTestBackend backend;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  // ===================================================
  // SETUP
  // ===================================================

  setUpAll(() async {
    backend = await HeritageBotTestBackend.install(
      accounts: [kTourist],
    );
  });

  setUp(() async {
    await backend.reset();

    backend.seedTourist(kTourist);

    seedRegisteredSites(
      backend,
      [
        ...defaultHeritagePlaces,
        kSite,
      ],
    );
  });

  // ===================================================
  // CASE-040 TEST
  // ===================================================

  testWidgets(
    'CASE-040 - Bookmark a site: '
    'the site is saved to tourist bookmarks',
    (WidgetTester tester) async {
      usePhoneSurface(tester);

      // -----------------------------------------------
      // STEP 1: INITIALIZE HERITAGE SITES
      // -----------------------------------------------

      await HeritageSiteService()
          .initializeRuntimeSites();

      expect(
        heritagePlaces.map((site) => site.id),
        contains(kSite.id),
        reason:
            'CASE-040: Magellans Cross '
            'must be registered.',
      );

      // -----------------------------------------------
      // STEP 2: VERIFY BOOKMARK DOES NOT EXIST
      // -----------------------------------------------

      expect(
        backend.firestore.documents
            .containsKey(kBookmarkPath),
        isFalse,
        reason:
            'CASE-040: Bookmark must not '
            'exist before saving.',
      );

      // -----------------------------------------------
      // STEP 3: SIGN IN TOURIST
      // -----------------------------------------------

      await signInBeforeLaunch(kTourist);

      await launchAuthGate(
        tester,
        until: app.HomeScreen,
      );

      // -----------------------------------------------
      // STEP 4: OPEN MAGELLANS CROSS
      // -----------------------------------------------

      await openSiteDetailFromSearch(
        tester,
        query: 'Magellan',
        siteName: kSite.name,
      );

      await pumpFor(
        tester,
        const Duration(milliseconds: 500),
      );

      // -----------------------------------------------
      // STEP 5: VERIFY SITE DETAILS SCREEN
      // -----------------------------------------------

      final detailScreen = find.byType(
        app.HeritageSiteDetailScreen,
      );

      expect(
        detailScreen,
        findsOneWidget,
        reason:
            'CASE-040: Heritage site '
            'details screen must open.',
      );

      // -----------------------------------------------
      // STEP 6: LOCATE THE ACTUAL SAVE BUTTON
      // -----------------------------------------------

      // Confirmed from your earlier terminal:
      // The application displays "Save".

      final saveButton = find.descendant(
        of: detailScreen,
        matching: find.text('Save'),
      );

      expect(
        saveButton,
        findsOneWidget,
        reason:
            'CASE-040: The Save button '
            'must exist.',
      );

      // -----------------------------------------------
      // STEP 7: SAVE THE BOOKMARK
      // -----------------------------------------------

      await tester.ensureVisible(saveButton);

      await tester.pump();

      await tapVisible(
        tester,
        saveButton,
      );

      await pumpFor(
        tester,
        const Duration(milliseconds: 700),
      );

      // -----------------------------------------------
      // STEP 8: READ ACTUAL FIRESTORE DOCUMENT
      // -----------------------------------------------

      final stored =
          backend.firestore.documents[kBookmarkPath];

      print(
        'CASE-040 Firestore path=$kBookmarkPath',
      );

      print(
        'CASE-040 stored bookmark=$stored',
      );

      // -----------------------------------------------
      // STEP 9: VERIFY BOOKMARK DOCUMENT EXISTS
      // -----------------------------------------------

      final bookmarkDocumentExists =
          stored != null;

      // -----------------------------------------------
      // STEP 10: VERIFY CORRECT SITE ID
      // -----------------------------------------------

      final correctSiteId =
          stored?['siteId'] == kSite.id;

      // -----------------------------------------------
      // STEP 11: VERIFY CORRECT SITE NAME
      // -----------------------------------------------

      final correctSiteName =
          stored?['siteName'] == kSite.name;

      // -----------------------------------------------
      // STEP 12: VERIFY CORRECT SITE LOCATION
      // -----------------------------------------------

      final correctSiteLocation =
          stored?['location'] == kSite.location;

      // -----------------------------------------------
      // STEP 13: VERIFY BOOKMARK SAVED
      // -----------------------------------------------

      final bookmarkSaved =
          bookmarkDocumentExists &&
          correctSiteId &&
          correctSiteName &&
          correctSiteLocation;

      // -----------------------------------------------
      // STEP 14: OBSERVED TEST RESULT
      // -----------------------------------------------

      final observed = <String, bool>{
        'bookmarkDocumentExists':
            bookmarkDocumentExists,
        'correctSiteId': correctSiteId,
        'correctSiteName': correctSiteName,
        'correctSiteLocation':
            correctSiteLocation,
        'bookmarkSaved': bookmarkSaved,
      };

      print('CASE-040 observed=$observed');

      printOnFailure(
        'CASE-040 diagnostics:\n'
        'observed=$observed\n'
        'path=$kBookmarkPath\n'
        'stored=$stored',
      );

      // ===============================================
      // STEP 15: FINAL ASSERTIONS
      // ===============================================

      expect(
        bookmarkDocumentExists,
        isTrue,
        reason:
            'CASE-040: Bookmark document '
            'must exist in Firestore.',
      );

      expect(
        correctSiteId,
        isTrue,
        reason:
            'CASE-040: Saved bookmark '
            'must contain the correct site ID.',
      );

      expect(
        correctSiteName,
        isTrue,
        reason:
            'CASE-040: Saved bookmark '
            'must contain the correct site name.',
      );

      expect(
        correctSiteLocation,
        isTrue,
        reason:
            'CASE-040: Saved bookmark '
            'must contain the correct location.',
      );

      expect(
        bookmarkSaved,
        isTrue,
        reason:
            'CASE-040: Magellans Cross '
            'must be saved successfully '
            'to tourist bookmarks.',
      );

      // -----------------------------------------------
      // STEP 16: CLEAN UP
      // -----------------------------------------------

      await unmountApp(tester);
    },
  );
}
