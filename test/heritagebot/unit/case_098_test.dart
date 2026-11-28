
// HERITAGEBOT - TEST CASE 098
//
// Proponent: Shawn Guillmar C. Morales
// Module: Community Contribution Review
// Unit: Reject Contribution
// Description: Reject unsuitable submission
//
// Expected:
// 1. reviewStatus = rejected
// 2. reviewPersisted = true
//
// TEST SCOPE:
// Real CommunitySubmissionService.reviewSubmission()
// with fake Firebase Authentication and Firestore.
//
// This tests rejection through the production service,
// not the administrator's Reject button UI.
//
// NO PRODUCTION LIB/ CHANGES.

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

const String kTitle =
    'Secret Tunnel Under the Fort';

const String kStory =
    'People say there is a secret tunnel from the fort '
    'all the way to the cathedral that was used to hide '
    'gold, but nobody I know has seen it and I could '
    'not find any record of it anywhere.';

const String kFeedback =
    'Rejected: the story presents an unverified rumour '
    'as history. Please share a personal memory or '
    'cite a reliable source.';

const String kSelectedId = 'case098-story';
const String kOtherId = 'case098-other';

const String kOtherTitle =
    'Candles at the Cross';

late HeritageBotTestBackend backend;

// --------------------------------------------------
// HELPER: CONVERT FIRESTORE RECORD
// --------------------------------------------------

