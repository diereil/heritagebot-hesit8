
// HERITAGEBOT - TEST CASE 096 (FIXED)
// Proponent: Shawn Guillmar C. Morales
// Module: Community Contribution Review
// Unit: View Attached Media
// Description: Open story attachments
// Expected: Display linked media
//
// TEST TYPE: Flutter widget test.
// No physical device, live Firebase or live Cloudinary.
//
// REAL CODE UNDER TEST:
// AdminDashboardScreen
// -> AdminReviewSubmissionScreen
// -> Image.network
// -> LocalJournalVideoPlayer.
//
// FINAL FIX:
// Restore Flutter's painting debug variables
// BEFORE the widget test ends.
//
// NO PRODUCTION CODE CHANGES.

import 'package:flutter/material.dart';
import 'package:flutter/painting.dart'
    show debugNetworkImageHttpClientProvider;
import 'package:flutter_test/flutter_test.dart';

import 'package:heritagebot/main.dart' as app;
import 'package:heritagebot/models/community_submission.dart';

import '../support/admin_operations_flow.dart';
import '../support/fake_media_cdn.dart';
import '../support/fake_media_platforms.dart'
    show kTinyPngBytes, pumpWithRealIoUntil;

// --------------------------------------------------
// TEST DATA
// --------------------------------------------------

const String kCdn =
    'https://res.cloudinary.com/heritagebot-test';

const List<String> kPhotos = [
  '$kCdn/image/upload/v1/heritagebot/'
      'community_submissions/case096-media/images/0_kiosk.png',
  '$kCdn/image/upload/v1/heritagebot/'
      'community_submissions/case096-media/images/1_candles.png',
];

const String kVideo =
    '$kCdn/video/upload/v1/heritagebot/'
    'community_submissions/case096-media/videos/0_procession.mp4';

const String kOtherPhoto =
    '$kCdn/image/upload/v1/heritagebot/'
    'community_submissions/case096-other/images/0_fort.png';

const String kTitle = 'Procession at the Cross';

const String kSelectedId = 'case096-media';
const String kOtherId = 'case096-other';

late HeritageBotTestBackend backend;

final FakeMediaCdn cdn = FakeMediaCdn();

