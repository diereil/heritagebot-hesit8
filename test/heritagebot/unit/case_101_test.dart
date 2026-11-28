
import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:heritagebot/main.dart' as app;
import 'package:heritagebot/models/community_submission.dart';
import 'package:heritagebot/models/user_profile.dart';

import '../support/admin_operations_flow.dart';

// HERITAGEBOT - TEST CASE 101
//
// Proponent: Shawn Guillmar C. Morales
// Module: Community Contribution Review
// Unit: Approve Contribution
//
// Expected:
// 1. repeatApprovalAllowed = false
// 2. reviewStatePreserved = true
//
// FIX: Use deep value comparison for Firestore
// records containing lists and nested structures.
//
// Real application UI.
// Fake Firebase only.
// No production lib/ changes.

const String kTitle = 'Sinulog Morning Memories';
const String kStoryId = 'case101-story';

late HeritageBotTestBackend backend;

// --------------------------------------------------
// HELPERS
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
    'CASE-101: Submission record not found.',
  );
}

Future<Map<String, dynamic>> readStory() async {
  final doc = await FirebaseFirestore.instance
      .collection('community_submissions')
      .doc(kStoryId)
      .get();

  expect(doc.exists, isTrue);

  return submissionRecord(doc.data());
}

Future<void> pumpStep(
  WidgetTester tester, [
  int milliseconds = 250,
]) async {
  await tester.pump();
  await tester.pump(
    Duration(milliseconds: milliseconds),
  );
}

// Compare nested Maps and Lists by their values,
// not their object identities.
bool deepEqual(Object? a, Object? b) {
  if (identical(a, b)) return true;

  if (a is Map && b is Map) {
    if (a.length != b.length) return false;

    for (final key in a.keys) {
      if (!b.containsKey(key)) return false;

      if (!deepEqual(a[key], b[key])) {
        return false;
      }
    }

    return true;
  }

  if (a is List && b is List) {
    if (a.length != b.length) return false;

    for (var i = 0; i < a.length; i++) {
      if (!deepEqual(a[i], b[i])) {
        return false;
      }
    }

    return true;
  }

  return a == b;
}

