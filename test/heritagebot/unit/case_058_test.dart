
import 'package:firebase_core/firebase_core.dart'
    show FirebaseException;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:heritagebot/main.dart' as app;
import 'package:heritagebot/models/community_submission.dart';
import 'package:heritagebot/services/community_submission_service.dart';

import '../support/contributor_flow.dart';
import '../support/heritagebot_fixtures.dart';

// =====================================================
// HERITAGEBOT - TEST CASE 058
// =====================================================
//
// Proponent: James Stephen O. Ramos
// Module: Community Contributor Management
// Unit: Edit Submission
//
// Description:
// Edit another contributor's submission.
//
// Expected:
// 1. editSaved = false
// 2. authorizationDenied = true
//
// TEST ENVIRONMENT:
// Flutter Widget Test
// Fake Firebase / Firestore
// No live backend
// No production lib/ modifications
//
// =====================================================

const FakeAuthAccount kOwner = FakeAuthAccount(
  uid: 'case058-owner-uid',
  email: 'case058.owner@heritagebot.test',
  password: 'Case058Owner!',
  displayName: 'Maria Santos',
);

const FakeAuthAccount kDifferentContributor =
    FakeAuthAccount(
  uid: 'case058-different-uid',
  email: 'case058.different@heritagebot.test',
  password: 'Case058Other!',
  displayName: 'James Contributor',
);

final CommunitySubmission kOwnersStory = storyFixture(
  id: 'case058-owners-pending',
  title: "Maria's Story of the Fort Gate",
  status: CommunitySubmissionStatus.pending,
  site: bundledSite('fort_san_pedro'),
  contributorId: kOwner.uid,
  contributorName: 'Maria Santos',
);

const String kPath =
    'community_submissions/case058-owners-pending';

const String kTamperedTitle =
    'Overwritten by Another Contributor';

const String kTamperedStory =
    'This text was typed by a different contributor '
    'who is trying to replace Maria\'s pending story '
    'with their own words before the administrator '
    'reviews it, which HeritageBot should not allow.';

// Required to pass source URL validation before
// the authorization check is executed.
const String kSourceUrl =
    'https://philhistoricsites.nhcp.gov.ph/';

late HeritageBotTestBackend backend;

// =====================================================
// FIND EDIT FORM FIELD BY LABEL
// =====================================================

Finder editField(String label) {
  return find.descendant(
    of: find.byType(app.EditCommunityStoryScreen),
    matching: find.byWidgetPredicate(
      (widget) =>
          widget is TextField &&
          widget.decoration?.labelText == label,
    ),
  );
}

// =====================================================
// CHECK DOCUMENT IS UNCHANGED
// =====================================================

bool documentUnchanged(
  Map<String, dynamic>? current,
  Map<String, dynamic> original,
) {
  if (current == null) {
    return false;
  }

  if (current.length != original.length) {
    return false;
  }

  for (final key in original.keys) {
    final before = original[key];
    final after = current[key];

    if (before is List && after is List) {
      if (before.length != after.length) {
        return false;
      }

      for (var i = 0; i < before.length; i++) {
        if (before[i] != after[i]) {
          return false;
        }
      }
    } else if (before != after) {
      return false;
    }
  }

  return true;
}

