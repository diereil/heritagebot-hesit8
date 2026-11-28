
// HERITAGEBOT - TEST CASE 109
//
// Proponent: AI Knowledge Base / System Team
// Module: AI Knowledge Base Management
// Unit: Vector Retrieval
//
// Description:
// Query the Knowledge Base for site-specific
// historical information.
//
// Expected:
// 1. chunksRetrieved = true
// 2. correctSiteSourcesOnly = true
//
// REAL CODE UNDER TEST:
// KnowledgeBaseService.addContent()
// GeminiEmbeddingService.embedDocument()
// KnowledgeBaseService.retrieveForSite()
// GeminiEmbeddingService.embedQuery()
// Firestore historical_contents
//
// Fake Firebase and Gemini HTTP API only.
// No production lib/ modifications.
// No skip condition.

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

const String kQuery =
    'Who planted the cross in 1521 and why '
    'was the cross planted in Cebu?';

const String kPlantingContent =
    'The cross was planted in 1521 by the '
    'Magellan expedition in Cebu to mark '
    'the baptism of Rajah Humabon. The cross '
    'planted that day is the origin of '
    'the historical landmark.';

const String kMuralContent =
    'The octagonal kiosk at Magellans Cross '
    'has a ceiling mural painted by local '
    'artists showing the first baptism '
    'ceremony in Cebu.';

const String kUnapprovedContent =
    'An unreviewed note claims the cross '
    'was planted in 1521 by a different '
    'expedition entirely.';

const String kFortContentA =
    'Soldiers of Fort San Pedro escorted '
    'processions to the cross planted '
    'in 1521 near the plaza.';

const String kFortContentB =
    'Fort San Pedro is a triangular bastion '
    'fort built by Spanish colonists and '
    'is located in Cebu City.';

const String kSourceUrl =
    'https://www.loc.gov/item/2021666208/';

// --------------------------------------------------
// TEST BACKEND
// --------------------------------------------------

late HeritageBotTestBackend backend;

final FakeGeminiApi gemini = FakeGeminiApi();

// --------------------------------------------------
// HELPERS
// --------------------------------------------------

Future<HistoricalContent> addHistoricalRecord({
  required KnowledgeBaseService service,
  required HeritagePlace site,
  required String title,
  required String content,
  bool approved = true,
}) async {
  return service.addContent(
    siteId: site.id,
    siteName: site.name,
    title: title,
    content: content,
    sourceTitle: 'Verified source for $title',
    sourceUrl: kSourceUrl,
    category: 'historical_record',
    languageCode: 'en',
    isApproved: approved,
  );
}

List<double> vectorValues(Object? value) {
  if (value is! List) {
    return <double>[];
  }

  return value
      .whereType<num>()
      .map((value) => value.toDouble())
      .toList();
}

