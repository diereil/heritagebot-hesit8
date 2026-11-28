
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:heritagebot/main.dart' as app;
import 'package:heritagebot/models/community_submission.dart';
import 'package:heritagebot/models/heritage_place.dart';

import '../support/heritagebot_fixtures.dart';
import '../support/story_submission_flow.dart';

// =====================================================
// HERITAGEBOT - TEST CASE 048
// =====================================================
//
// Proponent: James Stephen O. Ramos
// Module: Community Contributor Management
// Unit: Submit Heritage Story
//
// Description:
// Submit complete valid story.
//
// Expected Result:
// Save story as pending review.
//
// FIX:
// The application stores source metadata INSIDE
// the story field using:
//
// [HERITAGEBOT_SOURCE_V1]
// {"title":"...","url":"...","notes":""}
//
// This test verifies that real format.
//
// No production lib/ modifications.
// =====================================================

const FakeAuthAccount kContributor = FakeAuthAccount(
  uid: 'case048-contributor-uid',
  email: 'case048.contributor@heritagebot.test',
  password: 'Case048Pass!',
  displayName: 'James Contributor',
);

const String kTitle =
    'The Bell Ringers of Casa Gorordo';

const String kStory =
    'When I was a child, my grandfather worked near Casa Gorordo and told '
    'us how families in Parian gathered in the house during fiestas. He '
    'described the capiz windows, the long dining table and the stories '
    'shared by the elders, which taught us why the house matters to Cebu.';

const String kSourceUrl =
    'https://www.nationalmuseum.gov.ph/';

const String kSourceMarker =
    '[HERITAGEBOT_SOURCE_V1]';

late HeritageBotTestBackend backend;

// =====================================================
// FIND REQUIRED FIELD
// =====================================================

Finder fieldWithLabel(String label) {
  return find.descendant(
    of: find.byType(app.SubmitCommunityStoryScreen),
    matching: find.byWidgetPredicate(
      (widget) =>
          widget is TextField &&
          widget.decoration?.labelText == label,
    ),
  );
}

// =====================================================
// FIND SUBMIT BUTTON
// =====================================================

Finder submitAction() {
  final screen = find.byType(
    app.SubmitCommunityStoryScreen,
  );

  final submitText = find.descendant(
    of: screen,
    matching: find.textContaining(
      RegExp(
        r'submit for review|submit|send for review',
        caseSensitive: false,
      ),
    ),
  );

  return find.ancestor(
    of: submitText,
    matching: find.byType(ElevatedButton),
  );
}

// =====================================================
// SCROLL TO SUBMIT BUTTON
// =====================================================

Future<Finder> locateSubmitButton(
  WidgetTester tester,
) async {
  final screen = find.byType(
    app.SubmitCommunityStoryScreen,
  );

  expect(screen, findsOneWidget);

  var button = submitAction();

  if (button.evaluate().isEmpty) {
    final scrollables = find.descendant(
      of: screen,
      matching: find.byType(Scrollable),
    );

    expect(
      scrollables,
      findsWidgets,
    );

    for (var attempt = 0; attempt < 25; attempt++) {
      button = submitAction();

      if (button.evaluate().isNotEmpty) {
        break;
      }

      await tester.drag(
        scrollables.first,
        const Offset(0, -200),
      );

      await tester.pump(
        const Duration(milliseconds: 100),
      );
    }
  }

  button = submitAction();

  expect(
    button,
    findsWidgets,
    reason:
        'CASE-048: Submit for Review '
        'button must be found.',
  );

  return button.first;
}

// =====================================================
// EXTRACT EMBEDDED SOURCE METADATA
// =====================================================

