
// HERITAGEBOT - INTEGRATION TEST INT-024
//
// Proponent: James Stephen O. Ramos
// Module: Review Status + Contributor Dashboard
// Description: Show administrator decision
// Expected: Current decision is visible
//
// REAL CODE:
// CommunitySubmissionService.getMySubmissions()
// -> ContributorDashboardScreen
//
// REVIEW FIXTURE:
// An already-reviewed submission with
// Approved status.
//
// This tests contributor-side decision display,
// not the administrator's approval button.
//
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
  uid: 'int024-contributor',
  email: 'int024.contributor@heritagebot.test',
  password: 'Int024TestPassword!',
  displayName: 'INT-024 Contributor',
  emailVerified: true,
);

const String kSubmissionId = 'int024-reviewed-story';

const String kStoryTitle =
    'INT-024 Reviewed Fort San Pedro Story';

const String kFeedback =
    'Your heritage contribution has been '
    'reviewed and approved for publication.';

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
    'INT-024 - Show administrator decision',
    (WidgetTester tester) async {
      usePhoneSurface(tester);

      // STEP 1: Authenticate the contributor.
      await signInBeforeLaunch(kContributor);

      await UserService().savePublicProfile(
        firebaseUser: FirebaseAuth.instance.currentUser!,
        fullName: 'INT-024 Contributor',
        role: UserRoles.communityContributor,
        preferredLanguage: 'en',
      );

      // STEP 2: Seed an already-reviewed record.
      final now = DateTime.now().millisecondsSinceEpoch;

      final reviewed = CommunitySubmission(
        id: kSubmissionId,
        contributorId: kContributor.uid,
        contributorName: 'INT-024 Contributor',
        contributorEmail: kContributor.email,
        heritagePlaceId: 'fort_san_pedro',
        heritagePlaceName: 'Fort San Pedro',
        title: kStoryTitle,
        story:
            'This approved contribution discusses '
            'the heritage significance of Fort San Pedro '
            'and the importance of preserving '
            'historical places in Cebu City.',
        status: CommunitySubmissionStatus.approved,
        adminFeedback: kFeedback,
        imageUrls: const [],
        videoUrls: const [],
        createdAtMillis: now - 60000,
        updatedAtMillis: now,
      );

      await FirebaseFirestore.instance
          .collection('community_submissions')
          .doc(reviewed.id)
          .set(reviewed.toMap());

      // STEP 3: Read the reviewed submission
      // using the actual application service.
      final service = CommunitySubmissionService();

      final submissions = await service.getMySubmissions();

      final matches = submissions
          .where((item) => item.id == kSubmissionId)
          .toList();

      final loaded =
          matches.length == 1 ? matches.single : null;

      // STEP 4: Open the real contributor dashboard.
      await tester.pumpWidget(
        testAppShell(
          home: app.ContributorDashboardScreen(),
        ),
      );

      await pumpFor(
        tester,
        const Duration(milliseconds: 450),
      );

      // STEP 5: Verify exact dashboard content.
      final titleVisible =
          find.text(kStoryTitle).evaluate().length == 1;

      final approvalVisible =
          find.text('Approved').evaluate().isNotEmpty;

      // STEP 6: Verify that the displayed
      // status matches the stored decision.
      final reviewDecisionDisplayed =
          loaded != null &&
          loaded.status ==
              CommunitySubmissionStatus.approved &&
          titleVisible &&
          approvalVisible;

      final correctSubmissionLoaded =
          loaded != null &&
          loaded.id == kSubmissionId &&
          loaded.contributorId == kContributor.uid &&
          loaded.title == kStoryTitle &&
          loaded.heritagePlaceId ==
              'fort_san_pedro';

      final observed = <String, Object?>{
        'reviewDecisionDisplayed':
            reviewDecisionDisplayed,
        'correctSubmissionLoaded':
            correctSubmissionLoaded,
      };

      printOnFailure(
        'INT-024 observed=$observed\n'
        'Submission ID=${loaded?.id}\n'
        'Submission Status=${loaded?.status}\n'
        'Title Visible=$titleVisible\n'
        'Approval Visible=$approvalVisible\n'
        'Feedback=${loaded?.adminFeedback}',
      );

      // ORIGINAL EXPECTED RESULTS
      expect(
        observed['reviewDecisionDisplayed'],
        equals(true),
        reason:
            'INT-024: The administrator decision '
            'must appear on the contributor dashboard.',
      );

      expect(
        observed['correctSubmissionLoaded'],
        equals(true),
        reason:
            'INT-024: The displayed review decision '
            'must belong to the correct submission.',
      );

      await unmountApp(tester);
    },
  );
}
