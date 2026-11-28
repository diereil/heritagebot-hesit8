
// HERITAGEBOT - TEST CASE 104
//
// Proponent: AI Knowledge Base / System Team
// Module: AI Knowledge Base Management
// Unit: Add Historical Data
// Description: Add historical data without source
//
// Expected:
// 1. sourceSaved = false
// 2. sourceRequiredVisible = true
//
// REAL CODE UNDER TEST:
// AdminKnowledgeBaseScreen
// HistoricalContentEditorScreen
// KnowledgeBaseService.addContent()
// Source validation
//
// Test-only Firebase and Gemini mocks.
// No Android emulator or physical device.
// No production lib/ changes.
// No skip condition.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;

import 'package:heritagebot/main.dart' as app;

import '../support/admin_operations_flow.dart';
import '../support/fake_gemini_api.dart';

// --------------------------------------------------
// TEST DATA
// --------------------------------------------------

const String kTitle =
    'Arrival of the Magellan Expedition';

const String kContent =
    'The Magellan expedition arrived in Cebu '
    'in April 1521. Historical accounts describe '
    'the expedition and its encounters with local '
    'communities. The baptism of Rajah Humabon '
    'became an important historical event. '
    'Magellans Cross remains an important cultural '
    'and religious landmark in Cebu City.';

const String kSource = '';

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

Future<void> pumpStep(
  WidgetTester tester, [
  int milliseconds = 200,
]) async {
  await tester.pump();

  await tester.pump(
    Duration(milliseconds: milliseconds),
  );
}

List<String> currentSnackBarMessages(
  WidgetTester tester,
) {
  final snackBars = find.byType(
    SnackBar,
    skipOffstage: false,
  );

  final texts = find.descendant(
    of: snackBars,
    matching: find.byType(
      Text,
      skipOffstage: false,
    ),
  );

  return tester
      .widgetList<Text>(texts)
      .map((widget) => widget.data ?? '')
      .where((message) => message.trim().isNotEmpty)
      .toList();
}

