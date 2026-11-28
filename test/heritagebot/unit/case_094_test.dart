// HERITAGEBOT - TEST CASE 094 (CORRECTED)
// Proponent: Shawn Guillmar C. Morales
// Module: Community Contribution Review
// Unit: Review Community Contributions
// Description: Open pending review queue
// Expected: Show pending submissions
//
// TEST TYPE: Flutter widget test.
// Real administrator review UI with in-memory Firestore.
// No production code changes.

import 'package:flutter_test/flutter_test.dart';

import 'package:heritagebot/models/community_submission.dart';

import '../support/admin_operations_flow.dart';

const String kPendingA = 'Candles at the Cross';
const String kPendingB = 'My Lola and the Fort Walls';
const String kApproved = 'Sinulog Morning Memories';
const String kRejected = 'Unverified Tunnel Rumour';

late HeritageBotTestBackend backend;

void main() {
  setUpAll(() async {
    backend = await HeritageBotTestBackend.install(
      accounts: [kAdminAccount],
    );
  });

  setUp(() async {
    await backend.reset();

    seedRegisteredSites(backend, [
      kMagellansCross,
      bundledSite('fort_san_pedro'),
    ]);

    seedStory(
      backend,
      storyFixture(
        id: 'case094-a',
        title: kPendingA,
        status: CommunitySubmissionStatus.pending,
        site: kMagellansCross,
        contributorName: 'Maria Santos',
      ),
    );

    seedStory(
      backend,
      storyFixture(
        id: 'case094-b',
        title: kPendingB,
        status: CommunitySubmissionStatus.pending,
        site: bundledSite('fort_san_pedro'),
        contributorId: 'fixture-contributor-2',
        contributorName: 'Jose Ramos',
        createdAtMillis: 1767312000000,
      ),
    );

    seedStory(
      backend,
      storyFixture(
        id: 'case094-c',
        title: kApproved,
        status: CommunitySubmissionStatus.approved,
        site: kMagellansCross,
      ),
    );

    seedStory(
      backend,
      storyFixture(
        id: 'case094-d',
        title: kRejected,
        status: CommunitySubmissionStatus.rejected,
        site: bundledSite('fort_san_pedro'),
      ),
    );
  });

  testWidgets(
    'CASE-094 - Open pending review queue',
    (WidgetTester tester) async {
      usePhoneSurface(tester);

      // STEP 1: Open the real review tab.
      await openAdminShell(tester);
      await openReviewTab(tester);

      // STEP 2: Verify the review screen is mounted.
      final reviewScreenDisplayed =
          reviewQueueScreen.evaluate().isNotEmpty;

      // STEP 3: Read all displayed submissions.
      final allCards = await reviewQueueCards(tester);
      final pendingChip = reviewSummaryCount('Pending');

      final errorShown = infoCardsTitled(
        tester,
        'Could Not Load Contributions',
      ).isNotEmpty;

      // STEP 4: Read Firestore records.
      final stored = storedSubmissions(backend)
          .values
          .toList();

      final expectedByTitle = <String, String>{
        for (final doc in stored)
          doc['title'] as String:
              doc['status'] as String,
      };

      // STEP 5: Check all four records are displayed.
      final actualTitles = allCards
          .map((card) => card.title)
          .toSet();

      final allRecordsDisplayed =
          stored.length == 4 &&
          allCards.length == stored.length &&
          actualTitles.length == stored.length &&
          actualTitles.containsAll(expectedByTitle.keys);

      // STEP 6: Verify displayed status labels.
      final allStatusesCorrect = allCards.every(
        (card) {
          final storedStatus = expectedByTitle[card.title];

          return storedStatus != null &&
              card.statusLabel ==
                  CommunitySubmissionStatus.label(
                    storedStatus,
                  );
        },
      );

      // STEP 7: Apply Pending filter.
      await tapReviewFilter(tester, 'Pending');

      final pendingCards = await reviewQueueCards(tester);

      // STEP 8: Retrieve expected pending records.
      final storedPending = stored
          .where(
            (doc) =>
                doc['status'] ==
                CommunitySubmissionStatus.pending,
          )
          .map((doc) => doc['title'] as String)
          .toSet();

      final pendingLabel =
          CommunitySubmissionStatus.label(
        CommunitySubmissionStatus.pending,
      );

      final pendingTitles = pendingCards
          .map((card) => card.title)
          .toSet();

      // STEP 9: Check filtered results.
      final onlyPendingDisplayed =
          storedPending.length == 2 &&
          pendingChip == storedPending.length &&
          pendingCards.length == storedPending.length &&
          pendingTitles.length == storedPending.length &&
          pendingTitles.containsAll(storedPending) &&
          pendingCards.every(
            (card) => card.statusLabel == pendingLabel,
          );

      // STEP 10: Verify contributor information.
      final contributorCorrect = pendingCards.any(
        (card) =>
            card.title == kPendingB &&
            card.contributorLine ==
                'Contributor: Jose Ramos',
      );

      // STEP 11: Record actual observations.
      final observed = <String, Object?>{
        'reviewQueueVisible':
            reviewScreenDisplayed &&
            !errorShown &&
            allRecordsDisplayed &&
            allStatusesCorrect,

        'pendingStoriesLoaded':
            onlyPendingDisplayed &&
            contributorCorrect,
      };

      // STEP 12: Print diagnostics.
      printOnFailure(
        'CASE-094 observed: $observed\n'
        'reviewScreenDisplayed=$reviewScreenDisplayed\n'
        'errorShown=$errorShown\n'
        'allRecordsDisplayed=$allRecordsDisplayed\n'
        'allStatusesCorrect=$allStatusesCorrect\n'
        'storedRecords=${stored.length}\n'
        'allCards=$allCards\n'
        'pendingChip=$pendingChip\n'
        'pendingCards=$pendingCards\n'
        'storedPending=$storedPending\n'
        'onlyPendingDisplayed=$onlyPendingDisplayed\n'
        'contributorCorrect=$contributorCorrect',
      );

      // ignore: avoid_print
      print(
        'CASE-094 evidence: observed=$observed '
        'pendingCards=${pendingCards.map((c) => c.title).toList()}',
      );

      // STEP 13: Original expected results.
      expect(
        observed['reviewQueueVisible'],
        equals(true),
        reason:
            'CASE-094: review queue must display '
            'all stored submissions with correct statuses.',
      );

      expect(
        observed['pendingStoriesLoaded'],
        equals(true),
        reason:
            'CASE-094: Pending filter must show '
            'only the two matching submissions.',
      );

      await unmountApp(tester);
    },
  );
}