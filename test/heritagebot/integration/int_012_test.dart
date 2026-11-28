
// HERITAGEBOT - INTEGRATION TEST INT-012
//
// Proponent: AI Knowledge Base / System Team
// Module: Historical Data + Vector Database
// Unit: Prepare and Index Historical Chunks
// Description: Prepare and index historical chunks
// Expected: Embeddings linked to correct source and site
//
// Uses real KnowledgeBaseService.addContent().
// Mock Firebase and Gemini.
//
// SCOPE:
// Tests content-record indexing and vector storage.
// Does not claim a separate paragraph-chunk
// collection is implemented.

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;

import 'package:heritagebot/main.dart' as app;
import 'package:heritagebot/services/gemini_embedding_service.dart';
import 'package:heritagebot/services/knowledge_base_service.dart';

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
  });

  testWidgets(
    'INT-012 - Prepare and index historical chunks',
    (tester) async {
      expect(
        app.geminiApiKey,
        equals('heritagebot-test-gemini-key'),
      );

      final mock = RagGeminiMock();

      try {
        await http.runWithClient(() async {
          // STEP 1: Authenticate the test tourist.
          await signInBeforeLaunch(kRagTourist);

          // STEP 2: Use real KnowledgeBaseService.
          final service = KnowledgeBaseService(
            geminiApiKey: app.geminiApiKey,
          );

          // STEP 3: Add historical content.
          // Real service generates the embedding.
          await service.addContent(
            siteId: kMagellansCross.id,
            siteName: kMagellansCross.name,
            title: kRagTitle,
            content: kRagContent,
            sourceTitle: kRagSource,
            sourceUrl: kRagUrl,
            category: 'historical_background',
            languageCode: 'en',
            isApproved: true,
          );

          // STEP 4: Read stored Firestore data.
          final snapshot = await FirebaseFirestore.instance
              .collection('historical_contents')
              .get();

          final matches = snapshot.docs
              .where(
                (doc) =>
                    doc.data()['title'] == kRagTitle,
              )
              .toList();

          final record = matches.length == 1
              ? matches.single.data()
              : null;

          // STEP 5: Verify the vector.
          final storedEmbedding = record?['embedding'];

          final embedded =
              storedEmbedding is List &&
              storedEmbedding.length ==
                  GeminiEmbeddingService.outputDimensions &&
              storedEmbedding.every(
                (item) => item is num,
              );

          // STEP 6: Verify indexing and association.
          final observed = <String, bool>{
            'historicalChunksIndexed':
                matches.length == 1 &&
                embedded &&
                mock.embedCalls >= 1 &&
                mock.embeddingBodies.any(
                  (body) =>
                      body.contains(kRagContent),
                ),

            'embeddingSiteLinksCorrect':
                record?['siteId'] == kMagellansCross.id &&
                record?['siteName'] == kMagellansCross.name &&
                record?['content'] == kRagContent &&
                record?['sourceTitle'] == kRagSource &&
                record?['sourceUrl'] == kRagUrl &&
                record?['isApproved'] == true &&
                record?['embeddingModel'] ==
                    GeminiEmbeddingService.modelName,
          };

          printOnFailure(
            'INT-012 observed=$observed\n'
            'record=${record?.keys.toList()}\n'
            'embeddingCalls=${mock.embedCalls}',
          );

          // ORIGINAL EXPECTED RESULTS
          expect(
            observed['historicalChunksIndexed'],
            isTrue,
            reason:
                'INT-012: Historical content must '
                'be indexed with an embedding.',
          );

          expect(
            observed['embeddingSiteLinksCorrect'],
            isTrue,
            reason:
                'INT-012: Embedding must belong '
                'to the correct source and site.',
          );
        }, () => mock.client);
      } finally {
        mock.client.close();
      }
    },
  );
}
