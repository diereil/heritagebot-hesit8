
// HERITAGEBOT - TEST CASE 045
//
// Proponent: Reil Esdrelon
// Module: Community Stories
// Unit: View Approved Local Stories
//
// Description:
// Search stories by heritage site name.
//
// Expected:
// Show approved community stories matching
// the searched heritage site name.
//
// TEST TYPE:
// Flutter widget test (host VM, no device / live Firebase).
//
// REAL CODE UNDER TEST (lib/, unmodified):
// MainShell -> CommunityStoriesScreen
// -> Search Stories field
// -> CommunitySubmissionService.getApprovedSubmissions()
//
// IMPORTANT:
// The Community Stories page has a search bar,
// not a separate heritage-site filter.
//
// Search query: Magellan's Cross
//
// EXPECTED VISIBLE STORIES:
// 1. Candle Vendors by the Cross
// 2. My First Sinulog Morning
//
// EXPECTED HIDDEN STORIES:
// 1. Fiesta Memories at Fort San Pedro
// 2. Unreviewed Chapel Memory (pending)
//
// MOCKED:
// Firebase platform layer only (in-memory Firestore).
//
// No production lib/ changes.

import 'package:flutter_test/flutter_test.dart';

import 'package:heritagebot/main.dart' as app;
import 'package:heritagebot/models/community_submission.dart';
import 'package:heritagebot/models/heritage_place.dart';
import 'package:heritagebot/services/heritage_site_service.dart';

import '../support/heritagebot_fixtures.dart';

// --------------------------------------------------
// TEST TOURIST ACCOUNT
// --------------------------------------------------

const FakeAuthAccount kTourist = FakeAuthAccount(
  uid: 'case045-tourist-uid',
  email: 'case045.tourist@heritagebot.test',
  password: 'Case045Pass!',
  displayName: 'Case 045 Tourist',
);

// --------------------------------------------------
// SEARCH CONFIGURATION
// --------------------------------------------------

const String kSearchQuery = "Magellan's Cross";

// --------------------------------------------------
// TEST BACKEND
// --------------------------------------------------

late HeritageBotTestBackend backend;
late List<CommunitySubmission> stories;

