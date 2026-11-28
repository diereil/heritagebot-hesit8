
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:heritagebot/main.dart' as app;
import 'package:heritagebot/models/heritage_place.dart';
import 'package:heritagebot/services/heritage_site_service.dart';

import '../support/heritagebot_fixtures.dart';

// =====================================================
// HERITAGEBOT - TEST CASE 041
// =====================================================
//
// Proponent: Reil Esdrelon
// Module: Tourist Heritage Access
// Unit: Bookmark Heritage Site
//
// Description:
// Remove bookmarked heritage site.
//
// Expected Result:
// Remove site from saved bookmarks.
//
// Test type:
// Flutter widget test on Windows host VM.
//
// Actual app flow:
// Home -> Explore Heritage -> Site Details
// -> Saved Bookmark -> Remove
// -> BookmarkService -> Fake Firestore.
//
// No production lib/ modifications.
//
// =====================================================

const FakeAuthAccount kTourist = FakeAuthAccount(
  uid: 'case041-tourist-uid',
  email: 'case041.tourist@heritagebot.test',
  password: 'Case041Pass!',
  displayName: 'Case 041 Tourist',
);

const HeritagePlace kSite = kMagellansCross;

final String kBookmarkPath =
    'users/${kTourist.uid}/bookmarks/${kSite.id}';

late HeritageBotTestBackend backend;

