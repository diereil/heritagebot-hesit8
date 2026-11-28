
// HERITAGEBOT - INT-019
// Proponent: Reil Esdrelon
// Module: Bookmarks + Heritage Site Details
// Description: Reopen saved site
// Expected: Correct saved site opens
//
// Real BookmarkService, BookmarkedSitesScreen,
// and HeritageSiteDetailScreen.
// In-memory Firebase only.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:heritagebot/main.dart' as app;
import 'package:heritagebot/services/bookmark_service.dart';
import 'package:heritagebot/services/heritage_site_service.dart';

import '../support/admin_operations_flow.dart';

const FakeAuthAccount kSavedTourist = FakeAuthAccount(
  uid: 'int019-tourist',
  email: 'int019.tourist@heritagebot.test',
  password: 'Int019Password!',
  displayName: 'INT-019 Tourist',
  emailVerified: true,
);

late HeritageBotTestBackend backend;

void main() {
  setUpAll(() async {
    backend = await HeritageBotTestBackend.install(
      accounts: [kSavedTourist],
    );
  });

  setUp(() async {
    await backend.reset();
    backend.seedTourist(kSavedTourist);

    seedRegisteredSites(
      backend,
      [bundledSite('fort_san_pedro')],
    );

    await HeritageSiteService().refreshRuntimeSites();
  });

  testWidgets(
    'INT-019 - Reopen saved site',
    (WidgetTester tester) async {
      usePhoneSurface(tester);

      await signInBeforeLaunch(kSavedTourist);

      // STEP 1: Retrieve registered heritage site.
      final registered =
          await HeritageSiteService().getAllSites();

      final site = registered.singleWhere(
        (item) => item.id == 'fort_san_pedro',
      );

      // STEP 2: Create a real bookmark.
      final bookmarkService = BookmarkService();

      await bookmarkService.addBookmark(site);

      final savedIds =
          await bookmarkService.getBookmarkedSiteIds();

      expect(
        savedIds,
        contains(site.id),
        reason:
            'INT-019 precondition: A saved '
            'bookmark must exist.',
      );

      // STEP 3: Open the actual bookmarks page.
      await tester.pumpWidget(
        testAppShell(
          home: app.BookmarkedSitesScreen(),
        ),
      );

      await pumpFor(
        tester,
        const Duration(milliseconds: 400),
      );

      // STEP 4: Find the bookmarked site's card.
      final siteName = find.text(site.name);

      expect(
        siteName,
        findsOneWidget,
      );

      final card = find.ancestor(
        of: siteName,
        matching: find.byType(InkWell),
      );

      expect(
        card,
        findsWidgets,
      );

      // STEP 5: Tap the real card.
      await tester.tap(card.first);

      await pumpFor(
        tester,
        const Duration(milliseconds: 450),
      );

      // STEP 6: Inspect the opened details screen.
      final detailsFinder = find.byType(
        app.HeritageSiteDetailScreen,
      );

      final bookmarkOpened =
          detailsFinder.evaluate().length == 1;

      final openedSite = bookmarkOpened
          ? tester
              .widget<app.HeritageSiteDetailScreen>(
                detailsFinder,
              )
              .site
          : null;

      // STEP 7: Verify the same registered record.
      final correctSiteDetailsLoaded =
          openedSite != null &&
          openedSite.id == site.id &&
          openedSite.name == site.name &&
          openedSite.location == site.location &&
          openedSite.lat == site.lat &&
          openedSite.lng == site.lng &&
          openedSite.historicalFacts ==
              site.historicalFacts &&
          find.text(site.name).evaluate().isNotEmpty;

      final observed = <String, Object?>{
        'bookmarkOpened': bookmarkOpened,
        'correctSiteDetailsLoaded':
            correctSiteDetailsLoaded,
      };

      printOnFailure(
        'INT-019 observed=$observed\n'
        'Expected Site=${site.id}\n'
        'Opened Site=${openedSite?.id}\n'
        'Saved IDs=$savedIds',
      );

      expect(
        observed['bookmarkOpened'],
        equals(true),
        reason:
            'INT-019: Tapping a saved site '
            'must open the details screen.',
      );

      expect(
        observed['correctSiteDetailsLoaded'],
        equals(true),
        reason:
            'INT-019: The opened details must '
            'match the saved heritage-site record.',
      );

      await unmountApp(tester);
    },
  );
}
