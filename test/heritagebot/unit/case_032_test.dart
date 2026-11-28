
import 'dart:convert';

import 'package:flutter/material.dart';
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

// =====================================================
// HERITAGEBOT - TEST CASE 032
// =====================================================
//
// Proponent: Reil Esdrelon
// Module: Tourist Heritage Access
// Unit: AI Historical Narrative
//
// Description:
// Request narrative for supported site.
//
// Expected Result:
// Show narrative grounded in site records.
//
// TEST TYPE:
// Flutter widget test, Windows host VM.
//
// MOCKED:
// Firebase, GPS, Gemini API, TTS, Video Player.
//
// NO PRODUCTION lib/ MODIFICATIONS.
//
// This test verifies:
// 1. Correct heritage site detection.
// 2. Approved historical source retrieval.
// 3. Gemini narrative generation request.
// 4. Verified historical facts in the prompt.
// 5. Historical narrative displayed in the app.
// 6. Valid [H1] citation in the narrative.
// 7. Displayed story matches mocked Gemini output.
//
// =====================================================

// TEST TOURIST ACCOUNT

const FakeAuthAccount kTourist = FakeAuthAccount(
  uid: 'case032-tourist-uid',
  email: 'case032.tourist@heritagebot.test',
  password: 'Case032Pass!',
  displayName: 'Case 032 Tourist',
);

// HERITAGE SITE FIXTURE

const HeritagePlace kSite = kMagellansCross;

const String kSourceId =
    'case032-approved-source';

const String kSourceTitle =
    'Verified Historical Record of Magellans Cross';

const String kSourceUrl =
    'https://www.loc.gov/item/2021666208/';

late HeritageBotTestBackend backend;
late FakeVideoPlayerPlatform video;

// =====================================================
// SEED APPROVED HISTORICAL SOURCE
// =====================================================

