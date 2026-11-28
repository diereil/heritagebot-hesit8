
// HERITAGEBOT - INTEGRATION TEST INT-035
//
// Proponent: James Stephen O. Ramos
// Module: Reporting + Review Records
// Unit: Generate System PDF Report
//
// Description:
// Generate the system PDF report and verify
// that submission counts match review records.
//
// Expected:
// 1. reportCreated = true
// 2. sourceRecordsMatch = true
//
// TEST TYPE:
// Flutter integration test using host VM.
//
// REAL PRODUCTION SERVICES:
// AdminAnalyticsService.loadSnapshot()
// AdminReportService.buildSystemReport()
// CommunitySubmissionService.getAllSubmissions()
//
// TEST SCENARIO:
// Administrator generates the system-wide PDF.
//
// Firestore contains:
// - 2 community submissions
// - 1 approved submission
// - 1 rejected submission
//
// The analytics snapshot must match the
// stored community submission review records.
//
// IMPORTANT:
// HeritageBot generates one system-wide PDF.
// No contribution-only report or date-range
// filtering is tested.
//
// Fake Firebase only.
// No physical device or emulator.
// No live Firebase.
// No production lib/ changes.

import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:heritagebot/models/community_submission.dart';
import 'package:heritagebot/models/user_profile.dart';

import 'package:heritagebot/services/admin_analytics_service.dart';
import 'package:heritagebot/services/admin_report_service.dart';
import 'package:heritagebot/services/community_submission_service.dart';

import '../support/admin_operations_flow.dart';

// --------------------------------------------------
// EXPECTED REVIEW RECORDS
// --------------------------------------------------

const int kExpectedTotalSubmissions = 2;
const int kExpectedApprovedSubmissions = 1;
const int kExpectedRejectedSubmissions = 1;

const String kApprovedStoryTitle =
    'INT035 Approved Heritage Story';

const String kRejectedStoryTitle =
    'INT035 Rejected Heritage Story';

// --------------------------------------------------
// TEST BACKEND
// --------------------------------------------------

