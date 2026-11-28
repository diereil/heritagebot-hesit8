
// HERITAGEBOT - TEST CASE 054
// Proponent: James Stephen O. Ramos
// Module: Community Contributor Management
// Unit: Upload Photos and Videos
// Description: Upload unsupported file type.
// Expected: Reject file and explain format.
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

import '../support/contributor_flow.dart';
import '../support/fake_media_platforms.dart';
import '../support/heritagebot_fixtures.dart';
import '../support/story_submission_flow.dart';

const FakeAuthAccount kContributor = FakeAuthAccount(
  uid: 'case054-contributor-uid',
  email: 'case054.contributor@heritagebot.test',
  password: 'Case054Pass!',
  displayName: 'James Contributor',
);

const String kFileName = 'heritage_tour_setup.exe';

const String kTitle =
    'Walking Tour Notes for Colon Street';

const String kStory =
    'These are my notes from the walking tour our '
    'barangay organised along Colon Street, '
    'the oldest street in the country, including '
    'the stories the elders shared about the old '
    'cinemas and the Parian district.';

// Official NHCP historical reference.
const String kSourceUrl =
    'https://philhistoricsites.nhcp.gov.ph/'
    'registry_database/colon-street/';

final RegExp kFormatMessage = RegExp(
  r'format|file type|unsupported|not supported|'
  r'jpe?g|png|heic|only images|image files',
  caseSensitive: false,
);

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

    phoneStorage = FakeGalleryFolder.create('case054');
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
      'CASE-054 - Upload unsupported file type',
      (WidgetTester tester) async {
        await http.runWithClient(() async {
          usePhoneSurface(tester);

          // STEP 1: Create an invalid executable fixture.
          final exe = phoneStorage.write(
            kFileName,
            exeBytes(),
          );

          gallery.photosToPick = [
            XFile(
              exe.path,
              name: kFileName,
            ),
          ];

          // STEP 2: Sign in as Community Contributor.
          await signInBeforeLaunch(kContributor);

          await openSubmitStoryScreen(tester);

          // STEP 3: Attempt to select the invalid file.
          await tapVisible(
            tester,
            find.text('Photos (0/5)'),
          );

          await pumpFor(
            tester,
            const Duration(milliseconds: 300),
          );

          final messagesAfterPick =
              shownSnackBarTexts(tester);

          final addedToSelection =
              find.text('Photos (1/5)')
                  .evaluate()
                  .isNotEmpty;

          // STEP 4: Fill in the submission details.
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

          // STEP 5: Add the required source URL.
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

          // STEP 6: Attempt submission.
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

          final messagesAfterSubmit =
              shownSnackBarTexts(tester);

          // The .exe may fail image-preview decoding.
          // Record the exception for diagnosis.
          final previewError = tester.takeException();

          // STEP 7: Inspect mock Cloudinary and Firestore.
          final stored = storedSubmissions(backend);

          final uploadedExe =
              cloudinary.uploads.where(
                (upload) => upload.fileName == kFileName,
              ).toList();

          final storedWithExe =
              stored.values.where(
                (doc) =>
                    ((doc['imageUrls'] as List?) ??
                            const [])
                        .any(
                  (url) => url
                      .toString()
                      .endsWith(kFileName),
                ),
              ).toList();

          final allMessages = [
            ...messagesAfterPick,
            ...messagesAfterSubmit,
          ];

          // STEP 8: Verify original requirements.
          final observed = <String, Object?>{
            'fileAccepted':
                uploadedExe.isNotEmpty ||
                storedWithExe.isNotEmpty,

            'formatErrorVisible':
                allMessages.any(
                  kFormatMessage.hasMatch,
                ),
          };

          printOnFailure(
            'CASE-054 observed: $observed\n'
            'addedToSelection=$addedToSelection\n'
            'finished=$finished\n'
            'messagesAfterPick=$messagesAfterPick\n'
            'messagesAfterSubmit=$messagesAfterSubmit\n'
            'previewError=$previewError\n'
            'uploads=${cloudinary.uploads}\n'
            'storedSubmissions=$stored',
          );

          expect(
            observed['fileAccepted'],
            equals(false),
            reason:
                'CASE-054: unsupported .exe files '
                'must not be uploaded or saved.',
          );

          expect(
            observed['formatErrorVisible'],
            equals(true),
            reason:
                'CASE-054: the contributor must '
                'be informed that the format '
                'is unsupported.',
          );

          await unmountApp(tester);
        }, cloudinary.client);
      },
    );
  }, skip: mediaTestSkip);
}
