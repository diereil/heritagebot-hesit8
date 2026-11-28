
// HERITAGEBOT - TEST CASE 110
//
// Proponent: AI Knowledge Base / System Team
// Module: AI Knowledge Base Management
// Unit: RAG Pipeline
//
// Description:
// Generate narrative with retrieved context.
//
// Expected:
// 1. narrativeGenerated = true
// 2. retrievedContextUsed = true
//
// REAL CODE UNDER TEST:
// KnowledgeBaseService.addContent()
// KnowledgeBaseService.retrieveForSite()
// GeminiStoryService.generateContextAwareStory()
// AiNarrativeService.recordGeneratedNarrative()
//
// Mock Firebase and Gemini only.
// No production lib/ changes.
// No skipped tests.

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;

import 'package:heritagebot/main.dart'
    show GeminiStoryService, geminiApiKey, geminiModel;

import 'package:heritagebot/services/knowledge_base_service.dart';
import 'package:heritagebot/services/language_service.dart';

import '../support/admin_operations_flow.dart';
import '../support/fake_gemini_api.dart';

// --------------------------------------------------
// TEST TOURIST
// --------------------------------------------------

const FakeAuthAccount kTourist = FakeAuthAccount(
  uid: 'case110-tourist-uid',
  email: 'case110.tourist@heritagebot.test',
  password: 'Case110Pass!',
  displayName: 'Tess Tourist',
);

// --------------------------------------------------
// HISTORICAL TEST DATA
// --------------------------------------------------

const String kCrossChunk =
    'The cross was planted on 21 April 1521 '
    'by the Magellan expedition in Cebu '
    'to mark the baptism of Rajah Humabon '
    'and about 800 of his people.';

const String kCrossSource =
    'Antonio Pigafetta, First Voyage Around the World';

const String kCrossUrl =
    'https://www.loc.gov/item/2021666208/';

const String kKioskChunk =
    'The octagonal kiosk that houses the cross '
    'was built in 1834 and its ceiling mural '
    'shows the planting of the cross.';

const String kKioskSource =
    'Basilica Minore del Santo Nino Museum';

const String kKioskUrl =
    'https://www.basilicasantonino.org.ph/';

const String kFortChunk =
    'Fort San Pedro is a triangular bastion '
    'fort first built of wood in 1565 under '
    'Miguel Lopez de Legazpi.';

const String kFortSource =
    'National Historical Commission of the Philippines';

const String kFortUrl =
    'https://nhcp.gov.ph/';

// --------------------------------------------------
// VALID CITED GEMINI RESPONSE
// --------------------------------------------------

const String kExpectedNarrative =
    'You are now at Magellan\'s Cross in Cebu. '
    'The Magellan expedition planted a cross '
    'in 1521 to mark the baptism of Rajah Humabon '
    'and members of his community. [H1]\n\n'
    'The cross is housed in an octagonal kiosk '
    'built in 1834. Its ceiling mural depicts '
    'the planting of the cross. [H2]';

// --------------------------------------------------
// BACKEND
// --------------------------------------------------

late HeritageBotTestBackend backend;

final FakeGeminiApi gemini = FakeGeminiApi();

// --------------------------------------------------
// HELPERS
// --------------------------------------------------

List<Map<String, dynamic>> savedNarratives() {
  return backend.firestore.documents.entries
      .where(
        (entry) =>
            entry.key.startsWith('ai_narratives/'),
      )
      .map(
        (entry) =>
            Map<String, dynamic>.from(entry.value),
      )
      .toList();
}

List<String> stringList(Object? value) {
  if (value is! List) {
    return <String>[];
  }

  return value.whereType<String>().toList();
}

// Check the title AND URL within the saved
// citation instead of comparing title only.
bool sourceCitationMatches({
  required List<String> citations,
  required String sourceTitle,
  required String sourceUrl,
}) {
  return citations.any(
    (citation) =>
        citation.contains(sourceTitle) &&
        citation.contains(sourceUrl),
  );
}

