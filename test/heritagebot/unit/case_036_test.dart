
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:heritagebot/main.dart' as app;
import 'package:heritagebot/models/heritage_place.dart';
import 'package:heritagebot/services/heritage_site_service.dart';
import 'package:heritagebot/services/gemini_embedding_service.dart';
import 'package:heritagebot/services/narrative_source_formatter.dart';

import '../support/fake_video_player_platform.dart';
import '../support/heritagebot_fixtures.dart';

// ======================================================
// HERITAGEBOT - TEST CASE 036
// ======================================================
//
// Proponent: Reil Esdrelon
// Module: Tourist Heritage Access
// Unit: Video and Audio Narrative
//
// Description:
// Play audio narration.
//
// Expected Result:
// Start audio for selected narrative.
//
// Test environment:
// Flutter widget test on Windows host VM.
//
// Real code tested:
// GeolocationScreen
// -> NarrativeAutoPlaybackPanel
// -> NarrativeAudioService
// -> flutter_tts
//
// Mocked:
// Firebase, GPS, Gemini HTTP, video player,
// and native text-to-speech.
//
// No production lib/ modifications.
// ======================================================

const FakeAuthAccount kTourist = FakeAuthAccount(
  uid: 'case036-tourist-uid',
  email: 'case036.tourist@heritagebot.test',
  password: 'Case036Pass!',
  displayName: 'Case 036 Tourist',
);

const String kSourceId =
    'case036-casa-gorordo-source';

const String kSourceTitle =
    'Casa Gorordo Historical Test Record';

// HTTPS fixture for the citation validator.
// This is a simulated approved test record,
// not independent proof of historical accuracy.
const String kSourceUrl =
    'https://example.com/casa-gorordo-test-source';

late HeritageBotTestBackend backend;
late FakeVideoPlayerPlatform video;
late HeritagePlace site;

// ======================================================
// SEED APPROVED HISTORICAL SOURCE
// ======================================================

void seedApprovedHistoricalSource() {
  final embedding = List<double>.filled(
    GeminiEmbeddingService.outputDimensions,
    0.01,
  );

  final sourceDocument = <String, dynamic>{
    'id': kSourceId,
    'siteId': site.id,
    'siteName': site.name,
    'heritageSiteId': site.id,
    'title': kSourceTitle,
    'content': site.historicalFacts,
    'historicalContent': site.historicalFacts,
    'sourceTitle': kSourceTitle,
    'sourceUrl': kSourceUrl,
    'isApproved': true,
    'isIndexed': true,
    'status': 'approved',
    'embedding': embedding,
    'embeddingModel':
        GeminiEmbeddingService.modelName,
    'createdAtMillis': 0,
    'updatedAtMillis': 0,
  };

  // Consistent with the source fixture
  // used in CASE-032.
  const collections = <String>[
    'historical_content',
    'historical_contents',
    'knowledge_base',
    'knowledge_base_contents',
  ];

  for (final collection in collections) {
    backend.firestore.seedDocument(
      '$collection/$kSourceId',
      Map<String, dynamic>.from(sourceDocument),
    );
  }
}

