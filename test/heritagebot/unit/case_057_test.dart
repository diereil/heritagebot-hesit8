
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:heritagebot/main.dart' as app;
import 'package:heritagebot/models/community_submission.dart';

import '../support/contributor_flow.dart';
import '../support/heritagebot_fixtures.dart';

// =====================================================
// HERITAGEBOT - TEST CASE 057
// =====================================================
//
// Proponent: James Stephen O. Ramos
// Module: Community Contributor Management
// Unit: Edit Submission
//
// Description: Edit pending submission
//
// Expected:
// 1. editSaved = true
// 2. storyChangesPersisted = true
//
// Real application:
// ContributorDashboardScreen
// -> EditCommunityStoryScreen
// -> CommunitySubmissionService
// -> Fake Firestore
//
// No production lib/ changes.
// No live Firebase or Android emulator.
// =====================================================

const FakeAuthAccount kContributor = FakeAuthAccount(
  uid: 'case057-contributor-uid',
  email: 'case057.contributor@heritagebot.test',
  password: 'Case057Pass!',
  displayName: 'James Contributor',
);

final CommunitySubmission kPending = storyFixture(
  id: 'case057-pending',
  title: 'Lanterns at the Monument',
  status: CommunitySubmissionStatus.pending,
  site: bundledSite('cebu_heritage_monument'),
  contributorId: kContributor.uid,
  contributorName: 'James Contributor',
);

const String kPath =
    'community_submissions/case057-pending';

const String kNewTitle =
    'Paper Lanterns at the Heritage of Cebu Monument';

const String kNewStory =
    'Each December our neighbourhood hung paper lanterns '
    'around the monument. My father explained every scene '
    'carved on it, from the arrival of Magellan to the '
    'Battle of Mactan, while we waited for the parol contest.';

const String kSourceUrl =
    'https://philhistoricsites.nhcp.gov.ph/';

late HeritageBotTestBackend backend;

