
// HERITAGEBOT - INTEGRATION TEST INT-021
//
// Proponent: James Stephen O. Ramos
// Module: Contributor Profile + Community Story Database
// Unit: Submit Heritage Story
//
// Expected:
// 1. submissionStored = true
// 2. submissionStatus = pending
//
// Real contributor UI and production services.
// Fake Firebase only.
// No production lib/ changes.

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:heritagebot/main.dart' as app;
import 'package:heritagebot/models/community_submission.dart';
import 'package:heritagebot/models/user_profile.dart';
import 'package:heritagebot/services/community_submission_service.dart';
import 'package:heritagebot/services/heritage_site_service.dart';
import 'package:heritagebot/services/user_service.dart';

import '../support/admin_operations_flow.dart';

// --------------------------------------------------
// TEST ACCOUNT
// --------------------------------------------------

const account = FakeAuthAccount(
  uid: 'int021-contributor',
  email: 'int021.contributor@heritagebot.test',
  password: 'Int021TestPassword!',
  displayName: 'INT-021 Contributor',
  emailVerified: true,
);

// --------------------------------------------------
// TEST DATA
// --------------------------------------------------

const String siteId = 'fort_san_pedro';

const String storyTitle =
    'INT-021 Fort San Pedro Heritage Experience';

const String storyText =
    'During my visit to Fort San Pedro in Cebu City, '
    'I explored the historic surroundings and observed '
    'the old walls. The experience helped me appreciate '
    'Cebu heritage and the importance of preservation.';

const String sourceUrl =
    'https://en.wikipedia.org/wiki/Fort_San_Pedro';

late HeritageBotTestBackend backend;

// --------------------------------------------------
// HELPERS
// --------------------------------------------------

Finder findField(
  Finder parent,
  String label,
) {
  return find.descendant(
    of: parent,
    matching: find.byWidgetPredicate(
      (widget) =>
          widget is TextField &&
          widget.decoration?.labelText == label,
    ),
  );
}

Future<void> pumpStep(
  WidgetTester tester, [
  int milliseconds = 200,
]) async {
  await tester.pump();

  await tester.pump(
    Duration(milliseconds: milliseconds),
  );
}

// Validate the story saved by HeritageBot,
// including the supporting source metadata.

bool matchesSavedStory(Object? value) {
  if (value is! String) {
    return false;
  }

  return value.startsWith(storyText) &&
      value.contains('[HERITAGEBOT_SOURCE_V1]') &&
      value.contains(sourceUrl);
}

void printScreenMessages(
  WidgetTester tester,
) {
  final messages = tester
      .widgetList<Text>(
        find.byType(
          Text,
          skipOffstage: false,
        ),
      )
      .map((widget) => widget.data ?? '')
      .where((text) => text.trim().isNotEmpty)
      .toSet();

  print('INT-021: Visible screen messages:');

  for (final message in messages) {
    print('  $message');
  }
}

