
// HERITAGEBOT - TEST CASE 097
//
// Proponent: Shawn Guillmar C. Morales
// Module: Community Contribution Review
// Unit: Approve Contribution
// Description: Approve valid submission
//
// Expected:
// 1. reviewStatus = approved
// 2. reviewPersisted = true
//
// TEST SCOPE:
// Real CommunitySubmissionService.reviewSubmission()
// with fake Firebase Authentication and Firestore.
//
// This tests the real approval service,
// not the AI-gated Approve button UI.
//
// No production lib/ changes.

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

const String kSelectedId = 'case097-story';
const String kOtherId = 'case097-other';

const String kFeedback =
    'Reviewed and approved by administrator.';

late HeritageBotTestBackend backend;

// --------------------------------------------------
// HELPER
// --------------------------------------------------

Map<String, dynamic> asRecord(Object? value) {
  if (value is CommunitySubmission) {
    return Map<String, dynamic>.from(value.toMap());
  }

  if (value is Map) {
    return Map<String, dynamic>.from(value);
  }

  throw StateError(
    'CASE-097: Community submission '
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

    // STEP 5: Create another pending story.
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
    'CASE-097 - Approve valid submission',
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
            'CASE-097: Administrator must '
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
      // STEP 8: Read original submission data.
      // --------------------------------------------

      const selectedPath =
          'community_submissions/$kSelectedId';

      const otherPath =
          'community_submissions/$kOtherId';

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

      final before = asRecord(
        selectedBeforeDocument.data(),
      );

      final otherBefore = asRecord(
        otherBeforeDocument.data(),
      );

      // --------------------------------------------
      // STEP 9: Verify initial pending status.
      // --------------------------------------------

      expect(
        before['status'],
        CommunitySubmissionStatus.pending,
      );

      expect(
        otherBefore['status'],
        CommunitySubmissionStatus.pending,
      );

      expect(
        before['title'],
        kTitle,
      );

      expect(
        otherBefore['title'],
        kOther,
      );

      // --------------------------------------------
      // STEP 10: Approve through real service.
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

      final after = asRecord(
        selectedAfterDocument.data(),
      );

      final otherAfter = asRecord(
        otherAfterDocument.data(),
      );

      // --------------------------------------------
      // STEP 12: Verify approval status.
      // --------------------------------------------

      final statusApproved =
          after['status'] ==
              CommunitySubmissionStatus.approved;

      // --------------------------------------------
      // STEP 13: Verify original content.
      // --------------------------------------------

      final contentPreserved =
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
      // STEP 14: Verify reviewer feedback.
      // --------------------------------------------

      final feedbackSaved =
          after['adminFeedback'] == kFeedback;

      // --------------------------------------------
      // STEP 15: Verify update timestamp.
      // --------------------------------------------

      final previousTimestamp =
          before['updatedAtMillis'];

      final currentTimestamp =
          after['updatedAtMillis'];

      final timestampValid =
          previousTimestamp is num &&
          currentTimestamp is num &&
          currentTimestamp >= previousTimestamp;

      // --------------------------------------------
      // STEP 16: Verify other story unchanged.
      // --------------------------------------------

      final otherStoryUnchanged =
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
      // STEP 17: Verify through real service.
      // --------------------------------------------

      final submissions =
          await service.getAllSubmissions();

      final approvedMatches = submissions
          .where(
            (submission) =>
                submission.id == kSelectedId &&
                submission.status ==
                    CommunitySubmissionStatus.approved,
          )
          .toList();

      final otherMatches = submissions
          .where(
            (submission) =>
                submission.id == kOtherId &&
                submission.status ==
                    CommunitySubmissionStatus.pending,
          )
          .toList();

      final serviceResultsCorrect =
          approvedMatches.length == 1 &&
          otherMatches.length == 1;

      // --------------------------------------------
      // STEP 18: Final observed results.
      // --------------------------------------------

      final reviewPersisted =
          statusApproved &&
          contentPreserved &&
          feedbackSaved &&
          timestampValid &&
          otherStoryUnchanged &&
          serviceResultsCorrect;

      final observed = <String, Object?>{
        'reviewStatus': after['status'],
        'reviewPersisted': reviewPersisted,
      };

      // --------------------------------------------
      // STEP 19: Print diagnostic results.
      // --------------------------------------------

      print('CASE-097 observed=$observed');

      print(
        'CASE-097 authenticatedAdmin='
        '${currentUser.email}',
      );

      print(
        'CASE-097 statusApproved='
        '$statusApproved',
      );

      print(
        'CASE-097 contentPreserved='
        '$contentPreserved',
      );

      print(
        'CASE-097 feedbackSaved='
        '$feedbackSaved',
      );

      print(
        'CASE-097 timestampValid='
        '$timestampValid',
      );

      print(
        'CASE-097 otherStoryUnchanged='
        '$otherStoryUnchanged',
      );

      print(
        'CASE-097 serviceResultsCorrect='
        '$serviceResultsCorrect',
      );

      printOnFailure(
        'CASE-097 FIRESTORE DETAILS\n'
        'selectedPath=$selectedPath\n'
        'otherPath=$otherPath\n'
        'before=$before\n'
        'after=$after\n'
        'otherBefore=$otherBefore\n'
        'otherAfter=$otherAfter',
      );

      // --------------------------------------------
      // STEP 20: Final assertions.
      // --------------------------------------------

      expect(
        observed['reviewStatus'],
        equals(CommunitySubmissionStatus.approved),
        reason:
            'CASE-097: The selected contribution '
            'must be marked approved.',
      );

      expect(
        observed['reviewPersisted'],
        equals(true),
        reason:
            'CASE-097: Approval must persist '
            'without modifying the other '
            'pending contribution.',
      );
    },
  );
}
