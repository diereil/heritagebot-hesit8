
// HERITAGEBOT - INTEGRATION TEST INT-036
//
// Proponent: AI Knowledge Base / System Team
// Module: Knowledge Base Updates + Vector Retrieval
// Description: Refresh embeddings after source edit
// Expected: Retrieval reflects current verified content
//
// Real KnowledgeBaseService + fake Firestore.
// Gemini embeddings are simulated.
// No production lib/ changes.

import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:heritagebot/main.dart' as app;
import 'package:heritagebot/services/gemini_embedding_service.dart';
import 'package:heritagebot/services/knowledge_base_service.dart';

import '../support/admin_operations_flow.dart';

const oldContent =
    'INT036 OLD CONTENT: The original record describes '
    'the historical heritage of Fort San Pedro in Cebu.';

const updatedContent =
    'INT036 UPDATED CONTENT: The revised verified record '
    'describes Fort San Pedro as a preserved historical '
    'fortification and cultural heritage site in Cebu City.';

const sourceTitle = 'INT-036 Verified Test Reference';
const recordTitle = 'INT-036 Fort San Pedro Historical Record';

late HeritageBotTestBackend backend;

List<double> vectorFor(bool updated) {
  return List<double>.generate(
    GeminiEmbeddingService.outputDimensions,
    (index) {
      if (updated) {
        return index == 0 ? 1.0 : 0.0;
      }

      return index == 1 ? 1.0 : 0.0;
    },
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    backend = await HeritageBotTestBackend.install(
      accounts: [kAdminAccount],
    );
  });

  setUp(() async {
    await backend.reset();

    seedRegisteredSites(
      backend,
      [bundledSite('fort_san_pedro')],
    );
  });

  test(
    'INT-036 - Refresh embeddings after source edit',
    () async {
      await signInBeforeLaunch(kAdminAccount);

      var embeddingCalls = 0;
      var updatedEmbeddingCalls = 0;

      final mock = MockClient((request) async {
        if (request.url.path.contains('embedContent')) {
          embeddingCalls++;

          final isUpdated =
              request.body.contains('INT036 UPDATED') ||
              request.body.contains('revised verified');

          if (isUpdated) {
            updatedEmbeddingCalls++;
          }

          return http.Response(
            jsonEncode({
              'embedding': {
                'values': vectorFor(isUpdated),
              },
            }),
            200,
            headers: const {
              'content-type': 'application/json',
            },
          );
        }

        throw StateError(
          'Unexpected Gemini request: ${request.url}',
        );
      });

      try {
        await http.runWithClient(() async {
          final site = bundledSite('fort_san_pedro');

          final service = KnowledgeBaseService(
            geminiApiKey: app.geminiApiKey,
          );

          // STEP 1: Index the original content.
          await service.addContent(
            siteId: site.id,
            siteName: site.name,
            title: recordTitle,
            content: oldContent,
            sourceTitle: sourceTitle,
            sourceUrl:
                'https://en.wikipedia.org/wiki/Fort_San_Pedro',
            category: 'historical_background',
            languageCode: 'en',
            isApproved: true,
          );

          // STEP 2: Retrieve the saved record.
          final records = await service.getAllContent();

          final original = records.singleWhere(
            (item) => item.title == recordTitle,
          );

          final before = await FirebaseFirestore.instance
              .collection('historical_contents')
              .doc(original.id)
              .get();

          final oldEmbedding =
              List<num>.from(before.data()!['embedding'] as List);

          // STEP 3: Edit using the real update service.
          await service.updateContent(
            original.copyWith(
              content: updatedContent,
            ),
          );

          // STEP 4: Read updated Firestore record.
          final after = await FirebaseFirestore.instance
              .collection('historical_contents')
              .doc(original.id)
              .get();

          final data = after.data();

          final newEmbedding = data?['embedding'] is List
              ? List<num>.from(data!['embedding'] as List)
              : <num>[];

          final embeddingChanged =
              oldEmbedding.length == newEmbedding.length &&
              newEmbedding.isNotEmpty &&
              oldEmbedding[0] != newEmbedding[0];

          final indexRefreshed =
              after.exists &&
              data?['content'] == updatedContent &&
              embeddingCalls >= 2 &&
              updatedEmbeddingCalls >= 1 &&
              embeddingChanged;

          // STEP 5: Execute real vector retrieval.
          final rag = await service.retrieveForSite(
            place: site,
            query:
                'INT036 UPDATED revised verified '
                'Fort San Pedro historical content',
          );

          // STEP 6: Confirm outdated content is absent.
          final updatedContentRetrieved =
              rag.context.contains(updatedContent) &&
              !rag.context.contains(oldContent) &&
              rag.documentIds.contains(original.id) &&
              rag.sourceTitles.any(
                (source) => source.contains(sourceTitle),
              );

          final observed = <String, Object?>{
            'indexRefreshed': indexRefreshed,
            'updatedContentRetrieved':
                updatedContentRetrieved,
          };

          printOnFailure(
            'INT-036 observed=$observed\n'
            'Embedding Calls=$embeddingCalls\n'
            'Updated Embedding Calls=$updatedEmbeddingCalls\n'
            'Embedding Changed=$embeddingChanged\n'
            'Stored Content=${data?['content']}\n'
            'RAG Context=${rag.context}\n'
            'Retrieved IDs=${rag.documentIds}',
          );

          expect(
            observed['indexRefreshed'],
            equals(true),
            reason:
                'INT-036: Source edit must refresh '
                'the stored embedding.',
          );

          expect(
            observed['updatedContentRetrieved'],
            equals(true),
            reason:
                'INT-036: RAG must retrieve the '
                'current content, not outdated facts.',
          );
        }, () => mock);
      } finally {
        mock.close();
      }
    },
  );
}