// --------------------------------------------------
// MAIN
// --------------------------------------------------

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
        title: kTitle,
        status: CommunitySubmissionStatus.approved,
        site: kMagellansCross,
      ),
    );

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
  });

  testWidgets(
    'CASE-101 - Approve already reviewed submission',
    (WidgetTester tester) async {
      usePhoneSurface(tester);

      // STEP 1: Authenticate administrator.
      await signInBeforeLaunch(kAdminAccount);

      final currentUser =
          FirebaseAuth.instance.currentUser;

      expect(currentUser, isNotNull);

      expect(
        currentUser!.uid,
        kAdminAccount.uid,
      );

      // STEP 2: Verify administrator role.
      final adminDoc =
          await FirebaseFirestore.instance
              .collection('users')
              .doc(kAdminAccount.uid)
              .get();

      expect(
        adminDoc.data()?['role'],
        UserRoles.admin,
      );

      // STEP 3: Read original submission.
      final before = await readStory();

      expect(
        before['status'],
        CommunitySubmissionStatus.approved,
      );

      expect(
        before['title'],
        kTitle,
      );

      // STEP 4: Verify incomplete reference.
      final originalStory =
          before['story']?.toString() ?? '';

      expect(
        originalStory.contains(
          '[HERITAGEBOT_SOURCE_V1]',
        ),
        isFalse,
        reason:
            'CASE-101 requires a story '
            'without complete source metadata.',
      );

      // STEP 5: Build real submission model.
      final submission =
          CommunitySubmission.fromMap(
        before,
        documentId: kStoryId,
      );

      // STEP 6: Open actual review screen.
      await tester.pumpWidget(
        testAppShell(
          home: app.AdminReviewSubmissionScreen(
            submission: submission,
          ),
        ),
      );

      await pumpStep(tester, 350);

      expect(
        find.byType(app.AdminReviewSubmissionScreen),
        findsOneWidget,
      );

      // STEP 7: Search for the real Approve action.
      final approveText = find.text(
        'Approve',
        skipOffstage: false,
      );

      final approveButtonFinder = find.ancestor(
        of: approveText,
        matching: find.byWidgetPredicate(
          (widget) => widget is ButtonStyleButton,
        ),
      );

      final approveButtonExists =
          approveButtonFinder.evaluate().isNotEmpty;

      bool buttonDisabled = false;
      bool approvalAttempted = false;

      // STEP 8: Attempt approval when enabled.
      if (approveButtonExists) {
        final button =
            tester.widget<ButtonStyleButton>(
          approveButtonFinder.first,
        );

        buttonDisabled =
            button.onPressed == null;

        if (!buttonDisabled) {
          approvalAttempted = true;

          button.onPressed!();

          await pumpStep(tester, 350);
          await pumpStep(tester, 350);
        }
      }

      // STEP 9: Read Firestore again.
      final after = await readStory();

      // STEP 10: Verify record preservation.
      final statusPreserved =
          after['status'] ==
              CommunitySubmissionStatus.approved;

      final timestampPreserved =
          after['updatedAtMillis'] ==
              before['updatedAtMillis'];

      final feedbackPreserved =
          after['adminFeedback'] ==
              before['adminFeedback'];

      final contentPreserved =
          after['title'] == before['title'] &&
          after['story'] == before['story'] &&
          after['contributorId'] ==
              before['contributorId'] &&
          after['heritagePlaceId'] ==
              before['heritagePlaceId'];

      // CRITICAL FIX:
      // Deep comparison correctly considers
      // two empty imageUrls/videoUrls lists equal.
      final reviewStatePreserved =
          deepEqual(before, after);

      // STEP 11: Detect rejection feedback.
      final referenceError =
          find.textContaining(
        'reference',
        skipOffstage: false,
      );

      final alreadyReviewedError =
          find.textContaining(
        'already',
        skipOffstage: false,
      );

      final pendingError =
          find.textContaining(
        'pending',
        skipOffstage: false,
      );

      final validationShown =
          referenceError.evaluate().isNotEmpty ||
          alreadyReviewedError.evaluate().isNotEmpty ||
          pendingError.evaluate().isNotEmpty;

      // STEP 12: Determine if repeat approval
      // was blocked.
      //
      // If an Approve action is visible and enabled,
      // it must not change the original record.
      //
      // If the action is absent or disabled,
      // the UI prevents this review operation.
      final actionUnavailable =
          !approveButtonExists || buttonDisabled;

      final repeatApprovalAllowed =
          !reviewStatePreserved;

      final reviewBlocked =
          reviewStatePreserved &&
          (actionUnavailable || approvalAttempted);

      // STEP 13: Observed results.
      final observed = <String, Object?>{
        'repeatApprovalAllowed':
            repeatApprovalAllowed,
        'reviewStatePreserved':
            reviewStatePreserved,
      };

      print('CASE-101 observed=$observed');

      print(
        'CASE-101 approveButtonExists='
        '$approveButtonExists',
      );

      print(
        'CASE-101 buttonDisabled=$buttonDisabled',
      );

      print(
        'CASE-101 approvalAttempted='
        '$approvalAttempted',
      );

      print(
        'CASE-101 validationShown=$validationShown',
      );

      print(
        'CASE-101 statusPreserved=$statusPreserved',
      );

      print(
        'CASE-101 timestampPreserved='
        '$timestampPreserved',
      );

      print(
        'CASE-101 feedbackPreserved='
        '$feedbackPreserved',
      );

      print(
        'CASE-101 contentPreserved='
        '$contentPreserved',
      );

      print(
        'CASE-101 reviewBlocked=$reviewBlocked',
      );

      printOnFailure(
        'CASE-101 DETAILS\n'
        'observed=$observed\n'
        'before=${jsonEncode(before)}\n'
        'after=${jsonEncode(after)}',
      );

      // STEP 14: Final assertions.
      expect(
        reviewBlocked,
        isTrue,
        reason:
            'CASE-101: The attempted review '
            'must be blocked.',
      );

      expect(
        statusPreserved,
        isTrue,
      );

      expect(
        timestampPreserved,
        isTrue,
      );

      expect(
        feedbackPreserved,
        isTrue,
      );

      expect(
        contentPreserved,
        isTrue,
      );

      expect(
        observed['repeatApprovalAllowed'],
        equals(false),
        reason:
            'CASE-101: Repeat approval must '
            'not modify the original record.',
      );

      expect(
        observed['reviewStatePreserved'],
        equals(true),
        reason:
            'CASE-101: Original Firestore '
            'record must remain unchanged.',
      );

      await unmountApp(tester);
    },
  );
}