// --------------------------------------------------
// MAIN TEST
// --------------------------------------------------

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    backend = await HeritageBotTestBackend.install(
      accounts: [kTourist],
    );
  });

  setUp(() async {
    await backend.reset();

    // Create tourist profile.
    backend.seedTourist(kTourist);

    // Register heritage sites.
    seedRegisteredSites(
      backend,
      [
        ...defaultHeritagePlaces,
        kMagellansCross,
      ],
    );

    // Prepare community stories.
    stories = [
      storyFixture(
        id: 'story-m1',
        title: 'Candle Vendors by the Cross',
        status: CommunitySubmissionStatus.approved,
        site: kMagellansCross,
      ),
      storyFixture(
        id: 'story-m2',
        title: 'My First Sinulog Morning',
        status: CommunitySubmissionStatus.approved,
        site: kMagellansCross,
      ),
      storyFixture(
        id: 'story-f1',
        title: 'Fiesta Memories at Fort San Pedro',
        status: CommunitySubmissionStatus.approved,
        site: bundledSite('fort_san_pedro'),
      ),
      storyFixture(
        id: 'story-mp',
        title: 'Unreviewed Chapel Memory',
        status: CommunitySubmissionStatus.pending,
        site: kMagellansCross,
      ),
    ];

    // Seed stories into fake Firestore.
    for (final story in stories) {
      seedStory(backend, story);
    }
  });

  testWidgets(
    'CASE-045 - Search stories by heritage site name',
    (WidgetTester tester) async {
      usePhoneSurface(tester);

      // --------------------------------------------
      // STEP 1: INITIALIZE HERITAGE SITES
      // --------------------------------------------

      await HeritageSiteService()
          .initializeRuntimeSites();

      expect(
        heritagePlaces.map((site) => site.id),
        contains(kMagellansCross.id),
        reason:
            'CASE-045: Magellan\'s Cross must '
            'exist in the heritage directory.',
      );

      // --------------------------------------------
      // STEP 2: AUTHENTICATE TOURIST
      // --------------------------------------------

      await signInBeforeLaunch(kTourist);

      // --------------------------------------------
      // STEP 3: OPEN HERITAGEBOT
      // --------------------------------------------

      await launchAuthGate(
        tester,
        until: app.MainShell,
      );

      // --------------------------------------------
      // STEP 4: OPEN COMMUNITY STORIES TAB
      // --------------------------------------------

      await openStoriesTab(tester);

      expect(
        find.byType(app.CommunityStoriesScreen),
        findsOneWidget,
        reason:
            'CASE-045: Community Stories '
            'screen must open.',
      );

      // --------------------------------------------
      // STEP 5: READ STORIES BEFORE SEARCHING
      // --------------------------------------------

      final listedBefore = listedStoryTitles(tester);

      final approvedTitles = stories
          .where(
            (story) =>
                story.status ==
                CommunitySubmissionStatus.approved,
          )
          .map((story) => story.title)
          .toSet();

      expect(
        listedBefore.toSet(),
        containsAll(approvedTitles),
        reason:
            'CASE-045: Approved stories must '
            'be listed before searching.',
      );

      // --------------------------------------------
      // STEP 6: FIND ACTUAL SEARCH STORIES FIELD
      // --------------------------------------------

      final searchField =
          fieldsOf(app.CommunityStoriesScreen).first;

      expect(
        searchField,
        findsOneWidget,
        reason:
            'CASE-045: Search Stories '
            'field must be available.',
      );

      // --------------------------------------------
      // STEP 7: SEARCH BY HERITAGE SITE NAME
      // --------------------------------------------

      await tester.enterText(
        searchField,
        kSearchQuery,
      );

      await tester.pump();

      await pumpFor(
        tester,
        const Duration(milliseconds: 300),
      );

      // --------------------------------------------
      // STEP 8: READ SEARCH RESULTS
      // --------------------------------------------

      final listedAfter = listedStoryTitles(tester);

      // --------------------------------------------
      // STEP 9: PREPARE EXPECTED SEARCH RESULTS
      // --------------------------------------------

      final expectedTitles = stories
          .where(
            (story) =>
                story.heritagePlaceId ==
                    kMagellansCross.id &&
                story.status ==
                    CommunitySubmissionStatus.approved,
          )
          .map((story) => story.title)
          .toSet();

      final otherTitles = stories
          .map((story) => story.title)
          .toSet()
          .difference(expectedTitles);

      // --------------------------------------------
      // STEP 10: VERIFY SEARCH RESULTS
      // --------------------------------------------

      final searchApplied =
          listedBefore.length > listedAfter.length &&
          listedAfter.isNotEmpty;

      final matchingApprovedStoriesShown =
          listedAfter.toSet().containsAll(expectedTitles) &&
          listedAfter.toSet().length ==
              expectedTitles.length &&
          !listedAfter.any(otherTitles.contains);

      // --------------------------------------------
      // STEP 11: VERIFY NONMATCHING STORIES HIDDEN
      // --------------------------------------------

      final unrelatedStoryHidden =
          !listedAfter.contains(
            'Fiesta Memories at Fort San Pedro',
          );

      final pendingStoryHidden =
          !listedAfter.contains(
            'Unreviewed Chapel Memory',
          );

      // --------------------------------------------
      // STEP 12: OBSERVED RESULTS
      // --------------------------------------------

      final observed = <String, bool>{
        'searchApplied': searchApplied,
        'matchingApprovedStoriesShown':
            matchingApprovedStoriesShown,
      };

      // --------------------------------------------
      // STEP 13: PRINT OBSERVATIONS
      // --------------------------------------------

      print(
        '\n========== CASE-045 RESULT ==========\n'
        'Search Query=$kSearchQuery\n'
        'Stories Before Search=$listedBefore\n'
        'Stories After Search=$listedAfter\n'
        'Expected Stories=$expectedTitles\n'
        'Unrelated Story Hidden=$unrelatedStoryHidden\n'
        'Pending Story Hidden=$pendingStoryHidden\n'
        'Observed=$observed\n'
        '====================================\n',
      );

      // --------------------------------------------
      // STEP 14: REQUIRED ASSERTIONS
      // --------------------------------------------

      expect(
        observed['searchApplied'],
        equals(true),
        reason:
            'CASE-045: Searching with a heritage '
            'site name must narrow the story list.',
      );

      expect(
        observed['matchingApprovedStoriesShown'],
        equals(true),
        reason:
            'CASE-045: Search results must '
            'include only matching approved stories.',
      );

      expect(
        unrelatedStoryHidden,
        isTrue,
        reason:
            'CASE-045: Stories from unrelated '
            'heritage sites must not appear '
            'for this search query.',
      );

      expect(
        pendingStoryHidden,
        isTrue,
        reason:
            'CASE-045: Pending stories must '
            'remain hidden from tourists.',
      );

      // --------------------------------------------
      // STEP 15: CLEANUP
      // --------------------------------------------

      await unmountApp(tester);
    },
  );
}
