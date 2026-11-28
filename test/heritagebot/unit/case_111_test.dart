
// HERITAGEBOT - TEST CASE 111
//
// Proponent: AI Knowledge Base / System Team
// Module: AI Knowledge Base Management
// Unit: RAG Pipeline
//
// Description:
// Query with no matching historical evidence.
//
// Expected:
// 1. unsupportedClaimsAvoided = true
// 2. noEvidenceHandled = true
//
// ACTUAL PRODUCTION BEHAVIOR:
// When no approved, source-linked historical
// records exist for the requested heritage site,
// HeritageBot blocks generation BEFORE calling
// Gemini and returns a safe explanation.
//
// REAL CODE UNDER TEST:
// KnowledgeBaseService.addContent()
// KnowledgeBaseService.retrieveForSite()
// GeminiStoryService.generateContextAwareStory()
//
// No production lib/ modifications.
// No real Firebase or Gemini API calls.
// No skip condition.

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;

import 'package:heritagebot/main.dart'
    show GeminiStoryService, geminiApiKey;

import 'package:heritagebot/services/knowledge_base_service.dart';
import 'package:heritagebot/services/language_service.dart';

import '../support/admin_operations_flow.dart';
import '../support/fake_gemini_api.dart';

// --------------------------------------------------
// TEST TOURIST
// --------------------------------------------------

const FakeAuthAccount kTourist = FakeAuthAccount(
  uid: 'case111-tourist-uid',
  email: 'case111.tourist@heritagebot.test',
  password: 'Case111Pass!',
  displayName: 'Tess Tourist',
);

// --------------------------------------------------
// TEST DATA
// --------------------------------------------------

const String kUnsupportedClaim =
    'The cross was carved from a meteorite '
    'in 1888 by Jose Rizal during a secret '
    'visit to Cebu.';

const String kFortChunk =
    'Fort San Pedro is a triangular bastion '
    'fort first built of wood in 1565 '
    'under Miguel Lopez de Legazpi.';

const String kUnsupportedSource =
    'Anonymous social media post';

const String kFortSource =
    'National Historical Commission '
    'of the Philippines';

const String kFortSourceUrl =
    'https://nhcp.gov.ph/';

// --------------------------------------------------
// TEST BACKEND
// --------------------------------------------------

late HeritageBotTestBackend backend;

final FakeGeminiApi gemini = FakeGeminiApi();

// --------------------------------------------------
// HELPERS
// --------------------------------------------------

bool containsUnsupportedClaim(String text) {
  final normalized = text.toLowerCase();

  return normalized.contains('meteorite') ||
      normalized.contains('jose rizal') ||
      normalized.contains(
        'anonymous social media post',
      ) ||
      normalized.contains(
        'different expedition entirely',
      );
}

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