void seedApprovedHistoricalSource() {
  final embedding = List<double>.filled(
    GeminiEmbeddingService.outputDimensions,
    0.01,
  );

  final document = <String, dynamic>{
    'id': kSourceId,
    'siteId': kSite.id,
    'siteName': kSite.name,
    'heritageSiteId': kSite.id,
    'title': kSourceTitle,
    'content': kSite.historicalFacts,
    'historicalContent': kSite.historicalFacts,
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

  // Retain the fixture configuration that
  // successfully reached Gemini generation
  // in the previous CASE-032 execution.

  const collections = <String>[
    'historical_content',
    'historical_contents',
    'knowledge_base',
    'knowledge_base_contents',
  ];

  for (final collection in collections) {
    backend.firestore.seedDocument(
      '$collection/$kSourceId',
      Map<String, dynamic>.from(document),
    );
  }

  print(
    'CASE-032 approved source seeded '
    'for ${kSite.name}',
  );
}

// =====================================================
// MAIN TEST
// =====================================================

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  // ---------------------------------------------------
  // SETUP ALL
  // ---------------------------------------------------

  setUpAll(() async {
    backend = await HeritageBotTestBackend.install(
      accounts: [kTourist],
    );

    video = await FakeVideoPlayerPlatform.install();
  });

  // ---------------------------------------------------
  // SETUP
  // ---------------------------------------------------

  setUp(() async {
    await backend.reset();

    video.clear();

    backend.seedTourist(kTourist);

    seedRegisteredSites(
      backend,
      [
        ...defaultHeritagePlaces,
        kSite,
      ],
    );

    // Add approved historical knowledge-base record.
    seedApprovedHistoricalSource();

    // Simulate tourist GPS at Magellan's Cross.
    placeTouristAt(
      backend,
      lat: kSite.lat,
      lng: kSite.lng,
    );
  });

  // ===================================================
  // CASE-032 TEST
  // ===================================================

  testWidgets(
    'CASE-032 - Request narrative for supported site: '
    'narrative is grounded in the site record',
    (WidgetTester tester) async {
      usePhoneSurface(tester);

      // -----------------------------------------------
      // STEP 1: CHECK TEST API CONFIGURATION
      // -----------------------------------------------

      const apiKey = String.fromEnvironment(
        'GEMINI_API_KEY',
      );

      expect(
        apiKey,
        isNotEmpty,
        reason:
            'CASE-032 requires a dummy Gemini API '
            'key through --dart-define.',
      );

      // -----------------------------------------------
      // STEP 2: PREPARE VERIFIED HISTORICAL NARRATIVE
      // -----------------------------------------------

      // The first retrieved source uses citation [H1].
      // Historical facts come directly from kSite.

      final expectedNarrative = '''
Welcome to ${kSite.name}.

${kSite.historicalFacts} [H1]

These historical details are based on HeritageBot's approved site records. [H1]
'''.trim();

      bool geminiRequestReceived = false;
      bool geminiPromptIncludedFacts = false;

      int generationCalls = 0;
      int embeddingCalls = 0;

      // -----------------------------------------------
      // STEP 3: MOCK GEMINI HTTP REQUESTS
      // -----------------------------------------------

      final client = MockClient(
        (http.Request request) async {
          final path = request.url.path;

          // MOCK VECTOR EMBEDDING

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
                  {
                    'values': vector,
                  },
                ],
              }),
              200,
              headers: {
                'content-type': 'application/json',
              },
            );
          }

          // MOCK HISTORICAL NARRATIVE GENERATION

          if (path.contains('generateContent')) {
            generationCalls++;

            geminiRequestReceived = true;

            // Verify approved facts reached Gemini.
            geminiPromptIncludedFacts =
                request.body.contains(
                  kSite.historicalFacts,
                );

            // Respond using historical facts
            // and a valid source citation.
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

          // Reject unexpected requests.
          return http.Response(
            jsonEncode({
              'error': {
                'message':
                    'Unexpected HTTP request: $path',
              },
            }),
            404,
          );
        },
      );

      // -----------------------------------------------
      // STEP 4: RUN REAL APPLICATION WITH MOCK HTTP
      // -----------------------------------------------

      await http.runWithClient(
        () async {
          // Load administrator-registered sites.

          await HeritageSiteService()
              .initializeRuntimeSites();

          expect(
            heritagePlaces.map((site) => site.id),
            contains(kSite.id),
          );

          final registeredSite =
              heritagePlaces.singleWhere(
            (site) => site.id == kSite.id,
          );

          expect(
            registeredSite.historicalFacts.trim(),
            isNotEmpty,
          );

          // -------------------------------------------
          // STEP 5: AUTHENTICATE TOURIST
          // -------------------------------------------

          await signInBeforeLaunch(kTourist);

          await launchAuthGate(
            tester,
            until: app.MainShell,
          );

          // -------------------------------------------
          // STEP 6: OPEN GEOLOCATION MAP
          // -------------------------------------------

          await openGeolocationTab(tester);

          await pumpUntilFound(
            tester,
            find.byType(app.GeolocationScreen),
          );

          // -------------------------------------------
          // STEP 7: WAIT FOR HISTORICAL NARRATIVE
          // -------------------------------------------

          await waitForNarrativePanel(tester);

          await pumpFor(
            tester,
            const Duration(milliseconds: 500),
          );

          // -------------------------------------------
          // STEP 8: VERIFY NARRATIVE PANEL
          // -------------------------------------------

          final sheet = find.byType(BottomSheet);

          final panel = find.descendant(
            of: sheet,
            matching: find.byType(
              app.NarrativeAutoPlaybackPanel,
            ),
          );

          final narrativePanelOpened =
              sheet.evaluate().isNotEmpty &&
              panel.evaluate().isNotEmpty;

          // -------------------------------------------
          // STEP 9: VERIFY CORRECT HERITAGE SITE
          // -------------------------------------------

          final correctSiteDetected =
              find.descendant(
                of: sheet,
                matching: find.text(
                  registeredSite.name,
                ),
              ).evaluate().isNotEmpty;

          // -------------------------------------------
          // STEP 10: READ DISPLAYED STORY
          // -------------------------------------------

          final card = narrativeCard(tester);

          final story = card?.body ?? '';

          final normalizedStory =
              story.toLowerCase();

          // -------------------------------------------
          // STEP 11: REJECT ERROR RESPONSES
          // -------------------------------------------

          final aiUnavailable =
              normalizedStory.contains(
                'gemini ai is not configured',
              ) ||
              normalizedStory.contains(
                'no approved, source-linked',
              ) ||
              normalizedStory.contains(
                'did not provide a valid citation',
              ) ||
              normalizedStory.contains(
                'no historical narrative can be verified',
              );

          // -------------------------------------------
          // STEP 12: VERIFY NARRATIVE AVAILABILITY
          // -------------------------------------------

          final narrativeAvailable =
              card != null &&
              card.title ==
                  en('contextStoryTitle') &&
              story.trim().isNotEmpty &&
              !aiUnavailable;

          // -------------------------------------------
          // STEP 13: VERIFY HISTORICAL FACTS
          // -------------------------------------------

          final containsSiteName =
              story.contains(registeredSite.name);

          final containsHistoricalFacts =
              story.contains(
                registeredSite.historicalFacts,
              );

          // -------------------------------------------
          // STEP 14: VERIFY VALID CITATION
          // -------------------------------------------

          final containsCitation =
              story.contains('[H1]');

          final storyOnly =
              NarrativeSourceFormatter.storyOnly(
            story,
          );

          // -------------------------------------------
          // STEP 15: VERIFY HISTORICAL GROUNDING
          // -------------------------------------------

          // CASE-032 tests historical narrative
          // generation and content grounding.
          //
          // The RAG reference footer is separate
          // from the displayed narrative body.
          //
          // We verify the in-text citation and
          // the approved facts instead of requiring
          // footer text inside the story card.

          final groundedInSiteSources =
              narrativeAvailable &&
              correctSiteDetected &&
              containsSiteName &&
              containsHistoricalFacts &&
              containsCitation &&
              geminiPromptIncludedFacts &&
              geminiRequestReceived;

          // -------------------------------------------
          // STEP 16: COLLECT OBSERVATIONS
          // -------------------------------------------

          final observed = <String, bool>{
            'narrativePanelOpened':
                narrativePanelOpened,
            'correctSiteDetected':
                correctSiteDetected,
            'narrativeAvailable':
                narrativeAvailable,
            'groundedInSiteSources':
                groundedInSiteSources,
            'geminiRequestReceived':
                geminiRequestReceived,
            'validCitationDisplayed':
                containsCitation,
          };

          // -------------------------------------------
          // STEP 17: TERMINAL RESULTS
          // -------------------------------------------

          print('CASE-032 observed=$observed');

          print(
            'CASE-032 site=${registeredSite.name}',
          );

          print(
            'CASE-032 generationCalls='
            '$generationCalls',
          );

          print(
            'CASE-032 embeddingCalls='
            '$embeddingCalls',
          );

          print(
            'CASE-032 promptIncludedFacts='
            '$geminiPromptIncludedFacts',
          );

          print(
            'CASE-032 containsCitation='
            '$containsCitation',
          );

          print(
            'CASE-032 containsSiteName='
            '$containsSiteName',
          );

          print(
            'CASE-032 containsHistoricalFacts='
            '$containsHistoricalFacts',
          );

          print(
            'CASE-032 aiUnavailable='
            '$aiUnavailable',
          );

          print(
            'CASE-032 narrative=$story',
          );

          printOnFailure(
            'CASE-032 diagnostics:\n'
            'observed=$observed\n'
            'expectedFacts=${registeredSite.historicalFacts}\n'
            'actualNarrative=$story',
          );

          // ===========================================
          // STEP 18: FINAL EXPECTED RESULT ASSERTIONS
          // ===========================================

          // Verify narrative panel.
          expect(
            narrativePanelOpened,
            isTrue,
            reason:
                'CASE-032: Narrative panel '
                'must open for the supported site.',
          );

          // Verify correct site detection.
          expect(
            correctSiteDetected,
            isTrue,
            reason:
                'CASE-032: Magellans Cross '
                'must be detected.',
          );

          // Verify Gemini generation request.
          expect(
            geminiRequestReceived,
            isTrue,
            reason:
                'CASE-032: Gemini narrative '
                'generation must be requested.',
          );

          // Verify approved facts reach Gemini.
          expect(
            geminiPromptIncludedFacts,
            isTrue,
            reason:
                'CASE-032: Gemini prompt '
                'must contain verified site facts.',
          );

          // Verify narrative is available.
          expect(
            narrativeAvailable,
            isTrue,
            reason:
                'CASE-032: Historical narrative '
                'must be displayed.',
          );

          // Verify correct heritage site name.
          expect(
            containsSiteName,
            isTrue,
            reason:
                'CASE-032: Narrative must '
                'identify Magellans Cross.',
          );

          // Verify official historical information.
          expect(
            containsHistoricalFacts,
            isTrue,
            reason:
                'CASE-032: Narrative must '
                'include registered historical facts.',
          );

          // Verify valid in-text RAG citation.
          expect(
            containsCitation,
            isTrue,
            reason:
                'CASE-032: Narrative must '
                'contain the [H1] source citation.',
          );

          // Verify displayed narrative matches
          // the mocked, source-grounded AI response.
          expect(
            storyOnly,
            expectedNarrative,
            reason:
                'CASE-032: Displayed historical '
                'narrative must match the verified '
                'mocked Gemini response.',
          );

          // Verify the final expected result.
          expect(
            groundedInSiteSources,
            isTrue,
            reason:
                'CASE-032: The historical narrative '
                'must be grounded in approved '
                'heritage site records.',
          );

          // -------------------------------------------
          // STEP 19: CLEANUP
          // -------------------------------------------

          await unmountApp(tester);
        },
        () => client,
      );
    },
  );
}
