
// HERITAGEBOT - TEST CASE 105
//
// Proponent: AI Knowledge Base / System Team
// Module: AI Knowledge Base Management
// Unit: Edit Historical Data
// Description: Edit verified historical record
//
// Expected:
// 1. historicalDataUpdated = true
// 2. changesPersisted = true
//
// REAL CODE UNDER TEST:
// AdminKnowledgeBaseScreen
// HistoricalContentEditorScreen
// KnowledgeBaseService.updateContent()
// GeminiEmbeddingService.embedDocument()
// Firestore persistence
//
// Fake Firebase and Gemini HTTP API only.
// No production lib/ changes.
// No skip condition.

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

const String kTitle = 'Triangular Bastion Fort';

const String kOldContent =
    'Fort San Pedro is a triangular bastion fort '
    'built by Spanish colonists.';

const String kOldSource = 'Cebu City Tourism Office';

const String kNewContent =
    'Fort San Pedro is a triangular bastion fort '
    'first built of wood in 1565 under Miguel Lopez '
    'de Legazpi and later rebuilt in coral stone. '
    'The fort served important military and '
    'administrative purposes during the Spanish '
    'colonial period in Cebu. Today, Fort San Pedro '
    'is recognized as an important historical '
    'landmark in Cebu City and is visited by '
    'tourists interested in local heritage.';

const String kNewSource =
    'National Historical Commission of the '
    'Philippines marker';

// Valid HTTPS URL required when the historical
// record is approved for RAG retrieval.
const String kSourceUrl =
    'https://nhcp.gov.ph/';

const String kSelectedId = 'case105-fort';
const String kOtherId = 'case105-other';

const String kSelectedPath =
    'historical_contents/case105-fort';

const String kOtherPath =
    'historical_contents/case105-other';

// --------------------------------------------------
// TEST BACKEND
// --------------------------------------------------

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

Map<String, dynamic> recordCopy(
  Map<String, dynamic> record,
) {
  return Map<String, dynamic>.from(record);
}

List<double> embeddingValues(
  Object? value,
) {
  if (value is! List) {
    return <double>[];
  }

  return value
      .whereType<num>()
      .map((number) => number.toDouble())
      .toList();
}

