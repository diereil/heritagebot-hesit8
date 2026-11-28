
// HERITAGEBOT - INTEGRATION TEST INT-011
//
// Proponent: Reil Esdrelon
// Module: Heritage Site Details + RAG Retrieval
// Unit: Request Historical Narrative
// Description: Request historical narrative
// Expected: Relevant site-specific context is retrieved
//
// Uses real GeminiStoryService and KnowledgeBaseService.
// Firebase and Gemini are mocked.
// No production code changes.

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
    'INT-011 - Request historical narrative',
    (tester) async {
      expect(
        app.geminiApiKey,
        equals('heritagebot-test-gemini-key'),
        reason: 'Use the dummy GEMINI_API_KEY.',
      );

      final mock = RagGeminiMock();

      try {
        await http.runWithClient(() async {
          // STEP 1: Authenticate tourist.
          await signInBeforeLaunch(kRagTourist);

          // STEP 2: Request historical narrative
          // through the real GeminiStoryService.
          final actual =
              await app.GeminiStoryService()
                  .generateContextAwareStory(
            place: kMagellansCross,
            distanceMeters: 12,
            speedMetersPerSecond: 0,
            memories: const [],
            preferredLanguage: languageByCode('en'),
          );

          // STEP 3: Inspect the real Gemini request.
          final prompt = mock.narrativeBodies.join('\n');

          // STEP 4: Evaluate request and RAG retrieval.
          final observed = <String, bool>{
            'narrativeRequestCreated':
                mock.generationCalls == 1 &&
                prompt.contains(
                  "Place: ${kMagellansCross.name}",
                ),

            'matchingSiteChunksRetrieved':
                mock.embedCalls >= 1 &&
                prompt.contains('SOURCE_ID: H1') &&
                prompt.contains(kRagContent) &&
                prompt.contains(kRagSource) &&
                actual.contains('[H1]') &&
                actual.contains(kMagellansCross.name),
          };

          printOnFailure(
            'INT-011 observed=$observed\n'
            'prompt=$prompt\n'
            'actual=$actual',
          );

          // ORIGINAL EXPECTED RESULTS
          expect(
            observed['narrativeRequestCreated'],
            isTrue,
            reason:
                'INT-011: Narrative request must '
                'be created for the selected site.',
          );

          expect(
            observed['matchingSiteChunksRetrieved'],
            isTrue,
            reason:
                'INT-011: The request must include '
                'the matching historical source.',
          );
        }, () => mock.client);
      } finally {
        mock.client.close();
      }
    },
  );
}
