
// HERITAGEBOT - TEST CASE 090 (REVISED)
// Proponent: James Stephen O. Ramos
// Module: Heritage Site Management
// Unit: Upload Heritage Media
// Description: Upload valid site photo and video.
// Expected: Associate uploaded media with the correct site.
//
// TEST TYPE: Flutter widget test.
// No Android device, live Firebase, or live Cloudinary.
//
// REAL CODE UNDER TEST:
// AdminHeritageSitesScreen
// -> HeritageSiteEditorScreen
// -> ImagePicker
// -> HeritageMediaService
// -> HeritageSiteService.updateSite
// -> Firestore and runtime heritage sites.
//
// TEST-ONLY FIXES:
// 1. Bypass the AdminShell -> Sites Hero transition.
// 2. Preserve the real Edit and Save operations.
// 3. Verify both mocked Cloudinary uploads.
// 4. Verify media URLs are stored on Casa Gorordo.
// 5. Verify Magellan's Cross stays unchanged.
// 6. Support sites that already have existing photos.
//
// NO PRODUCTION CODE CHANGES.

// ignore_for_file: depend_on_referenced_packages

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker_platform_interface/image_picker_platform_interface.dart';

import 'package:heritagebot/main.dart' as app;
import 'package:heritagebot/models/heritage_place.dart';

import '../support/admin_flow.dart';
import '../support/fake_media_platforms.dart';

// --------------------------------------------------
// TEST DATA
// --------------------------------------------------

const String kPhotoName =
    'casa_gorordo_courtyard.png';

const String kVideoName =
    'casa_gorordo_tour.mp4';

late HeritageBotTestBackend backend;
late FakeImagePickerPlatform gallery;
late FakeGalleryFolder phoneStorage;

final FakeCloudinary cloudinary = FakeCloudinary();

// --------------------------------------------------
// TEST SETUP
// --------------------------------------------------

