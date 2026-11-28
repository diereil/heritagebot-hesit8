
// HERITAGEBOT - TEST CASE 107
//
// Proponent: AI Knowledge Base / System Team
// Module: AI Knowledge Base Management
// Unit: Vector Embeddings
//
// Description:
// Generate embedding for valid text chunks.
//
// Expected:
// 1. embeddingCreated = true
// 2. correctChunkLinked = true
//
// REAL CODE UNDER TEST:
// KnowledgeBaseService.addContent()
// GeminiEmbeddingService.embedDocument()
// HistoricalContent
// Firestore persistence
//
// TEST ENVIRONMENT:
// - Fake Firebase
// - Mock Gemini API
// - No live network requests
// - No Android emulator
// - No production lib/ changes
// - No skip condition

import 'package:flutter/foundation.dart' show listEquals;
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;

import 'package:heritagebot/main.dart' show geminiApiKey;
import 'package:heritagebot/models/heritage_place.dart';
import 'package:heritagebot/models/historical_content.dart';
import 'package:heritagebot/services/gemini_embedding_service.dart';
import 'package:heritagebot/services/knowledge_base_service.dart';

import '../support/admin_operations_flow.dart';
import '../support/fake_gemini_api.dart';

// --------------------------------------------------
// TEST DATA
// --------------------------------------------------

const String kChunkA =
    'Magellan\'s Cross was planted on 21 April '
    '1521 on the orders of Ferdinand Magellan '
    'to mark the baptism of the first Filipino '
    'Christians in Cebu. This historical site '
    'remains an important landmark associated '
    'with the introduction of Christianity '
    'to Cebu.';

const String kChunkB =
    'Fort San Pedro served as the nucleus '
    'of the first Spanish settlement in '
    'the Philippines. The fort was later '
    'used for different military and '
    'administrative purposes, including '
    'as an American military barracks. '
    'Today, it is an important heritage '
    'landmark in Cebu City.';

const String kTitleA =
    'Planting of the Cross';

const String kTitleB =
    'First Spanish Settlement';

const String kSourceA =
    'Cebu City Tourism Office';

const String kSourceB =
    'National Historical Commission '
    'of the Philippines';

// Valid HTTPS source URLs are required
// for approved historical records.

const String kSourceUrlA =
    'https://www.loc.gov/item/2021666208/';

const String kSourceUrlB =
    'https://nhcp.gov.ph/';

// --------------------------------------------------
// TEST BACKEND
// --------------------------------------------------

late HeritageBotTestBackend backend;

final FakeGeminiApi gemini = FakeGeminiApi();

// --------------------------------------------------
// HELPER: READ VECTOR
// --------------------------------------------------

List<double> vectorValues(Object? value) {
  if (value is! List) {
    return <double>[];
  }

  return value
      .whereType<num>()
      .map((number) => number.toDouble())
      .toList();
}

// --------------------------------------------------
// HELPER: COMPARE VECTORS
// --------------------------------------------------

bool vectorsEqual(
  Object? first,
  Object? second,
) {
  return listEquals<double>(
    vectorValues(first),
    vectorValues(second),
  );
}

// --------------------------------------------------
// HELPER: FIND HISTORICAL DOCUMENT
// --------------------------------------------------

Map<String, dynamic>? findStoredChunk(
  Map<String, Map<String, dynamic>> stored,
  String chunk,
) {
  final matches = stored.values.where(
    (document) => document['content'] == chunk,
  );

  return matches.length == 1
      ? matches.single
      : null;
}

// --------------------------------------------------
// HELPER: ADD REAL HISTORICAL CONTENT
// --------------------------------------------------

Future<HistoricalContent> addHistoricalChunk({
  required KnowledgeBaseService service,
  required HeritagePlace site,
  required String title,
  required String content,
  required String sourceTitle,
  required String sourceUrl,
}) async {
  return service.addContent(
    siteId: site.id,
    siteName: site.name,
    title: title,
    content: content,
    sourceTitle: sourceTitle,
    sourceUrl: sourceUrl,
    category: 'historical_record',
    languageCode: 'en',
    isApproved: true,
  );
}

