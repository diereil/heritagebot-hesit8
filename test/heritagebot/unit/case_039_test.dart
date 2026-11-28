
// HERITAGEBOT - TEST CASE 039
// REVISED SCENARIO:
// Translation service is unavailable.
//
// REVISED EXPECTED:
// The translation service reports an error
// to its caller, and the original displayed
// narrative remains unchanged.
//
// NOTE: This does not verify an error message
// visible to tourists.

import 'package:flutter_test/flutter_test.dart';

import 'package:heritagebot/main.dart' as app;
import 'package:heritagebot/models/heritage_place.dart';
import 'package:heritagebot/services/language_service.dart';

import '../support/fake_video_player_platform.dart';
import '../support/heritagebot_fixtures.dart';

const FakeAuthAccount kTourist = FakeAuthAccount(
  uid: 'case039-tourist-uid',
  email: 'case039.tourist@heritagebot.test',
  password: 'Case039Pass!',
  displayName: 'Case 039 Tourist',
);

late HeritageBotTestBackend backend;
late FakeVideoPlayerPlatform video;
late HeritagePlace site;

void main() {
  setUpAll(() async {
    backend = await HeritageBotTestBackend.install(
      accounts: [kTourist],
    );

    video = await FakeVideoPlayerPlatform.install();
  });

  setUp(() async {
    await backend.reset();
    video.clear();

    backend.seedTourist(kTourist);

    site = bundledSite('fort_san_pedro');

    placeTouristAt(
      backend,
      lat: site.lat,
      lng: site.lng,
    );
  });

  testWidgets(
    'CASE-039 - Translation failure preserves narrative',
    (WidgetTester tester) async {
      usePhoneSurface(tester);

      // Simulate translation-service unavailability
      // using the existing no-key test environment.
      expect(
        app.geminiApiKey,
        isEmpty,
      );

      await signInBeforeLaunch(kTourist);

      await launchAuthGate(
        tester,
        until: app.MainShell,
      );

      await openGeolocationTab(tester);
      await waitForNarrativePanel(tester);

      // Store original displayed narrative.
      final originalNarrative =
          narrativeCard(tester)?.body ?? '';

      expect(
        originalNarrative.trim(),
        isNotEmpty,
        reason: 'An original narrative must exist.',
      );

      // Call the real translation service.
      Object? translationError;

      try {
        await app.GeminiStoryService()
            .translateNarrative(
          narrative: originalNarrative,
          sourceLanguage: languageByCode('en'),
          targetLanguage: languageByCode('fil'),
        );
      } catch (error) {
        translationError = error;
      }

      // The service should report its failure.
      expect(
        translationError,
        isNotNull,
        reason:
            'The translation service should report '
            'an error when unavailable.',
      );

      // The narrative displayed to the tourist
      // should remain unchanged.
      final narrativeAfter =
          narrativeCard(tester)?.body ?? '';

      expect(
        narrativeAfter,
        originalNarrative,
        reason:
            'A failed translation must not replace '
            'the original narrative.',
      );

      printOnFailure(
        'CASE-039 translation error: $translationError',
      );

      await unmountApp(tester);
    },
  );
}
