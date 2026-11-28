
// HERITAGEBOT - TEST CASE 108
//
// Proponent: AI Knowledge Base / System Team
// Module: AI Knowledge Base Management
// Unit: Vector Embeddings
//
// Description:
// Process empty text chunk.
//
// Expected:
// 1. embeddingCreated = false
// 2. emptyChunkRejected = true
//
// REAL CODE UNDER TEST:
// GeminiEmbeddingService.embedDocument()
// KnowledgeBaseService.addContent()
// Historical content validation
//
// TEST ENVIRONMENT:
// - Flutter host VM
// - Fake Firebase
// - Mock Gemini HTTP API
// - No live network requests
// - No emulator or device
// - No production lib/ changes
// - No skip condition

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;

import 'package:heritagebot/main.dart'
    show geminiApiKey;

import 'package:heritagebot/services/gemini_embedding_service.dart';
import 'package:heritagebot/services/knowledge_base_service.dart';

import '../support/admin_operations_flow.dart';
import '../support/fake_gemini_api.dart';

// --------------------------------------------------
// TEST DATA
// --------------------------------------------------

const String kTextChunk = '';

const String kWhitespaceChunk = '   \n  ';

const String kTitle =
    'Empty Historical Content';

const String kSource =
    'Cebu City Tourism Office';

// Use a valid HTTPS source URL so that
// the test specifically checks empty
// historical content validation.
const String kSourceUrl =
    'https://www.loc.gov/item/2021666208/';

// --------------------------------------------------
// TEST BACKEND
// --------------------------------------------------

late HeritageBotTestBackend backend;

final FakeGeminiApi gemini = FakeGeminiApi();

// --------------------------------------------------
// HELPER: CAPTURE SERVICE RESULT
// --------------------------------------------------

Future<Object?> attempt(
  Future<Object?> Function() operation,
) async {
  try {
    return await operation();
  } catch (error) {
    return error;
  }
}

// --------------------------------------------------
// HELPER: DETECT EMPTY CONTENT ERROR
// --------------------------------------------------