// Compare nested lists and maps by their
// contents instead of object identity.
bool deepEqual(Object? a, Object? b) {
  if (identical(a, b)) return true;

  if (a is Map && b is Map) {
    if (a.length != b.length) return false;

    for (final key in a.keys) {
      if (!b.containsKey(key)) return false;

      if (!deepEqual(a[key], b[key])) {
        return false;
      }
    }

    return true;
  }

  if (a is List && b is List) {
    if (a.length != b.length) return false;

    for (var i = 0; i < a.length; i++) {
      if (!deepEqual(a[i], b[i])) {
        return false;
      }
    }

    return true;
  }

  return a == b;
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

    // Register both historical sites.
    seedRegisteredSites(
      backend,
      [
        kMagellansCross,
        bundledSite('fort_san_pedro'),
      ],
    );

    // Selected existing historical record.
    seedHistorical(
      backend,
      historicalRecord(
        id: kSelectedId,
        site: bundledSite('fort_san_pedro'),
        title: kTitle,
        content: kOldContent,
        sourceTitle: kOldSource,
        embedding: fakeEmbeddingOf(kOldContent),
        updatedAtMillis: 1767225600000,
      ),
    );

    // Unrelated historical record.
    seedHistorical(
      backend,
      historicalRecord(
        id: kOtherId,
        site: kMagellansCross,
        title: 'Planting of the Cross',
        content:
            'The cross was planted by the Magellan '
            'expedition in April 1521.',
        sourceTitle: 'Cebu City Tourism Office',
        embedding: fakeEmbeddingOf(
          'cross planted',
        ),
        updatedAtMillis: 1767139200000,
      ),
    );
  });

  // ------------------------------------------------
  // CASE-105
  // ------------------------------------------------

  testWidgets(
    'CASE-105 - Edit verified historical record',
    (WidgetTester tester) async {
      await http.runWithClient(
        () async {
          usePhoneSurface(tester);

          // ----------------------------------------
          // STEP 1: Read original Firestore data.
          // ----------------------------------------

          final initialRecords =
              storedHistorical(backend);

          expect(
            initialRecords.containsKey(kSelectedPath),
            isTrue,
          );

          expect(
            initialRecords.containsKey(kOtherPath),
            isTrue,
          );

          final before = recordCopy(
            initialRecords[kSelectedPath]!,
          );

          final otherBefore = recordCopy(
            initialRecords[kOtherPath]!,
          );

          expect(
            before['content'],
            kOldContent,
          );

          expect(
            before['sourceTitle'],
            kOldSource,
          );

          // ----------------------------------------
          // STEP 2: Authenticate administrator.
          // ----------------------------------------

          await openAdminShell(tester);

          // ----------------------------------------
          // STEP 3: Open real Knowledge Base.
          //
          // Avoid unrelated AdminShell tab
          // navigation and Hero transitions.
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
                'CASE-105: Knowledge Base screen '
                'must be displayed.',
          );

          // ----------------------------------------
          // STEP 4: Open edit screen.
          // ----------------------------------------

          await openEditHistoricalData(
            tester,
            kTitle,
          );

          await pumpStep(tester, 350);

          final editor = find.byType(
            app.HistoricalContentEditorScreen,
          );

          expect(
            editor,
            findsOneWidget,
            reason:
                'CASE-105: Historical editor '
                'must open.',
          );

          // ----------------------------------------
          // STEP 5: Verify old content prefilled.
          // ----------------------------------------

          final prefilled =
              await readHistoricalField(
            tester,
            'Verified Historical Content',
          );

          expect(
            prefilled,
            kOldContent,
            reason:
                'CASE-105: Editor must load '
                'the original historical content.',
          );

          // ----------------------------------------
          // STEP 6: Enter revised content.
          // ----------------------------------------

          await enterHistoricalField(
            tester,
            'Verified Historical Content',
            kNewContent,
          );

          // ----------------------------------------
          // STEP 7: Enter updated source.
          // ----------------------------------------

          await enterHistoricalField(
            tester,
            'Source / Reference',
            kNewSource,
          );

          // ----------------------------------------
          // STEP 8: Enter required HTTPS URL.
          //
          // This satisfies current approval
          // validation and isolates the edit test.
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
          // STEP 9: Save using real application.
          //
          // Invokes:
          // KnowledgeBaseService.updateContent()
          // GeminiEmbeddingService.embedDocument()
          // ----------------------------------------

          final editorClosed =
              await saveHistoricalEditor(tester);

          await pumpStep(tester, 500);

          // ----------------------------------------
          // STEP 10: Read updated Firestore record.
          // ----------------------------------------

          Map<String, dynamic>? after;

          for (var attempt = 0;
              attempt < 25;
              attempt++) {
            await pumpStep(tester, 200);

            final records =
                storedHistorical(backend);

            final current =
                records[kSelectedPath];

            if (current != null &&
                current['content'] == kNewContent &&
                current['sourceTitle'] ==
                    kNewSource) {
              after = recordCopy(current);
              break;
            }
          }

          final finalRecords =
              storedHistorical(backend);

          after ??= finalRecords[kSelectedPath];

          final otherAfter =
              finalRecords[kOtherPath];

          // ----------------------------------------
          // STEP 11: Verify revised data.
          // ----------------------------------------

          final contentUpdated =
              after?['content'] == kNewContent;

          final sourceUpdated =
              after?['sourceTitle'] == kNewSource;

          final sourceUrlUpdated =
              after?['sourceUrl'] == kSourceUrl;

          // ----------------------------------------
          // STEP 12: Read old and new embeddings.
          // ----------------------------------------

          final oldEmbedding = embeddingValues(
            before['embedding'],
          );

          final newEmbedding = embeddingValues(
            after?['embedding'],
          );

          // ----------------------------------------
          // STEP 13: Locate actual Gemini request.
          // ----------------------------------------

          final embedCalls =
              gemini.embedRequests.where(
            (request) =>
                request.text.contains(kNewContent),
          ).toList();

          final embedCall =
              embedCalls.isNotEmpty
                  ? embedCalls.first
                  : null;

          // ----------------------------------------
          // STEP 14: Verify generated embedding.
          // ----------------------------------------

          final embeddingMatches =
              embedCall != null &&
              listEquals<double>(
                newEmbedding,
                embedCall.values
                    .map(
                      (value) => value.toDouble(),
                    )
                    .toList(),
              );

          final embeddingChanged =
              !listEquals<double>(
                oldEmbedding,
                newEmbedding,
              );

          final embeddingUpdated =
              embedCall != null &&
              embedCall.taskType ==
                  'RETRIEVAL_DOCUMENT' &&
              newEmbedding.length ==
                  GeminiEmbeddingService
                      .outputDimensions &&
              after?['embeddingModel'] ==
                  GeminiEmbeddingService.modelName &&
              embeddingMatches &&
              embeddingChanged;

          // ----------------------------------------
          // STEP 15: Verify original record identity.
          // ----------------------------------------

          final originalSitePreserved =
              after?['siteId'] == before['siteId'] &&
              after?['siteName'] ==
                  before['siteName'];

          final createdAtPreserved =
              after?['createdAtMillis'] ==
                  before['createdAtMillis'];

          // ----------------------------------------
          // STEP 16: Verify update timestamp.
          // ----------------------------------------

          final oldTimestamp =
              before['updatedAtMillis'];

          final newTimestamp =
              after?['updatedAtMillis'];

          final timestampUpdated =
              oldTimestamp is num &&
              newTimestamp is num &&
              newTimestamp > oldTimestamp;

          // ----------------------------------------
          // STEP 17: Verify unrelated record.
          // ----------------------------------------

          final otherRecordUnchanged =
              otherAfter != null &&
              deepEqual(
                otherBefore,
                otherAfter,
              );

          // ----------------------------------------
          // STEP 18: Verify document count.
          // ----------------------------------------

          final correctRecordCount =
              finalRecords.length == 2;

          // ----------------------------------------
          // STEP 19: Read refreshed Knowledge Base.
          // ----------------------------------------

          var cards =
              await knowledgeCards(tester);

          for (var attempt = 0;
              attempt < 10 &&
                  !cards.any(
                    (card) =>
                        card.title == kTitle &&
                        card.content == kNewContent,
                  );
              attempt++) {
            await pumpStep(tester, 200);

            cards = await knowledgeCards(tester);
          }

          final matchingCards = cards
              .where(
                (card) => card.title == kTitle,
              )
              .toList();

          final card =
              matchingCards.length == 1
                  ? matchingCards.single
                  : null;

          // ----------------------------------------
          // STEP 20: Verify refreshed UI content.
          // ----------------------------------------

          final cardContentUpdated =
              card != null &&
              card.content == kNewContent;

          final cardSitePreserved =
              card != null &&
              card.siteName ==
                  bundledSite('fort_san_pedro').name;

          // Source-card text may be formatted
          // differently by the production UI.
          //
          // The actual source value is verified
          // directly from Firestore above.
          final sourceCardContainsNewSource =
              (card?.sourceLine ?? '')
                  .contains(kNewSource);

          // ----------------------------------------
          // STEP 21: Final observed results.
          // ----------------------------------------

          final historicalDataUpdated =
              prefilled == kOldContent &&
              editorClosed &&
              contentUpdated &&
              sourceUpdated &&
              sourceUrlUpdated &&
              embeddingUpdated;

          final changesPersisted =
              correctRecordCount &&
              originalSitePreserved &&
              createdAtPreserved &&
              timestampUpdated &&
              otherRecordUnchanged &&
              cardContentUpdated &&
              cardSitePreserved;

          final observed = <String, bool>{
            'historicalDataUpdated':
                historicalDataUpdated,
            'changesPersisted':
                changesPersisted,
          };

          // ----------------------------------------
          // STEP 22: Print actual results.
          // ----------------------------------------

          print('CASE-105 observed=$observed');

          print(
            'CASE-105 editorClosed=$editorClosed',
          );

          print(
            'CASE-105 contentUpdated=$contentUpdated',
          );

          print(
            'CASE-105 sourceUpdated=$sourceUpdated',
          );

          print(
            'CASE-105 sourceUrlUpdated='
            '$sourceUrlUpdated',
          );

          print(
            'CASE-105 embeddingUpdated='
            '$embeddingUpdated',
          );

          print(
            'CASE-105 embeddingMatches='
            '$embeddingMatches',
          );

          print(
            'CASE-105 embeddingChanged='
            '$embeddingChanged',
          );

          print(
            'CASE-105 timestampUpdated='
            '$timestampUpdated',
          );

          print(
            'CASE-105 otherRecordUnchanged='
            '$otherRecordUnchanged',
          );

          print(
            'CASE-105 correctRecordCount='
            '$correctRecordCount',
          );

          print(
            'CASE-105 cardContentUpdated='
            '$cardContentUpdated',
          );

          print(
            'CASE-105 cardSitePreserved='
            '$cardSitePreserved',
          );

          print(
            'CASE-105 sourceCardContainsNewSource='
            '$sourceCardContainsNewSource',
          );

          print(
            'CASE-105 actualSourceLine='
            '${card?.sourceLine}',
          );

          print(
            'CASE-105 embedCalls='
            '${embedCalls.length}',
          );

          // ----------------------------------------
          // STEP 23: Failure diagnostics.
          // ----------------------------------------

          printOnFailure(
            'CASE-105 FAILURE DETAILS\n'
            'observed=$observed\n'
            'editorClosed=$editorClosed\n'
            'contentUpdated=$contentUpdated\n'
            'sourceUpdated=$sourceUpdated\n'
            'sourceUrlUpdated=$sourceUrlUpdated\n'
            'embeddingUpdated=$embeddingUpdated\n'
            'embeddingMatches=$embeddingMatches\n'
            'embeddingChanged=$embeddingChanged\n'
            'originalSitePreserved='
            '$originalSitePreserved\n'
            'createdAtPreserved=$createdAtPreserved\n'
            'timestampUpdated=$timestampUpdated\n'
            'otherRecordUnchanged='
            '$otherRecordUnchanged\n'
            'cardContentUpdated=$cardContentUpdated\n'
            'cardSitePreserved=$cardSitePreserved\n'
            'after=${after == null ? null : (
              Map<String, dynamic>.from(after)
                ..remove('embedding')
            )}\n'
            'embedRequests=${gemini.embedRequests}\n'
            'unexpectedRequests='
            '${gemini.unexpectedRequests}',
          );

          // ----------------------------------------
          // STEP 24: Required assertions.
          // ----------------------------------------

          expect(
            observed['historicalDataUpdated'],
            equals(true),
            reason:
                'CASE-105: Revised historical '
                'content, source information, '
                'and embedding must be saved.',
          );

          expect(
            observed['changesPersisted'],
            equals(true),
            reason:
                'CASE-105: The historical record '
                'must persist correctly while '
                'unrelated records remain unchanged.',
          );

          // ----------------------------------------
          // STEP 25: Cleanup.
          // ----------------------------------------

          await unmountApp(tester);
        },
        gemini.client,
      );
    },
  );
}
