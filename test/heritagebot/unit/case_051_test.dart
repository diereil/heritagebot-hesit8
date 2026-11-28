
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:heritagebot/main.dart' as app;
import 'package:heritagebot/models/heritage_place.dart';
import 'package:heritagebot/models/community_submission.dart';

import '../support/contributor_flow.dart';
import '../support/heritagebot_fixtures.dart';
import '../support/story_submission_flow.dart';

// =====================================================
// HERITAGEBOT - TEST CASE 051
// =====================================================
//
// Proponent: James Stephen O. Ramos
// Module: Community Contributor Management
// Unit: Submit Heritage Story
//
// Description:
// Select heritage site for story.
//
// Expected Result:
// Associate story with selected site.
//
// Test scenario:
// Default site: Casa Gorordo Museum
// Selected site: Fort San Pedro
//
// The test verifies that the contributor's
// selected site is saved in Firestore.
//
// No production lib/ modifications.
// Fake Firebase only.
//
// =====================================================

const FakeAuthAccount kContributor = FakeAuthAccount(
  uid: 'case051-contributor-uid',
  email: 'case051.contributor@heritagebot.test',
  password: 'Case051Pass!',
  displayName: 'James Contributor',
);

const String kTitle =
    'Cannons Facing the Strait at Fort San Pedro';

const String kStory =
    'My lolo was a guard near Fort San Pedro after the war. He told us how '
    'the old stone walls sheltered families during air raids and how the '
    'triangular bastions once watched every ship entering the port of Cebu.';

const String kSourceUrl =
    'https://www.nationalmuseum.gov.ph/';

late HeritageBotTestBackend backend;

// =====================================================
// FIND FORM FIELD BY LABEL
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
// FIND ACTUAL SUBMIT BUTTON
// =====================================================

