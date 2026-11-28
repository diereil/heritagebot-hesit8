
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:heritagebot/main.dart' as app;
import 'package:heritagebot/services/bookmark_service.dart';

import '../support/heritagebot_fixtures.dart';

// =====================================================
// HERITAGEBOT - TEST CASE 069
// =====================================================
//
// Proponent: James Stephen O. Ramos
// Module: User Profile Management
// Unit: View Bookmarked Heritage Sites
//
// Description: Open saved bookmarks.
//
// Expected:
// 1. bookmarksVisible = true
// 2. onlyOwnBookmarks = true
//
// Real BookmarkService and BookmarkedSitesScreen.
// Fake Firebase only.
// No production lib/ changes.
// =====================================================

const FakeAuthAccount kTourist = FakeAuthAccount(
  uid: 'case069-tourist-uid',
  email: 'case069.tourist@heritagebot.test',
  password: 'Case069Pass!',
  displayName: 'Andrea Villanueva',
);

const FakeAuthAccount kOtherUser = FakeAuthAccount(
  uid: 'case069-other-uid',
  email: 'case069.other@heritagebot.test',
  password: 'Case069Other!',
  displayName: 'Other Tourist',
);

late HeritageBotTestBackend backend;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    backend = await HeritageBotTestBackend.install(
      accounts: [
        kTourist,
        kOtherUser,
      ],
    );
  });

  setUp(() async {
    await backend.reset();

    backend.seedTourist(kTourist);
    backend.seedTourist(kOtherUser);
  });

  testWidgets(
    'CASE-069 - Open saved bookmarks',
    (WidgetTester tester) async {
      usePhoneSurface(tester);

      final ownSites = [
        bundledSite('casa_gorordo'),
        bundledSite('fort_san_pedro'),
      ];

      final otherSite =
          bundledSite('cebu_heritage_monument');

      final expectedIds =
          ownSites.map((site) => site.id).toSet();

      final expectedNames =
          ownSites.map((site) => site.name).toSet();

      // -------------------------------------------
      // STEP 1: SAVE BOOKMARKS USING REAL SERVICE
      // -------------------------------------------

      await tester.runAsync(() async {
        await signInBeforeLaunch(kOtherUser);

        await BookmarkService().addBookmark(
          otherSite,
        );

        await backend.auth.signOut();

        await signInBeforeLaunch(kTourist);

        for (final site in ownSites) {
          await BookmarkService().addBookmark(site);
        }
      });

      // -------------------------------------------
      // STEP 2: VERIFY DOCUMENTS EXIST
      // -------------------------------------------

      final documents =
          backend.firestore.documents;

      final ownDocumentsSaved =
          expectedIds.every(
        (id) => documents.containsKey(
          'users/${kTourist.uid}/bookmarks/$id',
        ),
      );

      final otherDocumentSaved =
          documents.containsKey(
        'users/${kOtherUser.uid}/bookmarks/'
        '${otherSite.id}',
      );

      expect(
        ownDocumentsSaved,
        isTrue,
        reason:
            'CASE-069: The signed-in tourist '
            'must have two stored bookmarks.',
      );

      expect(
        otherDocumentSaved,
        isTrue,
      );

      print(
        'CASE-069 bookmarkDocumentsSaved=true',
      );

      // -------------------------------------------
      // STEP 3: CHECK REAL BOOKMARK SERVICE
      // -------------------------------------------

      final savedIds =
          await BookmarkService().getBookmarkedSiteIds();

      final retrievedIds =
          savedIds.map((id) => id.toString()).toSet();

      final serviceReturnedOwnBookmarks =
          retrievedIds.containsAll(expectedIds) &&
          retrievedIds.length == expectedIds.length;

      final serviceExcludedOtherBookmark =
          !retrievedIds.contains(otherSite.id);

      print(
        'CASE-069 expectedIds=$expectedIds',
      );

      print(
        'CASE-069 serviceIds=$retrievedIds',
      );

      // -------------------------------------------
      // STEP 4: OPEN ACTUAL APPLICATION
      // -------------------------------------------

      await launchAuthGate(
        tester,
        until: app.MainShell,
      );

      await openBookmarkedSitesFromProfile(tester);

      // -------------------------------------------
      // STEP 5: CHECK ACTUAL BOOKMARKS SCREEN
      // -------------------------------------------

      final bookmarksScreen =
          find.byType(app.BookmarkedSitesScreen);

      expect(
        bookmarksScreen,
        findsOneWidget,
        reason:
            'CASE-069: The real Bookmarked Sites '
            'screen must open from Profile.',
      );

      // -------------------------------------------
      // STEP 6: ALLOW SCREEN TO LOAD
      // -------------------------------------------

      Set<String> displayedNames = {};
      List<String> helperNames = [];

      for (var attempt = 0; attempt < 30; attempt++) {
        await tester.pump(
          const Duration(milliseconds: 200),
        );

        helperNames = bookmarkedSiteNames(tester);

        final renderedNames = <String>{};

        for (final site in ownSites) {
          final matchingText = find.descendant(
            of: bookmarksScreen,
            matching: find.text(
              site.name,
              skipOffstage: false,
            ),
          );

          if (matchingText.evaluate().isNotEmpty) {
            renderedNames.add(site.name);
          }
        }

        displayedNames = {
          ...helperNames,
          ...renderedNames,
        };

        if (displayedNames.containsAll(
          expectedNames,
        )) {
          break;
        }

        // Allow content in a scrollable list to
        // become visible during subsequent pumps.
        final scrollables = find.descendant(
          of: bookmarksScreen,
          matching: find.byType(Scrollable),
        );

        if (scrollables.evaluate().isNotEmpty) {
          await tester.drag(
            scrollables.first,
            const Offset(0, -150),
          );

          await tester.pump(
            const Duration(milliseconds: 100),
          );
        }
      }

      // -------------------------------------------
      // STEP 7: FINAL UI OBSERVATIONS
      // -------------------------------------------

      final emptyState = find.descendant(
        of: bookmarksScreen,
        matching: find.text(
          'No Bookmarked Sites',
          skipOffstage: false,
        ),
      ).evaluate().isNotEmpty;

      final otherNameVisible =
          find.descendant(
        of: bookmarksScreen,
        matching: find.text(
          otherSite.name,
          skipOffstage: false,
        ),
      ).evaluate().isNotEmpty;

      final bookmarksVisible =
          !emptyState &&
          displayedNames.containsAll(expectedNames);

      final onlyOwnBookmarks =
          serviceReturnedOwnBookmarks &&
          serviceExcludedOtherBookmark &&
          !otherNameVisible &&
          displayedNames.length ==
              expectedNames.length &&
          displayedNames.difference(
            expectedNames,
          ).isEmpty;

      // -------------------------------------------
      // STEP 8: RECORD OBSERVATIONS
      // -------------------------------------------

      final observed = <String, Object?>{
        'bookmarksVisible':
            bookmarksVisible,
        'onlyOwnBookmarks':
            onlyOwnBookmarks,
        'ownDocumentsSaved':
            ownDocumentsSaved,
        'serviceReturnedOwnBookmarks':
            serviceReturnedOwnBookmarks,
        'serviceExcludedOtherBookmark':
            serviceExcludedOtherBookmark,
        'emptyState':
            emptyState,
      };

      print(
        'CASE-069 observed=$observed',
      );

      print(
        'CASE-069 helperNames=$helperNames',
      );

      print(
        'CASE-069 displayedNames=$displayedNames',
      );

      print(
        'CASE-069 expectedNames=$expectedNames',
      );

      print(
        'CASE-069 serviceIds=$retrievedIds',
      );

      printOnFailure(
        'CASE-069 FAILURE DETAILS\n'
        'observed=$observed\n'
        'expectedIds=$expectedIds\n'
        'retrievedIds=$retrievedIds\n'
        'expectedNames=$expectedNames\n'
        'helperNames=$helperNames\n'
        'displayedNames=$displayedNames\n'
        'otherNameVisible=$otherNameVisible\n'
        'bookmarkDocuments='
        '${documents.keys.where(
          (key) => key.contains('/bookmarks/'),
        ).toList()}',
      );

      // ===========================================
      // STEP 9: FINAL ASSERTIONS
      // ===========================================

      expect(
        serviceReturnedOwnBookmarks,
        isTrue,
        reason:
            'CASE-069: BookmarkService must '
            'retrieve both of the signed-in '
            'tourist bookmarks.',
      );

      expect(
        serviceExcludedOtherBookmark,
        isTrue,
        reason:
            'CASE-069: BookmarkService must '
            'not return another user bookmark.',
      );

      expect(
        observed['bookmarksVisible'],
        equals(true),
        reason:
            'CASE-069: Casa Gorordo Museum '
            'and Fort San Pedro must appear '
            'on the Bookmarked Sites screen.',
      );

      expect(
        observed['onlyOwnBookmarks'],
        equals(true),
        reason:
            'CASE-069: Only bookmarks belonging '
            'to the authenticated tourist '
            'must be displayed.',
      );

      await unmountApp(tester);
    },
  );
}