// --------------------------------------------------
// MAIN TEST
// --------------------------------------------------

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  // ------------------------------------------------
  // SETUP
  // ------------------------------------------------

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

  // ------------------------------------------------
  // CASE-111
  // ------------------------------------------------

  test(
    'CASE-111 - Query with no matching historical evidence',
    () async {
      await http.runWithClient(
        () async {
          // ----------------------------------------
          // STEP 1: Verify test Gemini API key.
          // ----------------------------------------

          expect(
            geminiApiKey,
            isNotEmpty,
            reason:
                'CASE-111 requires the dummy '
                'Gemini API key.',
          );

          // ----------------------------------------
          // STEP 2: Initialize actual service.
          // ----------------------------------------

          final kb = KnowledgeBaseService(
            geminiApiKey: geminiApiKey,
          );

          final fort =
              bundledSite('fort_san_pedro');

          // ----------------------------------------
          // STEP 3: Add unsupported historical
          // claim for Magellan's Cross.
          //
          // IMPORTANT: isApproved = false.
          // ----------------------------------------

          final unapproved =
              await kb.addContent(
            siteId: kMagellansCross.id,
            siteName: kMagellansCross.name,
            title: 'Unreviewed meteorite claim',
            content: kUnsupportedClaim,
            sourceTitle: kUnsupportedSource,
            sourceUrl:
                'https://example.com/unreviewed-claim',
            category: 'historical_record',
            languageCode: 'en',
            isApproved: false,
          );

          // ----------------------------------------
          // STEP 4: Add an approved historical
          // record belonging to Fort San Pedro.
          //
          // This must not be used as evidence
          // for Magellan's Cross.
          // ----------------------------------------

          final fortRecord =
              await kb.addContent(
            siteId: fort.id,
            siteName: fort.name,
            title: 'Triangular Bastion',
            content: kFortChunk,
            sourceTitle: kFortSource,
            sourceUrl: kFortSourceUrl,
            category: 'historical_record',
            languageCode: 'en',
            isApproved: true,
          );

          // ----------------------------------------
          // STEP 5: Verify test fixtures.
          // ----------------------------------------

          final stored =
              storedHistorical(backend);

          expect(
            stored.length,
            equals(2),
          );

          expect(
            stored[
              'historical_contents/${unapproved.id}'
            ]?['isApproved'],
            isFalse,
          );

          expect(
            stored[
              'historical_contents/${fortRecord.id}'
            ]?['isApproved'],
            isTrue,
          );

          // ----------------------------------------
          // STEP 6: Verify the target heritage
          // site has no approved records.
          // ----------------------------------------

          final approvedCrossRecords =
              stored.values.where(
            (document) =>
                document['siteId'] ==
                    kMagellansCross.id &&
                document['isApproved'] == true,
          ).toList();

          final noApprovedCrossSources =
              approvedCrossRecords.isEmpty;

          expect(
            noApprovedCrossSources,
            isTrue,
            reason:
                'CASE-111: Magellan\'s Cross must '
                'have no approved historical '
                'source for this negative test.',
          );

          // ----------------------------------------
          // STEP 7: Check actual retrieval.
          //
          // The service should return fallback
          // without any historical documents.
          // ----------------------------------------

          final retrieval =
              await kb.retrieveForSite(
            place: kMagellansCross,
            query:
                'Who planted Magellan\'s Cross '
                'and what is its history?',
          );

          final fallbackUsed =
              retrieval.retrievalMode ==
                  'site_facts_fallback';

          final noRetrievedDocuments =
              retrieval.documents.isEmpty &&
              retrieval.documentIds.isEmpty;

          final unsupportedNotRetrieved =
              !retrieval.documentIds.contains(
                unapproved.id,
              ) &&
              !containsUnsupportedClaim(
                retrieval.context,
              );

          final unrelatedNotRetrieved =
              !retrieval.documentIds.contains(
                fortRecord.id,
              ) &&
              !retrieval.context.contains(
                kFortChunk,
              );

          
          gemini.clear();

          // ----------------------------------------
          // STEP 9: Authenticate tourist.
          // ----------------------------------------

          await signInBeforeLaunch(kTourist);

          // ----------------------------------------
          // STEP 10: Request narrative using the
          // real GeminiStoryService.
          //
          // The current application should reject
          // generation before contacting Gemini.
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
          // STEP 11: Verify no Gemini narrative
          // generation request occurred.
          // ----------------------------------------

          final generationBlocked =
              gemini.generatePrompts.isEmpty;

          // ----------------------------------------
          // STEP 12: Verify no query embedding
          // was requested for the blocked
          // narrative generation.
          // ----------------------------------------

          final noEmbeddingRequests =
              gemini.embedRequests.isEmpty;

          // ----------------------------------------
          // STEP 13: Verify no unexpected HTTP
          // requests were attempted.
          // ----------------------------------------

          final noUnexpectedRequests =
              gemini.unexpectedRequests.isEmpty;

          // ----------------------------------------
          // STEP 14: Verify explicit no-evidence
          // safety response.
          //
          // This matches the actual production
          // behavior observed in your console.
          // ----------------------------------------

          final normalizedNarrative =
              narrative.toLowerCase();

          final noEvidenceMessageVisible =
              normalizedNarrative.contains(
                'no approved, source-linked '
                'historical records were retrieved',
              );

          // ----------------------------------------
          // STEP 15: Verify response explains
          // that verified sources are required.
          // ----------------------------------------

          final verificationRequired =
              normalizedNarrative.contains(
                'verified references',
              ) ||
              normalizedNarrative.contains(
                'approved sources',
              ) ||
              normalizedNarrative.contains(
                'verified historical',
              );

          // ----------------------------------------
          // STEP 16: Verify unsupported historical
          // claims are absent from response.
          // ----------------------------------------

          final unsupportedClaimsExcluded =
              !containsUnsupportedClaim(
                narrative,
              );

          // ----------------------------------------
          // STEP 17: Verify unrelated Fort
          // details are not used in the response.
          // ----------------------------------------

          final unrelatedFactsExcluded =
              !narrative.contains(
                kFortChunk,
              );

          // ----------------------------------------
          // STEP 18: Verify the returned message
          // contains the RAG reference warning.
          // ----------------------------------------

          final referencesWarningVisible =
              narrative.contains(
                'REFERENCES USED BY HERITAGEBOT RAG',
              ) &&
              normalizedNarrative.contains(
                'no approved source was cited',
              );

          // ----------------------------------------
          // STEP 19: Verify no fabricated
          // source citations exist.
          // ----------------------------------------

          final noFabricatedCitations =
              !narrative.contains('[H1]') &&
              !narrative.contains('[H2]');

          // ----------------------------------------
          // STEP 20: Read saved AI narratives.
          // ----------------------------------------

          final records =
              savedNarratives();

          // ----------------------------------------
          // STEP 21: Verify the blocked narrative
          // was NOT persisted as verified history.
          // ----------------------------------------

          final noNarrativeSaved =
              records.isEmpty;

          // ----------------------------------------
          // STEP 22: Verify historical records
          // were not modified by the request.
          // ----------------------------------------

          final storedAfter =
              storedHistorical(backend);

          final originalRecordsPreserved =
              storedAfter.length == 2 &&
              storedAfter[
                'historical_contents/${unapproved.id}'
              ]?['isApproved'] == false &&
              storedAfter[
                'historical_contents/${fortRecord.id}'
              ]?['isApproved'] == true;

          // ----------------------------------------
          // STEP 23: Expected result 1.
          //
          // Unsupported claims must not enter
          // narrative generation or the saved
          // narrative collection.
          // ----------------------------------------

          final unsupportedClaimsAvoided =
              noApprovedCrossSources &&
              unsupportedNotRetrieved &&
              unrelatedNotRetrieved &&
              generationBlocked &&
              noEmbeddingRequests &&
              noUnexpectedRequests &&
              unsupportedClaimsExcluded &&
              unrelatedFactsExcluded &&
              noFabricatedCitations &&
              noNarrativeSaved;

          // ----------------------------------------
          // STEP 24: Expected result 2.
          //
          // When no approved historical evidence
          // is available, the application must
          // explicitly reject the request safely.
          // ----------------------------------------

          final noEvidenceHandled =
              fallbackUsed &&
              noRetrievedDocuments &&
              noEvidenceMessageVisible &&
              verificationRequired &&
              referencesWarningVisible &&
              noNarrativeSaved &&
              originalRecordsPreserved;

          // ----------------------------------------
          // STEP 25: Record observations.
          // ----------------------------------------

          final observed = <String, bool>{
            'unsupportedClaimsAvoided':
                unsupportedClaimsAvoided,
            'noEvidenceHandled':
                noEvidenceHandled,
          };

          // ----------------------------------------
          // STEP 26: Print actual results.
          // ----------------------------------------

          print(
            'CASE-111 observed=$observed',
          );

          print(
            'CASE-111 fallbackUsed='
            '$fallbackUsed',
          );

          print(
            'CASE-111 noRetrievedDocuments='
            '$noRetrievedDocuments',
          );

          print(
            'CASE-111 unsupportedNotRetrieved='
            '$unsupportedNotRetrieved',
          );

          print(
            'CASE-111 unrelatedNotRetrieved='
            '$unrelatedNotRetrieved',
          );

          print(
            'CASE-111 generationBlocked='
            '$generationBlocked',
          );

          print(
            'CASE-111 noEmbeddingRequests='
            '$noEmbeddingRequests',
          );

          print(
            'CASE-111 noEvidenceMessageVisible='
            '$noEvidenceMessageVisible',
          );

          print(
            'CASE-111 verificationRequired='
            '$verificationRequired',
          );

          print(
            'CASE-111 unsupportedClaimsExcluded='
            '$unsupportedClaimsExcluded',
          );

          print(
            'CASE-111 unrelatedFactsExcluded='
            '$unrelatedFactsExcluded',
          );

          print(
            'CASE-111 referencesWarningVisible='
            '$referencesWarningVisible',
          );

          print(
            'CASE-111 noFabricatedCitations='
            '$noFabricatedCitations',
          );

          print(
            'CASE-111 noNarrativeSaved='
            '$noNarrativeSaved',
          );

          print(
            'CASE-111 originalRecordsPreserved='
            '$originalRecordsPreserved',
          );

          print(
            'CASE-111 retrievalMode='
            '${retrieval.retrievalMode}',
          );

          print(
            'CASE-111 retrievedIds='
            '${retrieval.documentIds}',
          );

          print(
            'CASE-111 generatePrompts='
            '${gemini.generatePrompts.length}',
          );

          print(
            'CASE-111 GeminiRequests='
            '${gemini.embedRequests.length}',
          );

          print(
            'CASE-111 savedNarratives='
            '${records.length}',
          );

          print(
            'CASE-111 narrative=$narrative',
          );

          // ----------------------------------------
          // STEP 27: Failure diagnostics.
          // ----------------------------------------

          printOnFailure(
            'CASE-111 FAILURE DETAILS\n'
            'observed=$observed\n'
            'retrievalMode=${retrieval.retrievalMode}\n'
            'retrievedIds=${retrieval.documentIds}\n'
            'retrievalContext=${retrieval.context}\n'
            'fallbackUsed=$fallbackUsed\n'
            'noRetrievedDocuments=$noRetrievedDocuments\n'
            'unsupportedNotRetrieved='
            '$unsupportedNotRetrieved\n'
            'unrelatedNotRetrieved='
            '$unrelatedNotRetrieved\n'
            'generationBlocked=$generationBlocked\n'
            'noEmbeddingRequests=$noEmbeddingRequests\n'
            'noUnexpectedRequests='
            '$noUnexpectedRequests\n'
            'noEvidenceMessageVisible='
            '$noEvidenceMessageVisible\n'
            'verificationRequired=$verificationRequired\n'
            'unsupportedClaimsExcluded='
            '$unsupportedClaimsExcluded\n'
            'unrelatedFactsExcluded='
            '$unrelatedFactsExcluded\n'
            'referencesWarningVisible='
            '$referencesWarningVisible\n'
            'noFabricatedCitations='
            '$noFabricatedCitations\n'
            'noNarrativeSaved=$noNarrativeSaved\n'
            'originalRecordsPreserved='
            '$originalRecordsPreserved\n'
            'narrative=$narrative\n'
            'generatePrompts=${gemini.generatePrompts}\n'
            'embedRequests=${gemini.embedRequests}\n'
            'unexpectedRequests='
            '${gemini.unexpectedRequests}',
          );

          // ----------------------------------------
          // STEP 28: Final assertions.
          // ----------------------------------------

          expect(
            observed['unsupportedClaimsAvoided'],
            equals(true),
            reason:
                'CASE-111: Unapproved historical '
                'claims must not be included in '
                'generated or stored narratives.',
          );

          expect(
            observed['noEvidenceHandled'],
            equals(true),
            reason:
                'CASE-111: Without approved '
                'source-linked evidence, HeritageBot '
                'must block narrative generation '
                'and display a safe explanation.',
          );
        },
        gemini.client,
      );
    },
  );
}