Finder submitButtonFinder() {
  final screen = find.byType(
    app.SubmitCommunityStoryScreen,
  );

  final submitLabel = find.descendant(
    of: screen,
    matching: find.text('Submit for Review'),
  );

  return find.ancestor(
    of: submitLabel,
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

  expect(
    screen,
    findsOneWidget,
  );

  var button = submitButtonFinder();

  if (button.evaluate().isEmpty) {
    final scrollables = find.descendant(
      of: screen,
      matching: find.byType(Scrollable),
    );

    expect(
      scrollables,
      findsWidgets,
      reason:
          'CASE-051: The submission form '
          'must contain scrollable content.',
    );

    for (var attempt = 0; attempt < 25; attempt++) {
      button = submitButtonFinder();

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

  button = submitButtonFinder();

  expect(
    button,
    findsOneWidget,
    reason:
        'CASE-051: Submit for Review '
        'button must be found.',
  );

  return button;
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
      accounts: [kContributor],
    );
  });

  // ---------------------------------------------------
  // SETUP
  // ---------------------------------------------------

  setUp(() async {
    await backend.reset();

    seedContributor(
      backend,
      kContributor,
    );
  });

  // ===================================================
  // CASE-051
  // ===================================================

  testWidgets(
    'CASE-051 - Select heritage site for story',
    (WidgetTester tester) async {
      usePhoneSurface(tester);

      // -----------------------------------------------
      // STEP 1: IDENTIFY HERITAGE SITES
      // -----------------------------------------------

      final defaultPlace =
          officialHeritagePlaces.first;

      final selectedPlace =
          bundledSite('fort_san_pedro');

      expect(
        officialHeritagePlaces.map((p) => p.id),
        contains(selectedPlace.id),
        reason:
            'CASE-051: Fort San Pedro '
            'must be available for selection.',
      );

      expect(
        selectedPlace.id,
        isNot(defaultPlace.id),
        reason:
            'CASE-051: The selected site '
            'must differ from the default.',
      );

      print(
        'CASE-051 default site=${defaultPlace.name}',
      );

      print(
        'CASE-051 selected site=${selectedPlace.name}',
      );

      // -----------------------------------------------
      // STEP 2: VERIFY VALID INPUT DATA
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

      // -----------------------------------------------
      // STEP 3: SIGN IN CONTRIBUTOR
      // -----------------------------------------------

      await signInBeforeLaunch(
        kContributor,
      );

      // -----------------------------------------------
      // STEP 4: OPEN SUBMIT STORY SCREEN
      // -----------------------------------------------

      await openSubmitStoryScreen(tester);

      final form = find.byType(
        app.SubmitCommunityStoryScreen,
      );

      expect(
        form,
        findsOneWidget,
      );

      expect(
        storedSubmissions(backend),
        isEmpty,
      );

      // -----------------------------------------------
      // STEP 5: SELECT FORT SAN PEDRO
      // -----------------------------------------------

      // Use the working heritage-place dropdown
      // helper from contributor_flow.dart.

      await chooseHeritagePlace(
        tester,
        screen: app.SubmitCommunityStoryScreen,
        placeName: selectedPlace.name,
      );

      await tester.pump();

      print(
        'CASE-051 selected heritage site='
        '${selectedPlace.name}',
      );

      // -----------------------------------------------
      // STEP 6: LOCATE ALL REQUIRED FIELDS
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
      // STEP 7: ENTER STORY TITLE
      // -----------------------------------------------

      await tester.ensureVisible(titleField);

      await tester.enterText(
        titleField,
        kTitle,
      );

      await tester.pump();

      // -----------------------------------------------
      // STEP 8: ENTER STORY BODY
      // -----------------------------------------------

      await tester.ensureVisible(storyField);

      await tester.enterText(
        storyField,
        kStory,
      );

      await tester.pump();

      // -----------------------------------------------
      // STEP 9: ENTER REQUIRED SOURCE URL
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
        'CASE-051 all required fields filled=true',
      );

      // -----------------------------------------------
      // STEP 10: FIND SUBMIT FOR REVIEW BUTTON
      // -----------------------------------------------

      final submitButton =
          await locateSubmitButton(tester);

      await tester.ensureVisible(submitButton);

      await tester.pump();

      print(
        'CASE-051 submit button found=true',
      );

      // -----------------------------------------------
      // STEP 11: SUBMIT STORY
      // -----------------------------------------------

      await tapVisible(
        tester,
        submitButton,
      );

      await tester.pump();

      // -----------------------------------------------
      // STEP 12: WAIT FOR FIRESTORE SUBMISSION
      // -----------------------------------------------

      for (var attempt = 0; attempt < 30; attempt++) {
        if (storedSubmissions(backend).isNotEmpty) {
          break;
        }

        await tester.pump(
          const Duration(milliseconds: 200),
        );
      }

      // -----------------------------------------------
      // STEP 13: READ STORED SUBMISSION
      // -----------------------------------------------

      final stored =
          storedSubmissions(backend);

      final doc = stored.length == 1
          ? stored.values.single
          : null;

      print(
        'CASE-051 stored submissions=$stored',
      );

      // -----------------------------------------------
      // STEP 14: VERIFY STORY AND CONTRIBUTOR
      // -----------------------------------------------

      final correctTitle =
          doc?['title'] == kTitle;

      final correctContributor =
          doc?['contributorId'] ==
              kContributor.uid;

      // CASE-048 confirmed that source metadata
      // is appended to the story field.
      final storedStory =
          doc?['story']?.toString() ?? '';

      final correctStory =
          storedStory.startsWith(kStory) &&
          storedStory.contains(kSourceUrl);

      // -----------------------------------------------
      // STEP 15: VERIFY SITE ASSOCIATION
      // -----------------------------------------------

      final storedSiteId =
          doc?['heritagePlaceId']?.toString() ?? '';

      final storedSiteName =
          doc?['heritagePlaceName']?.toString() ?? '';

      final siteAssociationSaved =
          doc != null &&
          correctTitle &&
          correctContributor &&
          correctStory &&
          storedSiteId.isNotEmpty &&
          storedSiteName.isNotEmpty;

      // The selected site must be Fort San Pedro,
      // NOT the default Casa Gorordo Museum.

      final correctSiteLinked =
          doc != null &&
          storedSiteId == selectedPlace.id &&
          storedSiteName == selectedPlace.name &&
          storedSiteId != defaultPlace.id;

      // -----------------------------------------------
      // STEP 16: VERIFY REVIEW STATUS
      // -----------------------------------------------

      final reviewStatus =
          doc?['status'];

      // -----------------------------------------------
      // STEP 17: VERIFY CONTRIBUTOR DASHBOARD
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
      // STEP 18: COLLECT OBSERVED RESULTS
      // -----------------------------------------------

      final observed = <String, Object?>{
        'siteAssociationSaved':
            siteAssociationSaved,
        'correctSiteLinked':
            correctSiteLinked,
        'correctTitle':
            correctTitle,
        'correctContributor':
            correctContributor,
        'correctStory':
            correctStory,
        'reviewStatus':
            reviewStatus,
        'dashboardShowsStory':
            dashboardShowsStory,
      };

      print(
        'CASE-051 observed=$observed',
      );

      print(
        'CASE-051 defaultSite=${defaultPlace.id}',
      );

      print(
        'CASE-051 selectedSite=${selectedPlace.id}',
      );

      print(
        'CASE-051 storedSite=$storedSiteId',
      );

      printOnFailure(
        'CASE-051 diagnostics:\n'
        'observed=$observed\n'
        'defaultPlace=${defaultPlace.id}\n'
        'selectedPlace=${selectedPlace.id}\n'
        'storedSiteId=$storedSiteId\n'
        'storedSiteName=$storedSiteName\n'
        'storedSubmissions=$stored',
      );

      // ===============================================
      // STEP 19: FINAL ASSERTIONS
      // ===============================================

      expect(
        siteAssociationSaved,
        isTrue,
        reason:
            'CASE-051: Submitted story '
            'must contain a valid heritage '
            'site association.',
      );

      expect(
        correctSiteLinked,
        isTrue,
        reason:
            'CASE-051: The saved story '
            'must be associated with '
            'Fort San Pedro rather than '
            'the default Casa Gorordo Museum.',
      );

      expect(
        reviewStatus,
        equals(
          CommunitySubmissionStatus.pending,
        ),
        reason:
            'CASE-051: New submissions '
            'must be pending review.',
      );

      expect(
        dashboardShowsStory,
        isTrue,
        reason:
            'CASE-051: The submitted story '
            'must appear on the contributor dashboard.',
      );

      // -----------------------------------------------
      // STEP 20: CLEANUP
      // -----------------------------------------------

      await unmountApp(tester);
    },
  );
}
