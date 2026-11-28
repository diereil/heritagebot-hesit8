
// HERITAGEBOT - TEST CASE 022
//
// Proponent: Reil Esdrelon
// Module: Tourist Heritage Access
// Unit: Search Heritage Site
// Description: Search existing site name ('Fort San Pedro').
// Expected: Show matching heritage site.
//
// TEST TYPE:
// Flutter widget test (host VM, no device / live Firebase).
//
// REAL CODE UNDER TEST (lib/, unmodified):
// HeritageSiteService.initializeRuntimeSites()
// -> HomeScreen
// -> Explore Heritage by Location
// -> HeritageSiteSearchScreen
// -> HeritageSiteDetailScreen
//
// FIX:
// Tap the correct search-result ListTile instead of
// find.text('Fort San Pedro'), which also matches
// the search input's EditableText widget.
//
// MOCKED: Firebase platform layer only.
// No production lib/ changes.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:heritagebot/main.dart' as app;
import 'package:heritagebot/models/heritage_place.dart';
import 'package:heritagebot/services/heritage_site_service.dart';

import '../support/heritagebot_test_harness.dart';

// --------------------------------------------------
// TEST TOURIST ACCOUNT
// --------------------------------------------------

const FakeAuthAccount kTourist = FakeAuthAccount(
  uid: 'case022-tourist-uid',
  email: 'case022.tourist@heritagebot.test',
  password: 'Case022Pass!',
  displayName: 'Case 022 Tourist',
);

// --------------------------------------------------
// SEARCH DETAILS
// --------------------------------------------------

const String kQuery = 'Fort San Pedro';
const String kExpectedSiteId = 'fort_san_pedro';

// --------------------------------------------------
// TEST BACKEND
// --------------------------------------------------

late HeritageBotTestBackend backend;

// --------------------------------------------------
// MAIN TEST
// --------------------------------------------------