// --------------------------------------------------
// MAIN TEST
// --------------------------------------------------

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    backend = await HeritageBotTestBackend.install();
  });

  setUp(() async {
    await backend.reset();

    gemini.clear();

    seedRegisteredSites(
      backend,
      [
        kMagellansCross,
        bundledSite('fort_san_pedro'),
      ],
    );
  });

  test(
    'CASE-109 - Query knowledge base for site',
    () async {
      await http.runWithClient(
        () async {
          // ----------------------------------------
          // STEP 1: Verify dummy Gemini key.
          // ----------------------------------------

          expect(
            geminiApiKey,
            isNotEmpty,
            reason:
                'CASE-109 requires the dummy '
                'Gemini API key.',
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
          // STEP 3: Add approved Magellan's Cross
          // record about the planting.
          // ----------------------------------------

          final planting = await addHistoricalRecord(
            service: kb,
            site: kMagellansCross,
            title: 'Planting of the Cross',
            content: kPlantingContent,
          );

          // ----------------------------------------
          // STEP 4: Add approved mural record.
          // ----------------------------------------

          final mural = await addHistoricalRecord(
            service: kb,
            site: kMagellansCross,
            title: 'The Kiosk Ceiling Mural',
            content: kMuralContent,
          );

          // ----------------------------------------
          // STEP 5: Add unapproved record.
          //
          // This must not appear in retrieval.
          // ----------------------------------------

          final unapproved =
              await addHistoricalRecord(
            service: kb,
            site: kMagellansCross,
            title: 'Unreviewed Claim',
            content: kUnapprovedContent,
            approved: false,
          );

          // ----------------------------------------
          // STEP 6: Add Fort San Pedro record.
          //
          // It intentionally mentions the cross
          // to test site filtering.
          // ----------------------------------------

          final fortA = await addHistoricalRecord(
            service: kb,
            site: fort,
            title: 'Fort and the Cross',
            content: kFortContentA,
          );

          // ----------------------------------------
          // STEP 7: Add second Fort record.
          // ----------------------------------------

          final fortB = await addHistoricalRecord(
            service: kb,
            site: fort,
            title: 'Triangular Bastion',
            content: kFortContentB,
          );

          // ----------------------------------------
          // STEP 8: Read stored Firestore records.
          // ----------------------------------------

          final stored = storedHistorical(backend);

          expect(
            stored.length,
            equals(5),
            reason:
                'CASE-109: Five historical '
                'records must be stored.',
          );

          // ----------------------------------------
          // STEP 9: Check approved Magellan's
          // Cross source records.
          // ----------------------------------------

          final siteChunks = stored.entries
              .where(
                (entry) =>
                    entry.value['siteId'] ==
                        kMagellansCross.id &&
                    entry.value['isApproved'] == true,
              )
              .map(
                (entry) =>
                    entry.key.split('/').last,
              )
              .toSet();

          expect(
            siteChunks,
            contains(planting.id),
          );

          expect(
            siteChunks,
            contains(mural.id),
          );

          expect(
            siteChunks,
            isNot(contains(unapproved.id)),
          );

          // ----------------------------------------
          // STEP 10: Confirm document embeddings
          // were actually generated.
          // ----------------------------------------

          final recordsHaveEmbeddings =
              stored.values.every(
            (document) =>
                vectorValues(
                  document['embedding'],
                ).length ==
                GeminiEmbeddingService
                    .outputDimensions,
          );

          expect(
            recordsHaveEmbeddings,
            isTrue,
            reason:
                'CASE-109: Seeded historical '
                'records must contain valid '
                'vector embeddings.',
          );

          // ----------------------------------------
          // STEP 11: Reset Gemini call history.
          //
          // We only want to inspect the
          // retrieval query request.
          // ----------------------------------------

          gemini.clear();

          // ----------------------------------------
          // STEP 12: Call the REAL vector
          // retrieval service.
          // ----------------------------------------

          final result = await kb.retrieveForSite(
            place: kMagellansCross,
            query: kQuery,
          );

          // ----------------------------------------
          // STEP 13: Inspect query embedding call.
          // ----------------------------------------

          final queryCalls =
              gemini.embedRequests.where(
            (request) =>
                request.taskType ==
                'RETRIEVAL_QUERY',
          ).toList();

          final queryCall =
              queryCalls.length == 1
                  ? queryCalls.single
                  : null;

          final queryEmbeddingRequested =
              queryCall != null &&
              queryCall.text == kQuery &&
              queryCall.apiKey == geminiApiKey;

          // ----------------------------------------
          // STEP 14: Verify vector RAG mode.
          // ----------------------------------------

          final vectorRagUsed =
              result.retrievalMode ==
                  'vector_rag';

          // ----------------------------------------
          // STEP 15: Verify chunks were returned.
          // ----------------------------------------

          final documentsReturned =
              result.documents.isNotEmpty;

          // ----------------------------------------
          // STEP 16: Verify relevant content.
          //
          // Check that the retrieved documents
          // include the planting record.
          //
          // Do not depend on one exact ordering
          // when multiple matching chunks exist.
          // ----------------------------------------

          final plantingRetrieved =
              result.documentIds.contains(
                planting.id,
              );

          final plantingContextPresent =
              result.context.contains(
                kPlantingContent,
              );

          // ----------------------------------------
          // STEP 17: Verify returned chunks belong
          // to Magellan's Cross only.
          // ----------------------------------------

          final correctSiteOnly =
              result.documents.isNotEmpty &&
              result.documents.every(
                (document) =>
                    document.siteId ==
                    kMagellansCross.id,
              );

          // ----------------------------------------
          // STEP 18: Verify returned documents
          // are all approved.
          // ----------------------------------------

          final approvedSourcesOnly =
              result.documents.every(
            (document) => document.isApproved,
          );

          // ----------------------------------------
          // STEP 19: Verify every returned ID
          // belongs to the approved site index.
          // ----------------------------------------

          final returnedIds =
              result.documentIds.toSet();

          final validSourceIds =
              returnedIds.difference(
                siteChunks,
              ).isEmpty;

          // ----------------------------------------
          // STEP 20: Exclude unapproved record.
          // ----------------------------------------

          final unapprovedExcluded =
              !returnedIds.contains(
                unapproved.id,
              ) &&
              !result.context.contains(
                kUnapprovedContent,
              );

          // ----------------------------------------
          // STEP 21: Exclude both Fort records.
          // ----------------------------------------

          final fortRecordsExcluded =
              !returnedIds.contains(
                fortA.id,
              ) &&
              !returnedIds.contains(
                fortB.id,
              ) &&
              !result.context.contains(
                kFortContentA,
              ) &&
              !result.context.contains(
                kFortContentB,
              );

          // ----------------------------------------
          // STEP 22: Verify retrieval metadata.
          // ----------------------------------------

          final consistentDocumentIds =
              result.documents
                  .map((document) => document.id)
                  .toSet()
                  .containsAll(result.documentIds);

          // ----------------------------------------
          // STEP 23: Expected result 1.
          //
          // Return relevant Magellan's Cross
          // historical chunks using vector RAG.
          // ----------------------------------------

          final chunksRetrieved =
              vectorRagUsed &&
              documentsReturned &&
              queryEmbeddingRequested &&
              plantingRetrieved &&
              plantingContextPresent;

          // ----------------------------------------
          // STEP 24: Expected result 2.
          //
          // Only approved source documents
          // belonging to the requested heritage
          // site may be returned.
          // ----------------------------------------

          final correctSiteSourcesOnly =
              correctSiteOnly &&
              approvedSourcesOnly &&
              validSourceIds &&
              unapprovedExcluded &&
              fortRecordsExcluded &&
              consistentDocumentIds;

          // ----------------------------------------
          // STEP 25: Final observed results.
          // ----------------------------------------

          final observed = <String, bool>{
            'chunksRetrieved': chunksRetrieved,
            'correctSiteSourcesOnly':
                correctSiteSourcesOnly,
          };

          // ----------------------------------------
          // STEP 26: Print observations.
          // ----------------------------------------

          print(
            'CASE-109 observed=$observed',
          );

          print(
            'CASE-109 retrievalMode='
            '${result.retrievalMode}',
          );

          print(
            'CASE-109 retrievedIds='
            '${result.documentIds}',
          );

          print(
            'CASE-109 plantingId=${planting.id}',
          );

          print(
            'CASE-109 muralId=${mural.id}',
          );

          print(
            'CASE-109 unapprovedId='
            '${unapproved.id}',
          );

          print(
            'CASE-109 fortAId=${fortA.id}',
          );

          print(
            'CASE-109 fortBId=${fortB.id}',
          );

          print(
            'CASE-109 queryEmbeddingRequested='
            '$queryEmbeddingRequested',
          );

          print(
            'CASE-109 plantingRetrieved='
            '$plantingRetrieved',
          );

          print(
            'CASE-109 plantingContextPresent='
            '$plantingContextPresent',
          );

          print(
            'CASE-109 correctSiteOnly='
            '$correctSiteOnly',
          );

          print(
            'CASE-109 approvedSourcesOnly='
            '$approvedSourcesOnly',
          );

          print(
            'CASE-109 validSourceIds='
            '$validSourceIds',
          );

          print(
            'CASE-109 unapprovedExcluded='
            '$unapprovedExcluded',
          );

          print(
            'CASE-109 fortRecordsExcluded='
            '$fortRecordsExcluded',
          );

          print(
            'CASE-109 retrievedTitles='
            '${result.documents.map(
              (document) => document.title,
            ).toList()}',
          );

          print(
            'CASE-109 GeminiRequests='
            '${gemini.embedRequests.length}',
          );

          // ----------------------------------------
          // STEP 27: Failure diagnostics.
          // ----------------------------------------

          printOnFailure(
            'CASE-109 FAILURE DETAILS\n'
            'observed=$observed\n'
            'retrievalMode=${result.retrievalMode}\n'
            'retrievedIds=${result.documentIds}\n'
            'eligibleIds=$siteChunks\n'
            'plantingId=${planting.id}\n'
            'muralId=${mural.id}\n'
            'unapprovedId=${unapproved.id}\n'
            'fortAId=${fortA.id}\n'
            'fortBId=${fortB.id}\n'
            'queryEmbeddingRequested='
            '$queryEmbeddingRequested\n'
            'plantingRetrieved=$plantingRetrieved\n'
            'plantingContextPresent='
            '$plantingContextPresent\n'
            'correctSiteOnly=$correctSiteOnly\n'
            'approvedSourcesOnly='
            '$approvedSourcesOnly\n'
            'validSourceIds=$validSourceIds\n'
            'unapprovedExcluded='
            '$unapprovedExcluded\n'
            'fortRecordsExcluded='
            '$fortRecordsExcluded\n'
            'context=${result.context}\n'
            'embedRequests=${gemini.embedRequests}\n'
            'unexpectedRequests='
            '${gemini.unexpectedRequests}',
          );

          // ----------------------------------------
          // STEP 28: Required assertions.
          // ----------------------------------------

          expect(
            observed['chunksRetrieved'],
            equals(true),
            reason:
                'CASE-109: Vector retrieval must '
                'return the relevant historical '
                'chunk for Magellan\'s Cross.',
          );

          expect(
            observed['correctSiteSourcesOnly'],
            equals(true),
            reason:
                'CASE-109: Retrieved chunks '
                'must belong to the requested '
                'heritage site and must exclude '
                'unapproved or unrelated sources.',
          );
        },
        gemini.client,
      );
    },
  );
}