late HeritageBotTestBackend backend;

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
    // --------------------------------------------
    // STEP 1: RESET FAKE FIREBASE
    // --------------------------------------------

    await backend.reset();

    // --------------------------------------------
    // STEP 2: CREATE ADMINISTRATOR PROFILE
    // --------------------------------------------

    final adminProfile = UserProfile(
      uid: kAdminAccount.uid,
      fullName:
          kAdminAccount.displayName ??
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

    // --------------------------------------------
    // STEP 3: REGISTER HERITAGE SITE
    // --------------------------------------------

    seedRegisteredSites(
      backend,
      [
        kMagellansCross,
      ],
    );

    // --------------------------------------------
    // STEP 4: CREATE APPROVED REVIEW RECORD
    // --------------------------------------------

    seedStory(
      backend,
      storyFixture(
        id: 'int035-approved',
        title: kApprovedStoryTitle,
        status:
            CommunitySubmissionStatus.approved,
        site: kMagellansCross,
      ),
    );

    // --------------------------------------------
    // STEP 5: CREATE REJECTED REVIEW RECORD
    // --------------------------------------------

    seedStory(
      backend,
      storyFixture(
        id: 'int035-rejected',
        title: kRejectedStoryTitle,
        status:
            CommunitySubmissionStatus.rejected,
        site: kMagellansCross,
      ),
    );
  });

  testWidgets(
    'INT-035 - Generate system PDF report '
    'with submission counts matching review records',
    (WidgetTester tester) async {
      // --------------------------------------------
      // STEP 6: AUTHENTICATE ADMINISTRATOR
      // --------------------------------------------

      await signInBeforeLaunch(kAdminAccount);

      final currentUser =
          FirebaseAuth.instance.currentUser;

      expect(
        currentUser,
        isNotNull,
        reason:
            'INT-035: Administrator must '
            'be authenticated.',
      );

      expect(
        currentUser!.uid,
        equals(kAdminAccount.uid),
      );

      // --------------------------------------------
      // STEP 7: VERIFY ADMINISTRATOR ROLE
      // --------------------------------------------

      final adminDocument =
          await FirebaseFirestore.instance
              .collection('users')
              .doc(kAdminAccount.uid)
              .get();

      expect(
        adminDocument.exists,
        isTrue,
        reason:
            'INT-035: Administrator profile '
            'must exist in Firestore.',
      );

      final storedAdmin =
          adminDocument.data();

      expect(
        storedAdmin,
        isNotNull,
      );

      expect(
        storedAdmin!['role'],
        equals(UserRoles.admin),
        reason:
            'INT-035: Report generation '
            'requires an administrator account.',
      );

      // --------------------------------------------
      // STEP 8: READ ACTUAL REVIEW RECORDS
      // --------------------------------------------

      final submissions =
          await CommunitySubmissionService()
              .getAllSubmissions();

      // --------------------------------------------
      // STEP 9: COUNT STORED SUBMISSIONS
      // --------------------------------------------

      final actualTotal =
          submissions.length;

      final actualApproved =
          submissions.where(
        (submission) =>
            submission.status ==
            CommunitySubmissionStatus.approved,
      ).length;

      final actualRejected =
          submissions.where(
        (submission) =>
            submission.status ==
            CommunitySubmissionStatus.rejected,
      ).length;

      // --------------------------------------------
      // STEP 10: VERIFY EXPECTED RECORDS
      // --------------------------------------------

      final approvedExists =
          submissions.any(
        (submission) =>
            submission.title ==
                kApprovedStoryTitle &&
            submission.status ==
                CommunitySubmissionStatus.approved,
      );

      final rejectedExists =
          submissions.any(
        (submission) =>
            submission.title ==
                kRejectedStoryTitle &&
            submission.status ==
                CommunitySubmissionStatus.rejected,
      );

      expect(
        actualTotal,
        equals(kExpectedTotalSubmissions),
        reason:
            'INT-035: Exactly two review '
            'records must exist.',
      );

      expect(
        actualApproved,
        equals(kExpectedApprovedSubmissions),
        reason:
            'INT-035: One submission '
            'must be approved.',
      );

      expect(
        actualRejected,
        equals(kExpectedRejectedSubmissions),
        reason:
            'INT-035: One submission '
            'must be rejected.',
      );

      // --------------------------------------------
      // STEP 11: LOAD REAL SYSTEM ANALYTICS
      // --------------------------------------------

      final snapshot =
          await AdminAnalyticsService()
              .loadSnapshot();

      // --------------------------------------------
      // STEP 12: COMPARE ANALYTICS WITH REVIEW
      // RECORDS
      // --------------------------------------------

      final totalCountsMatch =
          snapshot.totalSubmissions ==
          actualTotal;

      final approvedCountsMatch =
          snapshot.approvedSubmissions ==
          actualApproved;

      final rejectedCountsMatch =
          snapshot.rejectedSubmissions ==
          actualRejected;

      // --------------------------------------------
      // STEP 13: GENERATE REAL SYSTEM PDF
      // --------------------------------------------

      final reportService =
          AdminReportService();

      final pdfBytes =
          await reportService.buildSystemReport(
        snapshot,
      );

      // --------------------------------------------
      // STEP 14: VERIFY PDF FILE HEADER
      // --------------------------------------------

      final pdfHeader =
          pdfBytes.length >= 5
              ? latin1.decode(
                  pdfBytes.take(5).toList(),
                )
              : '';

      final validPdfSignature =
          pdfHeader == '%PDF-';

      final reportCreated =
          validPdfSignature &&
          pdfBytes.length > 100;

      // --------------------------------------------
      // STEP 15: VERIFY SOURCE RECORDS MATCH
      // --------------------------------------------

      final sourceRecordsMatch =
          actualTotal ==
              kExpectedTotalSubmissions &&
          actualApproved ==
              kExpectedApprovedSubmissions &&
          actualRejected ==
              kExpectedRejectedSubmissions &&
          totalCountsMatch &&
          approvedCountsMatch &&
          rejectedCountsMatch &&
          approvedExists &&
          rejectedExists;

      // --------------------------------------------
      // STEP 16: RECORD FINAL OBSERVATIONS
      // --------------------------------------------

      final observed = <String, bool>{
        'reportCreated': reportCreated,
        'sourceRecordsMatch':
            sourceRecordsMatch,
      };

      // --------------------------------------------
      // STEP 17: PRINT TEST RESULTS
      // --------------------------------------------

      print(
        '\n========== INT-035 RESULT ==========\n'
        'Description=Generate system PDF report '
        'and verify submission counts\n'
        'Observed=$observed\n'
        'Authenticated Admin=${currentUser.email}\n'
        'Administrator Role=${storedAdmin['role']}\n'
        'PDF Bytes=${pdfBytes.length}\n'
        'PDF Header=$pdfHeader\n'
        'Total Review Records=$actualTotal\n'
        'Approved Review Records=$actualApproved\n'
        'Rejected Review Records=$actualRejected\n'
        'Analytics Total='
        '${snapshot.totalSubmissions}\n'
        'Analytics Approved='
        '${snapshot.approvedSubmissions}\n'
        'Analytics Rejected='
        '${snapshot.rejectedSubmissions}\n'
        'Total Counts Match=$totalCountsMatch\n'
        'Approved Counts Match=$approvedCountsMatch\n'
        'Rejected Counts Match=$rejectedCountsMatch\n'
        'Approved Story Exists=$approvedExists\n'
        'Rejected Story Exists=$rejectedExists\n'
        '====================================\n',
      );

      // --------------------------------------------
      // STEP 18: REQUIRED ASSERTIONS
      // --------------------------------------------

      expect(
        observed['reportCreated'],
        equals(true),
        reason:
            'INT-035: The real system PDF '
            'must be generated successfully.',
      );

      expect(
        observed['sourceRecordsMatch'],
        equals(true),
        reason:
            'INT-035: System analytics '
            'submission counts must match '
            'the stored review records.',
      );
    },
  );
}
