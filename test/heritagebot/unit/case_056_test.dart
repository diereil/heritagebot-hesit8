
// HERITAGEBOT - TEST CASE 056
//
// Proponent: James Stephen O. Ramos
// Module: Community Contributor Management
// Unit: Manage Submissions
//
// Description:
// Open own submissions.
//
// Expected:
// 1. submissionListVisible = true
// 2. onlyOwnSubmissions = true
//
// REAL CODE UNDER TEST:
// ContributorDashboardScreen
// CommunitySubmissionService.getMySubmissions()
// Firebase Authentication
// Firestore contributorId filtering
//
// TEST ENVIRONMENT:
// - Flutter host VM
// - Fake Firebase
// - No live backend
// - No Android emulator
// - No production lib/ modifications
// - No skipped tests

import 'package:flutter_test/flutter_test.dart';

import 'package:heritagebot/main.dart' as app;
import 'package:heritagebot/models/community_submission.dart';
import 'package:heritagebot/services/community_submission_service.dart';

import '../support/contributor_flow.dart';
import '../support/heritagebot_fixtures.dart';

// --------------------------------------------------
// TEST ACCOUNTS
// --------------------------------------------------

const FakeAuthAccount kContributor = FakeAuthAccount(
  uid: 'case056-contributor-uid',
  email: 'case056.contributor@heritagebot.test',
  password: 'Case056Pass!',
  displayName: 'James Contributor',
);

const String kOtherContributorUid =
    'case056-other-contributor-uid';

// --------------------------------------------------
// EXPECTED STORY TITLES
// --------------------------------------------------

const String kPendingTitle =
    'Evening Bells of Casa Gorordo';

const String kApprovedTitle =
    'Fort San Pedro at Low Tide';

const String kOtherTitle =
    'A Stranger at the Monument';

// --------------------------------------------------
// TEST FIXTURES
// --------------------------------------------------

final List<CommunitySubmission> kOwnStories = [
  storyFixture(
    id: 'case056-own-pending',
    title: kPendingTitle,
    status: CommunitySubmissionStatus.pending,
    site: bundledSite('casa_gorordo'),
    contributorId: kContributor.uid,
    contributorName: 'James Contributor',
    createdAtMillis: 1767312000000,
  ),
  storyFixture(
    id: 'case056-own-approved',
    title: kApprovedTitle,
    status: CommunitySubmissionStatus.approved,
    site: bundledSite('fort_san_pedro'),
    contributorId: kContributor.uid,
    contributorName: 'James Contributor',
    createdAtMillis: 1767225600000,
  ),
];

final CommunitySubmission kOtherStory = storyFixture(
  id: 'case056-other-pending',
  title: kOtherTitle,
  status: CommunitySubmissionStatus.pending,
  site: bundledSite('cebu_heritage_monument'),
  contributorId: kOtherContributorUid,
  contributorName: 'Maria Santos',
);

// --------------------------------------------------
// TEST BACKEND
// --------------------------------------------------

late HeritageBotTestBackend backend;

