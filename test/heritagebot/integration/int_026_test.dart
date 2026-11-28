
// HERITAGEBOT - INTEGRATION TEST INT-026
//
// Proponent: Shawn Guillmar C. Morales
// Module: Review Queue + Public Community Stories
// Unit: Approve Community Story
//
// Expected:
// 1. storyApproved = true
// 2. storyPubliclyVisible = true
//
// Real CommunitySubmissionService and
// CommunityStoriesScreen.
// Fake Firebase only. No production lib/ changes.

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:heritagebot/main.dart' as app;
import 'package:heritagebot/models/community_submission.dart';
import 'package:heritagebot/services/community_submission_service.dart';

import '../support/admin_operations_flow.dart';

const String kStoryId = 'int026-story';
const String kStoryTitle = 'INT026 Approved Cebu Heritage Story';
const String kFeedback =
    'Approved after administrator review.';

late HeritageBotTestBackend backend;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    backend = await HeritageBotTestBackend.install(
      accounts: [kAdminAccount],
    );
  });

  setUp(() async {
    await backend.reset();

    seedRegisteredSites(
      backend,
      [kMagellansCross],
    );

    seedStory(
      backend,
      storyFixture(
        id: kStoryId,
        title: kStoryTitle,
        status: CommunitySubmissionStatus.pending,
        site: kMagellansCross,
        story:
            'This community story describes the '
            'historical importance of Magellans Cross '
            'and its connection to the heritage of Cebu.',
      ),
    );
  });

  testWidgets(
    'INT-026 - Approve community story',
    (WidgetTester tester) async {
      usePhoneSurface(tester);

      // STEP 1: Authenticate administrator.
      await signInBeforeLaunch(kAdminAccount);

      expect(
        FirebaseAuth.instance.currentUser?.uid,
        equals(kAdminAccount.uid),
      );

      final service = CommunitySubmissionService();

      // STEP 2: Verify pending status.
      final before = await FirebaseFirestore.instance
          .collection('community_submissions')
          .doc(kStoryId)
          .get();

      expect(before.exists, isTrue);
      expect(
        before.data()?['status'],
        CommunitySubmissionStatus.pending,
      );

      // STEP 3: Approve using the real service.
      await service.reviewSubmission(
        submissionId: kStoryId,
        status: CommunitySubmissionStatus.approved,
        adminFeedback: kFeedback,
      );

      // STEP 4: Verify database persistence.
      final after = await FirebaseFirestore.instance
          .collection('community_submissions')
          .doc(kStoryId)
          .get();

      final storyApproved =
          after.exists &&
          after.data()?['status'] ==
              CommunitySubmissionStatus.approved &&
          after.data()?['adminFeedback'] == kFeedback;

      // STEP 5: Query the actual public story source.
      final publicStories =
          await service.getApprovedSubmissions();

      final approvedInPublicQuery = publicStories.any(
        (story) =>
            story.id == kStoryId &&
            story.title == kStoryTitle &&
            story.status ==
                CommunitySubmissionStatus.approved,
      );

      // STEP 6: Open the real public stories screen.
      await tester.pumpWidget(
        testAppShell(
          home: app.CommunityStoriesScreen(),
        ),
      );

      await tester.pump();

      for (var i = 0; i < 5; i++) {
        await tester.pump(
          const Duration(milliseconds: 200),
        );
      }

      final storyVisibleOnScreen =
          find
              .text(
                kStoryTitle,
                skipOffstage: false,
              )
              .evaluate()
              .isNotEmpty;

      final storyPubliclyVisible =
          approvedInPublicQuery &&
          storyVisibleOnScreen;

      final observed = <String, bool>{
        'storyApproved': storyApproved,
        'storyPubliclyVisible':
            storyPubliclyVisible,
      };

      print('INT-026 observed=$observed');

      expect(
        observed['storyApproved'],
        isTrue,
        reason:
            'INT-026: Administrator approval '
            'must be saved in Firestore.',
      );

      expect(
        observed['storyPubliclyVisible'],
        isTrue,
        reason:
            'INT-026: Approved story must appear '
            'on the real Community Stories screen.',
      );

      await unmountApp(tester);
    },
  );
}