// --------------------------------------------------
// MAIN TEST
// --------------------------------------------------

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  // ------------------------------------------------
  // SETUP
  // ------------------------------------------------

  setUpAll(() async {
    backend = await HeritageBotTestBackend.install();
  });

  setUp(() async {
    await backend.reset();

    gemini.clear();

    // Register the two heritage sites.
    seedRegisteredSites(
      backend,
      [
        kMagellansCross,
        bundledSite('fort_san_pedro'),
      ],
    );
  });

  // ------------------------------------------------
  // CASE-107
  // ------------------------------------------------

  test(
    'CASE-107 - Generate embedding for valid text chunk',
    () async {
      await http.runWithClient(
        () async {
          // ----------------------------------------
          // STEP 1: Verify Gemini API configuration.
          // ----------------------------------------

          expect(
            geminiApiKey,
            isNotEmpty,
            reason:
                'CASE-107 requires the dummy '
                'GEMINI_API_KEY during testing.',
          );

          // ----------------------------------------
          // STEP 2: Initialize real service.
          // ----------------------------------------

          final kb = KnowledgeBaseService(
            geminiApiKey: geminiApiKey,
          );

          final fort =
              bundledSite('fort_san_pedro');

          // ----------------------------------------
          // STEP 3: Add first historical chunk.
          //
          // Real KnowledgeBaseService.addContent()
          // must generate and save its embedding.
          // ----------------------------------------

          final itemA = await addHistoricalChunk(
            service: kb,
            site: kMagellansCross,
            title: kTitleA,
            content: kChunkA,
            sourceTitle: kSourceA,
            sourceUrl: kSourceUrlA,
          );

          // ----------------------------------------
          // STEP 4: Add second historical chunk.
          //
          // A separate site and separate text
          // allow us to detect vector mix-ups.
          // ----------------------------------------

          final itemB = await addHistoricalChunk(
            service: kb,
            site: fort,
            title: kTitleB,
            content: kChunkB,
            sourceTitle: kSourceB,
            sourceUrl: kSourceUrlB,
          );

          // ----------------------------------------
          // STEP 5: Read actual Firestore records.
          // ----------------------------------------

          final stored =
              storedHistorical(backend);

          final docA =
              findStoredChunk(stored, kChunkA);

          final docB =
              findStoredChunk(stored, kChunkB);

          // ----------------------------------------
          // STEP 6: Read saved embeddings.
          // ----------------------------------------

          final embeddingA =
              vectorValues(docA?['embedding']);

          final embeddingB =
              vectorValues(docB?['embedding']);

          // ----------------------------------------
          // STEP 7: Inspect mocked Gemini requests.
          // ----------------------------------------

          final callsA =
              gemini.embedRequests.where(
            (request) =>
                request.text.contains(kChunkA),
          ).toList();

          final callsB =
              gemini.embedRequests.where(
            (request) =>
                request.text.contains(kChunkB),
          ).toList();

          final callA =
              callsA.length == 1
                  ? callsA.single
                  : null;

          final callB =
              callsB.length == 1
                  ? callsB.single
                  : null;

          // ----------------------------------------
          // STEP 8: Verify request task types.
          // ----------------------------------------

          final correctTaskTypes =
              gemini.embedRequests.every(
            (request) =>
                request.taskType ==
                'RETRIEVAL_DOCUMENT',
          );

          // ----------------------------------------
          // STEP 9: Verify expected API key.
          // ----------------------------------------

          final correctApiKeys =
              gemini.embedRequests.every(
            (request) =>
                request.apiKey == geminiApiKey,
          );

          // ----------------------------------------
          // STEP 10: Verify embedding dimensions.
          // ----------------------------------------

          final correctDimensions =
              embeddingA.length ==
                  GeminiEmbeddingService
                      .outputDimensions &&
              embeddingB.length ==
                  GeminiEmbeddingService
                      .outputDimensions;

          // ----------------------------------------
          // STEP 11: Verify embedding models.
          // ----------------------------------------

          final correctModels =
              docA?['embeddingModel'] ==
                  GeminiEmbeddingService.modelName &&
              docB?['embeddingModel'] ==
                  GeminiEmbeddingService.modelName;

          // ----------------------------------------
          // STEP 12: Compare first stored vector
          // with the actual mocked Gemini result.
          // ----------------------------------------

          final embeddingAMatches =
              callA != null &&
              listEquals<double>(
                embeddingA,
                callA.values
                    .map(
                      (value) => value.toDouble(),
                    )
                    .toList(),
              );

          // ----------------------------------------
          // STEP 13: Compare second stored vector.
          // ----------------------------------------

          final embeddingBMatches =
              callB != null &&
              listEquals<double>(
                embeddingB,
                callB.values
                    .map(
                      (value) => value.toDouble(),
                    )
                    .toList(),
              );

          // ----------------------------------------
          // STEP 14: Ensure different chunks
          // generate different embeddings.
          // ----------------------------------------

          final embeddingsDifferent =
              embeddingA.isNotEmpty &&
              embeddingB.isNotEmpty &&
              !listEquals<double>(
                embeddingA,
                embeddingB,
              );

          // ----------------------------------------
          // STEP 15: Verify returned model vectors.
          // ----------------------------------------

          final returnedEmbeddingAMatches =
              listEquals<double>(
            vectorValues(itemA.embedding),
            embeddingA,
          );

          final returnedEmbeddingBMatches =
              listEquals<double>(
            vectorValues(itemB.embedding),
            embeddingB,
          );

          // ----------------------------------------
          // STEP 16: Verify actual document IDs.
          // ----------------------------------------

          final pathA =
              'historical_contents/${itemA.id}';

          final pathB =
              'historical_contents/${itemB.id}';

          final correctDocumentsLinked =
              itemA.id != itemB.id &&
              stored[pathA]?['content'] ==
                  kChunkA &&
              stored[pathB]?['content'] ==
                  kChunkB;

          // ----------------------------------------
          // STEP 17: Verify correct heritage sites.
          // ----------------------------------------

          final correctSitesLinked =
              docA?['siteId'] ==
                  kMagellansCross.id &&
              docA?['siteName'] ==
                  kMagellansCross.name &&
              docB?['siteId'] ==
                  fort.id &&
              docB?['siteName'] ==
                  fort.name;

          // ----------------------------------------
          // STEP 18: Verify source metadata.
          // ----------------------------------------

          final correctSourcesLinked =
              docA?['sourceTitle'] ==
                  kSourceA &&
              docA?['sourceUrl'] ==
                  kSourceUrlA &&
              docB?['sourceTitle'] ==
                  kSourceB &&
              docB?['sourceUrl'] ==
                  kSourceUrlB;

          // ----------------------------------------
          // STEP 19: Verify approved historical data.
          // ----------------------------------------

          final approvedRecords =
              docA?['isApproved'] == true &&
              docB?['isApproved'] == true;

          // ----------------------------------------
          // STEP 20: Expected result 1.
          //
          // Both embeddings must exist and use
          // the correct model and dimensions.
          // ----------------------------------------

          final embeddingCreated =
              stored.length == 2 &&
              gemini.embedRequests.length == 2 &&
              correctTaskTypes &&
              correctApiKeys &&
              correctDimensions &&
              correctModels &&
              embeddingA.isNotEmpty &&
              embeddingB.isNotEmpty;

          // ----------------------------------------
          // STEP 21: Expected result 2.
          //
          // Each vector must correspond to
          // the correct text chunk, document,
          // source, and heritage site.
          // ----------------------------------------

          final correctChunkLinked =
              callA != null &&
              callB != null &&
              embeddingAMatches &&
              embeddingBMatches &&
              embeddingsDifferent &&
              returnedEmbeddingAMatches &&
              returnedEmbeddingBMatches &&
              correctDocumentsLinked &&
              correctSitesLinked &&
              correctSourcesLinked &&
              approvedRecords;

          // ----------------------------------------
          // STEP 22: Final observed results.
          // ----------------------------------------

          final observed = <String, bool>{
            'embeddingCreated':
                embeddingCreated,
            'correctChunkLinked':
                correctChunkLinked,
          };

          // ----------------------------------------
          // STEP 23: Print observations.
          // ----------------------------------------

          print(
            'CASE-107 observed=$observed',
          );

          print(
            'CASE-107 storedRecords='
            '${stored.length}',
          );

          print(
            'CASE-107 embeddingRequests='
            '${gemini.embedRequests.length}',
          );

          print(
            'CASE-107 correctTaskTypes='
            '$correctTaskTypes',
          );

          print(
            'CASE-107 correctApiKeys='
            '$correctApiKeys',
          );

          print(
            'CASE-107 correctDimensions='
            '$correctDimensions',
          );

          print(
            'CASE-107 correctModels='
            '$correctModels',
          );

          print(
            'CASE-107 embeddingAMatches='
            '$embeddingAMatches',
          );

          print(
            'CASE-107 embeddingBMatches='
            '$embeddingBMatches',
          );

          print(
            'CASE-107 embeddingsDifferent='
            '$embeddingsDifferent',
          );

          print(
            'CASE-107 correctDocumentsLinked='
            '$correctDocumentsLinked',
          );

          print(
            'CASE-107 correctSitesLinked='
            '$correctSitesLinked',
          );

          print(
            'CASE-107 correctSourcesLinked='
            '$correctSourcesLinked',
          );

          print(
            'CASE-107 approvedRecords='
            '$approvedRecords',
          );

          print(
            'CASE-107 dimensions='
            '${embeddingA.length}/'
            '${embeddingB.length}',
          );

          print(
            'CASE-107 documentIds='
            '${itemA.id}, ${itemB.id}',
          );

          // ----------------------------------------
          // STEP 24: Failure diagnostics.
          // ----------------------------------------

          printOnFailure(
            'CASE-107 FAILURE DETAILS\n'
            'observed=$observed\n'
            'storedPaths=${stored.keys.toList()}\n'
            'embedRequests=${gemini.embedRequests}\n'
            'correctTaskTypes=$correctTaskTypes\n'
            'correctApiKeys=$correctApiKeys\n'
            'correctDimensions=$correctDimensions\n'
            'correctModels=$correctModels\n'
            'embeddingAMatches=$embeddingAMatches\n'
            'embeddingBMatches=$embeddingBMatches\n'
            'embeddingsDifferent=$embeddingsDifferent\n'
            'returnedEmbeddingAMatches='
            '$returnedEmbeddingAMatches\n'
            'returnedEmbeddingBMatches='
            '$returnedEmbeddingBMatches\n'
            'correctDocumentsLinked='
            '$correctDocumentsLinked\n'
            'correctSitesLinked=$correctSitesLinked\n'
            'correctSourcesLinked=$correctSourcesLinked\n'
            'approvedRecords=$approvedRecords\n'
            'unexpectedRequests='
            '${gemini.unexpectedRequests}',
          );

          // ----------------------------------------
          // STEP 25: Required assertions.
          // ----------------------------------------

          expect(
            observed['embeddingCreated'],
            equals(true),
            reason:
                'CASE-107: Both valid historical '
                'chunks must generate and store '
                'their vector embeddings.',
          );

          expect(
            observed['correctChunkLinked'],
            equals(true),
            reason:
                'CASE-107: Each stored vector '
                'must be linked to the correct '
                'historical content chunk, '
                'source, and heritage site.',
          );
        },
        gemini.client,
      );
    },
  );
}
