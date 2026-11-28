
// HERITAGEBOT - TEST CASE 053
// Proponent: James Stephen O. Ramos
// Module: Community Contributor Management
// Unit: Upload Photos and Videos
// Description: Upload supported video.
// Expected: Attach video to submission.
//
// TEST TYPE: Flutter widget test.
// No physical device, live Firebase, or live Cloudinary.
//
// Production application code remains unchanged.

// ignore_for_file: depend_on_referenced_packages

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker_platform_interface/image_picker_platform_interface.dart';

import 'package:heritagebot/main.dart' as app;
import 'package:heritagebot/models/heritage_place.dart';

import '../support/contributor_flow.dart';
import '../support/fake_media_platforms.dart';
import '../support/heritagebot_fixtures.dart';
import '../support/story_submission_flow.dart';

const FakeAuthAccount kContributor = FakeAuthAccount(
  uid: 'case053-contributor-uid',
  email: 'case053.contributor@heritagebot.test',
  password: 'Case053Pass!',
  displayName: 'James Contributor',
);

const String kVideoName = 'sinulog_procession.mp4';

const String kTitle =
    'Sinulog Procession Passing the Museum';

const String kStory =
    'This short video shows the Sinulog procession '
    'passing in front of the old house. My aunt '
    'explains how the devotees dance two steps '
    'forward and one step back, a prayer movement '
    'older than the festival itself.';

// Official Cebu Provincial Tourism reference.
// Added to satisfy the source URL requirement.
const String kSourceUrl =
    'https://tourism.cebu.gov.ph/festivals/';

late HeritageBotTestBackend backend;
late FakeImagePickerPlatform gallery;
late FakeGalleryFolder phoneStorage;

final FakeCloudinary cloudinary = FakeCloudinary();

void main() {
  setUpAll(() async {
    backend = await HeritageBotTestBackend.install(
      accounts: [kContributor],
    );

    gallery = FakeImagePickerPlatform();
    ImagePickerPlatform.instance = gallery;

    phoneStorage = FakeGalleryFolder.create('case053');
  });

  tearDownAll(() => phoneStorage.delete());

  setUp(() async {
    await backend.reset();

    gallery.clear();
    cloudinary.clear();

    seedContributor(backend, kContributor);
  });

  group('', () {
    testWidgets(
      'CASE-053 - Upload supported video',
      (WidgetTester tester) async {
        await http.runWithClient(() async {
          usePhoneSurface(tester);

          // STEP 1: Create the supported MP4 fixture.
          final video = phoneStorage.write(
            kVideoName,
            mp4Bytes(),
          );

          gallery.videoToPick = XFile(
            video.path,
            name: kVideoName,
          );

          final place = officialHeritagePlaces.first;

          // STEP 2: Sign in using mocked Firebase.
          await signInBeforeLaunch(kContributor);

          // STEP 3: Open the submission screen.
          await openSubmitStoryScreen(tester);

          // STEP 4: Select the video.
          await tapVisible(
            tester,
            find.text('Videos (0/2)'),
          );

          await pumpFor(
            tester,
            const Duration(milliseconds: 300),
          );

          final videoSelected =
              find.text('Videos (1/2)').evaluate().isNotEmpty &&
              find.text(kVideoName).evaluate().isNotEmpty;

          expect(
            videoSelected,
            isTrue,
            reason:
                'The supported MP4 video must '
                'appear in the submission form.',
          );

          // STEP 5: Fill in the story.
          final fields = fieldsOf(
            app.SubmitCommunityStoryScreen,
          );

          await tester.enterText(
            fields.at(0),
            kTitle,
          );

          await tester.enterText(
            fields.at(1),
            kStory,
          );

          // STEP 6: Add the required source URL.
          //
          // Find the actual source field using
          // its label or hint, not a guessed index.
          final sourceUrlField = find.descendant(
            of: find.byType(
              app.SubmitCommunityStoryScreen,
            ),
            matching: find.byWidgetPredicate((widget) {
              if (widget is! TextField) {
                return false;
              }

              final decoration = widget.decoration;

              final description =
                  '${decoration?.labelText ?? ''} '
                  '${decoration?.hintText ?? ''}'
                      .toLowerCase();

              return RegExp(
                r'\b(source|reference|citation)\b',
              ).hasMatch(description);
            }),
          );

          await scrollUntilBuilt(
            tester,
            sourceUrlField,
            screen: app.SubmitCommunityStoryScreen,
          );

          expect(
            sourceUrlField,
            findsOneWidget,
            reason:
                'The source URL field must exist '
                'in the submission form.',
          );

          await tester.enterText(
            sourceUrlField,
            kSourceUrl,
          );

          await tester.pump();

          // STEP 7: Submit the community story.
          final submit = find.text(
            'Submit for Review',
          );

          await scrollUntilBuilt(
            tester,
            submit,
            screen: app.SubmitCommunityStoryScreen,
          );

          await tapVisible(
            tester,
            submit,
          );

          final finished = await pumpWithRealIoUntil(
            tester,
            () => shownSnackBarTexts(tester).isNotEmpty,
          );

          await pumpFor(
            tester,
            const Duration(milliseconds: 500),
          );

          final snackBars = shownSnackBarTexts(tester);
          final previewError = tester.takeException();

          // STEP 8: Retrieve the saved submission.
          final stored = storedSubmissions(backend);

          final doc = stored.length == 1
              ? stored.values.single
              : null;

          final docId = doc?['id'] as String?;

          final videoUrls =
              (doc?['videoUrls'] as List?)
                      ?.cast<String>() ??
                  const <String>[];

          final upload = cloudinary.uploads.length == 1
              ? cloudinary.uploads.single
              : null;

          final cards = doc == null
              ? const <String, DashboardCard>{}
              : await collectDashboardCards(tester);

          // STEP 9: Verify the original requirements.
          final observed = <String, Object?>{
            'videoAttached':
                videoSelected &&
                upload != null &&
                upload.resourceType == 'video' &&
                upload.fileName == kVideoName &&
                videoUrls.length == 1 &&
                videoUrls.single == upload.secureUrl &&
                ((doc?['imageUrls'] as List?) ??
                        const [])
                    .isEmpty,

            'correctSubmissionLinked':
                doc != null &&
                upload != null &&
                doc['title'] == kTitle &&
                doc['contributorId'] ==
                    kContributor.uid &&
                doc['heritagePlaceId'] == place.id &&
                docId != null &&
                stored.containsKey(
                  'community_submissions/$docId',
                ) &&
                upload.folder ==
                    'heritagebot/community_submissions/'
                        '${kContributor.uid}/'
                        '$docId/videos' &&
                cards[kTitle]?.texts.contains(
                      '1 video',
                    ) ==
                    true,
          };

          printOnFailure(
            'CASE-053 observed: $observed\n'
            'finished=$finished\n'
            'snackBars=$snackBars\n'
            'previewError=$previewError\n'
            'uploads=${cloudinary.uploads}\n'
            'storedSubmissions=$stored\n'
            'dashboardCard=${cards[kTitle]}',
          );

          // STEP 10: Expected results.
          expect(
            observed['videoAttached'],
            equals(true),
            reason:
                'CASE-053: the video must be uploaded '
                'and attached to the submission.',
          );

          expect(
            observed['correctSubmissionLinked'],
            equals(true),
            reason:
                'CASE-053: the video must be linked '
                'to the correct contributor '
                'and submission.',
          );

          await unmountApp(tester);
        }, cloudinary.client);
      },
    );
  }, skip: mediaTestSkip);
}
