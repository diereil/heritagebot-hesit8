
// HERITAGEBOT - INTEGRATION TEST INT-007
//
// Proponent: Reil Esdrelon
// Module: Tourist Home + Heritage Site Records
// Unit: Search and Select a Site
// Description: Search and select a heritage site
// Expected: Selected site information opens
//
// TEST TYPE: Host-VM Flutter widget test.
//
// REAL CODE UNDER TEST:
// AuthGate
// -> MainShell
// -> HomeScreen
// -> HeritageSiteSearchScreen
// -> Registered heritage-site search
// -> HeritageSiteDetailScreen
//
// MOCKED:
// Firebase Authentication and Firestore.
//
// No live Firebase, Gemini, Android device,
// emulator, or changes to production lib/ files.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:heritagebot/main.dart' as app;
import 'package:heritagebot/models/user_profile.dart';
import 'package:heritagebot/services/heritage_site_service.dart';

import '../support/admin_operations_flow.dart';

// --------------------------------------------------
// TEST ACCOUNT
// --------------------------------------------------

const FakeAuthAccount kTourist = FakeAuthAccount(
  uid: 'int007-tourist-uid',
  email: 'int007.tourist@heritagebot.test',
  password: 'Int007TouristPass!',
  displayName: 'INT-007 Tourist',
  emailVerified: true,
);

// --------------------------------------------------
// TEST DATA
// --------------------------------------------------

const String kSearchQuery = 'Magellan';

late HeritageBotTestBackend backend;

// --------------------------------------------------
// TEST SETUP
// --------------------------------------------------

