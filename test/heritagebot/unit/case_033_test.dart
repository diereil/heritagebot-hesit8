
// HERITAGEBOT - TEST CASE 033
//
// Proponent: Reil Esdrelon
// Module: Tourist Heritage Access
// Unit: AI Historical Narrative
//
// Description:
// No verified historical source data is available.
//
// Expected:
// 1. Existing no-source warning is displayed.
// 2. No historical narrative is displayed.
// 3. Application remains stable.
//
// TEST TYPE:
// Flutter widget test (host VM).
//
// REAL PRODUCTION CODE:
// Existing HeritageBot application and narrative UI.
//
// MOCKED:
// Firebase platform and video player.
//
// No physical device.
// No live Firebase.
// No production lib/ changes.

import 'package:flutter_test/flutter_test.dart';

import 'package:heritagebot/main.dart' as app;
import 'package:heritagebot/models/heritage_place.dart';
import 'package:heritagebot/services/heritage_site_service.dart';

import '../support/fake_video_player_platform.dart';
import '../support/heritagebot_fixtures.dart';

// --------------------------------------------------
// TEST ACCOUNT
// --------------------------------------------------

const FakeAuthAccount kTourist = FakeAuthAccount(
  uid: 'case033-tourist-uid',
  email: 'case033.tourist@heritagebot.test',
  password: 'Case033Pass!',
  displayName: 'Case 033 Tourist',
);

// --------------------------------------------------
// TEST HERITAGE SITE
// --------------------------------------------------

const HeritagePlace kSiteWithoutSources = HeritagePlace(
  id: 'site_with_no_verified_sources',
  name: 'Old Parian Marker',
  location: 'Colon Street, Cebu City',
  lat: 10.31570,
  lng: 123.88540,
  videoTitle: '',
  wikipediaTitle: '',
  detectionRadiusMeters: 20000,
  historicalFacts: '',
);

// --------------------------------------------------
// ACTUAL EXISTING PRODUCTION MESSAGE
// --------------------------------------------------

const String kExpectedWarning =
    'Gemini AI is not configured. '
    'Narratives need a configured API key '
    'and approved historical sources.';

// Normalize whitespace for stable text comparison.
String normalizeText(String value) {
  return value
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim()
      .toLowerCase();
}

// --------------------------------------------------
// TEST BACKEND
// --------------------------------------------------

