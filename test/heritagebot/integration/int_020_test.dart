
// HERITAGEBOT - INT-020
// Proponent: Reil Esdrelon
// Module: Community Stories + Moderation Records
// Description: Open published story
// Expected: Only approved story is displayed
//
// Real CommunitySubmissionService,
// CommunityStoriesScreen,
// and CommunityStoryDetailScreen.
//
// In-memory Firestore only.
// No production lib/ changes.

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:heritagebot/main.dart' as app;
import 'package:heritagebot/models/community_submission.dart';
import 'package:heritagebot/services/community_submission_service.dart';

import '../support/admin_operations_flow.dart';

const FakeAuthAccount kStoriesTourist = FakeAuthAccount(
  uid: 'int020-tourist',
  email: 'int020.tourist@heritagebot.test',
  password: 'Int020Password!',
  displayName: 'INT-020 Tourist',
  emailVerified: true,
);

const String kApprovedTitle =
    'INT-020 Approved Heritage Story';

const String kPendingTitle =
    'INT-020 Pending Heritage Story';

const String kRejectedTitle =
    'INT-020 Rejected Heritage Story';

const String kApprovedText =
    'This approved community story describes '
    'a memorable visit to Fort San Pedro '
    'and its heritage surroundings in Cebu City.';

CommunitySubmission createTestStory({
  required String id,
  required String title,
  required String story,
  required String status,
}) {
  final now = DateTime.now().millisecondsSinceEpoch;

  return CommunitySubmission(
    id: id,
    contributorId: 'int020-contributor',
    contributorName: 'HeritageBot Test Contributor',
    contributorEmail: 'contributor@heritagebot.test',
    heritagePlaceId: 'fort_san_pedro',
    heritagePlaceName: 'Fort San Pedro',
    title: title,
    story: story,
    status: status,
    adminFeedback: '',
    imageUrls: const [],
    videoUrls: const [],
    createdAtMillis: now,
    updatedAtMillis: now,
  );
}

late HeritageBotTestBackend backend;

void main() {
  setUpAll(() async {
    backend = await HeritageBotTestBackend.install(
      accounts: [kStoriesTourist],
    );
  });

  setUp(() async {
    await backend.reset();
    backend.seedTourist(kStoriesTourist);

    // STEP 1: Create approved story.
    final approved = createTestStory(
      id: 'int020-approved',
      title: kApprovedTitle,
      story: kApprovedText,
      status: CommunitySubmissionStatus.approved,
    );

    // STEP 2: Create pending story.
    final pending = createTestStory(
      id: 'int020-pending',
      title: kPendingTitle,
      story:
          'This community contribution is still '
          'waiting for administrator review.',
      status: CommunitySubmissionStatus.pending,
    );

    // STEP 3: Create rejected story.
    final rejected = createTestStory(
      id: 'int020-rejected',
      title: kRejectedTitle,
      story:
          'This contribution was rejected and '
          'must not appear in the public feed.',
      status: CommunitySubmissionStatus.rejected,
    );

    // STEP 4: Seed all three moderation records.
    final collection = FirebaseFirestore.instance
        .collection('community_submissions');

    await collection.doc(approved.id).set(
      approved.toMap(),
    );

    await collection.doc(pending.id).set(
      pending.toMap(),
    );

    await collection.doc(rejected.id).set(
      rejected.toMap(),
    );
  });

  testWidgets(
    'INT-020 - Open published story',
    (WidgetTester tester) async {
      usePhoneSurface(tester);

      // STEP 5: Authenticate tourist.
      await signInBeforeLaunch(kStoriesTourist);

      // STEP 6: Query the real moderation service.
      final service = CommunitySubmissionService();

      final published =
          await service.getApprovedSubmissions();

      final approvedOnly =
          published.length == 1 &&
          published.single.id == 'int020-approved' &&
          published.single.status ==
              CommunitySubmissionStatus.approved;

      // STEP 7: Open the actual Community Stories UI.
      await tester.pumpWidget(
        testAppShell(
          home: app.CommunityStoriesScreen(),
        ),
      );

      await pumpFor(
        tester,
        const Duration(milliseconds: 450),
      );

      // STEP 8: Verify approved story is visible.
      final approvedStoryVisible =
          approvedOnly &&
          find.text(kApprovedTitle)
              .evaluate()
              .length == 1 &&
          find.text('Approved Local Stories')
              .evaluate()
              .isNotEmpty;

      // STEP 9: Verify unapproved stories are hidden.
      final unapprovedStoryHidden =
          published.every(
            (story) =>
                story.status ==
                CommunitySubmissionStatus.approved,
          ) &&
          find.text(kPendingTitle)
              .evaluate()
              .isEmpty &&
          find.text(kRejectedTitle)
              .evaluate()
              .isEmpty;

      // STEP 10: Open the approved story.
      expect(
        find.text(kApprovedTitle),
        findsOneWidget,
      );

      await tester.ensureVisible(
        find.text(kApprovedTitle),
      );

      await tester.tap(
        find.text(kApprovedTitle),
      );

      await pumpFor(
        tester,
        const Duration(milliseconds: 350),
      );

      // STEP 11: Verify actual story details.
      final detailFinder = find.byType(
        app.CommunityStoryDetailScreen,
      );

      expect(
        detailFinder,
        findsOneWidget,
      );

      final opened = tester
          .widget<app.CommunityStoryDetailScreen>(
        detailFinder,
      )
          .story;

      final correctStoryOpened =
          opened.id == 'int020-approved' &&
          opened.title == kApprovedTitle &&
          opened.story == kApprovedText &&
          opened.status ==
              CommunitySubmissionStatus.approved;

      final observed = <String, Object?>{
        'approvedStoryVisible':
            approvedStoryVisible,
        'unapprovedStoryHidden':
            unapprovedStoryHidden,
      };

      printOnFailure(
        'INT-020 observed=$observed\n'
        'Published IDs='
        '${published.map((story) => story.id).toList()}\n'
        'Opened ID=${opened.id}\n'
        'Opened Status=${opened.status}',
      );

      // ORIGINAL EXPECTED RESULTS
      expect(
        observed['approvedStoryVisible'],
        equals(true),
        reason:
            'INT-020: The approved story '
            'must be visible to tourists.',
      );

      expect(
        observed['unapprovedStoryHidden'],
        equals(true),
        reason:
            'INT-020: Pending and rejected '
            'stories must be hidden.',
      );

      expect(
        correctStoryOpened,
        isTrue,
        reason:
            'INT-020: Opening the approved '
            'story must show the correct record.',
      );

      await unmountApp(tester);
    },
  );
}