void main() {
  setUpAll(() async {
    backend = await HeritageBotTestBackend.install(
      accounts: [kAdminAccount],
    );

    gallery = FakeImagePickerPlatform();

    ImagePickerPlatform.instance = gallery;

    phoneStorage = FakeGalleryFolder.create(
      'case090',
    );
  });

  tearDownAll(() {
    phoneStorage.delete();
  });

  setUp(() async {
    await backend.reset();

    gallery.clear();
    cloudinary.clear();

    seedRegisteredSites(
      backend,
      [
        bundledSite('casa_gorordo'),
        kMagellansCross,
      ],
    );
  });

  group(
    'Heritage media upload',
    () {
      testWidgets(
        'CASE-090 - Upload valid site photo and video',
        (WidgetTester tester) async {
          await http.runWithClient(
            () async {
              // STEP 1: Configure phone display.
              usePhoneSurface(tester);

              // STEP 2: Identify the target site.
              final site = bundledSite(
                'casa_gorordo',
              );

              final path =
                  'heritage_sites/${site.id}';

              final otherPath =
                  'heritage_sites/${kMagellansCross.id}';

              // STEP 3: Snapshot existing records.
              final before = storedSites(backend);

              final originalSite = before[path];

              final otherBefore =
                  '${before[otherPath]}';

              expect(
                originalSite,
                isNotNull,
                reason:
                    'Casa Gorordo must exist '
                    'before uploading media.',
              );

              expect(
                before[otherPath],
                isNotNull,
                reason:
                    "Magellan's Cross must exist "
                    'as the comparison record.',
              );

              // Capture any existing site images.
              final originalImageUrls =
                  List<String>.from(
                (originalSite?['imageUrls'] as List?) ??
                    const [],
              );

              final recordCountBefore =
                  before.length;

              // STEP 4: Create real temporary
              // photo and video files.
              final photo = phoneStorage.write(
                kPhotoName,
                kTinyPngBytes,
              );

              final video = phoneStorage.write(
                kVideoName,
                mp4Bytes(),
              );

              // STEP 5: Configure mocked gallery.
              gallery.photosToPick = [
                XFile(
                  photo.path,
                  name: kPhotoName,
                ),
              ];

              gallery.videoToPick = XFile(
                video.path,
                name: kVideoName,
              );

              // STEP 6: Authenticate administrator.
              await openAdminShell(tester);

              // STEP 7: Open REAL Sites screen
              // directly to bypass the problematic
              // AdminShell Hero transition.
              await tester.pumpWidget(
                testAppShell(
                  home: app.AdminHeritageSitesScreen(),
                ),
              );

              await tester.pump();

              await tester.pump(
                const Duration(
                  milliseconds: 500,
                ),
              );

              expect(
                find.byType(
                  app.AdminHeritageSitesScreen,
                ),
                findsOneWidget,
              );

              // STEP 8: Open Edit for Casa Gorordo.
              await openSiteEditor(
                tester,
                siteName: site.name,
              );

              await tester.pump();

              expect(
                find.byType(
                  app.HeritageSiteEditorScreen,
                ),
                findsOneWidget,
                reason:
                    'The real site editor '
                    'must be displayed.',
              );

              // STEP 9: Select a real PNG file
              // using the mocked image picker.
              final addPhotos = find.descendant(
                of: siteEditorScreen,
                matching: find.text(
                  'Add Heritage Photos',
                ),
              );

              await scrollUntilBuilt(
                tester,
                addPhotos,
                screen: app.HeritageSiteEditorScreen,
              );

              await tapVisible(
                tester,
                addPhotos,
              );

              await pumpFor(
                tester,
                const Duration(
                  milliseconds: 300,
                ),
              );

              // STEP 10: Select a real MP4 file
              // using the mocked video picker.
              final selectVideo = find.descendant(
                of: siteEditorScreen,
                matching: find.text(
                  'Select / Replace Heritage Video',
                ),
              );

              await scrollUntilBuilt(
                tester,
                selectVideo,
                screen: app.HeritageSiteEditorScreen,
              );

              await tapVisible(
                tester,
                selectVideo,
              );

              await pumpFor(
                tester,
                const Duration(
                  milliseconds: 300,
                ),
              );

              // STEP 11: Confirm editor remains open
              // before submitting the upload.
              expect(
                find.byType(
                  app.HeritageSiteEditorScreen,
                ),
                findsOneWidget,
              );

              // STEP 12: Save through the real
              // Save Heritage Site button.
              await tapSaveSite(tester);

              // STEP 13: Wait for real file I/O,
              // mocked HTTP uploads and Firestore.
              final finished =
                  await pumpWithRealIoUntil(
                tester,
                () {
                  final editorClosed =
                      siteEditorScreen
                          .evaluate()
                          .isEmpty;

                  final messages =
                      shownSnackBarTexts(tester);

                  final errorShown =
                      messages.any(
                    (message) =>
                        message.contains('Exception') ||
                        message.contains('failed') ||
                        message.contains('could not'),
                  );

                  return editorClosed || errorShown;
                },
              );

              await pumpFor(
                tester,
                const Duration(
                  milliseconds: 600,
                ),
              );

              // STEP 14: Read editor state.
              final closed =
                  siteEditorScreen.evaluate().isEmpty;

              final messages =
                  shownSnackBarTexts(tester);

              // STEP 15: Wait for refreshed
              // administrator site list.
              if (closed) {
                await waitForSiteList(tester);
              }

              // STEP 16: Read mocked Cloudinary
              // requests. No real network upload.
              final imageUploads =
                  cloudinary.uploads
                      .where(
                        (upload) =>
                            upload.resourceType ==
                            'image',
                      )
                      .toList();

              final videoUploads =
                  cloudinary.uploads
                      .where(
                        (upload) =>
                            upload.resourceType ==
                            'video',
                      )
                      .toList();

              // STEP 17: Require exactly one
              // image and one video upload.
              final correctUploadCount =
                  imageUploads.length == 1 &&
                  videoUploads.length == 1;

              // Avoid accessing .single unless
              // the expected uploads exist.
              final imageUpload =
                  imageUploads.length == 1
                      ? imageUploads.single
                      : null;

              final videoUpload =
                  videoUploads.length == 1
                      ? videoUploads.single
                      : null;

              // STEP 18: Read saved Firestore data.
              final stored = storedSites(backend);

              final doc = stored[path];

              final imageUrls =
                  List<String>.from(
                (doc?['imageUrls'] as List?) ??
                    const [],
              );

              // STEP 19: Validate file names.
              final correctFilesUploaded =
                  correctUploadCount &&
                  imageUpload?.fileName ==
                      kPhotoName &&
                  videoUpload?.fileName ==
                      kVideoName;

              // STEP 20: Check URLs are saved
              // on Casa Gorordo's record.
              final correctMediaStored =
                  imageUpload != null &&
                  videoUpload != null &&
                  imageUrls.contains(
                    imageUpload.secureUrl,
                  ) &&
                  originalImageUrls.every(
                    imageUrls.contains,
                  ) &&
                  imageUrls.length ==
                      originalImageUrls.length + 1 &&
                  doc?['videoAsset'] ==
                      videoUpload.secureUrl;

              // STEP 21: Validate Cloudinary
              // folder association.
              final correctFolders =
                  imageUpload?.folder ==
                      'heritagebot/heritage_sites/'
                      '${site.id}/images' &&
                  videoUpload?.folder ==
                      'heritagebot/heritage_sites/'
                      '${site.id}/videos';

              // STEP 22: Verify site ID and
              // ensure no new site was created.
              final correctSiteRecord =
                  doc != null &&
                  doc['id'] == site.id &&
                  stored.length == recordCountBefore;

              // STEP 23: Verify Magellan's Cross
              // record remains unchanged.
              final otherSiteUnchanged =
                  '${stored[otherPath]}' ==
                  otherBefore;

              // STEP 24: Check runtime data.
              final runtime = heritagePlaces
                  .where(
                    (place) =>
                        place.id == site.id,
                  )
                  .toList();

              final runtimeUpdated =
                  runtime.length == 1 &&
                  imageUpload != null &&
                  videoUpload != null &&
                  runtime.single.imageUrls.contains(
                    imageUpload.secureUrl,
                  ) &&
                  runtime.single.videoAsset ==
                      videoUpload.secureUrl;

              // STEP 25: Check the upload
              // completed without visible errors.
              final noUploadError =
                  !messages.any(
                (message) =>
                    message.toLowerCase().contains(
                      'upload failed',
                    ) ||
                    message.toLowerCase().contains(
                      'not configured',
                    ),
              );

              // STEP 26: Record observations.
              final observed = <String, Object?>{
                'heritageMediaSaved':
                    finished &&
                    closed &&
                    correctFilesUploaded &&
                    correctMediaStored &&
                    noUploadError,

                'correctSiteLinked':
                    correctFolders &&
                    correctSiteRecord &&
                    otherSiteUnchanged &&
                    runtimeUpdated,
              };

              // STEP 27: Diagnostics.
              printOnFailure(
                'CASE-090 observed: $observed\n'
                'finished=$finished\n'
                'closed=$closed\n'
                'messages=$messages\n'
                'correctUploadCount=$correctUploadCount\n'
                'correctFilesUploaded=$correctFilesUploaded\n'
                'correctMediaStored=$correctMediaStored\n'
                'correctFolders=$correctFolders\n'
                'correctSiteRecord=$correctSiteRecord\n'
                'otherSiteUnchanged=$otherSiteUnchanged\n'
                'runtimeUpdated=$runtimeUpdated\n'
                'originalImages=$originalImageUrls\n'
                'savedImages=$imageUrls\n'
                'uploads=${cloudinary.uploads}\n'
                'siteDoc=$doc\n'
                'otherBefore=$otherBefore\n'
                'otherAfter=${stored[otherPath]}\n'
                'runtime=$runtime',
              );

              // STEP 28: Original expected result.
              expect(
                observed['heritageMediaSaved'],
                equals(true),
                reason:
                    'CASE-090: photo and video '
                    'must upload successfully and '
                    'be saved on the site record.',
              );

              expect(
                observed['correctSiteLinked'],
                equals(true),
                reason:
                    'CASE-090: media must be '
                    'associated with Casa Gorordo '
                    'without changing another site.',
              );

              // STEP 29: Clean up.
              await unmountApp(tester);
            },
            cloudinary.client,
          );
        },
      );
    },
    skip: false,
  );
}