// --------------------------------------------------
// MAIN TEST
// --------------------------------------------------

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    backend = await HeritageBotTestBackend.install(
      accounts: [kTourist],
    );
  });

  setUp(() async {
    await backend.reset();

    gemini.clear();

    backend.seedTourist(kTourist);

    seedRegisteredSites(
      backend,
      [
        kMagellansCross,
        bundledSite('fort_san_pedro'),
      ],
    );
  });

  test(
    'CASE-110 - Generate narrative with retrieved context',
    () async {
      await http.runWithClient(
        () async {
          // ----------------------------------------
          // STEP 1: Verify Gemini configuration.
          // ----------------------------------------

          expect(
            geminiApiKey,
            isNotEmpty,
            reason:
                'Run with the dummy GEMINI_API_KEY.',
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
          // STEP 3: Add verified Cross record.
          // ----------------------------------------

          final cross = await kb.addContent(
            siteId: kMagellansCross.id,
            siteName: kMagellansCross.name,
            title: 'Planting of the Cross',
            content: kCrossChunk,
            sourceTitle: kCrossSource,
            sourceUrl: kCrossUrl,
            category: 'historical_record',
            languageCode: 'en',
            isApproved: true,
          );

          // ----------------------------------------
          // STEP 4: Add verified kiosk record.
          // ----------------------------------------

          final kiosk = await kb.addContent(
            siteId: kMagellansCross.id,
            siteName: kMagellansCross.name,
            title: 'The Kiosk',
            content: kKioskChunk,
            sourceTitle: kKioskSource,
            sourceUrl: kKioskUrl,
            category: 'historical_record',
            languageCode: 'en',
            isApproved: true,
          );

          // ----------------------------------------
          // STEP 5: Add unrelated Fort record.
          // ----------------------------------------

          final fortRecord = await kb.addContent(
            siteId: fort.id,
            siteName: fort.name,
            title: 'Triangular Bastion',
            content: kFortChunk,
            sourceTitle: kFortSource,
            sourceUrl: kFortUrl,
            category: 'historical_record',
            languageCode: 'en',
            isApproved: true,
          );

          // ----------------------------------------
          // STEP 6: Verify historical records.
          // ----------------------------------------

          final stored = storedHistorical(backend);

          expect(
            stored.length,
            equals(3),
          );

          expect(
            stored['historical_contents/${cross.id}']
                ?['isApproved'],
            isTrue,
          );

          expect(
            stored['historical_contents/${kiosk.id}']
                ?['isApproved'],
            isTrue,
          );

          // ----------------------------------------
          // STEP 7: Reset Gemini observations.
          // ----------------------------------------

          gemini.clear();

          // ----------------------------------------
          // STEP 8: Configure cited narrative.
          // ----------------------------------------

          gemini.narrativeReply =
              kExpectedNarrative;

          // ----------------------------------------
          // STEP 9: Authenticate tourist.
          // ----------------------------------------

          await signInBeforeLaunch(kTourist);

          // ----------------------------------------
          // STEP 10: Generate REAL RAG narrative.
          // ----------------------------------------

          final narrative =
              await GeminiStoryService()
                  .generateContextAwareStory(
            place: kMagellansCross,
            distanceMeters: 35,
            speedMetersPerSecond: 0.8,
            memories: const [],
            preferredLanguage:
                languageByCode('en'),
          );

          // ----------------------------------------
          // STEP 11: Capture Gemini prompt.
          // ----------------------------------------

          final prompts = gemini.generatePrompts;

          final prompt = prompts.length == 1
              ? prompts.single
              : '';

          // ----------------------------------------
          // STEP 12: Extract retrieved context.
          // ----------------------------------------

          const contextHeading =
              'RETRIEVED VERIFIED CONTEXT:';

          const sourceHeading =
              'Retrieved source titles:';

          final contextStart =
              prompt.indexOf(contextHeading);

          final contextEnd =
              prompt.indexOf(sourceHeading);

          final contextBlock =
              contextStart >= 0 &&
                      contextEnd > contextStart
                  ? prompt.substring(
                      contextStart,
                      contextEnd,
                    )
                  : '';

          // ----------------------------------------
          // STEP 13: Check query embedding.
          // ----------------------------------------

          final queryCalls =
              gemini.embedRequests.where(
            (request) =>
                request.taskType ==
                    'RETRIEVAL_QUERY',
          ).toList();

          final queryEmbeddingUsed =
              queryCalls.length == 1;

          // ----------------------------------------
          // STEP 14: Check verified context.
          // ----------------------------------------

          final crossContextUsed =
              contextBlock.contains(kCrossChunk);

          final kioskContextUsed =
              contextBlock.contains(kKioskChunk);

          final sourceIdsInPrompt =
              contextBlock.contains(
                'SOURCE_ID: H1',
              ) &&
              contextBlock.contains(
                'SOURCE_ID: H2',
              );

          // ----------------------------------------
          // STEP 15: Verify source references.
          // ----------------------------------------

          final sourcesInPrompt =
              prompt.contains(kCrossSource) &&
              prompt.contains(kKioskSource) &&
              prompt.contains(kCrossUrl) &&
              prompt.contains(kKioskUrl);

          // ----------------------------------------
          // STEP 16: Exclude unrelated Fort data.
          // ----------------------------------------

          final unrelatedContentExcluded =
              !contextBlock.contains(kFortChunk) &&
              !prompt.contains(kFortChunk);

          // ----------------------------------------
          // STEP 17: Verify grounding rules.
          // ----------------------------------------

          final groundingInstructionUsed =
              prompt.contains(
                'Base historical claims ONLY on '
                'the approved, retrieved SOURCE_ID evidence text above.',
              ) &&
              prompt.contains(
                'Attach [H1], [H2], etc.',
              );

          // ----------------------------------------
          // STEP 18: Verify generated response.
          //
          // HeritageBot appends the references
          // section automatically.
          // ----------------------------------------

          final narrativeGeneratedSuccessfully =
              narrative.contains(kExpectedNarrative) &&
              narrative.contains('[H1]') &&
              narrative.contains('[H2]') &&
              narrative.contains(
                'REFERENCES USED BY HERITAGEBOT RAG',
              ) &&
              !narrative.contains(
                'did not provide a valid citation',
              );

          // ----------------------------------------
          // STEP 19: Inspect persisted narrative.
          // ----------------------------------------

          final records = savedNarratives();

          final record = records.length == 1
              ? records.single
              : null;

          final storedNarrative =
              record?['narrative']?.toString() ?? '';

          // ----------------------------------------
          // STEP 20: Verify narrative persistence.
          // ----------------------------------------

          final narrativePersisted =
              record != null &&
              storedNarrative == kExpectedNarrative;

          final touristLinked =
              record?['userId'] == kTourist.uid;

          final correctSiteLinked =
              record?['siteId'] ==
                  kMagellansCross.id;

          final correctModelRecorded =
              record?['modelName'] == geminiModel;

          // ----------------------------------------
          // STEP 21: Inspect RAG metadata.
          // ----------------------------------------

          final recordedIds = stringList(
            record?['retrievedContentIds'],
          );

          final recordedSources = stringList(
            record?['retrievedSourceTitles'],
          );

          final recordedIdSet = recordedIds.toSet();

          // ----------------------------------------
          // STEP 22: Verify retrieved document IDs.
          // ----------------------------------------

          final expectedIdsRecorded =
              recordedIdSet.contains(cross.id) &&
              recordedIdSet.contains(kiosk.id) &&
              !recordedIdSet.contains(
                fortRecord.id,
              ) &&
              recordedIdSet.length == 2;

          // ----------------------------------------
          // STEP 23: FIX SOURCE TITLE COMPARISON.
          //
          // Production stores:
          //
          // "Source Title — https://source.url"
          //
          // It does NOT store source title alone.
          //
          // Check both title and URL for each
          // citation without requiring one
          // specific separator format.
          // ----------------------------------------

          final crossSourceRecorded =
              sourceCitationMatches(
            citations: recordedSources,
            sourceTitle: kCrossSource,
            sourceUrl: kCrossUrl,
          );

          final kioskSourceRecorded =
              sourceCitationMatches(
            citations: recordedSources,
            sourceTitle: kKioskSource,
            sourceUrl: kKioskUrl,
          );

          final fortSourceExcluded =
              !recordedSources.any(
            (source) =>
                source.contains(kFortSource) ||
                source.contains(kFortUrl),
          );

          final expectedSourcesRecorded =
              crossSourceRecorded &&
              kioskSourceRecorded &&
              fortSourceExcluded &&
              recordedSources.length == 2;

          // ----------------------------------------
          // STEP 24: Verify vector RAG metadata.
          // ----------------------------------------

          final vectorRagRecorded =
              record?['retrievalMode'] ==
                  'vector_rag';

          // ----------------------------------------
          // STEP 25: Final expected results.
          // ----------------------------------------

          final narrativeGenerated =
              narrativeGeneratedSuccessfully &&
              prompts.length == 1 &&
              narrativePersisted &&
              touristLinked &&
              correctSiteLinked &&
              correctModelRecorded;

          final retrievedContextUsed =
              queryEmbeddingUsed &&
              crossContextUsed &&
              kioskContextUsed &&
              sourceIdsInPrompt &&
              sourcesInPrompt &&
              unrelatedContentExcluded &&
              groundingInstructionUsed &&
              vectorRagRecorded &&
              expectedIdsRecorded &&
              expectedSourcesRecorded;

          final observed = <String, bool>{
            'narrativeGenerated':
                narrativeGenerated,
            'retrievedContextUsed':
                retrievedContextUsed,
          };

          // ----------------------------------------
          // STEP 26: Print results.
          // ----------------------------------------

          print('CASE-110 observed=$observed');

          print(
            'CASE-110 narrativeGeneratedSuccessfully='
            '$narrativeGeneratedSuccessfully',
          );

          print(
            'CASE-110 narrativePersisted='
            '$narrativePersisted',
          );

          print(
            'CASE-110 queryEmbeddingUsed='
            '$queryEmbeddingUsed',
          );

          print(
            'CASE-110 crossContextUsed='
            '$crossContextUsed',
          );

          print(
            'CASE-110 kioskContextUsed='
            '$kioskContextUsed',
          );

          print(
            'CASE-110 groundingInstructionUsed='
            '$groundingInstructionUsed',
          );

          print(
            'CASE-110 vectorRagRecorded='
            '$vectorRagRecorded',
          );

          print(
            'CASE-110 expectedIdsRecorded='
            '$expectedIdsRecorded',
          );

          print(
            'CASE-110 crossSourceRecorded='
            '$crossSourceRecorded',
          );

          print(
            'CASE-110 kioskSourceRecorded='
            '$kioskSourceRecorded',
          );

          print(
            'CASE-110 expectedSourcesRecorded='
            '$expectedSourcesRecorded',
          );

          print(
            'CASE-110 recordedIds=$recordedIds',
          );

          print(
            'CASE-110 recordedSources='
            '$recordedSources',
          );

          print(
            'CASE-110 retrievalMode='
            '${record?['retrievalMode']}',
          );

          // ----------------------------------------
          // STEP 27: Failure diagnostics.
          // ----------------------------------------

          printOnFailure(
            'CASE-110 FAILURE DETAILS\n'
            'observed=$observed\n'
            'narrative=$narrative\n'
            'storedNarrative=$storedNarrative\n'
            'record=$record\n'
            'crossSourceRecorded=$crossSourceRecorded\n'
            'kioskSourceRecorded=$kioskSourceRecorded\n'
            'expectedSourcesRecorded='
            '$expectedSourcesRecorded\n'
            'expectedIdsRecorded=$expectedIdsRecorded\n'
            'recordedIds=$recordedIds\n'
            'recordedSources=$recordedSources\n'
            'contextBlock=$contextBlock\n'
            'prompt=$prompt\n'
            'embedRequests=${gemini.embedRequests}\n'
            'unexpectedRequests='
            '${gemini.unexpectedRequests}',
          );

          // ----------------------------------------
          // STEP 28: Required assertions.
          // ----------------------------------------

          expect(
            observed['narrativeGenerated'],
            equals(true),
            reason:
                'CASE-110: HeritageBot must '
                'generate and save a correctly '
                'cited tourist narrative.',
          );

          expect(
            observed['retrievedContextUsed'],
            equals(true),
            reason:
                'CASE-110: The narrative must '
                'use verified RAG documents and '
                'record their source titles, '
                'URLs, and document IDs.',
          );
        },
        gemini.client,
      );
    },
  );
}