// --------------------------------------------------
// MAIN TEST
// --------------------------------------------------

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    backend = await HeritageBotTestBackend.install(
      accounts: [kAdminAccount],
    );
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

  testWidgets(
    'CASE-104 - Add historical data without source',
    (WidgetTester tester) async {
      await http.runWithClient(
        () async {
          usePhoneSurface(tester);

          // ----------------------------------------
          // STEP 1: Authenticate administrator.
          // ----------------------------------------

          await openAdminShell(tester);

          // ----------------------------------------
          // STEP 2: Open real Knowledge Base.
          // ----------------------------------------

          await tester.pumpWidget(
            testAppShell(
              home: app.AdminKnowledgeBaseScreen(),
            ),
          );

          await pumpStep(tester, 350);

          expect(
            find.byType(
              app.AdminKnowledgeBaseScreen,
            ),
            findsOneWidget,
          );

          // ----------------------------------------
          // STEP 3: Open real historical editor.
          // ----------------------------------------

          await openAddHistoricalData(tester);

          await pumpStep(tester, 250);

          final editor = find.byType(
            app.HistoricalContentEditorScreen,
          );

          expect(
            editor,
            findsOneWidget,
            reason:
                'CASE-104: Historical editor '
                'must open.',
          );

          // ----------------------------------------
          // STEP 4: Select Magellan's Cross.
          // ----------------------------------------

          await chooseHistoricalSite(
            tester,
            kMagellansCross.name,
          );

          // ----------------------------------------
          // STEP 5: Enter valid historical title.
          // ----------------------------------------

          await enterHistoricalField(
            tester,
            'Historical Data Title',
            kTitle,
          );

          // ----------------------------------------
          // STEP 6: Enter valid historical content.
          // ----------------------------------------

          await enterHistoricalField(
            tester,
            'Verified Historical Content',
            kContent,
          );

          // ----------------------------------------
          // STEP 7: Leave source reference EMPTY.
          //
          // This is the negative test input.
          // ----------------------------------------

          await enterHistoricalField(
            tester,
            'Source / Reference',
            kSource,
          );

          // ----------------------------------------
          // STEP 8: Enter valid Source URL.
          //
          // This isolates the empty source-title
          // validation from the URL validation.
          // ----------------------------------------

          await enterHistoricalField(
            tester,
            'Source URL',
            kSourceUrl,
          );

          FocusManager.instance.primaryFocus
              ?.unfocus();

          await pumpStep(tester, 150);

          // ----------------------------------------
          // STEP 9: Locate the real Save button.
          // ----------------------------------------

          final saveText = find.text(
            'Save & Generate Embedding',
          );

          final editorScroll = find.descendant(
            of: editor,
            matching: find.byType(Scrollable),
          ).first;

          await tester.scrollUntilVisible(
            saveText,
            200,
            scrollable: editorScroll,
            maxScrolls: 40,
          );

          expect(
            saveText,
            findsOneWidget,
          );

          // ----------------------------------------
          // STEP 10: Verify Save is enabled.
          // ----------------------------------------

          final saveButtonFinder = find.ancestor(
            of: saveText,
            matching: find.byType(ElevatedButton),
          );

          expect(
            saveButtonFinder,
            findsOneWidget,
          );

          final saveButton =
              tester.widget<ElevatedButton>(
            saveButtonFinder,
          );

          expect(
            saveButton.onPressed,
            isNotNull,
            reason:
                'CASE-104: Save callback '
                'must be available.',
          );

          // ----------------------------------------
          // STEP 11: Invoke REAL save callback.
          //
          // Do not use a long delay here.
          // Capture validation feedback promptly.
          // ----------------------------------------

          saveButton.onPressed!();

          await tester.pump();

          await tester.pump(
            const Duration(milliseconds: 100),
          );

          // ----------------------------------------
          // STEP 12: Capture actual error message.
          // ----------------------------------------

          final messages =
              currentSnackBarMessages(tester);

          final sourceErrorVisible =
              messages.any(
            (message) =>
                RegExp(
                  r'source|reference',
                  caseSensitive: false,
                ).hasMatch(message),
          );

          // ----------------------------------------
          // STEP 13: Verify editor remains open.
          // ----------------------------------------

          final editorStillOpen =
              editor.evaluate().isNotEmpty;

          final closed = !editorStillOpen;

          // ----------------------------------------
          // STEP 14: Read actual Firestore records.
          // ----------------------------------------

          final stored =
              storedHistorical(backend);

          final matchingRecords =
              stored.values.where(
            (record) =>
                record['title'] == kTitle,
          ).toList();

          // ----------------------------------------
          // STEP 15: Verify Gemini not invoked.
          // ----------------------------------------

          final embeddingNotRequested =
              gemini.embedRequests.isEmpty;

          // ----------------------------------------
          // STEP 16: Verify save was blocked.
          // ----------------------------------------

          final sourceSaved =
              matchingRecords.isNotEmpty ||
              !embeddingNotRequested ||
              closed;

          final sourceRequiredVisible =
              !closed &&
              sourceErrorVisible;

          // ----------------------------------------
          // STEP 17: Observed results.
          // ----------------------------------------

          final observed = <String, bool>{
            'sourceSaved': sourceSaved,
            'sourceRequiredVisible':
                sourceRequiredVisible,
          };

          // ----------------------------------------
          // STEP 18: Print diagnostics.
          // ----------------------------------------

          print(
            'CASE-104 observed=$observed',
          );

          print(
            'CASE-104 editorStillOpen='
            '$editorStillOpen',
          );

          print(
            'CASE-104 sourceErrorVisible='
            '$sourceErrorVisible',
          );

          print(
            'CASE-104 SnackBar messages='
            '$messages',
          );

          print(
            'CASE-104 matchingRecords='
            '${matchingRecords.length}',
          );

          print(
            'CASE-104 embeddingNotRequested='
            '$embeddingNotRequested',
          );

          print(
            'CASE-104 GeminiRequests='
            '${gemini.embedRequests.length}',
          );

          printOnFailure(
            'CASE-104 FAILURE DETAILS\n'
            'observed=$observed\n'
            'closed=$closed\n'
            'messages=$messages\n'
            'sourceErrorVisible=$sourceErrorVisible\n'
            'stored=$stored\n'
            'embedRequests=${gemini.embedRequests}\n'
            'unexpectedRequests='
            '${gemini.unexpectedRequests}',
          );

          // ----------------------------------------
          // STEP 19: Assert source was NOT saved.
          // ----------------------------------------

          expect(
            observed['sourceSaved'],
            equals(false),
            reason:
                'CASE-104: A historical record '
                'without source information '
                'must not be saved.',
          );

          // ----------------------------------------
          // STEP 20: Assert validation is visible.
          // ----------------------------------------

          expect(
            observed['sourceRequiredVisible'],
            equals(true),
            reason:
                'CASE-104: The application '
                'must show a source validation '
                'message when the source is empty.',
          );

          // ----------------------------------------
          // STEP 21: Cleanup.
          // ----------------------------------------

          await unmountApp(tester);
        },
        gemini.client,
      );
    },
  );
}
