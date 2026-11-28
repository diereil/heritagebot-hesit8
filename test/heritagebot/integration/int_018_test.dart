
// HERITAGEBOT - INT-018
// Proponent: Reil Esdrelon
// Module: Heritage Site Details + Bookmarks
// Description: Save selected site
// Expected: Saved site appears in bookmarks
//
// Real HeritageSiteDetailScreen,
// BookmarkService, and BookmarkedSitesScreen.
// In-memory Firebase only.

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:heritagebot/main.dart' as app;
import 'package:heritagebot/services/bookmark_service.dart';
import 'package:heritagebot/services/heritage_site_service.dart';

import '../support/admin_operations_flow.dart';

const FakeAuthAccount kBookmarkTourist = FakeAuthAccount(
  uid: 'int018-tourist',
  email: 'int018.tourist@heritagebot.test',
  password: 'Int018Password!',
  displayName: 'INT-018 Tourist',
  emailVerified: true,
);

late HeritageBotTestBackend backend;

void main() {
  setUpAll(() async {
    backend = await HeritageBotTestBackend.install(
      accounts: [kBookmarkTourist],
    );
  });

  setUp(() async {
    await backend.reset();
    backend.seedTourist(kBookmarkTourist);

    seedRegisteredSites(
      backend,
      [bundledSite('fort_san_pedro')],
    );

    await HeritageSiteService().refreshRuntimeSites();
  });

  testWidgets(
    'INT-018 - Save selected site',
    (WidgetTester tester) async {
      usePhoneSurface(tester);

      await signInBeforeLaunch(kBookmarkTourist);

      // STEP 1: Retrieve the real registered site.
      final sites =
          await HeritageSiteService().getAllSites();

      final site = sites.singleWhere(
        (item) => item.id == 'fort_san_pedro',
      );

      // STEP 2: Confirm no bookmark exists.
      final bookmarks = BookmarkService();

      expect(
        await bookmarks.isBookmarked(site.id),
        isFalse,
      );

      // STEP 3: Open the actual site details screen.
      await tester.pumpWidget(
        testAppShell(
          home: app.HeritageSiteDetailScreen(
            site: site,
          ),
        ),
      );

      await pumpFor(
        tester,
        const Duration(milliseconds: 350),
      );

      // STEP 4: Click the real Bookmark action.
      final bookmarkButton =
          find.byTooltip('Add Bookmark');

      expect(
        bookmarkButton,
        findsOneWidget,
      );

      await tester.tap(bookmarkButton);

      await pumpFor(
        tester,
        const Duration(milliseconds: 400),
      );

      // STEP 5: Read the persisted bookmark.
      final storedDoc = await FirebaseFirestore.instance
          .collection('users')
          .doc(kBookmarkTourist.uid)
          .collection('bookmarks')
          .doc(site.id)
          .get();

      final savedIds =
          await bookmarks.getBookmarkedSiteIds();

      final bookmarkSaved =
          storedDoc.exists &&
          storedDoc.data()?['siteId'] == site.id &&
          storedDoc.data()?['siteName'] == site.name &&
          await bookmarks.isBookmarked(site.id) &&
          savedIds.contains(site.id);

      // STEP 6: Open the actual bookmarks screen.
      await tester.pumpWidget(
        testAppShell(
          home: app.BookmarkedSitesScreen(),
        ),
      );

      await pumpFor(
        tester,
        const Duration(milliseconds: 450),
      );

      // STEP 7: Verify the saved site is visible.
      final bookmarkVisibleInList =
          find.text('Saved Heritage Sites')
                  .evaluate()
                  .isNotEmpty &&
          find.text(site.name)
                  .evaluate()
                  .isNotEmpty &&
          find.text('No Bookmarked Sites')
                  .evaluate()
                  .isEmpty;

      final observed = <String, Object?>{
        'bookmarkSaved': bookmarkSaved,
        'bookmarkVisibleInList':
            bookmarkVisibleInList,
      };

      printOnFailure(
        'INT-018 observed=$observed\n'
        'Bookmark IDs=$savedIds\n'
        'Stored Data=${storedDoc.data()}\n'
        'Expected Site=${site.name}',
      );

      expect(
        observed['bookmarkSaved'],
        equals(true),
        reason:
            'INT-018: The selected site must '
            'be saved in tourist bookmarks.',
      );

      expect(
        observed['bookmarkVisibleInList'],
        equals(true),
        reason:
            'INT-018: Saved site must appear '
            'on the real bookmarked-sites screen.',
      );

      await unmountApp(tester);
    },
  );
}
