// HERITAGEBOT - APP SCREENSHOTS FOR TEST CASES WITHOUT A SCREEN OF THEIR OWN
//
// These test cases check a service directly (no screen), so their Appendix
// D/E app screenshot comes from a short scene on the real app showing that
// result (mapping approved by the project owner):
//
//   * INT-008 <- CASE-028 scenario (nearby site detected, popup shown)
//   * INT-030 <- CASE-092 scenario (site coordinates saved in the editor)
//   * INT-034 <- CASE-071 scenario (admin Summary counts)
//   * INT-035 <- CASE-073 scenario (contribution report generated)
//   * INT-038 <- CASE-118 scenario (authorized database backup)
//   * CASE-011, CASE-097, CASE-098, CASE-099: scenes written below.
//
// Runs without the dummy Gemini/Cloudinary settings.

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:heritagebot/main.dart' as app;
import 'package:heritagebot/models/community_submission.dart';
import 'package:heritagebot/services/community_submission_service.dart';
import 'package:heritagebot/services/user_service.dart';

import '../../test/heritagebot/support/admin_operations_flow.dart';
import '../../test/heritagebot/unit/case_028_test.dart' as case_028;
import '../../test/heritagebot/unit/case_071_test.dart' as case_071;
import '../../test/heritagebot/unit/case_073_test.dart' as case_073;
import '../../test/heritagebot/unit/case_092_test.dart' as case_092;
import '../../test/heritagebot/unit/case_118_test.dart' as case_118;

import 'support/reuse_runner.dart';

void main() => runOnDevice({
      'CASE-011': emptyRoleScene,
      'CASE-097': () => reviewDecisionScene(
            caseId: 'CASE-097',
            title: 'Candle Offerings at the Cross',
            expectedStatus: CommunitySubmissionStatus.approved,
          ),
      'CASE-098': () => reviewDecisionScene(
            caseId: 'CASE-098',
            title: 'Unverified Treasure Rumour',
            expectedStatus: CommunitySubmissionStatus.rejected,
            feedback: 'Rejected: the story has no verifiable details.',
          ),
      'CASE-099': () => reviewDecisionScene(
            caseId: 'CASE-099',
            title: 'Procession Memories at the Cross',
            expectedStatus: CommunitySubmissionStatus.approved,
            feedback: 'Thank you. Please add the year of the procession.',
            reopenToShowFeedback: true,
          ),
      'INT-008': case_028.main,
      'INT-030': case_092.main,
      'INT-034': case_071.main,
      'INT-035': case_073.main,
      'INT-038': case_118.main,
    });

// ---------------------------------------------------------------------------
// CASE-011: the profile service rejects an empty role, so nothing is saved
// and the user still has to choose an account type when opening the app.
// ---------------------------------------------------------------------------

const FakeAuthAccount kNewUser = FakeAuthAccount(
  uid: 'shot011-new-user-uid',
  email: 'new.user@heritagebot.test',
  password: 'NewUserPass1!',
  displayName: 'Ana Reyes',
);

void emptyRoleScene() {
  late HeritageBotTestBackend backend;

  setUpAll(() async {
    backend = await HeritageBotTestBackend.install(accounts: [kNewUser]);
  });
  setUp(() => backend.reset());

  testWidgets('CASE-011 - Empty role is rejected and not saved',
      (tester) async {
    await signInBeforeLaunch(kNewUser);

    Object? error;
    try {
      await UserService().savePublicProfile(
        firebaseUser: FirebaseAuth.instance.currentUser!,
        fullName: kNewUser.displayName!,
        role: '',
        preferredLanguage: 'en',
      );
    } catch (e) {
      error = e;
    }
    expect(error, isA<ArgumentError>());
    expect(backend.firestore.documents['users/${kNewUser.uid}'], isNull);

    // No role was stored, so the real app asks for the account type again.
    await launchAuthGate(tester, until: app.RoleSetupScreen);
    expect(find.text('Choose Account Type'), findsWidgets);

    await unmountApp(tester);
  });
}

// ---------------------------------------------------------------------------
// CASE-097 / CASE-098 / CASE-099: like their tests, the decision is saved
// through the real CommunitySubmissionService (the Review screen's own
// Approve button additionally requires a sourced story and the AI fact
// check); the real Review screen then shows the saved status / feedback.
// ---------------------------------------------------------------------------

void reviewDecisionScene({
  required String caseId,
  required String title,
  required String expectedStatus,
  String? feedback,
  bool reopenToShowFeedback = false,
}) {
  late HeritageBotTestBackend backend;
  final storyId = '${caseId.toLowerCase()}-story';

  setUpAll(() async {
    backend = await HeritageBotTestBackend.install(accounts: [kAdminAccount]);
  });
  setUp(() async {
    await backend.reset();
    seedRegisteredSites(backend, [kMagellansCross]);
    seedStory(
      backend,
      storyFixture(
        id: storyId,
        title: title,
        status: CommunitySubmissionStatus.pending,
        site: kMagellansCross,
      ),
    );
  });

  testWidgets('$caseId - Administrator review decision', (tester) async {
    await signInBeforeLaunch(kAdminAccount);
    await CommunitySubmissionService().reviewSubmission(
      submissionId: storyId,
      status: expectedStatus,
      adminFeedback: feedback ?? '',
    );

    final stored =
        storedSubmissions(backend)['community_submissions/$storyId']!;
    expect(stored['status'], expectedStatus);
    if (feedback != null) expect(stored['adminFeedback'], feedback);

    // The real Review screen, filtered to the saved status.
    await openAdminShell(tester);
    await openReviewTab(tester);
    await tapReviewFilter(
      tester,
      expectedStatus == CommunitySubmissionStatus.approved
          ? 'Approved'
          : 'Rejected',
    );
    final cards = await reviewQueueCards(tester);
    expect(cards.map((c) => c.title), contains(title));

    if (reopenToShowFeedback) {
      // Show the saved feedback on the reviewed submission.
      await openReviewCard(tester, title);
      await scrollUntilBuilt(
        tester,
        find.text(feedback!),
        screen: app.AdminReviewSubmissionScreen,
      );
    }

    await unmountApp(tester);
  });
}
