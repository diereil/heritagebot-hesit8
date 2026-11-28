
// HERITAGEBOT - INTEGRATION TEST INT-017
//
// Proponent: Reil Esdrelon
// Module: Heritage Site Details + Media Storage
// Unit: Load Associated Heritage Video
// Description: Load associated heritage video
//
// Expected Results:
// 1. mediaLoaded = true
// 2. correctHeritageMediaShown = true
//
// REAL PRODUCTION CODE:
// HeritageSiteService
// -> HeritagePlace.videoAsset
// -> HeritageVideoPlayer
// -> VideoPlayerController
//
// TEST-ONLY MOCK:
// VideoPlayerPlatform
//
// IMPORTANT:
// This verifies asset registration, player
// initialization, and playback commands.
// It does not decode the actual MP4 on Android.
//
// No emulator, physical device, or live Firebase.
// No changes to production lib/.

// ignore_for_file: depend_on_referenced_packages

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:video_player_platform_interface/video_player_platform_interface.dart';

import 'package:heritagebot/main.dart' as app;
import 'package:heritagebot/services/heritage_site_service.dart';

import '../support/admin_operations_flow.dart';

// --------------------------------------------------
// TOURIST TEST ACCOUNT
// --------------------------------------------------

const FakeAuthAccount kVideoTourist = FakeAuthAccount(
  uid: 'int017-tourist',
  email: 'int017.tourist@heritagebot.test',
  password: 'Int017Password!',
  displayName: 'INT-017 Tourist',
  emailVerified: true,
);

// --------------------------------------------------
// FAKE VIDEO PLATFORM
// --------------------------------------------------

class FakeHeritageVideoPlatform extends VideoPlayerPlatform {
  String? loadedAsset;

  int createdPlayers = 0;
  int playCalls = 0;
  int pauseCalls = 0;
  int disposedPlayers = 0;
  int initCalls = 0;

  // FIX 1:
  // The video_player package calls init()
  // when the platform instance changes.
  //
  // Without overriding this method, the
  // default implementation throws.
  @override
  Future<void> init() async {
    initCalls++;
  }

  // FIX 2:
  // Handle current video_player creation API.
  @override
  Future<int?> createWithOptions(
    VideoCreationOptions options,
  ) async {
    loadedAsset = options.dataSource.asset;

    createdPlayers++;

    return createdPlayers;
  }

  // Backward-compatible creation API.
  @override
  Future<int?> create(DataSource source) async {
    loadedAsset = source.asset;

    createdPlayers++;

    return createdPlayers;
  }

  // FIX 3:
  // Notify VideoPlayerController that the
  // simulated asset was initialized.
  @override
  Stream<VideoEvent> videoEventsFor(int playerId) {
    return Stream<VideoEvent>.value(
      VideoEvent(
        eventType: VideoEventType.initialized,
        duration: const Duration(seconds: 30),
        size: const Size(640, 360),
      ),
    );
  }

  // Simulated video rendering surface.
  @override
  Widget buildView(int playerId) {
    return const ColoredBox(
      color: Colors.black,
    );
  }

  @override
  Widget buildViewWithOptions(
    VideoViewOptions options,
  ) {
    return const ColoredBox(
      color: Colors.black,
    );
  }

  // Record actual playback commands.
  @override
  Future<void> play(int playerId) async {
    playCalls++;
  }

  @override
  Future<void> pause(int playerId) async {
    pauseCalls++;
  }

  @override
  Future<void> setLooping(
    int playerId,
    bool looping,
  ) async {}

  @override
  Future<void> setVolume(
    int playerId,
    double volume,
  ) async {}

  @override
  Future<void> setPlaybackSpeed(
    int playerId,
    double speed,
  ) async {}

  @override
  Future<void>
      setPreventsDisplaySleepDuringVideoPlayback(
    int playerId,
    bool preventsDisplaySleepDuringVideoPlayback,
  ) async {}

  @override
  Future<void> setMixWithOthers(
    bool mixWithOthers,
  ) async {}

  @override
  Future<Duration> getPosition(int playerId) async {
    return Duration.zero;
  }

  @override
  Future<void> seekTo(
    int playerId,
    Duration position,
  ) async {}

  @override
  Future<void> dispose(int playerId) async {
    disposedPlayers++;
  }
}

// --------------------------------------------------
// TEST VARIABLES
// --------------------------------------------------

late HeritageBotTestBackend backend;

late VideoPlayerPlatform originalVideoPlatform;

late FakeHeritageVideoPlatform fakeVideo;

// --------------------------------------------------
// TEST SETUP
// --------------------------------------------------

