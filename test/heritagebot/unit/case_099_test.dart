
// HERITAGEBOT - TEST CASE 099
//
// Proponent: Shawn Guillmar C. Morales
// Module: Community Contribution Review
// Unit: Provide Feedback
// Description: Save reviewer feedback
//
// Expected:
// 1. feedbackSaved = true
// 2. correctSubmissionLinked = true
//
// TEST SCOPE:
// Real CommunitySubmissionService.reviewSubmission()
// with fake Firebase Authentication and Firestore.
//
// This is a service-level test.
// It does not test the AI-gated Approve button.
//
// Requires transaction-enabled fake Firestore.
// NO PRODUCTION lib/ CHANGES.

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:heritagebot/models/community_submission.dart';
import 'package:heritagebot/models/user_profile.dart';
import 'package:heritagebot/services/community_submission_service.dart';

import '../support/admin_operations_flow.dart';

// --------------------------------------------------
// TEST DATA
// --------------------------------------------------

const String kTitle = 'Candles at the Cross';

const String kOther = 'My Lola and the Fort Walls';

const String kFeedback =
    'Approved. Thank you - please add the year your '
    'grandmother started lighting candles at the '
    'kiosk if you know it.';

const String kSelectedId = 'case099-story';
const String kOtherId = 'case099-other';

late HeritageBotTestBackend backend;

// --------------------------------------------------
// HELPER
// --------------------------------------------------

Map<String, dynamic> submissionRecord(
  Object? value,
) {
  if (value is CommunitySubmission) {
    return Map<String, dynamic>.from(value.toMap());
  }

  if (value is Map) {
    return Map<String, dynamic>.from(value);
  }

  throw StateError(
    'CASE-099: Community submission '
    'record was not found.',
  );
}

