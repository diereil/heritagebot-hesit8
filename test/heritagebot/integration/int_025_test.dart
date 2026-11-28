
// HERITAGEBOT - INTEGRATION TEST INT-025
//
// Proponent: James Stephen O. Ramos
// Module: Review Feedback + Contributor Dashboard
// Description: Read reviewer comments
// Expected: Correct feedback appears
//
// REAL CODE:
// CommunitySubmissionService.getMySubmissions()
// -> ContributorDashboardScreen
// -> Administrator feedback display
//
// In-memory Firebase only.
// No production lib/ changes.

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:heritagebot/main.dart' as app;
import 'package:heritagebot/models/community_submission.dart';
import 'package:heritagebot/models/user_profile.dart';
import 'package:heritagebot/services/community_submission_service.dart';
import 'package:heritagebot/services/user_service.dart';

import '../support/admin_operations_flow.dart';

const FakeAuthAccount kContributor = FakeAuthAccount(
  uid: 'int025-contributor',
  email: 'int025.contributor@heritagebot.test',
  password: 'Int025TestPassword!',
  displayName: 'INT-025 Contributor',
  emailVerified: true,
);

const String kSubmissionId =
    'int025-reviewed-submission';

const String kStoryTitle =
    'INT-025 Fort San Pedro Heritage Story';

const String kReviewerFeedback =
    'Please add a credible historical reference '
    'and clarify which details come from '
    'your personal experience before resubmitting.';

const String kOtherFeedback =
    'Private review feedback for another contributor.';

CommunitySubmission makeTestSubmission({
  required String id,
  required String contributorId,
  required String contributorName,
  required String title,
  required String feedback,
}) {
  final now = DateTime.now().millisecondsSinceEpoch;

  return CommunitySubmission(
    id: id,
    contributorId: contributorId,
    contributorName: contributorName,
    contributorEmail:
        '$contributorId@heritagebot.test',
    heritagePlaceId: 'fort_san_pedro',
    heritagePlaceName: 'Fort San Pedro',
    title: title,
    story:
        'This community contribution describes '
        'a personal visit to Fort San Pedro '
        'and the historical surroundings '
        'in Cebu City.',
    status: CommunitySubmissionStatus.rejected,
    adminFeedback: feedback,
    imageUrls: const [],
    videoUrls: const [],
    createdAtMillis: now - 60000,
    updatedAtMillis: now,
  );
}

late HeritageBotTestBackend backend;

void main() {
  setUpAll(() async {
    backend = await HeritageBotTestBackend.install(
      accounts: [kContributor],
    );
  });

  setUp(() async {
    await backend.reset();
  });

  testWidgets(
    'INT-025 - Read reviewer comments',
    (WidgetTester tester) async {
      usePhoneSurface(tester);

      // STEP 1: Authenticate contributor.
      await signInBeforeLaunch(kContributor);

      await UserService().savePublicProfile(
        firebaseUser: FirebaseAuth.instance.currentUser!,
        fullName: 'INT-025 Contributor',
        role: UserRoles.communityContributor,
        preferredLanguage: 'en',
      );

      // STEP 2: Create the contributor's
      // reviewed submission.
      final ownStory = makeTestSubmission(
        id: kSubmissionId,
        contributorId: kContributor.uid,
        contributorName: 'INT-025 Contributor',
        title: kStoryTitle,
        feedback: kReviewerFeedback,
      );

      // STEP 3: Create another contributor's
      // reviewed submission for isolation checks.
      final otherStory = makeTestSubmission(
        id: 'int025-other-submission',
        contributorId: 'int025-other-contributor',
        contributorName: 'Other Contributor',
        title: 'Other Contributor Heritage Story',
        feedback: kOtherFeedback,
      );

      final collection = FirebaseFirestore.instance
          .collection('community_submissions');

      await collection.doc(ownStory.id).set(
        ownStory.toMap(),
      );

      await collection.doc(otherStory.id).set(
        otherStory.toMap(),
      );

      // STEP 4: Load submissions through
      // the real CommunitySubmissionService.
      final service = CommunitySubmissionService();

      final submissions = await service.getMySubmissions();

      final matches = submissions
          .where((item) => item.id == kSubmissionId)
          .toList();

      final loaded =
          matches.length == 1 ? matches.single : null;

      // STEP 5: Open actual contributor dashboard.
      await tester.pumpWidget(
        testAppShell(
          home: app.ContributorDashboardScreen(),
        ),
      );

      await pumpFor(
        tester,
        const Duration(milliseconds: 450),
      );

      // STEP 6: Verify feedback text displayed.
      final expectedFeedbackText =
          'Admin Feedback: $kReviewerFeedback';

      final feedbackDisplayed =
          find.text(expectedFeedbackText)
              .evaluate()
              .length == 1 &&
          find.text(kStoryTitle)
              .evaluate()
              .length == 1;

      // STEP 7: Verify comment belongs
      // to this contributor's submission.
      final feedbackMatchesReview =
          loaded != null &&
          loaded.id == kSubmissionId &&
          loaded.contributorId == kContributor.uid &&
          loaded.status ==
              CommunitySubmissionStatus.rejected &&
          loaded.adminFeedback == kReviewerFeedback &&
          submissions.length == 1 &&
          !submissions.any(
            (item) => item.id == otherStory.id,
          ) &&
          find.text(
            'Admin Feedback: $kOtherFeedback',
          ).evaluate().isEmpty;

      final observed = <String, Object?>{
        'feedbackDisplayed': feedbackDisplayed,
        'feedbackMatchesReview':
            feedbackMatchesReview,
      };

      printOnFailure(
        'INT-025 observed=$observed\n'
        'Submission ID=${loaded?.id}\n'
        'Review Status=${loaded?.status}\n'
        'Actual Feedback=${loaded?.adminFeedback}\n'
        'Expected Feedback=$kReviewerFeedback\n'
        'Loaded Submission Count=${submissions.length}',
      );

      // ORIGINAL EXPECTED RESULTS
      expect(
        observed['feedbackDisplayed'],
        equals(true),
        reason:
            'INT-025: The exact reviewer comments '
            'must appear on the contributor dashboard.',
      );

      expect(
        observed['feedbackMatchesReview'],
        equals(true),
        reason:
            'INT-025: Reviewer feedback must belong '
            'to the correct contributor submission.',
      );

      await unmountApp(tester);
    },
  );
}
