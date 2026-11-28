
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

// HERITAGEBOT - INTEGRATION TEST INT-023
//
// Proponent: James Stephen O. Ramos
// Module: Community Story Management
// Unit: Edit Pending Story
//
// Expected:
// 1. storyEdited = true
// 2. updatedStoryPersisted = true
//
// FIX: Check the story text and source metadata
// separately because HeritageBot stores both
// inside the story field.
//
// Real UI and production services.
// Fake Firebase only.
// No production lib/ modifications.

const account = FakeAuthAccount(
  uid: 'int023-contributor',
  email: 'int023.contributor@heritagebot.test',
  password: 'Int023TestPassword!',
  displayName: 'INT-023 Contributor',
  emailVerified: true,
);

const submissionId = 'int023-pending-story';

const oldTitle = 'INT-023 Original Heritage Story';

const updatedTitle =
    'INT-023 Updated Fort San Pedro Story';

const oldStory =
    'I visited Fort San Pedro in Cebu City '
    'and explored the historical surroundings. '
    'This experience helped me understand why '
    'heritage preservation is important.';

const updatedStory =
    'I returned to Fort San Pedro in Cebu City '
    'and observed its historic walls and surrounding '
    'areas. This updated contribution describes my '
    'experience and explains why protecting Cebu '
    'cultural landmarks matters to our community.';

const sourceUrl =
    'https://en.wikipedia.org/wiki/Fort_San_Pedro';

late HeritageBotTestBackend backend;

// Find an actual TextField by its label.
Finder findField(Finder parent, String label) {
  return find.descendant(
    of: parent,
    matching: find.byWidgetPredicate(
      (widget) =>
          widget is TextField &&
          widget.decoration?.labelText == label,
    ),
  );
}

// Let asynchronous UI operations finish.
Future<void> pumpStep(
  WidgetTester tester, [
  int milliseconds = 200,
]) async {
  await tester.pump();
  await tester.pump(
    Duration(milliseconds: milliseconds),
  );
}