Map<String, dynamic> submissionData(Object? record) {
  if (record is CommunitySubmission) {
    return Map<String, dynamic>.from(record.toMap());
  }

  if (record is Map) {
    return Map<String, dynamic>.from(record);
  }

  throw StateError(
    'CASE-098: Community submission record '
    'was not found: $record',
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

    // STEP 4: Seed selected pending contribution.
    seedStory(
      backend,
      storyFixture(
        id: kSelectedId,
        title: kTitle,
        status: CommunitySubmissionStatus.pending,
        site: bundledSite('fort_san_pedro'),
        story: kStory,
      ),
    );

    // STEP 5: Seed another pending contribution.
    seedStory(
      backend,
      storyFixture(
        id: kOtherId,
        title: kOtherTitle,
        status: CommunitySubmissionStatus.pending,
        site: kMagellansCross,
        contributorId: 'fixture-contributor-2',
      ),
    );
  });

  testWidgets(
    'CASE-098 - Reject unsuitable submission',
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
            'CASE-098: Administrator must be '
            'authenticated before reviewing.',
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
      // STEP 8: Read original submission data.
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

      final before = submissionData(
        selectedBeforeDocument.data(),
      );

      final otherBefore = submissionData(
        otherBeforeDocument.data(),
      );

      // --------------------------------------------
      // STEP 9: Verify initial pending status.
      // --------------------------------------------

      expect(
        before['status'],
        equals(CommunitySubmissionStatus.pending),
      );

      expect(
        otherBefore['status'],
        equals(CommunitySubmissionStatus.pending),
      );

      expect(
        before['title'],
        equals(kTitle),
      );

      expect(
        otherBefore['title'],
        equals(kOtherTitle),
      );

      // --------------------------------------------
      // STEP 10: Reject through production service.
      // --------------------------------------------

      final service = CommunitySubmissionService();

      await service.reviewSubmission(
        submissionId: kSelectedId,
        status: CommunitySubmissionStatus.rejected,
        adminFeedback: kFeedback,
      );

      // --------------------------------------------
      // STEP 11: Read saved Firestore records.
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

      final after = submissionData(
        selectedAfterDocument.data(),
      );

      final otherAfter = submissionData(
        otherAfterDocument.data(),
      );

      // --------------------------------------------
      // STEP 12: Verify rejection status.
      // --------------------------------------------

      final statusRejected =
          after['status'] ==
              CommunitySubmissionStatus.rejected;

      // --------------------------------------------
      // STEP 13: Verify feedback was saved.
      // --------------------------------------------

      final feedbackSaved =
          after['adminFeedback'] == kFeedback;

      // --------------------------------------------
      // STEP 14: Verify story content preserved.
      // --------------------------------------------

      final storyPreserved =
          after['id'] == before['id'] &&
          after['title'] == before['title'] &&
          after['story'] == before['story'] &&
          after['contributorId'] ==
              before['contributorId'] &&
          after['heritagePlaceId'] ==
              before['heritagePlaceId'] &&
          after['createdAtMillis'] ==
              before['createdAtMillis'];

      // --------------------------------------------
      // STEP 15: Verify update timestamp.
      // --------------------------------------------

      final originalTimestamp =
          before['updatedAtMillis'];

      final updatedTimestamp =
          after['updatedAtMillis'];

      final timestampValid =
          originalTimestamp is num &&
          updatedTimestamp is num &&
          updatedTimestamp >= originalTimestamp;

      // --------------------------------------------
      // STEP 16: Verify other story unchanged.
      // --------------------------------------------

      final otherUnchanged =
          otherAfter['status'] ==
              CommunitySubmissionStatus.pending &&
          otherAfter['id'] == otherBefore['id'] &&
          otherAfter['title'] ==
              otherBefore['title'] &&
          otherAfter['story'] ==
              otherBefore['story'] &&
          otherAfter['contributorId'] ==
              otherBefore['contributorId'] &&
          otherAfter['heritagePlaceId'] ==
              otherBefore['heritagePlaceId'] &&
          otherAfter['updatedAtMillis'] ==
              otherBefore['updatedAtMillis'];

      // --------------------------------------------
      // STEP 17: Verify using real service.
      // --------------------------------------------

      final submissions =
          await service.getAllSubmissions();

      final rejectedMatches = submissions.where(
        (submission) =>
            submission.id == kSelectedId &&
            submission.status ==
                CommunitySubmissionStatus.rejected &&
            submission.adminFeedback == kFeedback,
      ).toList();

      final otherMatches = submissions.where(
        (submission) =>
            submission.id == kOtherId &&
            submission.status ==
                CommunitySubmissionStatus.pending,
      ).toList();

      final serviceResultsCorrect =
          rejectedMatches.length == 1 &&
          otherMatches.length == 1;

      // --------------------------------------------
      // STEP 18: Verify rejected story hidden.
      // --------------------------------------------

      final publicStories =
          await service.getApprovedSubmissions();

      final rejectedStoryPubliclyVisible =
          publicStories.any(
        (submission) =>
            submission.id == kSelectedId,
      );

      // --------------------------------------------
      // STEP 19: Final observed results.
      // --------------------------------------------

      final reviewPersisted =
          statusRejected &&
          feedbackSaved &&
          storyPreserved &&
          timestampValid &&
          otherUnchanged &&
          serviceResultsCorrect &&
          !rejectedStoryPubliclyVisible;

      final observed = <String, Object?>{
        'reviewStatus': after['status'],
        'reviewPersisted': reviewPersisted,
      };

      // --------------------------------------------
      // STEP 20: Print diagnostics.
      // --------------------------------------------

      print('CASE-098 observed=$observed');

      print(
        'CASE-098 authenticatedAdmin='
        '${currentUser.email}',
      );

      print(
        'CASE-098 statusRejected=$statusRejected',
      );

      print(
        'CASE-098 feedbackSaved=$feedbackSaved',
      );

      print(
        'CASE-098 storyPreserved=$storyPreserved',
      );

      print(
        'CASE-098 timestampValid=$timestampValid',
      );

      print(
        'CASE-098 otherUnchanged=$otherUnchanged',
      );

      print(
        'CASE-098 serviceResultsCorrect='
        '$serviceResultsCorrect',
      );

      print(
        'CASE-098 rejectedStoryPubliclyVisible='
        '$rejectedStoryPubliclyVisible',
      );

      printOnFailure(
        'CASE-098 FIRESTORE DETAILS\n'
        'before=$before\n'
        'after=$after\n'
        'otherBefore=$otherBefore\n'
        'otherAfter=$otherAfter',
      );

      // --------------------------------------------
      // STEP 21: Final assertions.
      // --------------------------------------------

      expect(
        observed['reviewStatus'],
        equals(CommunitySubmissionStatus.rejected),
        reason:
            'CASE-098: Rejected submission must '
            'have status rejected.',
      );

      expect(
        observed['reviewPersisted'],
        equals(true),
        reason:
            'CASE-098: Rejection, feedback and '
            'database changes must persist.',
      );

      expect(
        rejectedStoryPubliclyVisible,
        isFalse,
        reason:
            'CASE-098: Rejected contribution '
            'must remain hidden from public stories.',
      );
    },
  );
}
