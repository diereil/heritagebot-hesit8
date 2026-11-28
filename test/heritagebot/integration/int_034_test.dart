
// HERITAGEBOT - INTEGRATION TEST INT-034
//
// Proponent: James Stephen O. Ramos
// Module: Administrator Dashboard + System Database
// Unit: Aggregate Account and Site Counts
//
// Expected:
// 1. summaryCalculated = true
// 2. summaryMatchesStoredRecords = true
//
// FIXES:
// - Initialize fake Firebase
// - Seed administrator profile
// - Fix nullable administrator display name
// - Authenticate administrator
// - Verify real database records
//
// No device, emulator, live Firebase, or lib/ changes.

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:heritagebot/models/community_submission.dart';
import 'package:heritagebot/models/user_profile.dart';

import 'package:heritagebot/services/admin_analytics_service.dart';
import 'package:heritagebot/services/heritage_site_service.dart';
import 'package:heritagebot/services/user_service.dart';
import 'package:heritagebot/services/community_submission_service.dart';

import '../support/admin_operations_flow.dart';

// --------------------------------------------------
// TEST ACCOUNT
// --------------------------------------------------

const tourist = FakeAuthAccount(
  uid: 'int034-tourist',
  email: 'int034@heritagebot.test',
  password: 'Int034TestPass!',
  displayName: 'INT034 Tourist',
  emailVerified: true,
);

// --------------------------------------------------
// BACKEND
// --------------------------------------------------

late HeritageBotTestBackend backend;

// --------------------------------------------------
// MAIN TEST
// --------------------------------------------------

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    backend = await HeritageBotTestBackend.install(
      accounts: [
        kAdminAccount,
        tourist,
      ],
    );
  });

  setUp(() async {
    // Reset fake Firebase.
    await backend.reset();

    // Create administrator Firestore profile.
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

    // Seed tourist profile.
    backend.seedTourist(tourist);

    // Seed two heritage sites.
    seedRegisteredSites(
      backend,
      [
        kMagellansCross,
        bundledSite('fort_san_pedro'),
      ],
    );

    // Seed pending contribution.
    seedStory(
      backend,
      storyFixture(
        id: 'int034-pending',
        title: 'INT034 Pending Heritage Story',
        status: CommunitySubmissionStatus.pending,
        site: kMagellansCross,
      ),
    );

    // Seed approved contribution.
    seedStory(
      backend,
      storyFixture(
        id: 'int034-approved',
        title: 'INT034 Approved Heritage Story',
        status: CommunitySubmissionStatus.approved,
        site: kMagellansCross,
      ),
    );
  });

  testWidgets(
    'INT-034 - Aggregate account and site counts',
    (WidgetTester tester) async {
      // STEP 1: Authenticate administrator.
      await signInBeforeLaunch(kAdminAccount);

      final currentUser =
          FirebaseAuth.instance.currentUser;

      expect(
        currentUser,
        isNotNull,
        reason: 'Administrator must be authenticated.',
      );

      expect(
        currentUser!.uid,
        equals(kAdminAccount.uid),
      );

      // STEP 2: Verify administrator profile.
      final adminDocument =
          await FirebaseFirestore.instance
              .collection('users')
              .doc(kAdminAccount.uid)
              .get();

      expect(
        adminDocument.exists,
        isTrue,
        reason:
            'Administrator profile must exist in Firestore.',
      );

      final storedAdmin = adminDocument.data();

      expect(
        storedAdmin,
        isNotNull,
      );

      expect(
        storedAdmin!['role'],
        equals(UserRoles.admin),
      );

      // STEP 3: Load real analytics.
      final analytics =
          await AdminAnalyticsService().loadSnapshot();

      // STEP 4: Read actual database records.
      final users =
          await UserService().getAllUsers();

      final sites =
          await HeritageSiteService().getAllSites();

      final submissions =
          await CommunitySubmissionService()
              .getAllSubmissions();

      // STEP 5: Calculate database totals.
      final actualTotalUsers = users.length;
      final actualTotalSites = sites.length;
      final actualTotalSubmissions =
          submissions.length;

      final actualAdmins = users
          .where(
            (user) => user.role == UserRoles.admin,
          )
          .length;

      final actualTourists = users
          .where(
            (user) => user.role == UserRoles.tourist,
          )
          .length;

      final actualPending = submissions
          .where(
            (submission) =>
                submission.status ==
                CommunitySubmissionStatus.pending,
          )
          .length;

      final actualApproved = submissions
          .where(
            (submission) =>
                submission.status ==
                CommunitySubmissionStatus.approved,
          )
          .length;

      // STEP 6: Verify expected counts.
      final summaryCalculated =
          analytics.totalUsers == 2 &&
          analytics.totalSites == 2 &&
          analytics.totalSubmissions == 2 &&
          analytics.admins == 1 &&
          analytics.tourists == 1 &&
          analytics.pendingSubmissions == 1 &&
          analytics.approvedSubmissions == 1;

      // STEP 7: Compare against real database.
      final summaryMatchesStoredRecords =
          analytics.totalUsers == actualTotalUsers &&
          analytics.totalSites == actualTotalSites &&
          analytics.totalSubmissions ==
              actualTotalSubmissions &&
          analytics.admins == actualAdmins &&
          analytics.tourists == actualTourists &&
          analytics.pendingSubmissions ==
              actualPending &&
          analytics.approvedSubmissions ==
              actualApproved;

      // STEP 8: Observed results.
      final observed = <String, bool>{
        'summaryCalculated': summaryCalculated,
        'summaryMatchesStoredRecords':
            summaryMatchesStoredRecords,
      };

      print('INT-034 observed=$observed');

      print('Total Users=${analytics.totalUsers}');
      print('Total Sites=${analytics.totalSites}');
      print(
        'Total Submissions=${analytics.totalSubmissions}',
      );
      print('Admins=${analytics.admins}');
      print('Tourists=${analytics.tourists}');
      print('Pending=${analytics.pendingSubmissions}');
      print('Approved=${analytics.approvedSubmissions}');

      // STEP 9: Final assertions.
      expect(
        observed['summaryCalculated'],
        equals(true),
        reason:
            'INT-034: Summary calculations must '
            'match the expected fixture totals.',
      );

      expect(
        observed['summaryMatchesStoredRecords'],
        equals(true),
        reason:
            'INT-034: Summary must match '
            'actual Firestore records.',
      );
    },
  );
}