void main() {
  setUpAll(() async {
    backend = await HeritageBotTestBackend.install(
      accounts: [kVideoTourist],
    );

    originalVideoPlatform =
        VideoPlayerPlatform.instance;
  });

  setUp(() async {
    await backend.reset();

    backend.seedTourist(kVideoTourist);

    seedRegisteredSites(
      backend,
      [
        bundledSite('fort_san_pedro'),
      ],
    );

    await HeritageSiteService().refreshRuntimeSites();

    fakeVideo = FakeHeritageVideoPlatform();

    VideoPlayerPlatform.instance = fakeVideo;
  });

  tearDown(() {
    VideoPlayerPlatform.instance =
        originalVideoPlatform;
  });

  // --------------------------------------------------
  // INT-017 TEST
  // --------------------------------------------------

  testWidgets(
    'INT-017 - Load associated heritage video',
    (WidgetTester tester) async {
      usePhoneSurface(tester);

      // --------------------------------------------------
      // STEP 1: AUTHENTICATE TOURIST
      // --------------------------------------------------

      await signInBeforeLaunch(kVideoTourist);

      // --------------------------------------------------
      // STEP 2: RETRIEVE REGISTERED SITE
      // --------------------------------------------------

      final registeredSites =
          await HeritageSiteService().getAllSites();

      final site = registeredSites.singleWhere(
        (item) => item.id == 'fort_san_pedro',
      );

      expect(
        site.videoAsset,
        isNotNull,
        reason:
            'INT-017: Fort San Pedro must have '
            'an associated heritage video.',
      );

      final expectedAsset = site.videoAsset!.trim();

      expect(
        expectedAsset,
        isNotEmpty,
      );

      expect(
        expectedAsset.startsWith('assets/videos/'),
        isTrue,
        reason:
            'INT-017: This test expects a '
            'bundled video asset.',
      );

      // --------------------------------------------------
      // STEP 3: VERIFY VIDEO ASSET EXISTS
      // --------------------------------------------------

      // Unlike the simulated player, rootBundle
      // reads the actual registered Flutter asset.
      //
      // If this fails, check pubspec.yaml and
      // assets/videos/fort_san_pedro.mp4.

      final assetData = await rootBundle.load(
        expectedAsset,
      );

      expect(
        assetData.lengthInBytes,
        greaterThan(0),
        reason:
            'INT-017: The actual video file '
            'must exist and be registered '
            'in Flutter assets.',
      );

      // --------------------------------------------------
      // STEP 4: VERIFY MOCK VIDEO PLATFORM
      // --------------------------------------------------

      expect(
        identical(
          VideoPlayerPlatform.instance,
          fakeVideo,
        ),
        isTrue,
      );

      // --------------------------------------------------
      // STEP 5: MOUNT ACTUAL HERITAGE VIDEO PLAYER
      // --------------------------------------------------

      // The real site detail screen supplies
      // the title and asset path to this widget.
      //
      // Mounting it directly avoids unrelated
      // image downloads and off-screen scrolling.

      await tester.pumpWidget(
        testAppShell(
          home: Scaffold(
            body: Center(
              child: app.HeritageVideoPlayer(
                title: site.videoTitle,
                assetPath: expectedAsset,
              ),
            ),
          ),
        ),
      );

      // --------------------------------------------------
      // STEP 6: ALLOW VIDEO INITIALIZATION
      // --------------------------------------------------

      await tester.pump();

      await tester.pump(
        const Duration(milliseconds: 100),
      );

      await tester.pump();

      // --------------------------------------------------
      // STEP 7: VERIFY REAL PLAYER WIDGET
      // --------------------------------------------------

      final playerFinder = find.byType(
        app.HeritageVideoPlayer,
      );

      expect(
        playerFinder,
        findsOneWidget,
      );

      final player = tester.widget<
          app.HeritageVideoPlayer>(
        playerFinder,
      );

      // --------------------------------------------------
      // STEP 8: VERIFY PLAYER INITIALIZATION
      // --------------------------------------------------

      final playButtonFinder = find.text(
        'Play Video',
      );

      final playerReady =
          playButtonFinder.evaluate().length == 1;

      final mediaLoaded =
          fakeVideo.createdPlayers == 1 &&
          fakeVideo.loadedAsset == expectedAsset &&
          playerReady;

      // --------------------------------------------------
      // STEP 9: VERIFY CORRECT HERITAGE MEDIA
      // --------------------------------------------------

      final correctHeritageMediaShown =
          player.assetPath == expectedAsset &&
          player.title == site.videoTitle &&
          fakeVideo.loadedAsset == expectedAsset &&
          find.text(site.videoTitle)
                  .evaluate()
                  .isNotEmpty;

      // --------------------------------------------------
      // OBSERVED RESULTS
      // --------------------------------------------------

      final observed = <String, Object?>{
        'mediaLoaded': mediaLoaded,
        'correctHeritageMediaShown':
            correctHeritageMediaShown,
      };

      // --------------------------------------------------
      // FAILURE DIAGNOSTICS
      // --------------------------------------------------

      printOnFailure(
        'INT-017 observed=$observed\n'
        'Expected Asset=$expectedAsset\n'
        'Loaded Asset=${fakeVideo.loadedAsset}\n'
        'Video Title=${site.videoTitle}\n'
        'Player Widget Asset=${player.assetPath}\n'
        'Platform Init Calls=${fakeVideo.initCalls}\n'
        'Created Players=${fakeVideo.createdPlayers}\n'
        'Player Ready=$playerReady\n'
        'Asset Bytes=${assetData.lengthInBytes}',
      );

      // --------------------------------------------------
      // ORIGINAL EXPECTED RESULTS
      // --------------------------------------------------

      expect(
        observed['mediaLoaded'],
        equals(true),
        reason:
            'INT-017: Associated heritage video '
            'must initialize successfully.',
      );

      expect(
        observed['correctHeritageMediaShown'],
        equals(true),
        reason:
            'INT-017: The video must match '
            'the selected heritage site.',
      );

      // --------------------------------------------------
      // STEP 10: PLAY THE VIDEO
      // --------------------------------------------------

      expect(
        playButtonFinder,
        findsOneWidget,
        reason:
            'The initialized player must display '
            'an enabled Play Video button.',
      );

      await tester.tap(playButtonFinder);

      await tester.pump(
        const Duration(milliseconds: 20),
      );

      // Verify command reached native player mock.
      expect(
        fakeVideo.playCalls,
        greaterThan(0),
        reason:
            'INT-017: The actual player must '
            'send a playback command.',
      );

      // --------------------------------------------------
      // STEP 11: STOP AND CLEAN UP
      // --------------------------------------------------

      await unmountApp(tester);

      print(
        'INT-017 verification completed: '
        'asset=$expectedAsset, '
        'createCalls=${fakeVideo.createdPlayers}, '
        'playCalls=${fakeVideo.playCalls}',
      );
    },
  );
}