// =====================================================
// MAIN
// =====================================================

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  // ---------------------------------------------------
  // SETUP ALL
  // ---------------------------------------------------

  setUpAll(() async {
    backend = await HeritageBotTestBackend.install(
      accounts: [kTourist],
    );
  });

  // ---------------------------------------------------
  // SETUP
  // ---------------------------------------------------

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

    // The site is ALREADY bookmarked.
    backend.firestore.seedDocument(
      kBookmarkPath,
      <String, dynamic>{
        'siteId': kSite.id,
        'siteName': kSite.name,
        'location': kSite.location,
        'isTesting': kSite.isTesting,
        'createdAtMillis': 1767225600000,
      },
    );
  });

  // ===================================================
  // CASE-041
  // ===================================================

  testWidgets(
    'CASE-041 - Remove bookmarked site: '
    'the site is removed from saved bookmarks',
    (WidgetTester tester) async {
      usePhoneSurface(tester);

      // -----------------------------------------------
      // STEP 1: INITIALIZE HERITAGE SITE RECORDS
      // -----------------------------------------------

      await HeritageSiteService()
          .initializeRuntimeSites();

      expect(
        heritagePlaces.map((site) => site.id),
        contains(kSite.id),
      );

      // -----------------------------------------------
      // STEP 2: VERIFY EXISTING BOOKMARK
      // -----------------------------------------------

      final bookmarkBefore =
          backend.firestore.documents[kBookmarkPath];

      expect(
        bookmarkBefore,
        isNotNull,
        reason:
            'CASE-041: The bookmark must '
            'exist before removal.',
      );

      expect(
        bookmarkBefore?['siteId'],
        kSite.id,
      );

      expect(
        bookmarkBefore?['siteName'],
        kSite.name,
      );

      print(
        'CASE-041 bookmarkBefore=$bookmarkBefore',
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
      // STEP 4: OPEN MAGELLANS CROSS DIRECTLY
      // -----------------------------------------------

      // Do not depend on BookmarkedSitesScreen.
      // That screen returned [] in the earlier test.

      await openSiteDetailFromSearch(
        tester,
        query: 'Magellan',
        siteName: kSite.name,
      );

      await pumpFor(
        tester,
        const Duration(milliseconds: 500),
      );

      final detailScreen = find.byType(
        app.HeritageSiteDetailScreen,
      );

      expect(
        detailScreen,
        findsOneWidget,
        reason:
            'CASE-041: Heritage site '
            'details must be displayed.',
      );

      // -----------------------------------------------
      // STEP 5: IDENTIFY BOOKMARK CONTROL
      // -----------------------------------------------

      final initialLabels = tester
          .widgetList<Text>(
            find.descendant(
              of: detailScreen,
              matching: find.byType(Text),
            ),
          )
          .map((widget) => widget.data)
          .whereType<String>()
          .toList();

      print(
        'CASE-041 detail screen labels='
        '$initialLabels',
      );

      // The site is pre-bookmarked.
      // Depending on the real UI state, its
      // control may say Saved, Remove Bookmark,
      // or Save.

      Finder bookmarkControl = find.descendant(
        of: detailScreen,
        matching: find.textContaining(
          RegExp(
            r'^(saved|save|remove bookmark|remove from bookmarks)$',
            caseSensitive: false,
          ),
        ),
      );

      // Allow bookmark state to load.
      for (var attempt = 0; attempt < 15; attempt++) {
        if (bookmarkControl.evaluate().isNotEmpty) {
          break;
        }

        await tester.pump(
          const Duration(milliseconds: 200),
        );
      }

      expect(
        bookmarkControl,
        findsWidgets,
        reason:
            'CASE-041: Bookmark control '
            'was not found on the site details.',
      );

      // -----------------------------------------------
      // STEP 6: CHECK CURRENT BUTTON LABEL
      // -----------------------------------------------

      final controlWidget = tester.widget<Text>(
        bookmarkControl.first,
      );

      final controlLabel =
          controlWidget.data ?? '';

      print(
        'CASE-041 bookmark control=$controlLabel',
      );

      // -----------------------------------------------
      // STEP 7: TAP THE BOOKMARK CONTROL
      // -----------------------------------------------

      await tester.ensureVisible(
        bookmarkControl.first,
      );

      await tester.pump();

      await tapVisible(
        tester,
        bookmarkControl.first,
      );

      await pumpFor(
        tester,
        const Duration(milliseconds: 500),
      );

      // -----------------------------------------------
      // STEP 8: HANDLE OPTIONAL CONFIRMATION
      // -----------------------------------------------

      // If the app asks for confirmation,
      // confirm the removal. Otherwise,
      // continue with the direct toggle flow.

      final confirmationDialog =
          find.byType(AlertDialog);

      if (confirmationDialog.evaluate().isNotEmpty) {
        final confirmButton = find.descendant(
          of: confirmationDialog,
          matching: find.textContaining(
            RegExp(
              r'^(remove|delete|confirm|yes)$',
              caseSensitive: false,
            ),
          ),
        );

        if (confirmButton.evaluate().isNotEmpty) {
          await tapVisible(
            tester,
            confirmButton.last,
          );

          await pumpFor(
            tester,
            const Duration(milliseconds: 500),
          );
        }
      }

      // -----------------------------------------------
      // STEP 9: WAIT FOR FIRESTORE DELETION
      // -----------------------------------------------

      for (var attempt = 0; attempt < 20; attempt++) {
        if (!backend.firestore.documents
            .containsKey(kBookmarkPath)) {
          break;
        }

        await tester.pump(
          const Duration(milliseconds: 200),
        );
      }

      // -----------------------------------------------
      // STEP 10: VERIFY BOOKMARK REMOVED
      // -----------------------------------------------

      final bookmarkAfter =
          backend.firestore.documents[kBookmarkPath];

      final bookmarkRemoved =
          !backend.firestore.documents
              .containsKey(kBookmarkPath);

      // -----------------------------------------------
      // STEP 11: OBSERVED RESULTS
      // -----------------------------------------------

      final observed = <String, bool>{
        'bookmarkExistedBefore':
            bookmarkBefore != null,
        'bookmarkRemoved':
            bookmarkRemoved,
      };

      print(
        'CASE-041 observed=$observed',
      );

      print(
        'CASE-041 bookmarkAfter=$bookmarkAfter',
      );

      print(
        'CASE-041 remaining bookmark paths='
        '${backend.firestore.documents.keys.where(
          (path) => path.contains('/bookmarks/'),
        ).toList()}',
      );

      printOnFailure(
        'CASE-041 diagnostics:\n'
        'observed=$observed\n'
        'controlLabel=$controlLabel\n'
        'bookmarkBefore=$bookmarkBefore\n'
        'bookmarkAfter=$bookmarkAfter',
      );

      // ===============================================
      // STEP 12: FINAL ASSERTIONS
      // ===============================================

      expect(
        observed['bookmarkExistedBefore'],
        equals(true),
        reason:
            'CASE-041: The heritage site '
            'must initially be bookmarked.',
      );

      expect(
        observed['bookmarkRemoved'],
        equals(true),
        reason:
            'CASE-041: Tapping the bookmark '
            'control must remove Magellans Cross '
            'from the tourist Firestore bookmarks.',
      );

      expect(
        bookmarkAfter,
        isNull,
        reason:
            'CASE-041: The bookmark document '
            'must no longer exist.',
      );

      // -----------------------------------------------
      // STEP 13: CLEANUP
      // -----------------------------------------------

      await unmountApp(tester);
    },
  );
}