// --------------------------------------------------
// MAIN TEST
// --------------------------------------------------

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    backend = await HeritageBotTestBackend.install(
      accounts: [kAdminAccount],
    );
  });

  setUp(() async {
    // STEP 1: Reset fake Firebase.
    await backend.reset();

    // STEP 2: Create administrator profile.
    final adminProfile = UserProfile(
      uid: kAdminAccount.uid,
      fullName: kAdminAccount.displayName ??
          'HeritageBot Administrator',
      email: kAdminAccount.email,
      role: UserRoles.admin,
      preferredLanguage: 'en',
      accountStatus: 'active',
      photoUrl: '',
      createdAtMillis:
          DateTime.now().millisecondsSinceEpoch,
    );

    await FirebaseFirestore.instance
        .collection('users')
        .doc(kAdminAccount.uid)
        .set(adminProfile.toMap());

    // STEP 3: Register heritage sites.
    seedRegisteredSites(
      backend,
      [
        kMagellansCross,
        bundledSite('fort_san_pedro'),
      ],
    );

    // STEP 4: Create selected pending story.
    seedStory(
      backend,
      storyFixture(
        id: kSelectedId,
        title: kTitle,
        status: CommunitySubmissionStatus.pending,
        site: kMagellansCross,
      ),
    );

    // STEP 5: Create unrelated pending story.
    seedStory(
      backend,
      storyFixture(
        id: kOtherId,
        title: kOther,
        status: CommunitySubmissionStatus.pending,
        site: bundledSite('fort_san_pedro'),
        contributorId: 'fixture-contributor-2',
      ),
    );
  });

  testWidgets(
    'CASE-099 - Save reviewer feedback',
    (WidgetTester tester) async {
      // --------------------------------------------
      // STEP 6: Authenticate administrator.
      // --------------------------------------------

      await signInBeforeLaunch(kAdminAccount);

      final currentUser =
          FirebaseAuth.instance.currentUser;

      expect(
        currentUser,
        isNotNull,
        reason:
            'CASE-099: Administrator must '
            'be authenticated.',
      );

      expect(
        currentUser!.uid,
        equals(kAdminAccount.uid),
      );

      // --------------------------------------------
      // STEP 7: Verify administrator role.
      // --------------------------------------------

      final adminDocument =
          await FirebaseFirestore.instance
              .collection('users')
              .doc(kAdminAccount.uid)
              .get();

      expect(
        adminDocument.exists,
        isTrue,
      );

      expect(
        adminDocument.data()?['role'],
        equals(UserRoles.admin),
      );

      // --------------------------------------------
      // STEP 8: Read original submissions.
      // --------------------------------------------

      final selectedBeforeDocument =
          await FirebaseFirestore.instance
              .collection('community_submissions')
              .doc(kSelectedId)
              .get();

      final otherBeforeDocument =
          await FirebaseFirestore.instance
              .collection('community_submissions')
              .doc(kOtherId)
              .get();

      expect(
        selectedBeforeDocument.exists,
        isTrue,
      );

      expect(
        otherBeforeDocument.exists,
        isTrue,
      );

      final before = submissionRecord(
        selectedBeforeDocument.data(),
      );

      final otherBefore = submissionRecord(
        otherBeforeDocument.data(),
      );

      // --------------------------------------------
      // STEP 9: Check initial conditions.
      // --------------------------------------------

      expect(
        before['status'],
        CommunitySubmissionStatus.pending,
      );

      expect(
        before['adminFeedback'],
        anyOf(isNull, equals('')),
      );

      expect(
        otherBefore['status'],
        CommunitySubmissionStatus.pending,
      );

      // --------------------------------------------
      // STEP 10: Review through real service.
      // --------------------------------------------

      final service =
          CommunitySubmissionService();

      await service.reviewSubmission(
        submissionId: kSelectedId,
        status: CommunitySubmissionStatus.approved,
        adminFeedback: kFeedback,
      );

      // --------------------------------------------
      // STEP 11: Read persisted Firestore data.
      // --------------------------------------------

      final selectedAfterDocument =
          await FirebaseFirestore.instance
              .collection('community_submissions')
              .doc(kSelectedId)
              .get();

      final otherAfterDocument =
          await FirebaseFirestore.instance
              .collection('community_submissions')
              .doc(kOtherId)
              .get();

      expect(
        selectedAfterDocument.exists,
        isTrue,
      );

      expect(
        otherAfterDocument.exists,
        isTrue,
      );

      final after = submissionRecord(
        selectedAfterDocument.data(),
      );

      final otherAfter = submissionRecord(
        otherAfterDocument.data(),
      );

      // --------------------------------------------
      // STEP 12: Verify feedback was saved.
      // --------------------------------------------

      final feedbackSaved =
          after['adminFeedback'] == kFeedback &&
          after['status'] ==
              CommunitySubmissionStatus.approved;

      // --------------------------------------------
      // STEP 13: Verify correct submission.
      // --------------------------------------------

      final correctSubmissionLinked =
          after['id'] == kSelectedId &&
          after['title'] == kTitle &&
          after['contributorId'] ==
              before['contributorId'] &&
          after['heritagePlaceId'] ==
              before['heritagePlaceId'] &&
          after['story'] == before['story'];

      // --------------------------------------------
      // STEP 14: Verify unrelated story unchanged.
      // --------------------------------------------

      final otherStoryUnchanged =
          otherAfter['id'] == otherBefore['id'] &&
          otherAfter['status'] ==
              CommunitySubmissionStatus.pending &&
          otherAfter['adminFeedback'] ==
              otherBefore['adminFeedback'] &&
          otherAfter['title'] ==
              otherBefore['title'] &&
          otherAfter['story'] ==
              otherBefore['story'] &&
          otherAfter['contributorId'] ==
              otherBefore['contributorId'] &&
          otherAfter['updatedAtMillis'] ==
              otherBefore['updatedAtMillis'];

      // --------------------------------------------
      // STEP 15: Verify timestamp.
      // --------------------------------------------

      final oldTimestamp =
          before['updatedAtMillis'];

      final newTimestamp =
          after['updatedAtMillis'];

      final timestampValid =
          oldTimestamp is num &&
          newTimestamp is num &&
          newTimestamp >= oldTimestamp;

      // --------------------------------------------
      // STEP 16: Reconstruct real data model.
      // --------------------------------------------

      final reopenedSubmission =
          CommunitySubmission.fromMap(
        after,
        documentId: kSelectedId,
      );

      final feedbackReloaded =
          reopenedSubmission.id == kSelectedId &&
          reopenedSubmission.adminFeedback ==
              kFeedback &&
          reopenedSubmission.status ==
              CommunitySubmissionStatus.approved;

      // --------------------------------------------
      // STEP 17: Reload using production service.
      // --------------------------------------------

      final allSubmissions =
          await service.getAllSubmissions();

      final selectedMatches =
          allSubmissions.where(
        (submission) =>
            submission.id == kSelectedId &&
            submission.adminFeedback == kFeedback &&
            submission.status ==
                CommunitySubmissionStatus.approved,
      ).toList();

      final otherMatches =
          allSubmissions.where(
        (submission) =>
            submission.id == kOtherId &&
            submission.status ==
                CommunitySubmissionStatus.pending,
      ).toList();

      final serviceResultsCorrect =
          selectedMatches.length == 1 &&
          otherMatches.length == 1;

      // --------------------------------------------
      // STEP 18: Final observed results.
      // --------------------------------------------

      final finalFeedbackSaved =
          feedbackSaved &&
          feedbackReloaded &&
          timestampValid &&
          serviceResultsCorrect;

      final finalCorrectSubmissionLinked =
          correctSubmissionLinked &&
          otherStoryUnchanged;

      final observed = <String, bool>{
        'feedbackSaved': finalFeedbackSaved,
        'correctSubmissionLinked':
            finalCorrectSubmissionLinked,
      };

      // --------------------------------------------
      // STEP 19: Print diagnostics.
      // --------------------------------------------

      print('CASE-099 observed=$observed');

      print(
        'CASE-099 authenticatedAdmin='
        '${currentUser.email}',
      );

      print(
        'CASE-099 feedbackSaved=$feedbackSaved',
      );

      print(
        'CASE-099 feedbackReloaded='
        '$feedbackReloaded',
      );

      print(
        'CASE-099 timestampValid='
        '$timestampValid',
      );

      print(
        'CASE-099 correctSubmissionLinked='
        '$correctSubmissionLinked',
      );

      print(
        'CASE-099 otherStoryUnchanged='
        '$otherStoryUnchanged',
      );

      print(
        'CASE-099 serviceResultsCorrect='
        '$serviceResultsCorrect',
      );

      printOnFailure(
        'CASE-099 FIRESTORE DETAILS\n'
        'before=$before\n'
        'after=$after\n'
        'otherBefore=$otherBefore\n'
        'otherAfter=$otherAfter',
      );

      // --------------------------------------------
      // STEP 20: Final assertions.
      // --------------------------------------------

      expect(
        observed['feedbackSaved'],
        equals(true),
        reason:
            'CASE-099: Reviewer feedback must '
            'be saved and reload correctly.',
      );

      expect(
        observed['correctSubmissionLinked'],
        equals(true),
        reason:
            'CASE-099: Feedback must belong '
            'only to the selected contribution.',
      );
    },
  );
}