Map<String, dynamic>? extractSourceMetadata(
  String storedStory,
) {
  final markerIndex = storedStory.lastIndexOf(
    kSourceMarker,
  );

  if (markerIndex < 0) {
    return null;
  }

  final metadataText = storedStory
      .substring(markerIndex + kSourceMarker.length)
      .trim();

  try {
    final decoded = jsonDecode(metadataText);

    if (decoded is Map<String, dynamic>) {
      return decoded;
    }
  } catch (error) {
    print(
      'CASE-048 source metadata parsing error=$error',
    );
  }

  return null;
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
  });

  testWidgets(
    'CASE-048 - Submit complete valid story: '
    'story is saved as pending review',
    (WidgetTester tester) async {
      usePhoneSurface(tester);

      // -----------------------------------------------
      // STEP 1: VERIFY VALID INPUT DATA
      // -----------------------------------------------

      expect(
        kTitle.length,
        greaterThanOrEqualTo(5),
      );

      expect(
        kStory.length,
        greaterThanOrEqualTo(80),
      );

      expect(
        Uri.parse(kSourceUrl).scheme,
        'https',
      );

      final expectedPlace =
          officialHeritagePlaces.first;

      // -----------------------------------------------
      // STEP 2: SIGN IN CONTRIBUTOR
      // -----------------------------------------------

      await signInBeforeLaunch(
        kContributor,
      );

      // -----------------------------------------------
      // STEP 3: OPEN SUBMISSION FORM
      // -----------------------------------------------

      await openSubmitStoryScreen(tester);

      expect(
        find.byType(app.SubmitCommunityStoryScreen),
        findsOneWidget,
      );

      expect(
        storedSubmissions(backend),
        isEmpty,
      );

      // -----------------------------------------------
      // STEP 4: FIND ALL THREE REQUIRED FIELDS
      // -----------------------------------------------

      final titleField =
          fieldWithLabel('Story Title');

      final storyField =
          fieldWithLabel('Heritage Story');

      final sourceField =
          fieldWithLabel('Source URL (optional)');

      expect(titleField, findsOneWidget);
      expect(storyField, findsOneWidget);
      expect(sourceField, findsOneWidget);

      // -----------------------------------------------
      // STEP 5: ENTER STORY TITLE
      // -----------------------------------------------

      await tester.ensureVisible(titleField);

      await tester.enterText(
        titleField,
        kTitle,
      );

      await tester.pump();

      // -----------------------------------------------
      // STEP 6: ENTER HERITAGE STORY
      // -----------------------------------------------

      await tester.ensureVisible(storyField);

      await tester.enterText(
        storyField,
        kStory,
      );

      await tester.pump();

      // -----------------------------------------------
      // STEP 7: ENTER SOURCE URL
      // -----------------------------------------------

      await tester.ensureVisible(sourceField);

      await tester.enterText(
        sourceField,
        kSourceUrl,
      );

      await tester.pump();

      FocusManager.instance.primaryFocus?.unfocus();

      await tester.pump();

      print(
        'CASE-048 required fields filled=true',
      );

      // -----------------------------------------------
      // STEP 8: FIND ACTUAL SUBMIT BUTTON
      // -----------------------------------------------

      final submitButton =
          await locateSubmitButton(tester);

      await tester.ensureVisible(
        submitButton,
      );

      await tester.pump();

      print(
        'CASE-048 submit button found=true',
      );

      // -----------------------------------------------
      // STEP 9: SUBMIT STORY
      // -----------------------------------------------

      await tapVisible(
        tester,
        submitButton,
      );

      await tester.pump();

      // -----------------------------------------------
      // STEP 10: WAIT FOR FIRESTORE RECORD
      // -----------------------------------------------

      for (var attempt = 0; attempt < 30; attempt++) {
        if (storedSubmissions(backend).isNotEmpty) {
          break;
        }

        await tester.pump(
          const Duration(milliseconds: 200),
        );
      }

      final stored =
          storedSubmissions(backend);

      final doc = stored.length == 1
          ? stored.values.single
          : null;

      print(
        'CASE-048 stored submissions=$stored',
      );

      // -----------------------------------------------
      // STEP 11: READ SAVED STORY
      // -----------------------------------------------

      final storedStory =
          doc?['story']?.toString() ?? '';

      final markerIndex = storedStory.lastIndexOf(
        kSourceMarker,
      );

      final originalStory = markerIndex >= 0
          ? storedStory.substring(0, markerIndex).trim()
          : storedStory.trim();

      final sourceMetadata =
          extractSourceMetadata(storedStory);

      // -----------------------------------------------
      // STEP 12: VERIFY SUBMISSION DATA
      // -----------------------------------------------

      final correctTitle =
          doc?['title'] == kTitle;

      final correctStory =
          originalStory == kStory;

      final correctContributor =
          doc?['contributorId'] ==
              kContributor.uid;

      final correctHeritageSite =
          doc?['heritagePlaceId'] ==
              expectedPlace.id;

      final submissionCreated =
          doc != null &&
          correctTitle &&
          correctStory &&
          correctContributor &&
          correctHeritageSite;

      // -----------------------------------------------
      // STEP 13: VERIFY SOURCE METADATA
      // -----------------------------------------------

      final sourceUrlSaved =
          sourceMetadata != null &&
          sourceMetadata['url'] == kSourceUrl;

      final sourceTitleSaved =
          sourceMetadata != null &&
          (sourceMetadata['title']?.toString() ?? '')
              .trim()
              .isNotEmpty;

      final sourceMetadataValid =
          markerIndex >= 0 &&
          sourceUrlSaved &&
          sourceTitleSaved;

      // -----------------------------------------------
      // STEP 14: VERIFY REVIEW STATUS
      // -----------------------------------------------

      final reviewStatus =
          doc?['status'];

      // -----------------------------------------------
      // STEP 15: VERIFY CONTRIBUTOR DASHBOARD
      // -----------------------------------------------

      bool dashboardShowsStory = false;

      for (var attempt = 0; attempt < 20; attempt++) {
        dashboardShowsStory = find
            .descendant(
              of: find.byType(
                app.ContributorDashboardScreen,
              ),
              matching: find.text(kTitle),
            )
            .evaluate()
            .isNotEmpty;

        if (dashboardShowsStory) {
          break;
        }

        await tester.pump(
          const Duration(milliseconds: 200),
        );
      }

      // -----------------------------------------------
      // STEP 16: COLLECT OBSERVED RESULTS
      // -----------------------------------------------

      final observed = <String, Object?>{
        'submissionCreated':
            submissionCreated,
        'correctTitle':
            correctTitle,
        'correctStory':
            correctStory,
        'correctContributor':
            correctContributor,
        'correctHeritageSite':
            correctHeritageSite,
        'reviewStatus':
            reviewStatus,
        'sourceUrlSaved':
            sourceUrlSaved,
        'sourceMetadataValid':
            sourceMetadataValid,
        'dashboardShowsStory':
            dashboardShowsStory,
      };

      print(
        'CASE-048 observed=$observed',
      );

      print(
        'CASE-048 originalStory=$originalStory',
      );

      print(
        'CASE-048 embeddedSource=$sourceMetadata',
      );

      printOnFailure(
        'CASE-048 diagnostics:\n'
        'observed=$observed\n'
        'stored=$stored\n'
        'embeddedSource=$sourceMetadata',
      );

      // ===============================================
      // STEP 17: FINAL ASSERTIONS
      // ===============================================

      expect(
        submissionCreated,
        isTrue,
        reason:
            'CASE-048: Story must be saved '
            'with the correct title, original '
            'text, contributor and heritage site.',
      );

      expect(
        reviewStatus,
        equals(
          CommunitySubmissionStatus.pending,
        ),
        reason:
            'CASE-048: New story must '
            'have pending review status.',
      );

      expect(
        sourceMetadataValid,
        isTrue,
        reason:
            'CASE-048: Required source URL '
            'must be saved in the application '
            'embedded source metadata format.',
      );

      expect(
        dashboardShowsStory,
        isTrue,
        reason:
            'CASE-048: Submitted story '
            'must appear on the contributor dashboard.',
      );

      // -----------------------------------------------
      // STEP 18: CLEANUP
      // -----------------------------------------------

      await unmountApp(tester);
    },
  );
}
