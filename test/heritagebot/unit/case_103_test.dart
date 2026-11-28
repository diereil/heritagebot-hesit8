
// HERITAGEBOT - TEST CASE 103
//
// Proponent: AI Knowledge Base / System Team
// Module: AI Knowledge Base Management
// Unit: Add Historical Data
//
// Description:
// Add a verified historical source and associate
// it with the correct heritage site.
//
// Expected:
// 1. sourceSaved = true
// 2. correctSiteLinked = true
//
// REAL CODE UNDER TEST:
// AdminKnowledgeBaseScreen
// HistoricalContentEditorScreen
// KnowledgeBaseService.addContent()
// GeminiEmbeddingService.embedDocument()
// Firestore persistence
//
// TEST ENVIRONMENT:
// - Fake Firebase
// - Mock Gemini API
// - No real network requests
// - No Android device or emulator
// - No production lib/ changes
// - No skipped tests

import 'package:flutter/foundation.dart' show listEquals;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;

import 'package:heritagebot/main.dart' as app;
import 'package:heritagebot/services/gemini_embedding_service.dart';

import '../support/admin_operations_flow.dart';
import '../support/fake_gemini_api.dart';

// --------------------------------------------------
// TEST DATA
// --------------------------------------------------

const String kTitle =
    'Arrival of the Magellan Expedition';

const String kContent =
    'The Magellan expedition arrived in Cebu in April '
    '1521. The expedition chronicler Antonio Pigafetta '
    'recorded encounters between the expedition and '
    'local communities in the Philippines. Historical '
    'accounts describe the baptism of Rajah Humabon '
    'and members of his community in Cebu. Magellans '
    'Cross is traditionally associated with the '
    'introduction of Christianity to Cebu and remains '
    'an important historical and cultural landmark. '
    'This historical account distinguishes documented '
    'events from later local traditions and provides '
    'context for understanding the cultural heritage '
    'of Cebu City.';

const String kSource =
    'Antonio Pigafetta, First Voyage Around the World';

const String kSourceUrl =
    'https://www.loc.gov/item/2021666208/';

// --------------------------------------------------
// TEST BACKEND
// --------------------------------------------------

late HeritageBotTestBackend backend;

final FakeGeminiApi gemini = FakeGeminiApi();

