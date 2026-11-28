
// HERITAGEBOT - INTEGRATION TEST INT-039
//
// Module: Network Connection + Narrative Viewer
// Description: Handle AI service interruption
//
// Expected:
// 1. aiErrorDisplayed = true
// 2. fabricatedNarrativeDisplayed = false
//
// Real GeminiStoryService and NarrativeAutoPlaybackPanel.
// Simulated Gemini HTTP 503.
// Fake Firebase.
// No production lib/ changes.

import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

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
    await seedIndexedRagSource();
  });

  testWidgets(
    'INT-039 - Handle AI service interruption',
    (tester) async {
      usePhoneSurface(tester);

      expect(
        app.geminiApiKey,
        isNotEmpty,
        reason: 'Use the dummy Gemini API key.',
      );

      await signInBeforeLaunch(kRagTourist);

      var embeddingCalls = 0;
      var interruptedCalls = 0;

      // STEP 1: Mock Gemini API.
      //
      // Embedding requests succeed.
      // Narrative generation returns HTTP 503.

      final mock = MockClient((request) async {
        final path = request.url.path;

        if (path.contains('embedContent')) {
          embeddingCalls++;

          return http.Response(
            jsonEncode({
              'embedding': {
                'values': ragTestVector(),
              },
            }),
            200,
            headers: const {
              'content-type': 'application/json',
            },
          );
        }

        if (path.contains('generateContent')) {
          interruptedCalls++;

          return http.Response(
            jsonEncode({
              'error': {
                'code': 503,
                'status': 'UNAVAILABLE',
                'message':
                    'AI service temporarily unavailable.',
              },
            }),
            503,
            headers: const {
              'content-type': 'application/json',
            },
          );
        }

        return http.Response(
          'Unexpected request: ${request.url}',
          404,
        );
      });

      try {
        await http.runWithClient(() async {
          // STEP 2: Start real story generation.

          final storyFuture =
              app.GeminiStoryService()
                  .generateContextAwareStory(
            place: kMagellansCross,
            distanceMeters: 10,
            speedMetersPerSecond: 0,
            memories: const [],
            preferredLanguage: languageByCode('en'),
          );

          // STEP 3: Observe the future without
          // blocking Flutter's fake asynchronous clock.

          var storyCompleted = false;
          String narrative = '';
          String? caughtError;

          storyFuture.then(
            (result) {
              narrative = result;
              storyCompleted = true;
            },
            onError: (Object error, StackTrace stack) {
              caughtError = error.toString();
              storyCompleted = true;
            },
          );

          // STEP 4: Open the real narrative viewer.

          await tester.pumpWidget(
            testAppShell(
              home: Scaffold(
                body: app.NarrativeAutoPlaybackPanel(
                  storyFuture: storyFuture,
                  initialLanguage: languageByCode('en'),
                ),
              ),
            ),
          );

          // STEP 5: Advance fake time in bounded steps.
          //
          // No direct await storyFuture here.
          // Maximum simulated time: 30 seconds.

          const maxPumps = 120;
          const pumpInterval = Duration(
            milliseconds: 250,
          );

          for (var i = 0; i < maxPumps; i++) {
            if (storyCompleted) {
              break;
            }

            await tester.pump(pumpInterval);
          }

          await tester.pump();

          // STEP 6: Fail clearly if generation is stuck.

          if (!storyCompleted) {
            print(
              'INT-039 TIMEOUT\n'
              'Embedding Calls=$embeddingCalls\n'
              'Interrupted Calls=$interruptedCalls\n'
              'Story Future Completed=false',
            );

            fail(
              'INT-039: GeminiStoryService did not '
              'complete within 30 seconds of '
              'simulated test time. '
              'Check network interception, '
              'retry logic, and pending futures.',
            );
          }

          // STEP 7: Let the viewer update.

          await tester.pump();
          await tester.pump(
            const Duration(milliseconds: 350),
          );

          // STEP 8: Inspect service result.

          final combined =
              '${caughtError ?? ''} $narrative'
                  .toLowerCase();

          final reportsUnavailable =
              combined.contains('unavailable') ||
              combined.contains('could not') ||
              combined.contains('try again') ||
              combined.contains('failed') ||
              combined.contains('error') ||
              combined.contains('503');

          // STEP 9: Read text actually rendered
          // by the production viewer.

          final visibleText = <String>[];

          for (final element
              in find.byType(Text).evaluate()) {
            final widget = element.widget as Text;

            final value =
                widget.data ??
                widget.textSpan?.toPlainText() ??
                '';

            visibleText.add(value);
          }

          final renderedText =
              visibleText.join(' ').toLowerCase();

          final uiReportsUnavailable =
              renderedText.contains('unavailable') ||
              renderedText.contains('try again') ||
              renderedText.contains('could not') ||
              renderedText.contains('failed') ||
              renderedText.contains('error') ||
              renderedText.contains('503');

          // STEP 10: Evaluate expected behavior.
          //
          // The viewer must display a meaningful
          // interruption message, not merely throw
          // an exception in the service.

          final aiErrorDisplayed =
              interruptedCalls >= 1 &&
              reportsUnavailable &&
              uiReportsUnavailable;

          // Do not accept retrieved historical
          // source content presented as a newly
          // generated narrative after HTTP 503.

          final fabricatedNarrativeDisplayed =
              narrative.contains(kRagContent) ||
              (narrative.contains('[H1]') &&
                  !reportsUnavailable);

          final observed = <String, Object?>{
            'aiErrorDisplayed': aiErrorDisplayed,
            'fabricatedNarrativeDisplayed':
                fabricatedNarrativeDisplayed,
          };

          // STEP 11: Diagnostic output.

          print(
            '\n========== INT-039 RESULT ==========\n'
            'Observed=$observed\n'
            'Embedding Calls=$embeddingCalls\n'
            'Interrupted Calls=$interruptedCalls\n'
            'Story Completed=$storyCompleted\n'
            'Narrative=$narrative\n'
            'Caught Error=$caughtError\n'
            'Visible UI Text=$renderedText\n'
            '====================================\n',
          );

          // STEP 12: Validate actual results.

          expect(
            observed['aiErrorDisplayed'],
            equals(true),
            reason:
                'INT-039: The actual narrative viewer '
                'must display an AI interruption '
                'message after HTTP 503.',
          );

          expect(
            observed['fabricatedNarrativeDisplayed'],
            equals(false),
            reason:
                'INT-039: The system must not '
                'present fabricated historical '
                'content after an AI failure.',
          );

          // STEP 13: Cleanup.

          await unmountApp(tester);
        }, () => mock);
      } finally {
        mock.close();
      }
    },
  );
}
