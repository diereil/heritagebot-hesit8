
// HERITAGEBOT - INTEGRATION TEST INT-015
//
// Proponent: Reil Esdrelon
// Module: AI Narrative Generator + Language Service
// Unit: Translate Generated Narrative
// Description: Translate generated narrative
// Expected: Translated narrative is displayed
//
// REAL CODE UNDER TEST:
// GeminiStoryService.translateNarrative()
//
// TEST SCOPE:
// Validates the real translation service and
// displays its result in a test widget.
//
// Does not test the app's production translation
// button or other screen controls.
//
// Mock Firebase and Gemini.
// No production lib/ changes.

import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;

import 'package:heritagebot/main.dart' as app;
import 'package:heritagebot/services/language_service.dart';

import '../support/admin_operations_flow.dart';
import '../support/int_011_015_rag_support.dart';

late HeritageBotTestBackend backend;

void main() {
  setUpAll(() async {
    backend = await HeritageBotTestBackend.install(
      accounts: [kRagTourist],
    );
  });

  setUp(() async {
    await backend.reset();
    await setUpRagSites(backend);
  });

  testWidgets(
    'INT-015 - Translate generated narrative',
    (tester) async {
      expect(
        app.geminiApiKey,
        equals('heritagebot-test-gemini-key'),
      );

      final mock = RagGeminiMock();

      try {
        await http.runWithClient(() async {
          // STEP 1: Authenticate tourist.
          await signInBeforeLaunch(kRagTourist);

          // STEP 2: Translate the original
          // English heritage narrative to Filipino.
          final result =
              await app.GeminiStoryService()
                  .translateNarrative(
            narrative: kRagNarrative,
            sourceLanguage: languageByCode('en'),
            targetLanguage: languageByCode('fil'),
          );

          // STEP 3: Render the actual translation
          // result in a test widget.
          await tester.pumpWidget(
            testAppShell(
              home: Scaffold(
                body: Text(result),
              ),
            ),
          );

          // STEP 4: Read the real request
          // sent to the mocked Gemini endpoint.
          final request = jsonDecode(
            mock.translationBodies.single,
          ) as Map<String, dynamic>;

          final contents = request['contents'] as List;

          final firstContent =
              contents.first as Map;

          final parts =
              firstContent['parts'] as List;

          final prompt =
              parts.first as Map;

          final promptText =
              prompt['text'].toString();

          // STEP 5: Verify translated output.
          final observed = <String, bool>{
            'translationCompleted':
                mock.translationCalls == 1 &&
                result == kTagalogNarrative &&
                result != kRagNarrative &&
                promptText.contains(kRagNarrative),

            'selectedLanguageDisplayed':
                promptText.contains(
                  'Filipino or Tagalog',
                ) &&
                find.text(kTagalogNarrative)
                    .evaluate()
                    .length == 1,
          };

          printOnFailure(
            'INT-015 observed=$observed\n'
            'prompt=$promptText\n'
            'result=$result',
          );

          // ORIGINAL EXPECTED RESULTS
          expect(
            observed['translationCompleted'],
            isTrue,
            reason:
                'INT-015: Translation must '
                'complete using the real service.',
          );

          expect(
            observed['selectedLanguageDisplayed'],
            isTrue,
            reason:
                'INT-015: The translated narrative '
                'must be displayed in Filipino.',
          );

          // Cleanup.
          await unmountApp(tester);
        }, () => mock.client);
      } finally {
        mock.client.close();
      }
    },
  );
}