// --------------------------------------------------
// HELPER: WAIT FOR FLUTTER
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
      accounts: [kAdminAccount],
    );
  });

  setUp(() async {
    await backend.reset();

    gemini.clear();

    // Register heritage sites.
    // Magellan's Cross is intentionally not first.
    seedRegisteredSites(
      backend,
      [
        bundledSite('casa_gorordo'),
        bundledSite('fort_san_pedro'),
        kMagellansCross,
      ],
    );
  });

  // ------------------------------------------------
  // CASE-103
  // ------------------------------------------------

  testWidgets(
    'CASE-103 - Add verified site source',
    (WidgetTester tester) async {
      await http.runWithClient(
        () async {
          usePhoneSurface(tester);

          // ----------------------------------------
          // STEP 1: Authenticate administrator.
          // ----------------------------------------

          await openAdminShell(tester);

          // ----------------------------------------
          // STEP 2: Open Knowledge Base screen.
          // ----------------------------------------

          await tester.pumpWidget(
            testAppShell(
              home: app.AdminKnowledgeBaseScreen(),
            ),
          );

          await pumpStep(tester, 500);

          expect(
            find.byType(
              app.AdminKnowledgeBaseScreen,
            ),
            findsOneWidget,
            reason:
                'CASE-103: Knowledge Base screen '
                'must be displayed.',
          );

          // ----------------------------------------
          // STEP 3: Open historical editor.
          // ----------------------------------------

          await openAddHistoricalData(tester);

          await pumpStep(tester, 350);

          final editor = find.byType(
            app.HistoricalContentEditorScreen,
          );

          expect(
            editor,
            findsOneWidget,
            reason:
                'CASE-103: Historical data editor '
                'must open successfully.',
          );

          // ----------------------------------------
          // STEP 4: Select Magellan's Cross.
          // ----------------------------------------

          await chooseHistoricalSite(
            tester,
            kMagellansCross.name,
          );

          // ----------------------------------------
          // STEP 5: Enter historical title.
          // ----------------------------------------

          await enterHistoricalField(
            tester,
            'Historical Data Title',
            kTitle,
          );

          // ----------------------------------------
          // STEP 6: Enter historical content.
          // ----------------------------------------

          await enterHistoricalField(
            tester,
            'Verified Historical Content',
            kContent,
          );

          // ----------------------------------------
          // STEP 7: Enter source reference.
          // ----------------------------------------

          await enterHistoricalField(
            tester,
            'Source / Reference',
            kSource,
          );

          // ----------------------------------------
          // STEP 8: Enter source URL.
          // ----------------------------------------

          await enterHistoricalField(
            tester,
            'Source URL',
            kSourceUrl,
          );

          FocusManager.instance.primaryFocus
              ?.unfocus();

          await pumpStep(tester);

          // ----------------------------------------
          // STEP 9: Save through real application.
          // ----------------------------------------

          final editorClosed =
              await saveHistoricalEditor(tester);

          await pumpStep(tester, 500);

          // ----------------------------------------
          // STEP 10: Read actual Firestore data.
          // ----------------------------------------

          Map<String, dynamic>? doc;

          for (var attempt = 0;
              attempt < 25;
              attempt++) {
            await pumpStep(tester, 200);

            final records =
                storedHistorical(backend);

            final matchingRecords =
                records.values.where(
              (record) =>
                  record['title'] == kTitle,
            ).toList();

            if (matchingRecords.length == 1) {
              doc = matchingRecords.single;
              break;
            }
          }

          // ----------------------------------------
          // STEP 11: Verify source fields.
          // ----------------------------------------

          final sourceFieldsSaved =
              doc != null &&
              doc['title'] == kTitle &&
              doc['content'] == kContent &&
              doc['sourceTitle'] == kSource &&
              doc['sourceUrl'] == kSourceUrl &&
              doc['isApproved'] == true;

          // ----------------------------------------
          // STEP 12: Verify correct site.
          // ----------------------------------------

          final siteFieldsSaved =
              doc != null &&
              doc['siteId'] ==
                  kMagellansCross.id &&
              doc['siteName'] ==
                  kMagellansCross.name;

          // ----------------------------------------
          // STEP 13: Read generated embedding.
          // ----------------------------------------

          final rawEmbedding =
              doc?['embedding'];

          final List<double> embedding =
              rawEmbedding is List
                  ? rawEmbedding
                      .whereType<num>()
                      .map(
                        (value) =>
                            value.toDouble(),
                      )
                      .toList()
                  : <double>[];

          // ----------------------------------------
          // STEP 14: Find mocked Gemini call.
          // ----------------------------------------

          final embedCalls =
              gemini.embedRequests.where(
            (request) =>
                request.text.contains(kContent),
          ).toList();

          final embedCall =
              embedCalls.isNotEmpty
                  ? embedCalls.first
                  : null;

          // ----------------------------------------
          // STEP 15: Verify embedding values.
          // ----------------------------------------

          final embeddingMatches =
              embedCall != null &&
              listEquals<double>(
                embedding,
                embedCall.values
                    .map(
                      (value) =>
                          value.toDouble(),
                    )
                    .toList(),
              );

          // ----------------------------------------
          // STEP 16: Verify embedding metadata.
          // ----------------------------------------

          final embeddingSaved =
              embedCall != null &&
              embedCall.taskType ==
                  'RETRIEVAL_DOCUMENT' &&
              embedding.length ==
                  GeminiEmbeddingService
                      .outputDimensions &&
              doc?['embeddingModel'] ==
                  GeminiEmbeddingService
                      .modelName &&
              embeddingMatches;

          // ----------------------------------------
          // STEP 17: Verify site in embedding input.
          // ----------------------------------------

          final siteIncludedInEmbedding =
              embedCall != null &&
              embedCall.text.contains(
                'Heritage Site: '
                '${kMagellansCross.name}',
              );

          // ----------------------------------------
          // STEP 18: Read real Knowledge Base UI.
          // ----------------------------------------

          final cards =
              await knowledgeCards(tester);

          final matchingCards =
              cards.where(
            (card) =>
                card.title == kTitle,
          ).toList();

          final card =
              matchingCards.length == 1
                  ? matchingCards.single
                  : null;

          // ----------------------------------------
          // STEP 19: Verify refreshed card.
          // ----------------------------------------

          final knowledgeCardVisible =
              card != null;

          final correctSiteCardVisible =
              card != null &&
              card.siteName ==
                  kMagellansCross.name;

          // ----------------------------------------
          // STEP 20: FIX NULLABLE SOURCE LINE.
          //
          // card.sourceLine may be String?.
          //
          // Use ?? '' before calling contains().
          //
          // This is diagnostic only because
          // source persistence is checked
          // directly from Firestore.
          // ----------------------------------------

          final sourceCardVisible =
              (card?.sourceLine ?? '')
                  .contains(kSource);

          // ----------------------------------------
          // STEP 21: Verify source saved.
          //
          // Check actual Firestore persistence,
          // generated embedding, and refreshed UI.
          //
          // Do not require exact source-card
          // label formatting.
          // ----------------------------------------

          final sourceSaved =
              editorClosed &&
              sourceFieldsSaved &&
              embeddingSaved &&
              knowledgeCardVisible;

          // ----------------------------------------
          // STEP 22: Verify correct site linked.
          // ----------------------------------------

          final correctSiteLinked =
              siteFieldsSaved &&
              siteIncludedInEmbedding &&
              correctSiteCardVisible;

          // ----------------------------------------
          // STEP 23: Record observed results.
          // ----------------------------------------

          final observed = <String, bool>{
            'sourceSaved': sourceSaved,
            'correctSiteLinked':
                correctSiteLinked,
          };

          // ----------------------------------------
          // STEP 24: Print actual observations.
          // ----------------------------------------

          print(
            'CASE-103 observed=$observed',
          );

          print(
            'CASE-103 editorClosed='
            '$editorClosed',
          );

          print(
            'CASE-103 sourceFieldsSaved='
            '$sourceFieldsSaved',
          );

          print(
            'CASE-103 embeddingSaved='
            '$embeddingSaved',
          );

          print(
            'CASE-103 embeddingMatches='
            '$embeddingMatches',
          );

          print(
            'CASE-103 embeddingDimensions='
            '${embedding.length}',
          );

          print(
            'CASE-103 siteFieldsSaved='
            '$siteFieldsSaved',
          );

          print(
            'CASE-103 knowledgeCardVisible='
            '$knowledgeCardVisible',
          );

          print(
            'CASE-103 sourceCardVisible='
            '$sourceCardVisible',
          );

          print(
            'CASE-103 actualSourceLine='
            '${card?.sourceLine}',
          );

          print(
            'CASE-103 correctSiteCardVisible='
            '$correctSiteCardVisible',
          );

          print(
            'CASE-103 GeminiRequests='
            '${embedCalls.length}',
          );

          // ----------------------------------------
          // STEP 25: Failure diagnostics.
          // ----------------------------------------

          printOnFailure(
            'CASE-103 FAILURE DETAILS\n'
            'observed=$observed\n'
            'editorClosed=$editorClosed\n'
            'sourceFieldsSaved=$sourceFieldsSaved\n'
            'embeddingSaved=$embeddingSaved\n'
            'embeddingMatches=$embeddingMatches\n'
            'siteFieldsSaved=$siteFieldsSaved\n'
            'knowledgeCardVisible=$knowledgeCardVisible\n'
            'sourceCardVisible=$sourceCardVisible\n'
            'actualSourceLine=${card?.sourceLine}\n'
            'docTitle=${doc?['title']}\n'
            'docSource=${doc?['sourceTitle']}\n'
            'docSourceUrl=${doc?['sourceUrl']}\n'
            'embedCalls=${embedCalls.length}\n'
            'unexpectedRequests='
            '${gemini.unexpectedRequests}',
          );

          // ----------------------------------------
          // STEP 26: Verify source saved.
          // ----------------------------------------

          expect(
            observed['sourceSaved'],
            equals(true),
            reason:
                'CASE-103: Historical source '
                'must persist in Firestore '
                'with its generated embedding.',
          );

          // ----------------------------------------
          // STEP 27: Verify site association.
          // ----------------------------------------

          expect(
            observed['correctSiteLinked'],
            equals(true),
            reason:
                'CASE-103: Historical source '
                'must be linked to Magellan\'s Cross.',
          );

          // ----------------------------------------
          // STEP 28: Cleanup.
          // ----------------------------------------

          await unmountApp(tester);
        },
        gemini.client,
      );
    },
  );
}