void main() {
  setUpAll(() async {
    backend = await HeritageBotTestBackend.install(
      accounts: [kTourist],
    );
  });

  setUp(() async {
    await backend.reset();

    // Seed tourist profile.
    backend.seedTourist(kTourist);

    // Register bundled heritage sites in fake Firestore.
    for (final site in defaultHeritagePlaces) {
      backend.firestore.seedDocument(
        'heritage_sites/${site.id}',
        site.toMap(),
      );
    }
  });

  testWidgets(
    'CASE-022 - Search existing site "Fort San Pedro": '
    'matching heritage site is shown',
    (WidgetTester tester) async {
      usePhoneSurface(tester);

      // --------------------------------------------
      // STEP 1: INITIALIZE HERITAGE SITES
      // --------------------------------------------

      await HeritageSiteService().initializeRuntimeSites();

      expect(
        heritagePlaces.map((site) => site.id),
        contains(kExpectedSiteId),
        reason:
            'CASE-022: Fort San Pedro must be '
            'registered in the heritage directory.',
      );

      final expectedSite = heritagePlaces.singleWhere(
        (site) => site.id == kExpectedSiteId,
      );

      // --------------------------------------------
      // STEP 2: AUTHENTICATE TOURIST
      // --------------------------------------------

      await signInBeforeLaunch(kTourist);

      await launchAuthGate(
        tester,
        until: app.HomeScreen,
      );

      expect(
        find.byType(app.HomeScreen),
        findsOneWidget,
      );

      // --------------------------------------------
      // STEP 3: OPEN HERITAGE SEARCH
      // --------------------------------------------

      await tapVisible(
        tester,
        find.text('Explore Heritage by Location'),
      );

      await pumpUntilFound(
        tester,
        find.byType(app.HeritageSiteSearchScreen),
      );

      expect(
        find.byType(app.HeritageSiteSearchScreen),
        findsOneWidget,
      );

      // --------------------------------------------
      // STEP 4: ENTER FORT SAN PEDRO QUERY
      // --------------------------------------------

      final searchField =
          fieldsOf(app.HeritageSiteSearchScreen).first;

      await tester.enterText(
        searchField,
        kQuery,
      );

      await tester.pump();

      // Dismiss the keyboard before selecting result.
      FocusManager.instance.primaryFocus?.unfocus();

      await tester.pump();

      // --------------------------------------------
      // STEP 5: FIND MATCHING RESULTS SECTION
      // --------------------------------------------

      final resultsCard = find.ancestor(
        of: find.text('Matching Heritage Sites'),
        matching: find.byType(Card),
      );

      expect(
        resultsCard,
        findsOneWidget,
        reason:
            'CASE-022: Matching Heritage Sites '
            'section must exist.',
      );

      // --------------------------------------------
      // STEP 6: RETRIEVE ACTUAL SEARCH RESULTS
      // --------------------------------------------

      final resultTiles = find.descendant(
        of: resultsCard,
        matching: find.byType(ListTile),
      );

      final resultTitles = tester
          .widgetList<ListTile>(resultTiles)
          .map(
            (tile) => labelOf(tile.title) ?? '',
          )
          .toList();

      final searchHasMatch = resultTitles.isNotEmpty;

      final correctSiteReturned =
          resultTitles.isNotEmpty &&
          resultTitles.first == expectedSite.name &&
          resultTitles.every(
            (title) => title
                .toLowerCase()
                .contains(kQuery.toLowerCase()),
          );

      // --------------------------------------------
      // STEP 7: VERIFY SEARCH RESULTS
      // --------------------------------------------

      final observed = <String, bool>{
        'searchHasMatch': searchHasMatch,
        'correctSiteReturned': correctSiteReturned,
      };

      print(
        'CASE-022 observed=$observed',
      );

      print(
        'Search Query=$kQuery',
      );

      print(
        'Search Results=$resultTitles',
      );

      print(
        'Expected Site=${expectedSite.name}',
      );

      expect(
        observed['searchHasMatch'],
        equals(true),
        reason:
            'CASE-022: The search must show '
            'at least one matching heritage site.',
      );

      expect(
        observed['correctSiteReturned'],
        equals(true),
        reason:
            'CASE-022: Fort San Pedro must be '
            'returned without unrelated sites.',
      );

      // --------------------------------------------
      // STEP 8: FIND THE EXACT FORT SAN PEDRO TILE
      //
      // FIX:
      // Do not use find.text(expectedSite.name).
      // It matches both the search field's
      // EditableText and the actual result.
      // --------------------------------------------

      final fortSanPedroResult = find.descendant(
        of: resultsCard,
        matching: find.byWidgetPredicate(
          (widget) =>
              widget is ListTile &&
              labelOf(widget.title) == expectedSite.name,
        ),
      );

      expect(
        fortSanPedroResult,
        findsOneWidget,
        reason:
            'CASE-022: Exactly one Fort San Pedro '
            'result must be available.',
      );

      // --------------------------------------------
      // STEP 9: OPEN THE MATCHING SITE DETAILS
      // --------------------------------------------

      await tapVisible(
        tester,
        fortSanPedroResult,
      );

      await pumpUntilFound(
        tester,
        find.byType(app.HeritageSiteDetailScreen),
      );

      // --------------------------------------------
      // STEP 10: VERIFY DETAILS SCREEN
      // --------------------------------------------

      final detailFinder = find.byType(
        app.HeritageSiteDetailScreen,
      );

      expect(
        detailFinder,
        findsOneWidget,
        reason:
            'CASE-022: Tapping Fort San Pedro '
            'must open its heritage details.',
      );

      final detail =
          tester.widget<app.HeritageSiteDetailScreen>(
        detailFinder,
      );

      // --------------------------------------------
      // STEP 11: VERIFY THE CORRECT HERITAGE SITE
      // --------------------------------------------

      expect(
        detail.site.id,
        equals(kExpectedSiteId),
        reason:
            'CASE-022: Opened site ID must '
            'belong to Fort San Pedro.',
      );

      expect(
        detail.site.name,
        equals(expectedSite.name),
        reason:
            'CASE-022: Opened site name '
            'must match Fort San Pedro.',
      );

      expect(
        detail.site.location,
        equals(expectedSite.location),
        reason:
            'CASE-022: Opened location '
            'must match the registered site.',
      );

      expect(
        detail.site.historicalFacts,
        equals(expectedSite.historicalFacts),
        reason:
            'CASE-022: Historical facts '
            'must match the registered record.',
      );

      // --------------------------------------------
      // STEP 12: FINAL VERIFICATION
      // --------------------------------------------

      print(
        'CASE-022: Fort San Pedro search '
        'and details verification completed.',
      );

      // --------------------------------------------
      // STEP 13: CLEANUP
      // --------------------------------------------

      await unmountApp(tester);
    },
  );
}
