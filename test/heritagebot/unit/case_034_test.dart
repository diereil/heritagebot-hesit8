
// HERITAGEBOT - TEST CASE 034
//
// Proponent: Reil Esdrelon
// Module: Tourist Heritage Access
// Unit: AI Historical Narrative
//
// Description:
// Gemini API key is unavailable.
//
// EXPECTED RESULTS:
// 1. aiErrorMessageDisplayed = true
// 2. noNarrativeDisplayed = true
// 3. appDidNotCrash = true
//
// REAL CODE UNDER TEST:
// HeritageBot MainShell
// GeolocationScreen
// NarrativeAutoPlaybackPanel
//
// TEST ENVIRONMENT:
// Fake Firebase
// Fake video player
// No physical device
// No live Gemini requests
// No production lib/ changes
//
// IMPORTANT:
// This test verifies the desired behavior.
// It must fail if production displays historical
// storytelling instead of only an AI error message.

import 'package:flutter_test/flutter_test.dart';

import 'package:heritagebot/main.dart' as app;
import 'package:heritagebot/models/heritage_place.dart';

import '../support/fake_video_player_platform.dart';
import '../support/heritagebot_fixtures.dart';

// --------------------------------------------------
// TEST ACCOUNT
// --------------------------------------------------

const FakeAuthAccount kTourist = FakeAuthAccount(
  uid: 'case034-tourist-uid',
  email: 'case034.tourist@heritagebot.test',
  password: 'Case034Pass!',
  displayName: 'Case 034 Tourist',
);

// --------------------------------------------------
// EXPECTED PRODUCTION ERROR MESSAGE
// --------------------------------------------------

const String kExpectedAiError =
    'Gemini AI is not configured. '
    'Narratives need a configured API key '
    'and approved historical sources.';

// --------------------------------------------------
// TEXT NORMALIZATION
// --------------------------------------------------

String normalizeText(String text) {
  return text
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim()
      .toLowerCase();
}

// --------------------------------------------------
// TEST BACKEND
// --------------------------------------------------

late HeritageBotTestBackend backend;
late FakeVideoPlayerPlatform video;
late HeritagePlace site;