void main() {
  setUpAll(() async {
    backend = await HeritageBotTestBackend.install(
      accounts: [kTourist],
    );
  });

  setUp(() async {
    await backend.reset();

    // Register tourist account.
    backend.seedTourist(kTourist);

    // Add published heritage-site records
    // to the mocked Firestore database.
    seedRegisteredSites(
      backend,
      [
        bundledSite('casa_gorordo'),
        bundledSite('fort_san_pedro'),
        kMagellansCross,
      ],
    );

    // Load the actual Firestore site records
    // into HeritageBot's runtime site list.
    //
    // The real search screen uses this list.
    await HeritageSiteService().refreshRuntimeSites();
  });

  // --------------------------------------------------
  // INT-007 INTEGRATION TEST
  // --------------------------------------------------

  testWidgets(
    'INT-007 - Search and select a site',
    (WidgetTester tester) async {
      usePhoneSurface(tester);

      // --------------------------------------------------
      // STEP 1: AUTHENTICATE TOURIST
      // --------------------------------------------------

      await signInBeforeLaunch(kTourist);

      await launchAuthGate(
        tester,
        until: app.MainShell,
      );

      await pumpFor(
        tester,
        const Duration(milliseconds: 400),
      );

      // Verify tourist shell.
      final shellFinder = find.byType(
        app.MainShell,
      );

      expect(
        shellFinder,
        findsOneWidget,
        reason:
            'INT-007: Tourist must reach MainShell.',
      );

      final shell = tester.widget<app.MainShell>(
        shellFinder,
      );

      expect(
        shell.userRole,
        equals(UserRoles.tourist),
      );

      // Verify tourist HomeScreen.
      expect(
        find.byType(app.HomeScreen),
        findsOneWidget,
      );

      // --------------------------------------------------
      // STEP 2: VERIFY PUBLISHED HERITAGE SITE
      // --------------------------------------------------

      // Read the real heritage-site service.
      final publishedSites =
          await HeritageSiteService().getAllSites();

      final matchingPublishedSites = publishedSites
          .where(
            (site) =>
                site.id == kMagellansCross.id &&
                site.isActive &&
                site.isOfficial,
          )
          .toList();

      expect(
        matchingPublishedSites,
        hasLength(1),
        reason:
            'INT-007: Magellan\'s Cross must '
            'exist as a published heritage site.',
      );

      final expectedSite =
          matchingPublishedSites.single;

      // --------------------------------------------------
      // STEP 3: OPEN HERITAGE SEARCH FROM HOME
      // --------------------------------------------------

      final exploreButton = find.text(
        'Explore Heritage by Location',
      );

      expect(
        exploreButton,
        findsOneWidget,
        reason:
            'INT-007: Tourist Home must provide '
            'the Explore Heritage action.',
      );

      await tester.ensureVisible(exploreButton);

      await tester.pump();

      await tester.tap(exploreButton);

      await pumpFor(
        tester,
        const Duration(milliseconds: 400),
      );

      // --------------------------------------------------
      // STEP 4: VERIFY SEARCH SCREEN
      // --------------------------------------------------

      final searchScreen = find.byType(
        app.HeritageSiteSearchScreen,
      );

      expect(
        searchScreen,
        findsOneWidget,
        reason:
            'INT-007: Search screen must open.',
      );

      // --------------------------------------------------
      // STEP 5: ENTER HERITAGE SITE NAME
      // --------------------------------------------------

      final searchField = find.descendant(
        of: searchScreen,
        matching: find.byType(TextField),
      );

      expect(
        searchField,
        findsOneWidget,
        reason:
            'INT-007: Search input must exist.',
      );

      await tester.enterText(
        searchField,
        kSearchQuery,
      );

      await pumpFor(
        tester,
        const Duration(milliseconds: 250),
      );

      // --------------------------------------------------
      // STEP 6: VERIFY SEARCH RESULTS
      // --------------------------------------------------

      final suggestionsVisible = find.text(
        'Matching Heritage Sites',
      ).evaluate().isNotEmpty;

      final matchedSite = find.descendant(
        of: searchScreen,
        matching: find.text(expectedSite.name),
      );

      final searchResult = find.ancestor(
        of: matchedSite,
        matching: find.byType(ListTile),
      );

      final searchResultFound =
          searchResult.evaluate().length == 1;

      // Check that the result belongs to the
      // selected registered heritage site.
      final correctSearchResult =
          searchResultFound &&
          expectedSite.name
              .toLowerCase()
              .contains(kSearchQuery.toLowerCase());

      final siteSearchMatched =
          suggestionsVisible &&
          correctSearchResult;

      expect(
        siteSearchMatched,
        equals(true),
        reason:
            'INT-007: Search must return '
            'the registered Magellan\'s Cross site.',
      );

      // --------------------------------------------------
      // STEP 7: SELECT MATCHING HERITAGE SITE
      // --------------------------------------------------

      await tester.ensureVisible(searchResult);

      await tester.pump();

      await tester.tap(searchResult);

      await pumpFor(
        tester,
        const Duration(milliseconds: 500),
      );

      // --------------------------------------------------
      // STEP 8: VERIFY HERITAGE DETAILS SCREEN
      // --------------------------------------------------

      final detailFinder = find.byType(
        app.HeritageSiteDetailScreen,
      );

      final detailsOpened =
          detailFinder.evaluate().length == 1;

      expect(
        detailFinder,
        findsOneWidget,
        reason:
            'INT-007: Selecting a search result '
            'must open HeritageSiteDetailScreen.',
      );

      // Get the actual selected site from
      // the real details screen.
      final detailScreen =
          tester.widget<app.HeritageSiteDetailScreen>(
        detailFinder,
      );

      final selectedSite = detailScreen.site;

      // --------------------------------------------------
      // STEP 9: VERIFY CORRECT SITE ASSOCIATION
      // --------------------------------------------------

      final correctSiteId =
          selectedSite.id == expectedSite.id;

      final correctSiteName =
          selectedSite.name == expectedSite.name;

      final correctLocation =
          selectedSite.location ==
              expectedSite.location;

      final correctHistoricalFacts =
          selectedSite.historicalFacts ==
              expectedSite.historicalFacts;

      final correctCoordinates =
          selectedSite.lat == expectedSite.lat &&
          selectedSite.lng == expectedSite.lng;

      // --------------------------------------------------
      // STEP 10: VERIFY DETAILS ARE DISPLAYED
      // --------------------------------------------------

      final selectedNameVisible = find.descendant(
        of: detailFinder,
        matching: find.text(expectedSite.name),
      ).evaluate().isNotEmpty;

      final historicalInformationVisible =
          find.descendant(
        of: detailFinder,
        matching: find.text(
          'Historical Information',
        ),
      ).evaluate().isNotEmpty;

      final heritageFactsVisible = find.descendant(
        of: detailFinder,
        matching: find.text(
          expectedSite.historicalFacts,
        ),
      ).evaluate().isNotEmpty;

      // --------------------------------------------------
      // STEP 11: VERIFY CORRECT HERITAGE DETAILS
      // --------------------------------------------------

      final correctHeritageDetailsOpened =
          detailsOpened &&
          correctSiteId &&
          correctSiteName &&
          correctLocation &&
          correctHistoricalFacts &&
          correctCoordinates &&
          selectedNameVisible &&
          historicalInformationVisible &&
          heritageFactsVisible;

      // --------------------------------------------------
      // OBSERVED RESULTS
      // --------------------------------------------------

      final observed = <String, Object?>{
        'siteSearchMatched': siteSearchMatched,
        'correctHeritageDetailsOpened':
            correctHeritageDetailsOpened,
      };

      // --------------------------------------------------
      // FAILURE DIAGNOSTICS
      // --------------------------------------------------

      printOnFailure(
        'INT-007 observed=$observed\n'
        'searchQuery=$kSearchQuery\n'
        'suggestionsVisible=$suggestionsVisible\n'
        'searchResultFound=$searchResultFound\n'
        'correctSearchResult=$correctSearchResult\n'
        'detailsOpened=$detailsOpened\n'
        'correctSiteId=$correctSiteId\n'
        'correctSiteName=$correctSiteName\n'
        'correctLocation=$correctLocation\n'
        'correctHistoricalFacts=$correctHistoricalFacts\n'
        'correctCoordinates=$correctCoordinates\n'
        'selectedNameVisible=$selectedNameVisible\n'
        'historicalInformationVisible='
        '$historicalInformationVisible\n'
        'heritageFactsVisible=$heritageFactsVisible\n'
        'expectedSiteId=${expectedSite.id}\n'
        'selectedSiteId=${selectedSite.id}\n'
        'selectedSiteName=${selectedSite.name}',
      );

      // --------------------------------------------------
      // ORIGINAL EXPECTED RESULTS
      // --------------------------------------------------

      expect(
        observed['siteSearchMatched'],
        equals(true),
        reason:
            'INT-007: siteSearchMatched does '
            'not match the real system result.',
      );

      expect(
        observed['correctHeritageDetailsOpened'],
        equals(true),
        reason:
            'INT-007: The selected site must '
            'open with the correct historical '
            'information and site association.',
      );

      // --------------------------------------------------
      // CLEANUP
      // --------------------------------------------------

      await unmountApp(tester);
    },
  );
}
