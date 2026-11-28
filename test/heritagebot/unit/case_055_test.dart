
// HERITAGEBOT - TEST CASE 055
// Proponent: James Stephen O. Ramos
// Module: Community Contributor Management
// Unit: Upload Photos and Videos
// Description: Upload file exceeding size limit.
// Expected: Reject oversized file.
//
// TEST TYPE: Flutter widget test.
// Firebase, gallery and Cloudinary are mocked.
// No production code modifications.

// ignore_for_file: depend_on_referenced_packages

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker_platform_interface/image_picker_platform_interface.dart';

import 'package:heritagebot/main.dart' as app;
import 'package:heritagebot/services/community_media_service.dart';

import '../support/contributor_flow.dart';
import '../support/fake_media_platforms.dart';
import '../support/heritagebot_fixtures.dart';
import '../support/story_submission_flow.dart';

const FakeAuthAccount kContributor = FakeAuthAccount(
  uid: 'case055-contributor-uid',
  email: 'case055.contributor@heritagebot.test',
  password: 'Case055Pass!',
  displayName: 'James Contributor',
);

const String kFileName = 'cebu_panorama_raw.png';

const String kTitle =
    'Panorama of the Old Cebu Skyline';

const String kStory =
    'I took this panorama from the hill above '
    'the city to show how the old church towers '
    'and the fort still stand out among new '
    'buildings, and how the shoreline has moved '
    'since my grandparents were young.';

// Official Cebu Province history reference.
const String kSourceUrl =
    'https://www.cebu.gov.ph/history/';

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

    phoneStorage = FakeGalleryFolder.create('case055');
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
      'CASE-055 - Upload file exceeding size limit',
      (WidgetTester tester) async {
        await http.runWithClient(() async {
          usePhoneSurface(tester);

          // STEP 1: Generate an oversized photo.
          final size =
              CommunityMediaService.maxImageBytes + 1;

          final bytes = List<int>.filled(size, 0)
            ..setRange(
              0,
              kTinyPngBytes.length,
              kTinyPngBytes,
            );

          final photo = phoneStorage.write(
            kFileName,
            bytes,
          );

          // Confirm the fixture exceeds 10 MB.
          expect(
            photo.lengthSync(),
            greaterThan(
              CommunityMediaService.maxImageBytes,
            ),
            reason:
                'The photo fixture must exceed '
                'the application size limit.',
          );

          gallery.photosToPick = [
            XFile(
              photo.path,
              name: kFileName,
            ),
          ];

          // STEP 2: Sign in.
          await signInBeforeLaunch(kContributor);

          // STEP 3: Open the contribution form.
          await openSubmitStoryScreen(tester);

          // STEP 4: Select oversized photo.
          await tapVisible(
            tester,
            find.text('Photos (0/5)'),
          );

          await pumpFor(
            tester,
            const Duration(milliseconds: 300),
          );

          final addedToSelection =
              find.text('Photos (1/5)')
                  .evaluate()
                  .isNotEmpty;

          // STEP 5: Enter submission information.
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

          // STEP 6: Add required historical source.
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
                'The required source URL field '
                'must be present.',
          );

          await tester.enterText(
            sourceUrlField,
            kSourceUrl,
          );

          await tester.pump();

          // STEP 7: Attempt to submit.
          final submit = find.text(
            'Submit for Review',
          );

          await scrollUntilBuilt(
            tester,
            submit,
            screen: app.SubmitCommunityStoryScreen,
          );

          await tapVisible(tester, submit);

          final finished = await pumpWithRealIoUntil(
            tester,
            () => shownSnackBarTexts(tester).isNotEmpty,
          );

          await pumpFor(
            tester,
            const Duration(milliseconds: 500),
          );

          final messages =
              shownSnackBarTexts(tester);

          final previewError =
              tester.takeException();

          // STEP 8: Verify that upload was blocked.
          final stored =
              storedSubmissions(backend);

          final stillOnForm =
              find.byType(
                app.SubmitCommunityStoryScreen,
              ).evaluate().isNotEmpty;

          final observed = <String, Object?>{
            'fileAccepted':
                cloudinary.uploads.isNotEmpty ||
                stored.isNotEmpty,

            'sizeErrorVisible':
                messages.contains(
              'Each photo must be 10 MB or smaller.',
            ),
          };

          printOnFailure(
            'CASE-055 observed: $observed\n'
            'fileBytes=${photo.lengthSync()}\n'
            'addedToSelection=$addedToSelection\n'
            'finished=$finished\n'
            'stillOnForm=$stillOnForm\n'
            'messages=$messages\n'
            'previewError=$previewError\n'
            'uploads=${cloudinary.uploads}\n'
            'storedSubmissions=$stored',
          );

          // STEP 9: Original expected results.
          expect(
            observed['fileAccepted'],
            equals(false),
            reason:
                'CASE-055: an oversized photo '
                'must not be uploaded or saved.',
          );

          expect(
            observed['sizeErrorVisible'],
            equals(true),
            reason:
                'CASE-055: the contributor must '
                'see the photo size-limit error.',
          );

          expect(
            stillOnForm,
            isTrue,
            reason:
                'The contributor should remain '
                'on the submission form.',
          );

          await unmountApp(tester);
        }, cloudinary.client);
      },
    );
  }, skip: mediaTestSkip);
}
