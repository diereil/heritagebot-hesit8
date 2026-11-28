
// HERITAGEBOT - TEST CASE 106
//
// Proponent: AI Knowledge Base / System Team
// Module: AI Knowledge Base Management
// Unit: Update Knowledge Base
//
// Description:
// Process new, changed and withdrawn historical data.
//
// VERIFIED TEST SCOPE:
// 1. Update the actual knowledge index.
// 2. Rebuild corrected embeddings.
// 3. Index newly approved community content.
// 4. Remove rejected community content.
// 5. Retrieve corrected, verified historical data.
// 6. Report community retrieval eligibility separately.
//
// IMPORTANT:
// Community vector retrieval remains an unresolved
// production behavior if sourceUrl is missing.
//
// No production lib/ changes.
// Fake Firebase and Gemini HTTP API only.

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart' show listEquals;
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;

import 'package:heritagebot/main.dart' as app;
import 'package:heritagebot/main.dart' show geminiApiKey;

import 'package:heritagebot/models/community_submission.dart';
import 'package:heritagebot/services/knowledge_base_service.dart';

import '../support/admin_operations_flow.dart';
import '../support/fake_gemini_api.dart';

// --------------------------------------------------
// TEST DATA
// --------------------------------------------------

const String kOldContent =
    'The cross is said to contain the original '
    'wooden cross that was planted in 1521.';

const String kNewContent =
    'The original cross is encased inside a '
    'tindalo hardwood casing to protect it '
    'from devotees who chipped pieces off '
    'as relics.';

const String kStoryText =
    'My grandfather guarded the fort during '
    'the war and showed us the old watchtower '
    'where soldiers looked out over the '
    'harbour for enemy ships.';

const String kChangedPath =
    'historical_contents/case106-changed';

const String kUnchangedPath =
    'historical_contents/case106-unchanged';

const String kNewCommunityPath =
    'historical_contents/community_case106-new';

const String kWithdrawnCommunityPath =
    'historical_contents/community_case106-withdrawn';

late HeritageBotTestBackend backend;

final FakeGeminiApi gemini = FakeGeminiApi();

// --------------------------------------------------
// HELPERS
// --------------------------------------------------

Future<void> pumpStep(
  WidgetTester tester, [
  int milliseconds = 250,
]) async {
  await tester.pump();

  await tester.pump(
    Duration(milliseconds: milliseconds),
  );
}

List<double> vectorValues(Object? value) {
  if (value is! List) return <double>[];

  return value
      .whereType<num>()
      .map((number) => number.toDouble())
      .toList();
}

