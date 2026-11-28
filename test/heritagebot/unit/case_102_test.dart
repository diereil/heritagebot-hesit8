
 // HERITAGEBOT - TEST CASE 102 (FINAL CORRECTED)
 // Proponent: AI Knowledge Base / System Team
 // Module: AI Knowledge Base Management
 // Unit: Manage AI Knowledge Base
 // Description: Open historical data records
 // Expected: Display stored historical records
 //
 // FIXES:
 // 1. Handle nullable sourceLine safely.
 // 2. Handle multiline source information.
 // 3. Verify all stored historical records.
 // 4. Verify vector dimensions and source types.
 // 5. Verify dashboard summary counts.
 // 6. Verify newest-first record ordering.
 //
 // Real application UI with fake Firebase only.
 // NO PRODUCTION lib/ CHANGES.

import 'package:flutter_test/flutter_test.dart';

import 'package:heritagebot/models/historical_content.dart';

import '../support/admin_operations_flow.dart';
import '../support/fake_gemini_api.dart'
    show fakeEmbeddingOf;

late HeritageBotTestBackend backend;

// --------------------------------------------------
// TEST DATA
// --------------------------------------------------

final List<HistoricalContent> kRecords = [
  historicalRecord(
    id: 'case102-cross',
    site: kMagellansCross,
    title: 'Planting of the Cross in 1521',
    content:
        'The cross was planted by the Magellan expedition on the orders of '
        'Ferdinand Magellan when the expedition arrived in Cebu in April 1521.',
    sourceTitle:
        'Cebu City Tourism Office heritage marker',
    embedding: fakeEmbeddingOf('planting cross 1521'),
    updatedAtMillis: 1767398400000,
  ),
  historicalRecord(
    id: 'case102-fort',
    site: bundledSite('fort_san_pedro'),
    title: 'Triangular Bastion Fort',
    content:
        'Fort San Pedro is a triangular bastion fort built by Spanish '
        'colonists under Miguel Lopez de Legazpi and later rebuilt in stone.',
    sourceTitle:
        'National Historical Commission of the Philippines',
    sourceUrl: 'https://nhcp.gov.ph/',
    embedding: fakeEmbeddingOf(
      'triangular bastion fort',
    ),
    updatedAtMillis: 1767312000000,
  ),
  historicalRecord(
    id: 'community_case102-story',
    site: kMagellansCross,
    title: 'Candles at the Cross',
    content:
        'Every Friday my grandmother lit candles at the kiosk of the cross '
        'and told us how her own mother had done the same before the war.',
    sourceTitle:
        'Approved community story by Maria Santos',
    category: 'community_story',
    sourceType: 'community',
    sourceRefId: 'case102-story',
    embedding: fakeEmbeddingOf(
      'candles kiosk grandmother',
    ),
    updatedAtMillis: 1767225600000,
  ),
];

// --------------------------------------------------
// MAIN TEST
// --------------------------------------------------