// --------------------------------------------------
// MAIN TEST
// --------------------------------------------------

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    backend = await HeritageBotTestBackend.install(
      accounts: [kTourist],
    );

    video = await FakeVideoPlayerPlatform.install();
  });

  setUp(() async {
    await backend.reset();

    video.clear();

    // Register tourist account.
    backend.seedTourist(kTourist);

    // Select Fort San Pedro.
    site = bundledSite('fort_san_pedro');

    // Register heritage sites.
    seedRegisteredSites(
      backend,
      [
        ...defaultHeritagePlaces,
      ],
    );

    // Simulate tourist at Fort San Pedro.
    placeTouristAt(
      backend,
      lat: site.lat,
      lng: site.lng,
    );
  });

  testWidgets(
    'CASE-034 - Missing Gemini API key: '
    'AI error displayed without narrative',
    (WidgetTester tester) async {
      usePhoneSurface(tester);

      // --------------------------------------------
      // STEP 1: VERIFY GEMINI API KEY IS MISSING
      // --------------------------------------------

      expect(
        app.geminiApiKey,
        isEmpty,
        reason:
            'CASE-034: Gemini API key must '
            'be unavailable for this test.',
      );

      // --------------------------------------------
      // STEP 2: AUTHENTICATE TOURIST
      // --------------------------------------------

      await signInBeforeLaunch(kTourist);

      // --------------------------------------------
      // STEP 3: OPEN REAL APPLICATION
      // --------------------------------------------

      await launchAuthGate(
        tester,
        until: app.MainShell,
      );

      // --------------------------------------------
      // STEP 4: OPEN GEOLOCATION SCREEN
      // --------------------------------------------

      await openGeolocationTab(tester);

      // --------------------------------------------
      // STEP 5: WAIT FOR NARRATIVE PANEL
      // --------------------------------------------

      await waitForNarrativePanel(tester);

      await tester.pump(
        const Duration(milliseconds: 350),
      );

      // --------------------------------------------
      // STEP 6: VERIFY PANEL EXISTS
      // --------------------------------------------

      final panelVisible = find
          .byType(app.NarrativeAutoPlaybackPanel)
          .evaluate()
          .isNotEmpty;

      expect(
        panelVisible,
        isTrue,
        reason:
            'CASE-034: Narrative panel must '
            'remain accessible during AI failure.',
      );

      // --------------------------------------------
      // STEP 7: READ ACTUAL NARRATIVE CARD
      // --------------------------------------------

      final card = narrativeCard(tester);

      final cardExists = card != null;

      final cardTitle = card?.title ?? '';

      final cardBody = card?.body ?? '';

      final normalizedBody =
          normalizeText(cardBody);

      final normalizedExpected =
          normalizeText(kExpectedAiError);

      // --------------------------------------------
      // STEP 8: VERIFY AI ERROR MESSAGE
      // --------------------------------------------

      final aiErrorMessageDisplayed =
          cardExists &&
          normalizedBody.contains(
            normalizedExpected,
          );

      // --------------------------------------------
      // STEP 9: VERIFY NO HISTORICAL NARRATIVE
      // --------------------------------------------

      // An AI error message is not a historical
      // narrative.
      //
      // The card must contain only the expected
      // error message, without additional
      // historical storytelling.

      final noNarrativeDisplayed =
          cardExists &&
          normalizedBody == normalizedExpected;

      // --------------------------------------------
      // STEP 10: VERIFY APPLICATION STABILITY
      // --------------------------------------------

      final unexpectedError =
          tester.takeException();

      final mainShellVisible = find
          .byType(app.MainShell)
          .evaluate()
          .isNotEmpty;

      final appDidNotCrash =
          mainShellVisible &&
          unexpectedError == null;

      // --------------------------------------------
      // STEP 11: OBSERVED RESULTS
      // --------------------------------------------

      final observed = <String, bool>{
        'aiErrorMessageDisplayed':
            aiErrorMessageDisplayed,
        'noNarrativeDisplayed':
            noNarrativeDisplayed,
        'appDidNotCrash':
            appDidNotCrash,
      };

      // --------------------------------------------
      // STEP 12: PRINT TEST RESULTS
      // --------------------------------------------

      print(
        '\n========== CASE-034 RESULT ==========\n'
        'Observed=$observed\n'
        'Gemini API Key Empty='
        '${app.geminiApiKey.isEmpty}\n'
        'Heritage Site=${site.name}\n'
        'Narrative Panel Visible=$panelVisible\n'
        'Narrative Card Exists=$cardExists\n'
        'Card Title=$cardTitle\n'
        'Card Body=$cardBody\n'
        'Expected AI Error=$kExpectedAiError\n'
        'AI Error Displayed='
        '$aiErrorMessageDisplayed\n'
        'No Narrative Displayed='
        '$noNarrativeDisplayed\n'
        'Application Stable=$appDidNotCrash\n'
        'Unexpected Error=$unexpectedError\n'
        '====================================\n',
      );

      // --------------------------------------------
      // STEP 13: REQUIRED ASSERTIONS
      // --------------------------------------------

      expect(
        observed['aiErrorMessageDisplayed'],
        equals(true),
        reason:
            'CASE-034: The application must '
            'display an appropriate AI error '
            'when the Gemini API key is missing.',
      );

      expect(
        observed['noNarrativeDisplayed'],
        equals(true),
        reason:
            'CASE-034: No historical narrative '
            'must be displayed when Gemini '
            'is not configured.',
      );

      expect(
        observed['appDidNotCrash'],
        equals(true),
        reason:
            'CASE-034: The application must '
            'remain stable when the Gemini '
            'API key is unavailable.',
      );

      // --------------------------------------------
      // STEP 14: CLEANUP
      // --------------------------------------------

      await unmountApp(tester);
    },
  );
}
