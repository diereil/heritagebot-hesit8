
// HERITAGEBOT - INTEGRATION TEST INT-027
//
// Proponent: Shawn Guillmar C. Morales
// Module: Review Queue + Public Community Stories
// Unit: Reject Community Story
//
// Expected:
// 1. storyRejected = true
// 2. storyPubliclyVisible = false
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

const String kStoryId = 'int027-story';
const String kStoryTitle = 'INT027 Rejected Heritage Story';
const String kFeedback =
    'Rejected because the story lacks sufficient '
    'historical evidence.';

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
            'This submission contains an unsupported '
            'historical claim that requires additional '
            'evidence before publication.',
      ),
    );
  });

  testWidgets(
    'INT-027 - Reject community story',
    (WidgetTester tester) async {
      usePhoneSurface(tester);

      // STEP 1: Authenticate administrator.
      await signInBeforeLaunch(kAdminAccount);

      expect(
        FirebaseAuth.instance.currentUser?.uid,
        equals(kAdminAccount.uid),
      );

      final service = CommunitySubmissionService();

      // STEP 2: Verify story is pending.
      final before = await FirebaseFirestore.instance
          .collection('community_submissions')
          .doc(kStoryId)
          .get();

      expect(
        before.data()?['status'],
        CommunitySubmissionStatus.pending,
      );

      // STEP 3: Reject using real service.
      await service.reviewSubmission(
        submissionId: kStoryId,
        status: CommunitySubmissionStatus.rejected,
        adminFeedback: kFeedback,
      );

      // STEP 4: Check Firestore.
      final after = await FirebaseFirestore.instance
          .collection('community_submissions')
          .doc(kStoryId)
          .get();

      final storyRejected =
          after.exists &&
          after.data()?['status'] ==
              CommunitySubmissionStatus.rejected &&
          after.data()?['adminFeedback'] == kFeedback;

      // STEP 5: Read public approved stories.
      final publicStories =
          await service.getApprovedSubmissions();

      final appearsInPublicQuery = publicStories.any(
        (story) => story.id == kStoryId,
      );

      // STEP 6: Open real public stories screen.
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

      final appearsOnPublicScreen =
          find
              .text(
                kStoryTitle,
                skipOffstage: false,
              )
              .evaluate()
              .isNotEmpty;

      final storyPubliclyVisible =
          appearsInPublicQuery ||
          appearsOnPublicScreen;

      final observed = <String, bool>{
        'storyRejected': storyRejected,
        'storyPubliclyVisible':
            storyPubliclyVisible,
      };

      print('INT-027 observed=$observed');

      expect(
        observed['storyRejected'],
        isTrue,
        reason:
            'INT-027: Rejection status and '
            'administrator feedback must persist.',
      );

      expect(
        observed['storyPubliclyVisible'],
        isFalse,
        reason:
            'INT-027: Rejected stories must '
            'remain hidden from public view.',
      );

      expect(
        find.byType(app.CommunityStoriesScreen),
        findsOneWidget,
      );

      await unmountApp(tester);
    },
  );
}