void main() {
  setUpAll(() async {
    backend = await HeritageBotTestBackend.install(
      accounts: [kAdminAccount],
    );
  });

  setUp(() async {
    await backend.reset();

    seedRegisteredSites(
      backend,
      [
        kMagellansCross,
        bundledSite('fort_san_pedro'),
      ],
    );

    for (final record in kRecords) {
      seedHistorical(backend, record);
    }
  });

  testWidgets(
    'CASE-102 - Open historical data records',
    (WidgetTester tester) async {
      // STEP 1: Configure phone display.
      usePhoneSurface(tester);

      // STEP 2: Authenticate administrator.
      await openAdminShell(tester);

      // STEP 3: Open real AI Knowledge Base.
      await openKnowledgeBaseTab(tester);

      // STEP 4: Read rendered historical cards.
      final cards = await knowledgeCards(tester);

      // STEP 5: Read dashboard summary.
      final summary = <String, int?>{
        for (final label in [
          'Records',
          'Approved',
          'Vector Ready',
          'Community',
        ])
          label: knowledgeSummaryValue(tester, label),
      };

      // STEP 6: Check for loading errors.
      final errorShown = infoCardsTitled(
        tester,
        'Could Not Load Knowledge Base',
      ).isNotEmpty;

      final emptyShown = infoCardsTitled(
        tester,
        'Knowledge Base Is Empty',
      ).isNotEmpty;

      // STEP 7: Read in-memory Firestore.
      final stored = storedHistorical(backend);

      // STEP 8: Verify every displayed card.
      //
      // IMPORTANT FIX:
      // sourceLine is String?, so use ?? ''.
      //
      // The real UI displays:
      //
      // Source: Historical Reference Title
      // URL or No external source URL
      //
      // Only the first line is the source title.

      bool cardMatches(HistoricalContent record) {
        return cards.any((card) {
          // FIX: Safely handle nullable sourceLine.
          final sourceLines =
              (card.sourceLine ?? '').split('\n');

          final displayedSourceTitle =
              sourceLines.first.trim();

          final expectedSourceTitle =
              'Source: ${record.sourceTitle}';

          final sourceCorrect =
              displayedSourceTitle ==
              expectedSourceTitle;

          // Verify exact historical information.
          final contentCorrect =
              card.content == record.content;

          // Verify 768-dimensional embeddings.
          final vectorCorrect =
              card.detailLine?.contains(
                '${record.embedding.length}-dimension vector',
              ) ??
              false;

          // Verify curated/community classification.
          final expectedType =
              record.sourceType == 'community'
                  ? 'Community source'
                  : 'Curated source';

          final typeCorrect =
              card.detailLine?.contains(
                expectedType,
              ) ??
              false;

          // Verify the associated heritage site.
          final siteCorrect =
              card.siteName == record.siteName;

          return card.title == record.title &&
              siteCorrect &&
              contentCorrect &&
              sourceCorrect &&
              vectorCorrect &&
              typeCorrect;
        });
      }

      // STEP 9: Verify all three record titles.
      final allTitlesVisible = kRecords.every(
        (record) => cards.any(
          (card) => card.title == record.title,
        ),
      );

      // STEP 10: Verify all record details.
      final allRecordsMatch =
          kRecords.every(cardMatches);

      // STEP 11: Verify summary counts.
      final summaryCorrect =
          summary['Records'] == 3 &&
          summary['Approved'] == 3 &&
          summary['Vector Ready'] == 3 &&
          summary['Community'] == 1;

      // STEP 12: Verify newest-first ordering.
      final expectedTitles = kRecords
          .map((record) => record.title)
          .toList();

      final actualTitles = cards
          .map((card) => card.title)
          .toList();

      final orderingCorrect =
          actualTitles.length ==
              expectedTitles.length &&
          actualTitles.asMap().entries.every(
            (entry) =>
                entry.value ==
                expectedTitles[entry.key],
          );

      // STEP 13: Record observed results.
      final observed = <String, Object?>{
        'historicalRecordsVisible':
            !errorShown &&
            !emptyShown &&
            cards.length == kRecords.length &&
            allTitlesVisible,

        'recordsLoaded':
            stored.length == kRecords.length &&
            allRecordsMatch &&
            summaryCorrect &&
            orderingCorrect,
      };

      // STEP 14: Diagnostic information.
      printOnFailure(
        'CASE-102 observed: $observed\n'
        'storedCount=${stored.length}\n'
        'cardCount=${cards.length}\n'
        'allTitlesVisible=$allTitlesVisible\n'
        'allRecordsMatch=$allRecordsMatch\n'
        'summaryCorrect=$summaryCorrect\n'
        'orderingCorrect=$orderingCorrect\n'
        'summary=$summary\n'
        'errorShown=$errorShown\n'
        'emptyShown=$emptyShown\n'
        'expectedTitles=$expectedTitles\n'
        'actualTitles=$actualTitles\n'
        'cards=$cards',
      );

      // ignore: avoid_print
      print(
        'CASE-102 evidence: '
        'observed=$observed '
        'summary=$summary '
        'titles=$actualTitles',
      );

      // STEP 15: Verify original expected result 1.
      expect(
        observed['historicalRecordsVisible'],
        equals(true),
        reason:
            'CASE-102: historicalRecordsVisible '
            'does not match the real system result.',
      );

      // STEP 16: Verify original expected result 2.
      expect(
        observed['recordsLoaded'],
        equals(true),
        reason:
            'CASE-102: recordsLoaded '
            'does not match the real system result.',
      );

      // STEP 17: Clean up.
      await unmountApp(tester);
    },
  );
}