// =====================================================
// FIND INPUT BY LABEL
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
// MAIN TEST
// =====================================================

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    backend = await HeritageBotTestBackend.install(
      accounts: [kContributor],
    );
  });

  setUp(() async {
    await backend.reset();

    seedContributor(
      backend,
      kContributor,
    );

    seedStory(
      backend,
      kPending,
    );
  });

  testWidgets(
    'CASE-057 - Edit pending submission',
    (WidgetTester tester) async {
      usePhoneSurface(tester);

      // -----------------------------------------------
      // STEP 1: VERIFY FIXTURE
      // -----------------------------------------------

      expect(
        kNewTitle.trim().length,
        greaterThanOrEqualTo(5),
      );

      expect(
        kNewStory.trim().length,
        greaterThanOrEqualTo(80),
      );

      final originalDoc =
          backend.firestore.documents[kPath];

      expect(
        originalDoc,
        isNotNull,
        reason:
            'CASE-057: Pending submission '
            'must exist before editing.',
      );

      final before = Map<String, dynamic>.of(
        originalDoc!,
      );

      expect(
        before['status'],
        CommunitySubmissionStatus.pending,
      );

      print(
        'CASE-057 originalTitle=${before['title']}',
      );

      // -----------------------------------------------
      // STEP 2: SIGN IN CONTRIBUTOR
      // -----------------------------------------------

      await signInBeforeLaunch(kContributor);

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
      // STEP 4: SELECT EDIT ACTION
      // -----------------------------------------------

      await tapCardAction(
        tester,
        title: kPending.title,
        action: 'Edit',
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
      // STEP 5: FIND ALL THREE TEXT FIELDS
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
      // STEP 6: UPDATE STORY TITLE
      // -----------------------------------------------

      await tester.ensureVisible(titleField);

      await tester.enterText(
        titleField,
        kNewTitle,
      );

      await tester.pump();

      // -----------------------------------------------
      // STEP 7: UPDATE STORY BODY
      // -----------------------------------------------

      await tester.ensureVisible(storyField);

      await tester.enterText(
        storyField,
        kNewStory,
      );

      await tester.pump();

      // -----------------------------------------------
      // STEP 8: ENTER REQUIRED SOURCE URL
      // -----------------------------------------------

      await tester.ensureVisible(sourceField);

      await tester.enterText(
        sourceField,
        kSourceUrl,
      );

      await tester.pump();

      FocusManager.instance.primaryFocus?.unfocus();

      await tester.pump();

      // -----------------------------------------------
      // STEP 9: VERIFY FORM VALUES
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
        kNewTitle,
      );

      expect(
        enteredStory,
        kNewStory,
      );

      expect(
        enteredSource,
        kSourceUrl,
      );

      print(
        'CASE-057 editFormCompleted=true',
      );

      // -----------------------------------------------
      // STEP 10: FIND SAVE CHANGES BUTTON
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
      // STEP 11: SAVE EDITED STORY
      // -----------------------------------------------

      await tapVisible(
        tester,
        saveButton,
      );

      // -----------------------------------------------
      // STEP 12: WAIT FOR FIRESTORE UPDATE
      // -----------------------------------------------

      for (var attempt = 0; attempt < 30; attempt++) {
        await tester.pump(
          const Duration(milliseconds: 200),
        );

        final current =
            backend.firestore.documents[kPath];

        if (current != null &&
            current['title'] == kNewTitle) {
          break;
        }
      }

      // -----------------------------------------------
      // STEP 13: READ UPDATED FIRESTORE DOCUMENT
      // -----------------------------------------------

      final after =
          backend.firestore.documents[kPath];

      final stored =
          storedSubmissions(backend);

      final storedTitle =
          after?['title']?.toString() ?? '';

      final storedStory =
          after?['story']?.toString() ?? '';

      print(
        'CASE-057 updatedTitle=$storedTitle',
      );

      print(
        'CASE-057 updatedStory=$storedStory',
      );

      // -----------------------------------------------
      // STEP 14: CHECK UPDATED TIMESTAMP
      // -----------------------------------------------

      final beforeUpdated =
          before['updatedAtMillis'];

      final afterUpdated =
          after?['updatedAtMillis'];

      // A timestamp can have the same millisecond
      // in a fast in-memory test environment.
      // It must not move backwards.
      final timestampValid =
          beforeUpdated is int &&
          afterUpdated is int &&
          afterUpdated >= beforeUpdated;

      // -----------------------------------------------
      // STEP 15: VERIFY PENDING STATUS
      // -----------------------------------------------

      final stillPending =
          after?['status'] ==
          CommunitySubmissionStatus.pending;

      // -----------------------------------------------
      // STEP 16: VERIFY CHANGED CONTENT
      // -----------------------------------------------

      final titleUpdated =
          storedTitle == kNewTitle;

      // Source metadata may be appended to the
      // stored story using HERITAGEBOT_SOURCE_V1.
      final storyUpdated =
          storedStory.trim() == kNewStory ||
          storedStory.startsWith(
            '$kNewStory\n',
          );

      final sourceSaved =
          storedStory.contains(kSourceUrl);

      // -----------------------------------------------
      // STEP 17: VERIFY ORIGINAL ASSOCIATIONS
      // -----------------------------------------------

      final contributorPreserved =
          after?['contributorId'] ==
              kContributor.uid;

      final heritageSitePreserved =
          after?['heritagePlaceId'] ==
              kPending.heritagePlaceId;

      final creationDatePreserved =
          after?['createdAtMillis'] ==
              before['createdAtMillis'];

      // -----------------------------------------------
      // STEP 18: VERIFY DOCUMENT COUNT
      // -----------------------------------------------

      final correctSubmissionCount =
          stored.length == 1 &&
          backend.firestore.documents
              .containsKey(kPath);

      // -----------------------------------------------
      // STEP 19: WAIT FOR EDIT SCREEN TO CLOSE
      // -----------------------------------------------

      for (var attempt = 0; attempt < 20; attempt++) {
        if (find
            .byType(app.EditCommunityStoryScreen)
            .evaluate()
            .isEmpty) {
          break;
        }

        await tester.pump(
          const Duration(milliseconds: 200),
        );
      }

      final editScreenClosed =
          find
              .byType(app.EditCommunityStoryScreen)
              .evaluate()
              .isEmpty;

      // -----------------------------------------------
      // STEP 20: CHECK CONTRIBUTOR DASHBOARD
      // -----------------------------------------------

      Map<String, DashboardCard> cards =
          <String, DashboardCard>{};

      if (editScreenClosed) {
        for (var attempt = 0;
            attempt < 15;
            attempt++) {
          await tester.pump(
            const Duration(milliseconds: 200),
          );

          cards = await collectDashboardCards(
            tester,
          );

          if (cards.containsKey(kNewTitle)) {
            break;
          }
        }
      }

      final newTitleVisible =
          cards.containsKey(kNewTitle);

      final oldTitleRemoved =
          !cards.containsKey(kPending.title);

      // -----------------------------------------------
      // STEP 21: COMPUTE OBSERVED RESULTS
      // -----------------------------------------------

      final editSaved =
          after != null &&
          stillPending &&
          timestampValid &&
          correctSubmissionCount;

      final storyChangesPersisted =
          after != null &&
          titleUpdated &&
          storyUpdated &&
          sourceSaved &&
          contributorPreserved &&
          heritageSitePreserved &&
          creationDatePreserved &&
          newTitleVisible &&
          oldTitleRemoved;

      final observed = <String, Object?>{
        'editSaved': editSaved,
        'storyChangesPersisted':
            storyChangesPersisted,
        'stillPending': stillPending,
        'timestampValid': timestampValid,
        'titleUpdated': titleUpdated,
        'storyUpdated': storyUpdated,
        'sourceSaved': sourceSaved,
        'contributorPreserved':
            contributorPreserved,
        'heritageSitePreserved':
            heritageSitePreserved,
        'creationDatePreserved':
            creationDatePreserved,
        'correctSubmissionCount':
            correctSubmissionCount,
        'editScreenClosed':
            editScreenClosed,
        'newTitleVisible':
            newTitleVisible,
        'oldTitleRemoved':
            oldTitleRemoved,
      };

      // -----------------------------------------------
      // STEP 22: PRINT RESULTS
      // -----------------------------------------------

      print(
        'CASE-057 observed=$observed',
      );

      printOnFailure(
        'CASE-057 FAILURE DETAILS\n'
        'observed=$observed\n'
        'before=$before\n'
        'after=$after\n'
        'cards=${cards.values.toList()}',
      );

      // ===============================================
      // STEP 23: FINAL ASSERTIONS
      // ===============================================

      expect(
        observed['editSaved'],
        equals(true),
        reason:
            'CASE-057: Pending submission '
            'must save successfully '
            'without changing its status.',
      );

      expect(
        observed['storyChangesPersisted'],
        equals(true),
        reason:
            'CASE-057: Updated title, story, '
            'source URL, contributor, heritage '
            'site and dashboard must match.',
      );

      // -----------------------------------------------
      // STEP 24: CLEANUP
      // -----------------------------------------------

      await unmountApp(tester);
    },
  );
}