// =====================================================
// MAIN TEST
// =====================================================

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  // ---------------------------------------------------
  // SETUP ALL
  // ---------------------------------------------------

  setUpAll(() async {
    backend = await HeritageBotTestBackend.install(
      accounts: [
        kOwner,
        kDifferentContributor,
      ],
    );
  });

  // ---------------------------------------------------
  // SETUP
  // ---------------------------------------------------

  setUp(() async {
    await backend.reset();

    seedContributor(
      backend,
      kOwner,
    );

    seedContributor(
      backend,
      kDifferentContributor,
    );

    seedStory(
      backend,
      kOwnersStory,
    );
  });

  // ===================================================
  // CASE-058
  // ===================================================

  testWidgets(
    'CASE-058 - Edit another contributor submission',
    (WidgetTester tester) async {
      usePhoneSurface(tester);

      // -----------------------------------------------
      // STEP 1: CAPTURE ORIGINAL SUBMISSION
      // -----------------------------------------------

      final original =
          backend.firestore.documents[kPath];

      expect(
        original,
        isNotNull,
        reason:
            'CASE-058: Owner submission must '
            'exist before attempting an edit.',
      );

      final before = Map<String, dynamic>.of(
        original!,
      );

      expect(
        before['contributorId'],
        kOwner.uid,
      );

      expect(
        before['status'],
        CommunitySubmissionStatus.pending,
      );

      // -----------------------------------------------
      // STEP 2: SIGN IN AS DIFFERENT CONTRIBUTOR
      // -----------------------------------------------

      await signInBeforeLaunch(
        kDifferentContributor,
      );

      // -----------------------------------------------
      // STEP 3: OPEN CONTRIBUTOR DASHBOARD
      // -----------------------------------------------

      await openContributorDashboard(tester);

      expect(
        find.byType(
          app.ContributorDashboardScreen,
        ),
        findsOneWidget,
      );

      // -----------------------------------------------
      // STEP 4: CHECK STORY IS NOT OFFERED FOR EDIT
      // -----------------------------------------------

      final cards =
          await collectDashboardCards(tester);

      final offeredForEdit =
          cards[kOwnersStory.title]?.hasEdit == true;

      print(
        'CASE-058 offeredForEdit=$offeredForEdit',
      );

      // -----------------------------------------------
      // STEP 5: SIMULATE CRAFTED NAVIGATION
      // -----------------------------------------------

      Navigator.of(
        tester.element(
          find.byType(
            app.ContributorDashboardScreen,
          ),
        ),
      ).push(
        MaterialPageRoute<bool>(
          builder: (_) =>
              app.EditCommunityStoryScreen(
            submission: kOwnersStory,
          ),
        ),
      );

      await pumpUntilFound(
        tester,
        find.byType(app.EditCommunityStoryScreen),
      );

      expect(
        find.byType(app.EditCommunityStoryScreen),
        findsOneWidget,
      );

      // -----------------------------------------------
      // STEP 6: FIND ALL THREE REQUIRED FIELDS
      // -----------------------------------------------

      final titleField =
          editField('Story Title');

      final storyField =
          editField('Heritage Story');

      final sourceField =
          editField('Source URL (optional)');

      expect(titleField, findsOneWidget);
      expect(storyField, findsOneWidget);
      expect(sourceField, findsOneWidget);

      // -----------------------------------------------
      // STEP 7: ENTER UNAUTHORIZED TITLE
      // -----------------------------------------------

      await tester.ensureVisible(titleField);

      await tester.enterText(
        titleField,
        kTamperedTitle,
      );

      await tester.pump();

      // -----------------------------------------------
      // STEP 8: ENTER UNAUTHORIZED STORY
      // -----------------------------------------------

      await tester.ensureVisible(storyField);

      await tester.enterText(
        storyField,
        kTamperedStory,
      );

      await tester.pump();

      // -----------------------------------------------
      // STEP 9: ENTER VALID SOURCE URL
      // -----------------------------------------------

      // IMPORTANT:
      // Without this step, the app rejects
      // the form before checking ownership.

      await tester.ensureVisible(sourceField);

      await tester.enterText(
        sourceField,
        kSourceUrl,
      );

      await tester.pump();

      FocusManager.instance.primaryFocus?.unfocus();

      await tester.pump();

      // -----------------------------------------------
      // STEP 10: VERIFY ALL FORM VALUES
      // -----------------------------------------------

      final enteredTitle = tester
          .widget<TextField>(titleField)
          .controller
          ?.text
          .trim();

      final enteredStory = tester
          .widget<TextField>(storyField)
          .controller
          ?.text
          .trim();

      final enteredSource = tester
          .widget<TextField>(sourceField)
          .controller
          ?.text
          .trim();

      expect(
        enteredTitle,
        kTamperedTitle,
      );

      expect(
        enteredStory,
        kTamperedStory,
      );

      expect(
        enteredSource,
        kSourceUrl,
      );

      print(
        'CASE-058 allRequiredFieldsValid=true',
      );

      // -----------------------------------------------
      // STEP 11: FIND SAVE CHANGES BUTTON
      // -----------------------------------------------

      final saveButton =
          find.text('Save Changes');

      await scrollUntilBuilt(
        tester,
        saveButton,
        screen: app.EditCommunityStoryScreen,
      );

      expect(
        saveButton,
        findsOneWidget,
      );

      // -----------------------------------------------
      // STEP 12: ATTEMPT UNAUTHORIZED EDIT
      // -----------------------------------------------

      await tapVisible(
        tester,
        saveButton,
      );

      // Allow asynchronous service + UI updates.
      await pumpFor(
        tester,
        const Duration(milliseconds: 800),
      );

      // -----------------------------------------------
      // STEP 13: READ UI ERROR MESSAGE
      // -----------------------------------------------

      final uiMessages =
          shownSnackBarTexts(tester);

      final stillOnEditScreen =
          find
              .byType(app.EditCommunityStoryScreen)
              .evaluate()
              .isNotEmpty;

      final uiPermissionDenied =
          uiMessages.any(
        (message) => message.contains(
          'You can only edit your own submission.',
        ),
      );

      print(
        'CASE-058 uiMessages=$uiMessages',
      );

      print(
        'CASE-058 uiPermissionDenied='
        '$uiPermissionDenied',
      );

      // -----------------------------------------------
      // STEP 14: VERIFY UI DID NOT MODIFY FIRESTORE
      // -----------------------------------------------

      final afterUi =
          backend.firestore.documents[kPath];

      final uiDocumentUnchanged =
          documentUnchanged(
        afterUi,
        before,
      );

      // -----------------------------------------------
      // STEP 15: CALL SERVICE DIRECTLY
      // -----------------------------------------------

      Object? serviceError;

      await tester.runAsync(() async {
        try {
          await CommunitySubmissionService()
              .updatePendingSubmission(
            submission: kOwnersStory,
            heritagePlaceId:
                kOwnersStory.heritagePlaceId,
            heritagePlaceName:
                kOwnersStory.heritagePlaceName,
            title: kTamperedTitle,
            story: kTamperedStory,
            imageUrls: const [],
            videoUrls: const [],
          );
        } catch (error) {
          serviceError = error;
        }
      });

      // -----------------------------------------------
      // STEP 16: VERIFY SERVICE AUTHORIZATION ERROR
      // -----------------------------------------------

      final servicePermissionDenied =
          serviceError is FirebaseException &&
          (serviceError as FirebaseException).code ==
              'permission-denied';

      print(
        'CASE-058 serviceError=$serviceError',
      );

      print(
        'CASE-058 servicePermissionDenied='
        '$servicePermissionDenied',
      );

      // -----------------------------------------------
      // STEP 17: CHECK FIRESTORE AFTER SERVICE CALL
      // -----------------------------------------------

      final afterService =
          backend.firestore.documents[kPath];

      final serviceDocumentUnchanged =
          documentUnchanged(
        afterService,
        before,
      );

      // -----------------------------------------------
      // STEP 18: VERIFY DOCUMENT OWNERSHIP
      // -----------------------------------------------

      final originalOwnerPreserved =
          afterService?['contributorId'] ==
          kOwner.uid;

      final originalStatusPreserved =
          afterService?['status'] ==
          CommunitySubmissionStatus.pending;

      // -----------------------------------------------
      // STEP 19: COMPUTE RESULTS
      // -----------------------------------------------

      final editSaved =
          !uiDocumentUnchanged ||
          !serviceDocumentUnchanged;

      final authorizationDenied =
          !offeredForEdit &&
          uiPermissionDenied &&
          stillOnEditScreen &&
          servicePermissionDenied &&
          originalOwnerPreserved &&
          originalStatusPreserved;

      final observed = <String, Object?>{
        'editSaved':
            editSaved,
        'authorizationDenied':
            authorizationDenied,
        'offeredForEdit':
            offeredForEdit,
        'uiPermissionDenied':
            uiPermissionDenied,
        'servicePermissionDenied':
            servicePermissionDenied,
        'uiDocumentUnchanged':
            uiDocumentUnchanged,
        'serviceDocumentUnchanged':
            serviceDocumentUnchanged,
        'stillOnEditScreen':
            stillOnEditScreen,
        'originalOwnerPreserved':
            originalOwnerPreserved,
        'originalStatusPreserved':
            originalStatusPreserved,
      };

      // -----------------------------------------------
      // STEP 20: PRINT RESULTS
      // -----------------------------------------------

      print(
        'CASE-058 observed=$observed',
      );

      printOnFailure(
        'CASE-058 FAILURE DETAILS\n'
        'observed=$observed\n'
        'uiMessages=$uiMessages\n'
        'serviceError=$serviceError\n'
        'before=$before\n'
        'afterUi=$afterUi\n'
        'afterService=$afterService\n'
        'dashboardCards=${cards.values.toList()}',
      );

      // ===============================================
      // STEP 21: FINAL ASSERTIONS
      // ===============================================

      expect(
        observed['editSaved'],
        equals(false),
        reason:
            'CASE-058: Editing another '
            'contributor submission must '
            'not modify Firestore.',
      );

      expect(
        observed['authorizationDenied'],
        equals(true),
        reason:
            'CASE-058: Both the UI and '
            'CommunitySubmissionService '
            'must reject unauthorized edits.',
      );

      // -----------------------------------------------
      // STEP 22: CLEANUP
      // -----------------------------------------------

      await unmountApp(tester);
    },
  );
}