bool isContentValidationError(
  Object? result,
) {
  if (result is! ArgumentError) {
    return false;
  }

  // The production service must reject the
  // invalid input with ArgumentError.
  //
  // The exact error wording can differ
  // between the embedding service and
  // knowledge-base validation.
  return true;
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

    // Register the test heritage site.
    seedRegisteredSites(
      backend,
      [
        kMagellansCross,
      ],
    );
  });

  // ------------------------------------------------
  // CASE-108
  // ------------------------------------------------

  test(
    'CASE-108 - Process empty text chunk',
    () async {
      await http.runWithClient(
        () async {
          // ----------------------------------------
          // STEP 1: Verify dummy API key.
          // ----------------------------------------

          expect(
            geminiApiKey,
            isNotEmpty,
            reason:
                'CASE-108: Run the test with '
                '--dart-define=GEMINI_API_KEY='
                'heritagebot-test-key',
          );

          // ----------------------------------------
          // STEP 2: Initialize real services.
          // ----------------------------------------

          final embedder =
              GeminiEmbeddingService(
            apiKey: geminiApiKey,
          );

          final kb = KnowledgeBaseService(
            geminiApiKey: geminiApiKey,
          );

          // ----------------------------------------
          // STEP 3: Verify initial Firestore state.
          // ----------------------------------------

          final initialRecords =
              storedHistorical(backend);

          expect(
            initialRecords,
            isEmpty,
            reason:
                'CASE-108: The historical content '
                'collection must start empty.',
          );

          // ----------------------------------------
          // STEP 4: Attempt embedding empty text.
          //
          // The real GeminiEmbeddingService
          // must reject an empty string.
          // ----------------------------------------

          final emptyResult = await attempt(
            () => embedder.embedDocument(
              kTextChunk,
            ),
          );

          // ----------------------------------------
          // STEP 5: Attempt embedding whitespace.
          //
          // Whitespace-only input must also
          // be rejected after trimming.
          // ----------------------------------------

          final blankResult = await attempt(
            () => embedder.embedDocument(
              kWhitespaceChunk,
            ),
          );

          // ----------------------------------------
          // STEP 6: Attempt saving empty content.
          //
          // Other fields are valid so rejection
          // should come from content validation.
          // ----------------------------------------

          final addResult = await attempt(
            () => kb.addContent(
              siteId: kMagellansCross.id,
              siteName: kMagellansCross.name,
              title: kTitle,
              content: kTextChunk,
              sourceTitle: kSource,
              sourceUrl: kSourceUrl,
              category: 'historical_record',
              languageCode: 'en',
              isApproved: true,
            ),
          );

          // ----------------------------------------
          // STEP 7: Also attempt saving whitespace.
          //
          // This verifies that blank input
          // cannot bypass content validation.
          // ----------------------------------------

          final addBlankResult = await attempt(
            () => kb.addContent(
              siteId: kMagellansCross.id,
              siteName: kMagellansCross.name,
              title: 'Whitespace Historical Content',
              content: kWhitespaceChunk,
              sourceTitle: kSource,
              sourceUrl: kSourceUrl,
              category: 'historical_record',
              languageCode: 'en',
              isApproved: true,
            ),
          );

          // ----------------------------------------
          // STEP 8: Verify embedding errors.
          // ----------------------------------------

          final emptyEmbeddingRejected =
              isContentValidationError(
            emptyResult,
          );

          final whitespaceEmbeddingRejected =
              isContentValidationError(
            blankResult,
          );

          // ----------------------------------------
          // STEP 9: Verify Knowledge Base errors.
          // ----------------------------------------

          final emptyContentRejected =
              isContentValidationError(
            addResult,
          );

          final whitespaceContentRejected =
              isContentValidationError(
            addBlankResult,
          );

          // ----------------------------------------
          // STEP 10: Verify Gemini was not called.
          //
          // Invalid text must be rejected
          // before making an HTTP request.
          // ----------------------------------------

          final noEmbeddingRequests =
              gemini.embedRequests.isEmpty;

          // ----------------------------------------
          // STEP 11: Verify no unexpected
          // Gemini requests were attempted.
          // ----------------------------------------

          final noUnexpectedRequests =
              gemini.unexpectedRequests.isEmpty;

          // ----------------------------------------
          // STEP 12: Read Firestore records.
          // ----------------------------------------

          final stored =
              storedHistorical(backend);

          final noRecordsSaved =
              stored.isEmpty;

          // ----------------------------------------
          // STEP 13: Confirm the services
          // did not return embedding lists.
          // ----------------------------------------

          final noEmbeddingReturned =
              emptyResult is! List &&
              blankResult is! List;

          // ----------------------------------------
          // STEP 14: Confirm no valid historical
          // content objects were returned.
          // ----------------------------------------

          final noHistoricalContentReturned =
              addResult is ArgumentError &&
              addBlankResult is ArgumentError;

          // ----------------------------------------
          // STEP 15: Expected result 1.
          //
          // No embeddings must be generated,
          // returned, or stored.
          // ----------------------------------------

          final embeddingCreated =
              !noEmbeddingReturned ||
              !noEmbeddingRequests ||
              !noRecordsSaved;

          // ----------------------------------------
          // STEP 16: Expected result 2.
          //
          // Both empty and whitespace-only
          // chunks must be rejected.
          // ----------------------------------------

          final emptyChunkRejected =
              emptyEmbeddingRejected &&
              whitespaceEmbeddingRejected &&
              emptyContentRejected &&
              whitespaceContentRejected &&
              noEmbeddingRequests &&
              noUnexpectedRequests &&
              noRecordsSaved &&
              noEmbeddingReturned &&
              noHistoricalContentReturned;

          // ----------------------------------------
          // STEP 17: Record observations.
          // ----------------------------------------

          final observed = <String, bool>{
            'embeddingCreated':
                embeddingCreated,
            'emptyChunkRejected':
                emptyChunkRejected,
          };

          // ----------------------------------------
          // STEP 18: Print results.
          // ----------------------------------------

          print(
            'CASE-108 observed=$observed',
          );

          print(
            'CASE-108 emptyEmbeddingRejected='
            '$emptyEmbeddingRejected',
          );

          print(
            'CASE-108 whitespaceEmbeddingRejected='
            '$whitespaceEmbeddingRejected',
          );

          print(
            'CASE-108 emptyContentRejected='
            '$emptyContentRejected',
          );

          print(
            'CASE-108 whitespaceContentRejected='
            '$whitespaceContentRejected',
          );

          print(
            'CASE-108 noEmbeddingRequests='
            '$noEmbeddingRequests',
          );

          print(
            'CASE-108 noUnexpectedRequests='
            '$noUnexpectedRequests',
          );

          print(
            'CASE-108 noRecordsSaved='
            '$noRecordsSaved',
          );

          print(
            'CASE-108 GeminiRequests='
            '${gemini.embedRequests.length}',
          );

          print(
            'CASE-108 storedRecords='
            '${stored.length}',
          );

          // ----------------------------------------
          // STEP 19: Print actual service errors.
          // ----------------------------------------

          print(
            'CASE-108 embedDocument(empty)='
            '$emptyResult',
          );

          print(
            'CASE-108 embedDocument(whitespace)='
            '$blankResult',
          );

          print(
            'CASE-108 addContent(empty)='
            '$addResult',
          );

          print(
            'CASE-108 addContent(whitespace)='
            '$addBlankResult',
          );

          // ----------------------------------------
          // STEP 20: Failure diagnostics.
          // ----------------------------------------

          printOnFailure(
            'CASE-108 FAILURE DETAILS\n'
            'observed=$observed\n'
            'emptyEmbeddingRejected='
            '$emptyEmbeddingRejected\n'
            'whitespaceEmbeddingRejected='
            '$whitespaceEmbeddingRejected\n'
            'emptyContentRejected='
            '$emptyContentRejected\n'
            'whitespaceContentRejected='
            '$whitespaceContentRejected\n'
            'noEmbeddingRequests='
            '$noEmbeddingRequests\n'
            'noUnexpectedRequests='
            '$noUnexpectedRequests\n'
            'noRecordsSaved='
            '$noRecordsSaved\n'
            'emptyResult=$emptyResult\n'
            'blankResult=$blankResult\n'
            'addResult=$addResult\n'
            'addBlankResult=$addBlankResult\n'
            'storedPaths=${stored.keys.toList()}\n'
            'embedRequests=${gemini.embedRequests}\n'
            'unexpectedRequests='
            '${gemini.unexpectedRequests}',
          );

          // ----------------------------------------
          // STEP 21: Required assertion 1.
          //
          // No embedding should be created.
          // ----------------------------------------

          expect(
            observed['embeddingCreated'],
            equals(false),
            reason:
                'CASE-108: Empty or whitespace-only '
                'text must not produce an embedding '
                'or save a historical record.',
          );

          // ----------------------------------------
          // STEP 22: Required assertion 2.
          //
          // Invalid chunks must be rejected.
          // ----------------------------------------

          expect(
            observed['emptyChunkRejected'],
            equals(true),
            reason:
                'CASE-108: GeminiEmbeddingService '
                'and KnowledgeBaseService must '
                'reject empty and whitespace-only '
                'historical content.',
          );
        },
        gemini.client,
      );
    },
  );
}
