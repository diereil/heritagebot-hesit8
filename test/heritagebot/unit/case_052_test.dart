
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

// ignore_for_file: depend_on_referenced_packages

// HERITAGEBOT - TEST CASE 052
// Module: Community Contributor Management
// Unit: Upload Photos and Videos
// Description: Upload supported image.
// Expected: Attach image to submission.
//
// Production code remains unchanged.
// Firebase, gallery and Cloudinary are mocked.

const FakeAuthAccount kContributor = FakeAuthAccount(
  uid: 'case052-contributor-uid',
  email: 'case052.contributor@heritagebot.test',
  password: 'Case052Pass!',
  displayName: 'James Contributor',
);

const String kTitle = 'Candles at the Chapel of the Cross';

const String kStory =
    'Every Friday my mother lit candles at the chapel '
    'that shelters the cross. This photo shows the '
    'painted ceiling she always asked us to look at, '
    'which tells the story of the first baptism '
    'in Cebu in 1521.';

// Official historical reference for Magellan's Cross.
const String kSourceUrl =
    'https://philhistoricsites.nhcp.gov.ph/'
    'registry_database/the-cross-of-magellan/';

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

    phoneStorage = FakeGalleryFolder.create('case052');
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
      'CASE-052 - Upload supported image',
      (WidgetTester tester) async {
        await http.runWithClient(() async {
          usePhoneSurface(tester);

          // STEP 1: Create a real local test image.
          final photo = phoneStorage.write(
            'magellans_cross_chapel.png',
            kTinyPngBytes,
          );

          gallery.photosToPick = [
            XFile(
              photo.path,
              name: 'magellans_cross_chapel.png',
            ),
          ];

          final place = officialHeritagePlaces.first;

          // STEP 2: Sign in using mocked Firebase.
          await signInBeforeLaunch(kContributor);

          // STEP 3: Open the real submission screen.
          await openSubmitStoryScreen(tester);

          // STEP 4: Select the image.
          await tapVisible(
            tester,
            find.text('Photos (0/5)'),
          );

          await pumpFor(
            tester,
            const Duration(milliseconds: 300),
          );

          final photoSelected =
              find.text('Photos (1/5)').evaluate().isNotEmpty;

          expect(
            photoSelected,
            isTrue,
            reason: 'The selected photo should appear in the form.',
          );

          // STEP 5: Enter the title and story.
          final fields = fieldsOf(
            app.SubmitCommunityStoryScreen,
          );

          await tester.enterText(fields.at(0), kTitle);
          await tester.enterText(fields.at(1), kStory);

          // STEP 6: Enter the required source URL.
          //
          // Find the source field by its label or hint
          // rather than assuming its field index.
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
                'The submission form must contain '
                'a source/reference URL field.',
          );

          await tester.enterText(
            sourceUrlField,
            kSourceUrl,
          );

          await tester.pump();

          // STEP 7: Submit for administrator review.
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

          final snackBars = shownSnackBarTexts(tester);
          final previewError = tester.takeException();

          // STEP 8: Inspect the saved submission.
          final stored = storedSubmissions(backend);

          final doc = stored.length == 1
              ? stored.values.single
              : null;

          final docId = doc?['id'] as String?;

          final imageUrls =
              (doc?['imageUrls'] as List?)
                      ?.cast<String>() ??
                  const <String>[];

          final upload = cloudinary.uploads.length == 1
              ? cloudinary.uploads.single
              : null;

          final cards = doc == null
              ? const <String, DashboardCard>{}
              : await collectDashboardCards(tester);

          // STEP 9: Verify real upload behavior
          // against the fake media and Firestore
          // backends. Do not bypass these checks.
          final observed = <String, Object?>{
            'imageAttached':
                photoSelected &&
                upload != null &&
                upload.resourceType == 'image' &&
                upload.fileName ==
                    'magellans_cross_chapel.png' &&
                imageUrls.length == 1 &&
                imageUrls.single == upload.secureUrl &&
                ((doc?['videoUrls'] as List?) ??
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
                        '$docId/images' &&
                cards[kTitle]?.texts.contains(
                      '1 photo',
                    ) ==
                    true,
          };

          printOnFailure(
            'CASE-052 observed: $observed\n'
            'finished=$finished\n'
            'snackBars=$snackBars\n'
            'previewError=$previewError\n'
            'uploads=${cloudinary.uploads}\n'
            'storedSubmissions=$stored\n'
            'dashboardCard=${cards[kTitle]}',
          );

          // STEP 10: Original expected results.
          expect(
            observed['imageAttached'],
            equals(true),
            reason:
                'CASE-052: image must be uploaded '
                'and attached to the submission.',
          );

          expect(
            observed['correctSubmissionLinked'],
            equals(true),
            reason:
                'CASE-052: image must be linked '
                'to the correct contributor '
                'and submission.',
          );

          await unmountApp(tester);
        }, cloudinary.client);
      },
    );
  }, skip: mediaTestSkip);
}