// --------------------------------------------------
// MAIN TEST
// --------------------------------------------------

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  // ------------------------------------------------
  // SETUP ALL
  // ------------------------------------------------

  setUpAll(() async {
    backend = await HeritageBotTestBackend.install(
      accounts: [kContributor],
    );
  });

  // ------------------------------------------------
  // SETUP EACH TEST
  // ------------------------------------------------

  setUp(() async {
    await backend.reset();

    // Register contributor profile.
    seedContributor(
      backend,
      kContributor,
    );

    // Register heritage sites used by fixtures.
    seedRegisteredSites(
      backend,
      [
        bundledSite('casa_gorordo'),
        bundledSite('fort_san_pedro'),
        bundledSite('cebu_heritage_monument'),
      ],
    );

    // Add two stories belonging to the
    // contributor who will sign in.
    for (final story in kOwnStories) {
      seedStory(
        backend,
        story,
      );
    }

    // Add one story belonging to another
    // contributor. This must not appear.
    seedStory(
      backend,
      kOtherStory,
    );
  });

  // ------------------------------------------------
  // CASE-056
  // ------------------------------------------------

  testWidgets(
    'CASE-056 - Open own submissions',
    (WidgetTester tester) async {
      // ----------------------------------------
      // STEP 1: Configure screen.
      // ----------------------------------------

      usePhoneSurface(tester);

      // ----------------------------------------
      // STEP 2: Authenticate real contributor.
      // ----------------------------------------

      await signInBeforeLaunch(
        kContributor,
      );

      // ----------------------------------------
      // STEP 3: Verify Firestore query returns
      // only the signed-in contributor's stories.
      //
      // This uses the actual production service,
      // not a simulated result.
      // ----------------------------------------

      final service =
          CommunitySubmissionService();

      final ownSubmissions =
          await service.getMySubmissions();

      final serviceTitles = ownSubmissions
          .map((story) => story.title)
          .toSet();

      final expectedOwnTitles = <String>{
        kPendingTitle,
        kApprovedTitle,
      };

      final serviceReturnedOwnStories =
          ownSubmissions.length == 2 &&
          serviceTitles.containsAll(
            expectedOwnTitles,
          );

      final serviceExcludedOtherStory =
          !serviceTitles.contains(
            kOtherTitle,
          ) &&
          ownSubmissions.every(
            (story) =>
                story.contributorId ==
                kContributor.uid,
          );

      // ----------------------------------------
      // STEP 4: Verify actual backend records.
      // ----------------------------------------

      final stored = backend.firestore.documents;

      final storedOwnPending =
          stored.containsKey(
        'community_submissions/case056-own-pending',
      );

      final storedOwnApproved =
          stored.containsKey(
        'community_submissions/case056-own-approved',
      );

      final storedOther =
          stored.containsKey(
        'community_submissions/case056-other-pending',
      );

      final fixturesStoredCorrectly =
          storedOwnPending &&
          storedOwnApproved &&
          storedOther;

      // ----------------------------------------
      // STEP 5: Open real Contributor Dashboard.
      // ----------------------------------------

      await openContributorDashboard(
        tester,
      );

      await tester.pump();

      // ----------------------------------------
      // STEP 6: Verify the real screen exists.
      // ----------------------------------------

      final dashboardVisible =
          find
              .byType(
                app.ContributorDashboardScreen,
              )
              .evaluate()
              .isNotEmpty;

      // ----------------------------------------
      // STEP 7: Collect actual dashboard cards.
      //
      // collectDashboardCards handles the
      // dashboard's scrollable submission list.
      // ----------------------------------------

      var cards =
          await collectDashboardCards(
        tester,
      );

      // ----------------------------------------
      // STEP 8: Allow pending widget updates
      // if the dashboard initially loaded
      // before Firestore finished returning data.
      // ----------------------------------------

      final expectedTitles = <String>{
        kPendingTitle,
        kApprovedTitle,
      };

      for (var attempt = 0;
          attempt < 10 &&
              !cards.keys.toSet().containsAll(
                expectedTitles,
              );
          attempt++) {
        await tester.pump(
          const Duration(milliseconds: 200),
        );

        cards = await collectDashboardCards(
          tester,
        );
      }

      // ----------------------------------------
      // STEP 9: Extract rendered story titles.
      // ----------------------------------------

      final listedTitles =
          cards.keys.toSet();

      // ----------------------------------------
      // STEP 10: Check My Submissions section.
      //
      // The section may be visible or contained
      // in a scrollable dashboard.
      // ----------------------------------------

      final mySubmissionsVisible =
          find
              .text('My Submissions')
              .evaluate()
              .isNotEmpty;

      // ----------------------------------------
      // STEP 11: Check empty state.
      // ----------------------------------------

      final emptyStateShown =
          find
              .descendant(
                of: find.byType(
                  app.ContributorDashboardScreen,
                ),
                matching: find.text(
                  'No Submissions Yet',
                ),
              )
              .evaluate()
              .isNotEmpty;

      // ----------------------------------------
      // STEP 12: Verify both own stories.
      // ----------------------------------------

      final pendingStoryVisible =
          listedTitles.contains(
        kPendingTitle,
      );

      final approvedStoryVisible =
          listedTitles.contains(
        kApprovedTitle,
      );

      final ownStoriesVisible =
          pendingStoryVisible &&
          approvedStoryVisible;

      // ----------------------------------------
      // STEP 13: Verify other contributor's
      // story is not displayed.
      // ----------------------------------------

      final otherStoryExcluded =
          !listedTitles.contains(
        kOtherTitle,
      );

      // ----------------------------------------
      // STEP 14: Verify exact set of titles.
      //
      // There should be two own submissions,
      // not three total submissions.
      // ----------------------------------------

      final correctStoryCount =
          listedTitles.length ==
              expectedOwnTitles.length;

      final onlyExpectedTitles =
          listedTitles.containsAll(
            expectedOwnTitles,
          ) &&
          listedTitles.difference(
            expectedOwnTitles,
          ).isEmpty;

      // ----------------------------------------
      // STEP 15: Expected result 1.
      //
      // Contributor Dashboard must display
      // both of the contributor's stories.
      // ----------------------------------------

      final submissionListVisible =
          dashboardVisible &&
          serviceReturnedOwnStories &&
          fixturesStoredCorrectly &&
          !emptyStateShown &&
          ownStoriesVisible;

      // ----------------------------------------
      // STEP 16: Expected result 2.
      //
      // Contributor must only see stories
      // that belong to their own account.
      // ----------------------------------------

      final onlyOwnSubmissions =
          serviceExcludedOtherStory &&
          otherStoryExcluded &&
          correctStoryCount &&
          onlyExpectedTitles;

      // ----------------------------------------
      // STEP 17: Final observations.
      // ----------------------------------------

      final observed = <String, bool>{
        'submissionListVisible':
            submissionListVisible,
        'onlyOwnSubmissions':
            onlyOwnSubmissions,
      };

      // ----------------------------------------
      // STEP 18: Print diagnostics.
      // ----------------------------------------

      print(
        'CASE-056 observed=$observed',
      );

      print(
        'CASE-056 dashboardVisible='
        '$dashboardVisible',
      );

      print(
        'CASE-056 mySubmissionsVisible='
        '$mySubmissionsVisible',
      );

      print(
        'CASE-056 serviceReturnedOwnStories='
        '$serviceReturnedOwnStories',
      );

      print(
        'CASE-056 serviceExcludedOtherStory='
        '$serviceExcludedOtherStory',
      );

      print(
        'CASE-056 fixturesStoredCorrectly='
        '$fixturesStoredCorrectly',
      );

      print(
        'CASE-056 pendingStoryVisible='
        '$pendingStoryVisible',
      );

      print(
        'CASE-056 approvedStoryVisible='
        '$approvedStoryVisible',
      );

      print(
        'CASE-056 otherStoryExcluded='
        '$otherStoryExcluded',
      );

      print(
        'CASE-056 correctStoryCount='
        '$correctStoryCount',
      );

      print(
        'CASE-056 onlyExpectedTitles='
        '$onlyExpectedTitles',
      );

      print(
        'CASE-056 emptyStateShown='
        '$emptyStateShown',
      );

      print(
        'CASE-056 serviceTitles=$serviceTitles',
      );

      print(
        'CASE-056 listedTitles=$listedTitles',
      );

      print(
        'CASE-056 storedPaths='
        '${stored.keys.where(
          (path) => path.startsWith(
            'community_submissions/',
          ),
        ).toList()}',
      );

      // ----------------------------------------
      // STEP 19: Failure details.
      // ----------------------------------------

      printOnFailure(
        'CASE-056 FAILURE DETAILS\n'
        'observed=$observed\n'
        'dashboardVisible=$dashboardVisible\n'
        'mySubmissionsVisible=$mySubmissionsVisible\n'
        'serviceReturnedOwnStories='
        '$serviceReturnedOwnStories\n'
        'serviceExcludedOtherStory='
        '$serviceExcludedOtherStory\n'
        'fixturesStoredCorrectly='
        '$fixturesStoredCorrectly\n'
        'pendingStoryVisible=$pendingStoryVisible\n'
        'approvedStoryVisible=$approvedStoryVisible\n'
        'otherStoryExcluded=$otherStoryExcluded\n'
        'correctStoryCount=$correctStoryCount\n'
        'emptyStateShown=$emptyStateShown\n'
        'serviceTitles=$serviceTitles\n'
        'listedTitles=$listedTitles\n'
        'cards=${cards.values.toList()}',
      );

      // ----------------------------------------
      // STEP 20: Required assertions.
      // ----------------------------------------

      expect(
        observed['submissionListVisible'],
        equals(true),
        reason:
            'CASE-056: The signed-in contributor '
            'must see their pending and approved '
            'submissions on the dashboard.',
      );

      expect(
        observed['onlyOwnSubmissions'],
        equals(true),
        reason:
            'CASE-056: The dashboard must list '
            'only submissions belonging to the '
            'authenticated contributor.',
      );

      // ----------------------------------------
      // STEP 21: Cleanup.
      // ----------------------------------------

      await unmountApp(
        tester,
      );
    },
  );
}
