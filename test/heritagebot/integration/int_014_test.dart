
// HERITAGEBOT - INTEGRATION TEST INT-014
//
// Proponent: AI Knowledge Base / System Team
// Module: RAG Pipeline + LLM Service
// Unit: Generate Grounded Heritage Narrative
// Description: Generate grounded heritage narrative
// Expected: Narrative reflects retrieved site evidence
//
// REAL CODE UNDER TEST:
// GeminiStoryService
// -> KnowledgeBaseService RAG retrieval
// -> Mock Gemini response
// -> Historical citation validation
//
// Firebase and Gemini are mocked.
// No production lib/ changes.

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;

import 'package:heritagebot/main.dart' as app;
import 'package:heritagebot/services/language_service.dart';

import '../support/admin_operations_flow.dart';
import '../support/int_011_015_rag_support.dart';

late HeritageBotTestBackend backend;

void main() {
  setUpAll(() async {
    backend = await HeritageBotTestBackend.install(
      accounts: [kRagTourist],
    );
  });

  setUp(() async {
    await backend.reset();
    await setUpRagSites(backend);
    await seedIndexedRagSource();
  });

  testWidgets(
    'INT-014 - Generate grounded heritage narrative',
    (tester) async {
      expect(
        app.geminiApiKey,
        equals('heritagebot-test-gemini-key'),
      );

      final mock = RagGeminiMock();

      try {
        await http.runWithClient(() async {
          // STEP 1: Authenticate tourist.
          await signInBeforeLaunch(kRagTourist);

          // STEP 2: Generate narrative using
          // the real GeminiStoryService.
          final narrative =
              await app.GeminiStoryService()
                  .generateContextAwareStory(
            place: kMagellansCross,
            distanceMeters: 5,
            speedMetersPerSecond: 0,
            memories: const [],
            preferredLanguage: languageByCode('en'),
          );

          // STEP 3: Inspect retrieved evidence
          // passed to the mocked Gemini endpoint.
          final prompt = mock.narrativeBodies.join('\n');

          // STEP 4: Evaluate generated narrative.
          final observed = <String, bool>{
            'groundedNarrativeGenerated':
                mock.generationCalls == 1 &&
                narrative.contains(kMagellansCross.name) &&
                narrative.contains(kRagContent) &&
                narrative.contains('[H1]') &&
                !narrative.contains(
                  'did not provide a valid citation',
                ) &&
                !narrative.contains(
                  'Gemini AI is not configured',
                ),

            'retrievedEvidenceUsed':
                mock.embedCalls >= 1 &&
                prompt.contains('SOURCE_ID: H1') &&
                prompt.contains(kRagSource) &&
                prompt.contains(kRagContent) &&
                prompt.contains(kRagUrl),
          };

          printOnFailure(
            'INT-014 observed=$observed\n'
            'prompt=$prompt\n'
            'narrative=$narrative',
          );

          // ORIGINAL EXPECTED RESULTS
          expect(
            observed['groundedNarrativeGenerated'],
            isTrue,
            reason:
                'INT-014: Narrative must use '
                'the matching historical evidence '
                'and valid source citations.',
          );

          expect(
            observed['retrievedEvidenceUsed'],
            isTrue,
            reason:
                'INT-014: RAG evidence must '
                'appear in the generation request.',
          );
        }, () => mock.client);
      } finally {
        mock.client.close();
      }
    },
  );
}