// --------------------------------------------------
// MAIN TEST
// --------------------------------------------------

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    backend = await HeritageBotTestBackend.install(
      accounts: [account],
    );
  });

  setUp(() async {
    await backend.reset();

    // Register official heritage site.
    seedRegisteredSites(
      backend,
      [bundledSite(siteId)],
    );

    // Refresh the real site directory.
    await HeritageSiteService()
        .refreshRuntimeSites();
  });

  testWidgets(
    'INT-021 - Submit heritage story',
    (WidgetTester tester) async {
      usePhoneSurface(tester);

      // --------------------------------------------
      // STEP 1: Authenticate contributor.
      // --------------------------------------------

      await signInBeforeLaunch(account);

      final firebaseUser =
          FirebaseAuth.instance.currentUser;

      expect(firebaseUser, isNotNull);

      expect(
        firebaseUser!.uid,
        account.uid,
      );

      // --------------------------------------------
      // STEP 2: Create contributor profile.
      // --------------------------------------------

      await UserService().savePublicProfile(
        firebaseUser: firebaseUser,
        fullName: 'INT-021 Contributor',
        role: UserRoles.communityContributor,
        preferredLanguage: 'en',
      );

      final profile = await UserService()
          .getUserProfile(account.uid);

      expect(
        profile?.role,
        UserRoles.communityContributor,
      );

      // --------------------------------------------
      // STEP 3: Verify registered heritage site.
      // --------------------------------------------

      final sites =
          await HeritageSiteService().getAllSites();

      expect(
        sites.any(
          (site) =>
              site.id == siteId &&
              site.isActive &&
              site.isOfficial,
        ),
        isTrue,
        reason:
            'INT-021: Fort San Pedro must '
            'be registered and active.',
      );

      // --------------------------------------------
      // STEP 4: Open contributor dashboard.
      // --------------------------------------------

      await tester.pumpWidget(
        testAppShell(
          home: app.ContributorDashboardScreen(),
        ),
      );

      await pumpStep(tester, 400);

      expect(
        find.byType(app.ContributorDashboardScreen),
        findsOneWidget,
      );

      // --------------------------------------------
      // STEP 5: Open submission screen.
      // --------------------------------------------

      final submitStoryButton =
          find.text('Submit Story');

      expect(
        submitStoryButton,
        findsOneWidget,
      );

      await tester.tap(submitStoryButton);

      await pumpStep(tester, 400);

      final form =
          find.byType(app.SubmitCommunityStoryScreen);

      expect(
        form,
        findsOneWidget,
        reason:
            'INT-021: Real submission '
            'screen must open.',
      );

      // --------------------------------------------
      // STEP 6: Verify selected heritage site.
      // --------------------------------------------

      final siteDropdown = find.descendant(
        of: form,
        matching: find.byType(
          DropdownButtonFormField<String>,
        ),
      );

      expect(
        siteDropdown,
        findsOneWidget,
      );

      final dropdown =
          tester.widget<DropdownButtonFormField<String>>(
        siteDropdown,
      );

      expect(
        dropdown.initialValue,
        siteId,
        reason:
            'INT-021: Fort San Pedro must '
            'be selected.',
      );

      // --------------------------------------------
      // STEP 7: Find real form fields.
      // --------------------------------------------

      final titleField =
          findField(form, 'Story Title');

      final storyField =
          findField(form, 'Heritage Story');

      final sourceField =
          findField(form, 'Source URL (optional)');

      expect(titleField, findsOneWidget);
      expect(storyField, findsOneWidget);

      expect(
        sourceField,
        findsOneWidget,
        reason:
            'INT-021: A supporting source URL '
            'is required by this HeritageBot form.',
      );

      // --------------------------------------------
      // STEP 8: Enter valid submission data.
      // --------------------------------------------

      await tester.enterText(
        titleField,
        storyTitle,
      );

      await tester.enterText(
        storyField,
        storyText,
      );

      await tester.enterText(
        sourceField,
        sourceUrl,
      );

      await pumpStep(tester);

      // --------------------------------------------
      // STEP 9: Verify entered information.
      // --------------------------------------------

      expect(
        tester.widget<TextField>(titleField)
            .controller?.text,
        storyTitle,
      );

      expect(
        tester.widget<TextField>(storyField)
            .controller?.text,
        storyText,
      );

      expect(
        tester.widget<TextField>(sourceField)
            .controller?.text,
        sourceUrl,
      );

      expect(
        storyText.length >= 80,
        isTrue,
      );

      // --------------------------------------------
      // STEP 10: Dismiss keyboard.
      // --------------------------------------------

      FocusManager.instance.primaryFocus?.unfocus();

      await pumpStep(tester);

      // --------------------------------------------
      // STEP 11: Scroll to real Submit button.
      // --------------------------------------------

      final submitButton =
          find.text('Submit for Review');

      final formScroll = find.descendant(
        of: form,
        matching: find.byType(Scrollable),
      ).first;

      await tester.scrollUntilVisible(
        submitButton,
        200,
        scrollable: formScroll,
        maxScrolls: 50,
      );

      await pumpStep(tester);

      expect(
        submitButton,
        findsOneWidget,
      );

      final elevatedFinder = find.ancestor(
        of: submitButton,
        matching: find.byType(ElevatedButton),
      );

      expect(
        elevatedFinder,
        findsOneWidget,
      );

      expect(
        tester.widget<ElevatedButton>(
          elevatedFinder,
        ).onPressed,
        isNotNull,
        reason:
            'INT-021: Submission button '
            'must be enabled.',
      );

      // --------------------------------------------
      // STEP 12: Submit using the real UI.
      // --------------------------------------------

      await tester.ensureVisible(submitButton);

      await tester.tap(submitButton);

      await pumpStep(tester, 300);

      // --------------------------------------------
      // STEP 13: Wait for actual Firestore save.
      //
      // No manual insertion or fake result.
      // --------------------------------------------

      final service =
          CommunitySubmissionService();

      List<CommunitySubmission> matching = [];

      for (var attempt = 0;
          attempt < 25;
          attempt++) {
        await pumpStep(tester, 200);

        final submissions =
            await service.getMySubmissions();

        matching = submissions
            .where(
              (item) =>
                  item.title == storyTitle,
            )
            .toList();

        if (matching.isNotEmpty) {
          break;
        }
      }

      // --------------------------------------------
      // STEP 14: Diagnose any real save failure.
      // --------------------------------------------

      if (matching.isEmpty) {
        printScreenMessages(tester);

        final allDocs =
            await FirebaseFirestore.instance
                .collection('community_submissions')
                .get();

        print(
          'INT-021 Firestore records='
          '${allDocs.docs.length}',
        );

        for (final doc in allDocs.docs) {
          print(
            'INT-021 Stored document: '
            '${doc.id} => ${doc.data()}',
          );
        }

        print(
          'INT-021 Form still open='
          '${form.evaluate().isNotEmpty}',
        );
      }

      // --------------------------------------------
      // STEP 15: Verify one submission exists.
      // --------------------------------------------

      expect(
        matching,
        hasLength(1),
        reason:
            'INT-021: A submitted heritage story '
            'must exist in the real submission database.',
      );

      final submission = matching.single;

      // --------------------------------------------
      // STEP 16: Read actual Firestore document.
      // --------------------------------------------

      final doc =
          await FirebaseFirestore.instance
              .collection('community_submissions')
              .doc(submission.id)
              .get();

      final stored = doc.data();

      // --------------------------------------------
      // STEP 17: Verify title, text and source.
      // --------------------------------------------

      final submissionStored =
          doc.exists &&
          stored?['contributorId'] == account.uid &&
          stored?['heritagePlaceId'] == siteId &&
          stored?['title'] == storyTitle &&
          matchesSavedStory(stored?['story']);

      // --------------------------------------------
      // STEP 18: Verify pending status.
      // --------------------------------------------

      final submissionStatus =
          submission.status;

      final sourcePersisted =
          matchesSavedStory(submission.story);

      // --------------------------------------------
      // STEP 19: Actual observations.
      // --------------------------------------------

      final observed = <String, Object?>{
        'submissionStored': submissionStored,
        'submissionStatus': submissionStatus,
        'sourcePersisted': sourcePersisted,
      };

      print('INT-021 observed=$observed');

      print('INT-021 Stored=$stored');

      // --------------------------------------------
      // STEP 20: Final assertions.
      // --------------------------------------------

      expect(
        observed['submissionStored'],
        equals(true),
        reason:
            'INT-021: Heritage story and its '
            'source metadata must persist '
            'in Firestore.',
      );

      expect(
        observed['submissionStatus'],
        CommunitySubmissionStatus.pending,
        reason:
            'INT-021: New community story must '
            'remain pending administrator review.',
      );

      expect(
        observed['sourcePersisted'],
        equals(true),
        reason:
            'INT-021: Supporting source URL '
            'must be saved with the story.',
      );

      await unmountApp(tester);
    },
  );
}