void main() {
  // --------------------------------------------------
  // SETUP
  // --------------------------------------------------

  setUpAll(() async {
    backend = await HeritageBotTestBackend.install(
      accounts: [kAdminAccount],
    );
  });

  setUp(() async {
    await backend.reset();

    cdn.requestedPhotoUrls.clear();
    cdn.openedVideoUrls.clear();

    for (final url in [
      ...kPhotos,
      kOtherPhoto,
    ]) {
      cdn.photos[url] = kTinyPngBytes;
    }

    cdn.videos.add(kVideo);

    seedRegisteredSites(
      backend,
      [
        kMagellansCross,
        bundledSite('fort_san_pedro'),
      ],
    );

    // Selected story with two photos and one video.
    final story = storyFixture(
      id: kSelectedId,
      title: kTitle,
      status: CommunitySubmissionStatus.pending,
      site: kMagellansCross,
    );

    seedStory(
      backend,
      CommunitySubmission(
        id: story.id,
        contributorId: story.contributorId,
        contributorName: story.contributorName,
        contributorEmail: story.contributorEmail,
        heritagePlaceId: story.heritagePlaceId,
        heritagePlaceName: story.heritagePlaceName,
        title: story.title,
        story: story.story,
        status: story.status,
        adminFeedback: story.adminFeedback,
        imageUrls: kPhotos,
        videoUrls: const [kVideo],
        createdAtMillis: story.createdAtMillis,
        updatedAtMillis: story.updatedAtMillis,
      ),
    );

    // Other story, used to verify correct linkage.
    final other = storyFixture(
      id: kOtherId,
      title: 'Fort Walls at Dusk',
      status: CommunitySubmissionStatus.pending,
      site: bundledSite('fort_san_pedro'),
    );

    seedStory(
      backend,
      CommunitySubmission(
        id: other.id,
        contributorId: 'fixture-contributor-2',
        contributorName: 'Jose Ramos',
        contributorEmail: other.contributorEmail,
        heritagePlaceId: other.heritagePlaceId,
        heritagePlaceName: other.heritagePlaceName,
        title: other.title,
        story: other.story,
        status: other.status,
        adminFeedback: '',
        imageUrls: const [kOtherPhoto],
        videoUrls: const [],
        createdAtMillis: other.createdAtMillis,
        updatedAtMillis: other.updatedAtMillis,
      ),
    );
  });

  // --------------------------------------------------
  // CASE-096
  // --------------------------------------------------

  testWidgets(
    'CASE-096 - Open story attachments',
    (WidgetTester tester) async {
      usePhoneSurface(tester);

      // STEP 1: Install mocked media services.
      cdn.install();

      // IMPORTANT:
      // Do not use addTearDown(cdn.uninstall).
      //
      // Flutter checks painting debug variables
      // before ordinary test teardown callbacks.
      //
      // Use try/finally so the CDN is uninstalled
      // before testWidgets completes.

      try {
        // STEP 2: Authenticate administrator.
        await openAdminShell(tester);

        final shellFinder = find.byType(
          app.AdminShell,
        );

        expect(
          shellFinder,
          findsOneWidget,
        );

        final adminProfile =
            tester.widget<app.AdminShell>(
          shellFinder,
        ).profile;

        // STEP 3: Open real review dashboard.
        await tester.pumpWidget(
          testAppShell(
            home: app.AdminDashboardScreen(
              profile: adminProfile,
            ),
          ),
        );

        await tester.pump();

        await tester.pump(
          const Duration(milliseconds: 500),
        );

        expect(
          find.byType(app.AdminDashboardScreen),
          findsOneWidget,
        );

        // STEP 4: Confirm target story is listed.
        expect(
          find.text(kTitle),
          findsOneWidget,
        );

        // STEP 5: Open actual story card.
        await openReviewCard(
          tester,
          kTitle,
        );

        await tester.pump();

        await tester.pump(
          const Duration(milliseconds: 400),
        );

        // STEP 6: Verify actual detail screen.
        final detailFinder = find.byType(
          app.AdminReviewSubmissionScreen,
        );

        expect(
          detailFinder,
          findsOneWidget,
        );

        final detail =
            tester.widget<app.AdminReviewSubmissionScreen>(
          detailFinder,
        );

        expect(
          detail.submission.id,
          equals(kSelectedId),
        );

        // --------------------------------------------
        // PHOTO VERIFICATION
        // --------------------------------------------

        // STEP 7: Locate photos section.
        final photosHeading = find.descendant(
          of: detailFinder,
          matching: find.text('Attached Photos'),
        );

        await scrollUntilBuilt(
          tester,
          photosHeading,
          screen: app.AdminReviewSubmissionScreen,
        );

        await tester.pump();

        final photosHeadingShown =
            photosHeading.evaluate().isNotEmpty;

        // STEP 8: Read visible NetworkImages.
        List<String> visibleNetworkUrls() {
          return tester
              .widgetList<Image>(
                find.descendant(
                  of: detailFinder,
                  matching: find.byType(Image),
                ),
              )
              .where(
                (image) =>
                    image.image is NetworkImage,
              )
              .map(
                (image) =>
                    (image.image as NetworkImage).url,
              )
              .toList();
        }

        // STEP 9: Count successfully decoded images.
        int decodedPhotoCount() {
          return tester
              .widgetList<RawImage>(
                find.descendant(
                  of: detailFinder,
                  matching: find.byType(RawImage),
                ),
              )
              .where(
                (image) => image.image != null,
              )
              .length;
        }

        // STEP 10: Wait for image decoding.
        final photosReady =
            await pumpWithRealIoUntil(
          tester,
          () =>
              decodedPhotoCount() >= kPhotos.length,
          maxRounds: 200,
        );

        // STEP 11: Capture photo results
        // before scrolling away.
        final images = visibleNetworkUrls();

        final decodedPhotos = decodedPhotoCount();

        final brokenPhotoIcons = find
            .descendant(
              of: detailFinder,
              matching: find.byIcon(
                Icons.broken_image_rounded,
              ),
            )
            .evaluate()
            .length;

        final correctPhotoUrls =
            images.toSet().containsAll(kPhotos) &&
            images.length == kPhotos.length &&
            !images.contains(kOtherPhoto);

        final photosDecoded =
            photosReady &&
            decodedPhotos >= kPhotos.length &&
            brokenPhotoIcons == 0;

        // --------------------------------------------
        // VIDEO VERIFICATION
        // --------------------------------------------

        // STEP 12: Find videos section.
        final videosHeading = find.descendant(
          of: detailFinder,
          matching: find.text('Attached Videos'),
        );

        await scrollUntilBuilt(
          tester,
          videosHeading,
          screen: app.AdminReviewSubmissionScreen,
        );

        await tester.pump();

        final videosHeadingShown =
            videosHeading.evaluate().isNotEmpty;

        // STEP 13: Wait for video initialization.
        final videoReady =
            await pumpWithRealIoUntil(
          tester,
          () =>
              cdn.videoPlayer
                  .initializedPlayers
                  .isNotEmpty &&
              cdn.openedVideoUrls.contains(kVideo),
          maxRounds: 200,
        );

        // STEP 14: Read actual video player.
        final players = tester
            .widgetList<app.LocalJournalVideoPlayer>(
              find.descendant(
                of: detailFinder,
                matching: find.byType(
                  app.LocalJournalVideoPlayer,
                ),
              ),
            )
            .map(
              (player) => player.filePath,
            )
            .toList();

        final videoErrorShown = find
            .descendant(
              of: detailFinder,
              matching: find.byIcon(
                Icons.error_rounded,
              ),
            )
            .evaluate()
            .isNotEmpty;

        final correctVideo =
            videoReady &&
            players.length == 1 &&
            players.single == kVideo &&
            cdn.openedVideoUrls.contains(kVideo) &&
            !videoErrorShown;

        // --------------------------------------------
        // STORY LINKAGE
        // --------------------------------------------

        // STEP 15: Verify original story media.
        final selectedStoryCorrect =
            detail.submission.id == kSelectedId &&
            detail.submission.title == kTitle &&
            detail.submission.imageUrls.length ==
                kPhotos.length &&
            detail.submission.imageUrls.toSet().containsAll(
              kPhotos,
            ) &&
            detail.submission.videoUrls.length == 1 &&
            detail.submission.videoUrls.single ==
                kVideo;

        // STEP 16: Ensure media from another
        // story was not loaded.
        final otherStoryNotLoaded =
            detail.submission.id != kOtherId &&
            !images.contains(kOtherPhoto) &&
            !cdn.requestedPhotoUrls.contains(
              kOtherPhoto,
            );

        // STEP 17: Record observed results.
        final observed = <String, Object?>{
          'storyMediaVisible':
              photosHeadingShown &&
              videosHeadingShown &&
              photosDecoded &&
              correctVideo,

          'correctStoryLinked':
              selectedStoryCorrect &&
              correctPhotoUrls &&
              correctVideo &&
              otherStoryNotLoaded,
        };

        // STEP 18: Print diagnostics.
        printOnFailure(
          'CASE-096 observed: $observed\n'
          'photosHeadingShown=$photosHeadingShown\n'
          'videosHeadingShown=$videosHeadingShown\n'
          'photosReady=$photosReady\n'
          'decodedPhotos=$decodedPhotos\n'
          'correctPhotoUrls=$correctPhotoUrls\n'
          'brokenPhotoIcons=$brokenPhotoIcons\n'
          'videoReady=$videoReady\n'
          'correctVideo=$correctVideo\n'
          'videoErrorShown=$videoErrorShown\n'
          'selectedStoryCorrect=$selectedStoryCorrect\n'
          'otherStoryNotLoaded=$otherStoryNotLoaded\n'
          'images=$images\n'
          'players=$players\n'
          'cdnPhotoRequests=${cdn.requestedPhotoUrls}\n'
          'cdnVideoOpens=${cdn.openedVideoUrls}\n'
          'initializedPlayers='
          '${cdn.videoPlayer.initializedPlayers}',
        );

        // STEP 19: Original expected result 1.
        expect(
          observed['storyMediaVisible'],
          equals(true),
          reason:
              'CASE-096: both attached photos '
              'and video must load correctly.',
        );

        // STEP 20: Original expected result 2.
        expect(
          observed['correctStoryLinked'],
          equals(true),
          reason:
              'CASE-096: media must belong to '
              'the selected community story.',
        );
      } finally {
        // ============================================
        // CRITICAL FIX: CLEAN UP BEFORE TEST ENDS
        // ============================================

        // Dispose UI and video controller.
        try {
          await unmountApp(tester);
        } finally {
          // Remove mocked CDN and video platform.
          cdn.uninstall();

          // Restore the NetworkImage debug provider.
          //
          // Flutter requires this value to be null
          // when the widget test finishes.
          //
          // This directly addresses:
          // "The value of a painting debug
          // variable was changed by the test."

          debugNetworkImageHttpClientProvider = null;
        }
      }
    },
  );
}