// Verify HeritageBot's real stored story format.
bool matchesUpdatedStory(Object? value) {
  if (value is! String) {
    return false;
  }

  return value.startsWith(updatedStory) &&
      value.contains('[HERITAGEBOT_SOURCE_V1]') &&
      value.contains(sourceUrl);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    backend = await HeritageBotTestBackend.install(
      accounts: [account],
    );
  });

  setUp(() async {
    await backend.reset();

    seedRegisteredSites(
      backend,
      [bundledSite('fort_san_pedro')],
    );

    await HeritageSiteService().refreshRuntimeSites();
  });

  testWidgets(
    'INT-023 - Edit pending story',
    (WidgetTester tester) async {
      usePhoneSurface(tester);

      // 1. Authenticate contributor.
      await signInBeforeLaunch(account);

      final firebaseUser =
          FirebaseAuth.instance.currentUser;

      expect(firebaseUser, isNotNull);
      expect(firebaseUser!.uid, account.uid);

      // 2. Save the contributor profile.
      await UserService().savePublicProfile(
        firebaseUser: firebaseUser,
        fullName: 'INT-023 Contributor',
        role: UserRoles.communityContributor,
        preferredLanguage: 'en',
      );

      final profile = await UserService()
          .getUserProfile(account.uid);

      expect(
        profile?.role,
        UserRoles.communityContributor,
      );

      // 3. Verify heritage site.
      final sites =
          await HeritageSiteService().getAllSites();

      expect(
        sites.any(
          (site) =>
              site.id == 'fort_san_pedro' &&
              site.isActive &&
              site.isOfficial,
        ),
        isTrue,
      );

      // 4. Create a pending story through
      // the real production submission service.
      final service = CommunitySubmissionService();

      final original = await service.submitStory(
        submissionId: submissionId,
        contributorName: 'INT-023 Contributor',
        heritagePlaceId: 'fort_san_pedro',
        heritagePlaceName: 'Fort San Pedro',
        title: oldTitle,
        story: oldStory,
        imageUrls: const [],
        videoUrls: const [],
      );

      expect(
        original.status,
        CommunitySubmissionStatus.pending,
      );

      expect(original.contributorId, account.uid);

      // 5. Open real contributor dashboard.
      await tester.pumpWidget(
        testAppShell(
          home: app.ContributorDashboardScreen(),
        ),
      );

      await pumpStep(tester, 400);

      expect(find.text(oldTitle), findsOneWidget);

      // 6. Open the actual Edit form.
      final editButton = find.text('Edit');

      expect(editButton, findsOneWidget);

      await tester.ensureVisible(editButton);
      await tester.tap(editButton);

      await pumpStep(tester, 400);

      final form =
          find.byType(app.EditCommunityStoryScreen);

      expect(form, findsOneWidget);

      // 7. Verify the original site is selected.
      final placeDropdown = find.descendant(
        of: form,
        matching: find.byType(
          DropdownButtonFormField<String>,
        ),
      );

      expect(placeDropdown, findsOneWidget);

      final dropdown =
          tester.widget<DropdownButtonFormField<String>>(
        placeDropdown,
      );

      expect(
        dropdown.initialValue,
        'fort_san_pedro',
      );

      // 8. Find the actual story fields.
      final titleField =
          findField(form, 'Story Title');

      final storyField =
          findField(form, 'Heritage Story');

      expect(titleField, findsOneWidget);
      expect(storyField, findsOneWidget);

      // 9. Enter updated information.
      await tester.enterText(
        titleField,
        updatedTitle,
      );

      await tester.enterText(
        storyField,
        updatedStory,
      );

      // 10. Enter the required source URL.
      final sourceField =
          findField(form, 'Source URL (optional)');

      expect(
        sourceField,
        findsOneWidget,
        reason:
            'INT-023: The current HeritageBot '
            'form requires a source URL.',
      );

      await tester.enterText(
        sourceField,
        sourceUrl,
      );

      await pumpStep(tester);

      // 11. Verify entered values.
      expect(
        tester.widget<TextField>(titleField)
            .controller?.text,
        updatedTitle,
      );

      expect(
        tester.widget<TextField>(storyField)
            .controller?.text,
        updatedStory,
      );

      expect(
        tester.widget<TextField>(sourceField)
            .controller?.text,
        sourceUrl,
      );

      // 12. Dismiss keyboard.
      FocusManager.instance.primaryFocus?.unfocus();

      await pumpStep(tester);

      // 13. Scroll to the actual Save Changes button.
      final saveButton = find.text('Save Changes');

      final formScroll = find.descendant(
        of: form,
        matching: find.byType(Scrollable),
      ).first;

      await tester.scrollUntilVisible(
        saveButton,
        200,
        scrollable: formScroll,
        maxScrolls: 50,
      );

      await pumpStep(tester);

      expect(saveButton, findsOneWidget);

      final elevatedFinder = find.ancestor(
        of: saveButton,
        matching: find.byType(ElevatedButton),
      );

      expect(elevatedFinder, findsOneWidget);

      expect(
        tester.widget<ElevatedButton>(
          elevatedFinder,
        ).onPressed,
        isNotNull,
      );

      // 14. Save through the real UI.
      await tester.ensureVisible(saveButton);
      await tester.tap(saveButton);

      await pumpStep(tester, 300);

      // 15. Wait for the real Firestore update.
      // Do not manually change the record here.
      Map<String, dynamic>? stored;
      bool storyEdited = false;

      for (var attempt = 0;
          attempt < 25;
          attempt++) {
        await pumpStep(tester, 200);

        final doc = await FirebaseFirestore.instance
            .collection('community_submissions')
            .doc(submissionId)
            .get();

        stored = doc.data();

        storyEdited =
            doc.exists &&
            stored?['title'] == updatedTitle &&
            stored?['title'] != oldTitle &&
            matchesUpdatedStory(stored?['story']);

        if (storyEdited) {
          break;
        }
      }

      // 16. Reload the updated contribution
      // through the real service.
      final submissions =
          await service.getMySubmissions();

      final matching = submissions
          .where((item) => item.id == submissionId)
          .toList();

      expect(
        matching,
        hasLength(1),
        reason:
            'INT-023: Updated contribution must '
            'remain in the contributor database.',
      );

      final CommunitySubmission updated =
          matching.single;

      // 17. Check persisted story and source metadata.
      final updatedStoryPersisted =
          updated.title == updatedTitle &&
          matchesUpdatedStory(updated.story) &&
          updated.status ==
              CommunitySubmissionStatus.pending &&
          updated.contributorId == account.uid &&
          updated.heritagePlaceId ==
              'fort_san_pedro';

      // 18. Record observed results.
      final observed = <String, bool>{
        'storyEdited': storyEdited,
        'updatedStoryPersisted':
            updatedStoryPersisted,
      };

      print('INT-023 observed=$observed');
      print('INT-023 Stored=$stored');

      // 19. Final assertions.
      expect(
        observed['storyEdited'],
        equals(true),
        reason:
            'INT-023: Updated title, story text, '
            'and source metadata must be saved.',
      );

      expect(
        observed['updatedStoryPersisted'],
        equals(true),
        reason:
            'INT-023: Updated story must retain '
            'its contributor, heritage site, '
            'and pending status.',
      );

      await unmountApp(tester);
    },
  );
}