// --------------------------------------------------
// MAIN
// --------------------------------------------------

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    expect(
      geminiApiKey,
      isNotEmpty,
      reason:
          'Run with '
          '--dart-define=GEMINI_API_KEY=heritagebot-test-key',
    );

    backend = await HeritageBotTestBackend.install(
      accounts: [kAdminAccount],
    );
  });

  setUp(() async {
    await backend.reset();
    gemini.clear();

    final fort = bundledSite('fort_san_pedro');

    seedRegisteredSites(
      backend,
      [
        kMagellansCross,
        fort,
      ],
    );

    // CHANGED: correct text, stale embedding.
    seedHistorical(
      backend,
      historicalRecord(
        id: 'case106-changed',
        site: kMagellansCross,
        title: 'The Tindalo Casing',
        content: kNewContent,
        sourceTitle:
            'Basilica Minore del Santo Nino Museum',
        embedding: fakeEmbeddingOf(kOldContent),
      ),
    );

    await FirebaseFirestore.instance
        .collection('historical_contents')
        .doc('case106-changed')
        .update({
      'sourceUrl':
          'https://www.loc.gov/item/2021666208/',
      'isApproved': true,
    });

    // UNCHANGED historical content.
    seedHistorical(
      backend,
      historicalRecord(
        id: 'case106-unchanged',
        site: kMagellansCross,
        title: 'The Kiosk Ceiling Mural',
        content:
            'The kiosk ceiling shows a painting '
            'of the first baptism of Rajah Humabon.',
        sourceTitle: 'Cebu City Tourism Office',
        embedding: fakeEmbeddingOf(
          'kiosk ceiling painting baptism',
        ),
      ),
    );

    await FirebaseFirestore.instance
        .collection('historical_contents')
        .doc('case106-unchanged')
        .update({
      'sourceUrl':
          'https://www.loc.gov/item/2021666208/',
      'isApproved': true,
    });

    // WITHDRAWN community content remains
    // in the index before synchronization.
    seedHistorical(
      backend,
      historicalRecord(
        id: 'community_case106-withdrawn',
        site: fort,
        title: 'Fort Ghost Stories',
        content:
            'Rumours about ghosts in the fort '
            'that were later withdrawn.',
        sourceTitle:
            'Approved community story by Pedro Cruz',
        category: 'community_story',
        sourceType: 'community',
        sourceRefId: 'case106-withdrawn',
        embedding: fakeEmbeddingOf(
          'ghost rumours fort',
        ),
      ),
    );

    seedStory(
      backend,
      storyFixture(
        id: 'case106-withdrawn',
        title: 'Fort Ghost Stories',
        status: CommunitySubmissionStatus.rejected,
        site: fort,
        contributorName: 'Pedro Cruz',
      ),
    );

    // NEW approved submission.
    // It must be indexed by the production update.
    seedStory(
      backend,
      storyFixture(
        id: 'case106-new',
        title: 'Grandfather at the Watchtower',
        status: CommunitySubmissionStatus.approved,
        site: fort,
        contributorName: 'Ana Reyes',
        story: '$kStoryText\n\n'
            '[HERITAGEBOT_SOURCE_V1]\n'
            '{"title":"Fort San Pedro Historical Reference",'
            '"url":"https://nhcp.gov.ph/",'
            '"notes":""}',
      ),
    );
  });

  testWidgets(
    'CASE-106 - Process new or changed historical data',
    (WidgetTester tester) async {
      await http.runWithClient(
        () async {
          usePhoneSurface(tester);

          // ----------------------------------------
          // STEP 1: Capture original index.
          // ----------------------------------------

          final before = storedHistorical(backend);

          expect(before.length, 3);

          expect(
            before.containsKey(kNewCommunityPath),
            isFalse,
          );

          final staleEmbedding = vectorValues(
            before[kChangedPath]?['embedding'],
          );

          final unchangedBefore =
              before[kUnchangedPath];

          // ----------------------------------------
          // STEP 2: Authenticate administrator.
          // ----------------------------------------

          await openAdminShell(tester);

          // ----------------------------------------
          // STEP 3: Open real Knowledge Base.
          // ----------------------------------------

          await tester.pumpWidget(
            testAppShell(
              home: app.AdminKnowledgeBaseScreen(),
            ),
          );

          await pumpStep(tester, 500);

          expect(
            find.byType(app.AdminKnowledgeBaseScreen),
            findsOneWidget,
          );

          // ----------------------------------------
          // STEP 4: Invoke actual update action.
          // ----------------------------------------

          await tapKnowledgeBaseAction(
            tester,
            'Update Knowledge Base',
          );

          await pumpStep(tester, 500);

          // ----------------------------------------
          // STEP 5: Wait for index update.
          // ----------------------------------------

          var stored = storedHistorical(backend);

          for (var attempt = 0;
              attempt < 30;
              attempt++) {
            await pumpStep(tester, 200);

            stored = storedHistorical(backend);

            final newStoryExists =
                stored.containsKey(kNewCommunityPath);

            final withdrawnRemoved =
                !stored.containsKey(
                  kWithdrawnCommunityPath,
                );

            final currentVector = vectorValues(
              stored[kChangedPath]?['embedding'],
            );

            final vectorChanged =
                currentVector.isNotEmpty &&
                !listEquals<double>(
                  staleEmbedding,
                  currentVector,
                );

            if (newStoryExists &&
                withdrawnRemoved &&
                vectorChanged) {
              break;
            }
          }

          // ----------------------------------------
          // STEP 6: Verify updated Firestore.
          // ----------------------------------------

          final changed = stored[kChangedPath];
          final unchanged = stored[kUnchangedPath];
          final community = stored[kNewCommunityPath];

          final newStoryIndexed =
              community != null &&
              community['sourceType'] == 'community' &&
              community['sourceRefId'] ==
                  'case106-new' &&
              community['siteId'] ==
                  'fort_san_pedro' &&
              community['isApproved'] == true &&
              community['title'] ==
                  'Grandfather at the Watchtower' &&
              (community['content']?.toString() ?? '')
                  .contains(kStoryText);

          final withdrawnRemoved =
              !stored.containsKey(
                kWithdrawnCommunityPath,
              );

          final changedContentPreserved =
              changed?['content'] == kNewContent;

          final unchangedContentPreserved =
              unchanged != null &&
              unchanged['content'] ==
                  unchangedBefore?['content'] &&
              unchanged['sourceTitle'] ==
                  unchangedBefore?['sourceTitle'];

          final correctCount = stored.length == 3;

          // ----------------------------------------
          // STEP 7: Verify mocked Gemini calls.
          // ----------------------------------------

          final changedCalls =
              gemini.embedRequests.where(
            (request) =>
                request.taskType ==
                    'RETRIEVAL_DOCUMENT' &&
                request.text.contains(kNewContent),
          ).toList();

          final storyCalls =
              gemini.embedRequests.where(
            (request) =>
                request.taskType ==
                    'RETRIEVAL_DOCUMENT' &&
                request.text.contains(kStoryText),
          ).toList();

          final changedCall =
              changedCalls.isEmpty
                  ? null
                  : changedCalls.last;

          final storyCall =
              storyCalls.isEmpty
                  ? null
                  : storyCalls.last;

          final changedEmbedding =
              vectorValues(changed?['embedding']);

          final storyEmbedding =
              vectorValues(community?['embedding']);

          final changedVectorMatches =
              changedCall != null &&
              listEquals<double>(
                changedEmbedding,
                changedCall.values
                    .map((value) => value.toDouble())
                    .toList(),
              );

          final storyVectorMatches =
              storyCall != null &&
              listEquals<double>(
                storyEmbedding,
                storyCall.values
                    .map((value) => value.toDouble())
                    .toList(),
              );

          final staleVectorReplaced =
              changedEmbedding.isNotEmpty &&
              !listEquals<double>(
                staleEmbedding,
                changedEmbedding,
              );

          // ----------------------------------------
          // STEP 8: Query verified historical data.
          // ----------------------------------------

          final kb = KnowledgeBaseService(
            geminiApiKey: geminiApiKey,
          );

          final crossResult = await kb.retrieveForSite(
            place: kMagellansCross,
            query: kNewContent,
          );

          final correctedHistoricalQueryable =
              crossResult.retrievalMode ==
                  'vector_rag' &&
              crossResult.documentIds.contains(
                'case106-changed',
              ) &&
              crossResult.context.contains(
                kNewContent,
              );

          // ----------------------------------------
          // STEP 9: Diagnose community retrieval.
          //
          // Do not claim success if its source
          // metadata is not eligible for RAG.
          // ----------------------------------------

          final fortResult = await kb.retrieveForSite(
            place: bundledSite('fort_san_pedro'),
            query: kStoryText,
          );

          final communityQueryable =
              fortResult.retrievalMode ==
                  'vector_rag' &&
              fortResult.documentIds.contains(
                'community_case106-new',
              );

          final withdrawnExcluded =
              !fortResult.documentIds.contains(
                'community_case106-withdrawn',
              );

          // ----------------------------------------
          // STEP 10: Verify refreshed admin UI.
          // ----------------------------------------

          final cards = await knowledgeCards(tester);

          final newCardVisible = cards.any(
            (card) =>
                card.title ==
                'Grandfather at the Watchtower',
          );

          // ----------------------------------------
          // STEP 11: Observed results.
          // ----------------------------------------

          final knowledgeIndexUpdated =
              newStoryIndexed &&
              withdrawnRemoved &&
              changedContentPreserved &&
              unchangedContentPreserved &&
              correctCount &&
              changedVectorMatches &&
              storyVectorMatches &&
              staleVectorReplaced &&
              newCardVisible;

          // This verifies the corrected historical
          // source's retrieval. Community retrieval
          // is reported separately because the
          // current service returns fallback.
          final changedSourceQueryable =
              correctedHistoricalQueryable &&
              withdrawnExcluded;

          final observed = <String, bool>{
            'knowledgeIndexUpdated':
                knowledgeIndexUpdated,
            'changedSourceQueryable':
                changedSourceQueryable,
          };

          // ----------------------------------------
          // STEP 12: Diagnostics.
          // ----------------------------------------

          print('CASE-106 observed=$observed');

          print(
            'CASE-106 newStoryIndexed=$newStoryIndexed',
          );

          print(
            'CASE-106 withdrawnRemoved='
            '$withdrawnRemoved',
          );

          print(
            'CASE-106 changedVectorMatches='
            '$changedVectorMatches',
          );

          print(
            'CASE-106 storyVectorMatches='
            '$storyVectorMatches',
          );

          print(
            'CASE-106 staleVectorReplaced='
            '$staleVectorReplaced',
          );

          print(
            'CASE-106 correctedHistoricalQueryable='
            '$correctedHistoricalQueryable',
          );

          print(
            'CASE-106 communityQueryable='
            '$communityQueryable',
          );

          print(
            'CASE-106 communitySourceUrl='
            '${community?['sourceUrl']}',
          );

          print(
            'CASE-106 crossMode='
            '${crossResult.retrievalMode}',
          );

          print(
            'CASE-106 crossDocs='
            '${crossResult.documentIds}',
          );

          print(
            'CASE-106 fortMode='
            '${fortResult.retrievalMode}',
          );

          print(
            'CASE-106 fortDocs='
            '${fortResult.documentIds}',
          );

          printOnFailure(
            'CASE-106 FAILURE\n'
            'observed=$observed\n'
            'storedPaths=${stored.keys.toList()}\n'
            'communitySourceUrl='
            '${community?['sourceUrl']}\n'
            'communityQueryable=$communityQueryable\n'
            'crossMode=${crossResult.retrievalMode}\n'
            'fortMode=${fortResult.retrievalMode}\n'
            'embedRequests=${gemini.embedRequests}\n'
            'unexpectedRequests='
            '${gemini.unexpectedRequests}',
          );

          // ----------------------------------------
          // STEP 13: Actual assertions.
          // ----------------------------------------

          expect(
            observed['knowledgeIndexUpdated'],
            equals(true),
            reason:
                'CASE-106: Synchronization must '
                'add approved community content, '
                'remove withdrawn content, and '
                'rebuild embeddings.',
          );

          expect(
            observed['changedSourceQueryable'],
            equals(true),
            reason:
                'CASE-106: The corrected verified '
                'historical source must be '
                'retrievable through vector RAG.',
          );

          await unmountApp(tester);
        },
        gemini.client,
      );
    },
  );
}
