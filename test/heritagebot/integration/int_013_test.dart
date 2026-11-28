
// HERITAGEBOT - INTEGRATION TEST INT-013
//
// Proponent: AI Knowledge Base / System Team
// Module: Vector Database + RAG Pipeline
// Unit: Retrieve Relevant Historical Chunks
// Description: Retrieve relevant historical chunks
//
// Expected Result:
// RAG receives relevant retrieved context.
//
// FIX:
// Match the real KnowledgeBaseService output:
// SOURCE, URL, TITLE, CONTENT.
//
// Test type: Host-VM integration-style test.
// Firebase and Gemini are mocked.
// No production lib/ modifications.

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;

import 'package:heritagebot/main.dart' as app;
import 'package:heritagebot/services/knowledge_base_service.dart';

import '../support/admin_operations_flow.dart';
import '../support/int_011_015_rag_support.dart';

late HeritageBotTestBackend backend;

void main() {
  // --------------------------------------------------
  // SETUP
  // --------------------------------------------------

  setUpAll(() async {
    backend = await HeritageBotTestBackend.install(
      accounts: [kRagTourist],
    );
  });

  setUp(() async {
    await backend.reset();

    // Seed the registered heritage sites.
    await setUpRagSites(backend);

    // Seed the approved and indexed
    // historical content into fake Firestore.
    await seedIndexedRagSource();
  });

  // --------------------------------------------------
  // INT-013
  // --------------------------------------------------

  testWidgets(
    'INT-013 - Retrieve relevant historical chunks',
    (WidgetTester tester) async {
      // Ensure Gemini uses the dummy test key.
      expect(
        app.geminiApiKey,
        equals('heritagebot-test-gemini-key'),
        reason:
            'Run with the test GEMINI_API_KEY.',
      );

      final mock = RagGeminiMock();

      try {
        await http.runWithClient(() async {
          // --------------------------------------------------
          // STEP 1: AUTHENTICATE TOURIST
          // --------------------------------------------------

          await signInBeforeLaunch(kRagTourist);

          // --------------------------------------------------
          // STEP 2: CREATE REAL KNOWLEDGE BASE SERVICE
          // --------------------------------------------------

          final knowledgeBase = KnowledgeBaseService(
            geminiApiKey: app.geminiApiKey,
          );

          // --------------------------------------------------
          // STEP 3: EXECUTE REAL RAG RETRIEVAL
          // --------------------------------------------------

          final rag = await knowledgeBase.retrieveForSite(
            place: kMagellansCross,
            query:
                "Magellan's Cross cultural and "
                "historical significance in Cebu",
          );

          // --------------------------------------------------
          // STEP 4: VERIFY VECTOR QUERY
          // --------------------------------------------------

          final vectorQueryComplete =
              mock.embedCalls >= 1 &&
              mock.embeddingBodies.isNotEmpty &&
              rag.context.trim().isNotEmpty;

          // --------------------------------------------------
          // STEP 5: VERIFY HISTORICAL CONTENT
          // --------------------------------------------------

          final correctHistoricalContent =
              rag.context.contains(kRagContent);

          // --------------------------------------------------
          // STEP 6: VERIFY SOURCE INFORMATION
          // --------------------------------------------------

          // HeritageBot's retrieval output uses
          // SOURCE:, URL:, TITLE:, and CONTENT:.
          //
          // It does not necessarily produce
          // SOURCE_ID: H1 at this stage.

          final correctSource =
              rag.context.contains(
                'SOURCE: $kRagSource',
              ) &&
              rag.context.contains(
                'URL: $kRagUrl',
              );

          // --------------------------------------------------
          // STEP 7: VERIFY HISTORICAL TITLE
          // --------------------------------------------------

          final correctTitle =
              rag.context.contains(
                'TITLE: $kRagTitle',
              );

          // --------------------------------------------------
          // STEP 8: VERIFY CONTENT FIELD
          // --------------------------------------------------

          final correctContentField =
              rag.context.contains(
                'CONTENT: $kRagContent',
              );

          // --------------------------------------------------
          // STEP 9: VERIFY RETRIEVED SOURCE LIST
          // --------------------------------------------------

          final correctSourceList =
              rag.sourceTitles.any(
                (source) => source.contains(kRagSource),
              );

          // --------------------------------------------------
          // STEP 10: VERIFY RETRIEVED DOCUMENT ID
          // --------------------------------------------------

          final correctDocumentId =
              rag.documentIds.contains(
                kRagDocumentId,
              );

          // --------------------------------------------------
          // STEP 11: VERIFY SITE-SPECIFIC CONTEXT
          // --------------------------------------------------

          final correctSiteContext =
              rag.context.contains(
                "Magellan's Cross",
              ) &&
              correctHistoricalContent &&
              correctSource &&
              correctTitle &&
              correctContentField &&
              correctSourceList &&
              correctDocumentId;

          // --------------------------------------------------
          // STEP 12: VERIFY RAG RETRIEVAL RESULT
          // --------------------------------------------------

          final retrievedContextUsedByRag =
              vectorQueryComplete &&
              correctSiteContext;

          // --------------------------------------------------
          // OBSERVED RESULTS
          // --------------------------------------------------

          final observed = <String, Object?>{
            'vectorQueryComplete':
                vectorQueryComplete,
            'retrievedContextUsedByRag':
                retrievedContextUsedByRag,
          };

          // --------------------------------------------------
          // FAILURE DIAGNOSTICS
          // --------------------------------------------------

          printOnFailure(
            'INT-013 observed=$observed\n'
            'Embedding Calls=${mock.embedCalls}\n'
            'Correct Historical Content='
            '$correctHistoricalContent\n'
            'Correct Source=$correctSource\n'
            'Correct Title=$correctTitle\n'
            'Correct Content Field=$correctContentField\n'
            'Correct Source List=$correctSourceList\n'
            'Correct Document ID=$correctDocumentId\n'
            'Correct Site Context=$correctSiteContext\n'
            'Retrieved Context=${rag.context}\n'
            'Source Titles=${rag.sourceTitles}\n'
            'Document IDs=${rag.documentIds}',
          );

          // --------------------------------------------------
          // ORIGINAL EXPECTED RESULTS
          // --------------------------------------------------

          expect(
            observed['vectorQueryComplete'],
            equals(true),
            reason:
                'INT-013: The vector query must '
                'execute and retrieve historical context.',
          );

          expect(
            observed['retrievedContextUsedByRag'],
            equals(true),
            reason:
                'INT-013: RAG must retrieve the '
                'matching heritage-site evidence, '
                'source information, and document ID.',
          );
        }, () => mock.client);
      } finally {
        mock.client.close();
      }
    },
  );
}