// ======================================================
// MAIN TEST
// ======================================================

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

    backend.seedTourist(kTourist);

    site = bundledSite('casa_gorordo');

    // Register Casa Gorordo Museum.
    seedRegisteredSites(
      backend,
      [
        ...defaultHeritagePlaces,
        site,
      ],
    );

    // Provide approved historical content
    // before AI narrative generation.
    seedApprovedHistoricalSource();

    // Place tourist at Casa Gorordo Museum.
    placeTouristAt(
      backend,
      lat: site.lat,
      lng: site.lng,
    );
  });

  testWidgets(
    'CASE-036 - Play audio narration: '
    'audio starts for the selected narrative',
    (WidgetTester tester) async {
      usePhoneSurface(tester);

      // ----------------------------------------
      // STEP 1: CHECK TEST API KEY
      // ----------------------------------------

      const apiKey = String.fromEnvironment(
        'GEMINI_API_KEY',
      );

      expect(
        apiKey,
        isNotEmpty,
        reason:
            'CASE-036 requires the dummy Gemini '
            'key supplied through --dart-define.',
      );

      // ----------------------------------------
      // STEP 2: PREPARE HISTORICAL NARRATIVE
      // ----------------------------------------

      final expectedNarrative = '''
Welcome to ${site.name}.

${site.historicalFacts} [H1]

This narration presents historical information from the registered HeritageBot record. [H1]
'''.trim();

      bool geminiRequested = false;
      bool promptContainsFacts = false;
      int embeddingCalls = 0;
      int generationCalls = 0;

      // ----------------------------------------
      // STEP 3: MOCK GEMINI HTTP
      // ----------------------------------------

      final client = MockClient(
        (http.Request request) async {
          final path = request.url.path;

          if (path.contains('embedContent')) {
            embeddingCalls++;

            final vector = List<double>.filled(
              GeminiEmbeddingService.outputDimensions,
              0.01,
            );

            return http.Response(
              jsonEncode({
                'embedding': {
                  'values': vector,
                },
                'embeddings': [
                  {'values': vector},
                ],
              }),
              200,
              headers: {
                'content-type': 'application/json',
              },
            );
          }

          if (path.contains('generateContent')) {
            generationCalls++;
            geminiRequested = true;

            promptContainsFacts =
                request.body.contains(
                  site.historicalFacts,
                );

            return http.Response(
              jsonEncode({
                'candidates': [
                  {
                    'content': {
                      'role': 'model',
                      'parts': [
                        {
                          'text': expectedNarrative,
                        },
                      ],
                    },
                    'finishReason': 'STOP',
                  },
                ],
              }),
              200,
              headers: {
                'content-type': 'application/json',
              },
            );
          }

          return http.Response(
            jsonEncode({
              'error': {
                'message':
                    'Unexpected test HTTP request: $path',
              },
            }),
            404,
          );
        },
      );

      // ----------------------------------------
      // STEP 4: RUN REAL APPLICATION
      // ----------------------------------------

      await http.runWithClient(
        () async {
          await HeritageSiteService()
              .initializeRuntimeSites();

          expect(
            heritagePlaces.map((s) => s.id),
            contains(site.id),
          );

          // Sign in as tourist.
          await signInBeforeLaunch(kTourist);

          await launchAuthGate(
            tester,
            until: app.MainShell,
          );

          // ------------------------------------
          // STEP 5: OPEN GEOLOCATION
          // ------------------------------------

          await openGeolocationTab(tester);

          await waitForNarrativePanel(tester);

          await pumpFor(
            tester,
            const Duration(milliseconds: 500),
          );

          // ------------------------------------
          // STEP 6: GET DISPLAYED NARRATIVE
          // ------------------------------------

          final card = narrativeCard(tester);

          expect(
            card,
            isNotNull,
            reason:
                'CASE-036: Narrative card '
                'must be displayed.',
          );

          final displayedNarrative =
              card!.body.trim();

          // ------------------------------------
          // STEP 7: GET REAL TTS CHANNEL CALLS
          // ------------------------------------

          final ttsCalls =
              backend.channels.ttsCalls;

          final spoken =
              backend.channels.spokenTexts;

          final languageCalls = ttsCalls
              .where(
                (call) =>
                    call.method == 'setLanguage',
              )
              .map(
                (call) => call.arguments.toString(),
              )
              .toList();

          final speakCalls = ttsCalls
              .where(
                (call) =>
                    call.method == 'speak',
              )
              .toList();

          // ------------------------------------
          // STEP 8: REJECT AI ERROR MESSAGES
          // ------------------------------------

          final normalized =
              displayedNarrative.toLowerCase();

          final aiUnavailable =
              normalized.contains(
                'gemini ai is not configured',
              ) ||
              normalized.contains(
                'no approved, source-linked',
              ) ||
              normalized.contains(
                'did not provide a valid citation',
              ) ||
              normalized.contains(
                'no historical narrative can be verified',
              );

          // ------------------------------------
          // STEP 9: VERIFY TTS WAS STARTED
          // ------------------------------------

          final audioPlaying =
              speakCalls.isNotEmpty &&
              spoken.length == 1 &&
              spoken.single.trim().isNotEmpty;

          // ------------------------------------
          // STEP 10: VERIFY CORRECT NARRATIVE
          // ------------------------------------

          final spokenNarrative =
              spoken.isEmpty
                  ? ''
                  : spoken.single.trim();

          final displayedStoryOnly =
              NarrativeSourceFormatter.storyOnly(
            displayedNarrative,
          );

          final spokenStoryOnly =
              NarrativeSourceFormatter.storyOnly(
            spokenNarrative,
          );

          final correctNarrativeSelected =
              audioPlaying &&
              !aiUnavailable &&
              card.title ==
                  en('contextStoryTitle') &&
              geminiRequested &&
              promptContainsFacts &&
              displayedStoryOnly ==
                  expectedNarrative &&
              spokenStoryOnly ==
                  displayedStoryOnly &&
              spokenNarrative.contains(
                site.name,
              ) &&
              spokenNarrative.contains(
                site.historicalFacts,
              ) &&
              spokenNarrative.contains('[H1]');

          // ------------------------------------
          // STEP 11: VERIFY ENGLISH LANGUAGE
          // ------------------------------------

          final correctLanguage =
              languageCalls.contains('en-US');

          // ------------------------------------
          // STEP 12: COLLECT OBSERVATIONS
          // ------------------------------------

          final observed = <String, bool>{
            'audioPlaying': audioPlaying,
            'correctNarrativeSelected':
                correctNarrativeSelected,
            'correctLanguage':
                correctLanguage,
            'geminiRequested':
                geminiRequested,
          };

          print('CASE-036 observed=$observed');

          print(
            'CASE-036 generationCalls='
            '$generationCalls',
          );

          print(
            'CASE-036 embeddingCalls='
            '$embeddingCalls',
          );

          print(
            'CASE-036 ttsMethods='
            '${ttsCalls.map((c) => c.method).toList()}',
          );

          print(
            'CASE-036 setLanguage='
            '$languageCalls',
          );

          print(
            'CASE-036 spoken=$spoken',
          );

          printOnFailure(
            'CASE-036 diagnostics:\n'
            'observed=$observed\n'
            'expectedNarrative=$expectedNarrative\n'
            'displayedNarrative=$displayedNarrative\n'
            'spokenNarrative=$spokenNarrative',
          );

          // ====================================
          // STEP 13: FINAL ASSERTIONS
          // ====================================

          expect(
            geminiRequested,
            isTrue,
            reason:
                'CASE-036: The application '
                'must request a source-grounded '
                'historical narrative.',
          );

          expect(
            promptContainsFacts,
            isTrue,
            reason:
                'CASE-036: The narrative prompt '
                'must contain the site record.',
          );

          expect(
            audioPlaying,
            isTrue,
            reason:
                'CASE-036: TTS must receive '
                'a nonempty speak request.',
          );

          expect(
            correctNarrativeSelected,
            isTrue,
            reason:
                'CASE-036: TTS must narrate '
                'the historical story for '
                'Casa Gorordo Museum, not an error.',
          );

          expect(
            correctLanguage,
            isTrue,
            reason:
                'CASE-036: Narration must '
                'use English (en-US).',
          );

          // ------------------------------------
          // STEP 14: CLEANUP
          // ------------------------------------

          await unmountApp(tester);
        },
        () => client,
      );
    },
  );
}