late HeritageBotTestBackend backend;
late FakeVideoPlayerPlatform video;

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

    // Seed tourist account.
    backend.seedTourist(kTourist);

    // Register a site with no historical facts.
    seedRegisteredSites(
      backend,
      [
        ...defaultHeritagePlaces,
        kSiteWithoutSources,
      ],
    );

    // Simulate tourist location at test site.
    placeTouristAt(
      backend,
      lat: kSiteWithoutSources.lat,
      lng: kSiteWithoutSources.lng,
    );
  });

  testWidgets(
    'CASE-033 - No verified sources: '
    'warning displayed without historical narrative',
    (WidgetTester tester) async {
      usePhoneSurface(tester);

      // --------------------------------------------
      // STEP 1: INITIALIZE HERITAGE SITES
      // --------------------------------------------

      await HeritageSiteService()
          .initializeRuntimeSites();

      final runtimeSite = heritagePlaces.singleWhere(
        (site) =>
            site.id == kSiteWithoutSources.id,
      );

      // --------------------------------------------
      // STEP 2: VERIFY NO HISTORICAL FACTS
      // --------------------------------------------

      expect(
        runtimeSite.historicalFacts.trim(),
        isEmpty,
        reason:
            'CASE-033: The site must not contain '
            'historical facts.',
      );

      // --------------------------------------------
      // STEP 3: VERIFY EMPTY KNOWLEDGE BASE
      // --------------------------------------------

      final historicalDocuments =
          backend.firestore.documents.keys.where(
        (key) =>
            key.startsWith('historical_contents/'),
      );

      expect(
        historicalDocuments,
        isEmpty,
        reason:
            'CASE-033: No historical knowledge '
            'base documents should be available.',
      );

      // --------------------------------------------
      // STEP 4: AUTHENTICATE TOURIST
      // --------------------------------------------

      await signInBeforeLaunch(kTourist);

      // --------------------------------------------
      // STEP 5: OPEN REAL APPLICATION
      // --------------------------------------------

      await launchAuthGate(
        tester,
        until: app.MainShell,
      );

      // --------------------------------------------
      // STEP 6: OPEN GEOLOCATION TAB
      // --------------------------------------------

      await openGeolocationTab(tester);

      // --------------------------------------------
      // STEP 7: WAIT FOR EXISTING MESSAGE
      // --------------------------------------------

      // The production application uses its
      // existing narrative panel to display
      // the no-source warning.

      await waitForNarrativePanel(tester);

      // Allow final interface updates.
      await tester.pump(
        const Duration(milliseconds: 350),
      );

      // --------------------------------------------
      // STEP 8: READ ACTUAL NARRATIVE CARD
      // --------------------------------------------

      final card = narrativeCard(tester);

      final cardExists = card != null;

      final cardTitle = card?.title ?? '';

      final cardBody = card?.body ?? '';

      final normalizedBody = normalizeText(cardBody);

      final normalizedWarning =
          normalizeText(kExpectedWarning);

      // --------------------------------------------
      // STEP 9: VERIFY EXPECTED WARNING
      // --------------------------------------------

      final warningDisplayed =
          cardExists &&
          normalizedBody.contains(normalizedWarning);

      // --------------------------------------------
      // STEP 10: VERIFY NO NARRATIVE DISPLAYED
      // --------------------------------------------

      // A warning inside the narrative card is
      // NOT itself a historical narrative.
      //
      // Require the card body to contain only
      // the existing warning message.
      //
      // This rejects additional historical
      // storytelling appended to the warning.

      final noNarrativeDisplayed =
          cardExists &&
          normalizedBody == normalizedWarning;

      // --------------------------------------------
      // STEP 11: VERIFY CARD TITLE
      // --------------------------------------------

      final correctCardTitle =
          cardTitle == en('contextStoryTitle');

      // --------------------------------------------
      // STEP 12: CHECK APPLICATION STABILITY
      // --------------------------------------------

      final unexpectedError =
          tester.takeException();

      final mainShellVisible =
          find.byType(app.MainShell)
              .evaluate()
              .isNotEmpty;

      final appDidNotCrash =
          mainShellVisible &&
          unexpectedError == null;

      // --------------------------------------------
      // STEP 13: OBSERVED RESULTS
      // --------------------------------------------

      final observed = <String, bool>{
        'noSourceMessageDisplayed':
            warningDisplayed,
        'noNarrativeDisplayed':
            noNarrativeDisplayed,
        'appDidNotCrash':
            appDidNotCrash,
      };

      // --------------------------------------------
      // STEP 14: PRINT TEST RESULTS
      // --------------------------------------------

      print(
        '\n========== CASE-033 RESULT ==========\n'
        'Observed=$observed\n'
        'Knowledge Base Empty='
        '${historicalDocuments.isEmpty}\n'
        'Historical Facts Empty='
        '${runtimeSite.historicalFacts.trim().isEmpty}\n'
        'Narrative Card Exists=$cardExists\n'
        'Card Title=$cardTitle\n'
        'Card Body=$cardBody\n'
        'Expected Warning=$kExpectedWarning\n'
        'Warning Displayed=$warningDisplayed\n'
        'No Narrative Displayed='
        '$noNarrativeDisplayed\n'
        'Correct Card Title=$correctCardTitle\n'
        'Application Stable=$appDidNotCrash\n'
        'Unexpected Error=$unexpectedError\n'
        '====================================\n',
      );

      // --------------------------------------------
      // STEP 15: REQUIRED ASSERTIONS
      // --------------------------------------------

      expect(
        observed['noSourceMessageDisplayed'],
        equals(true),
        reason:
            'CASE-033: The existing application '
            'must display its no-source warning.',
      );

      expect(
        observed['noNarrativeDisplayed'],
        equals(true),
        reason:
            'CASE-033: No historical narrative '
            'must appear when no verified '
            'sources are available.',
      );

      expect(
        correctCardTitle,
        equals(true),
        reason:
            'CASE-033: The existing narrative '
            'card title must remain correct.',
      );

      expect(
        observed['appDidNotCrash'],
        equals(true),
        reason:
            'CASE-033: Application must remain '
            'stable without historical sources.',
      );

      // --------------------------------------------
      // STEP 16: CLEANUP
      // --------------------------------------------

      await unmountApp(tester);
    },
  );
}
