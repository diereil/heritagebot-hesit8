
// HERITAGEBOT - INT-016
// Proponent: Reil Esdrelon
// Module: AI Narrative Generator + Audio Narration
// Description: Play generated narrative
// Expected: Selected narrative is narrated
//
// Real code:
// NarrativeAutoPlaybackPanel -> NarrativeAudioService
//
// Test-only mock: Flutter TTS platform channel.
// No phone, live Gemini, or production changes.

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:heritagebot/main.dart' as app;
import 'package:heritagebot/services/language_service.dart';

import '../support/heritagebot_test_harness.dart' show testAppShell, unmountApp;

const String kNarrative =
    "Welcome to Magellan's Cross in Cebu City. "
    "This heritage landmark is associated with "
    "the Magellan expedition and Cebu's history.";

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const ttsChannel = MethodChannel('flutter_tts');

  final spokenTexts = <String>[];
  final methodsCalled = <String>[];
  final languagesSelected = <String>[];

  setUp(() {
    spokenTexts.clear();
    methodsCalled.clear();
    languagesSelected.clear();

    TestDefaultBinaryMessengerBinding.instance
        .defaultBinaryMessenger
        .setMockMethodCallHandler(
      ttsChannel,
      (MethodCall call) async {
        methodsCalled.add(call.method);

        switch (call.method) {
          case 'isLanguageAvailable':
            return true;

          case 'setLanguage':
            languagesSelected.add(
              call.arguments.toString(),
            );
            return 1;

          case 'speak':
            final arguments = call.arguments;
            final String text;

            if (arguments is Map) {
              text = arguments['text'].toString();
            } else {
              text = arguments.toString();
            }

            spokenTexts.add(text);
            return 1;

          case 'stop':
          case 'awaitSpeakCompletion':
          case 'setSpeechRate':
          case 'setVolume':
          case 'setPitch':
            return 1;

          default:
            throw PlatformException(
              code: 'unexpected-tts-method',
              message: call.method,
            );
        }
      },
    );
  });

  tearDown(() async {
    TestDefaultBinaryMessengerBinding.instance
        .defaultBinaryMessenger
        .setMockMethodCallHandler(
      ttsChannel,
      null,
    );
  });

  testWidgets(
    'INT-016 - Play generated narrative',
    (WidgetTester tester) async {
      // STEP 1: Display the real narrative panel.
      await tester.pumpWidget(
        testAppShell(
          home: Scaffold(
            body: app.NarrativeAutoPlaybackPanel(
              storyFuture: Future<String>.value(
                kNarrative,
              ),
              initialLanguage: languageByCode('en'),
            ),
          ),
        ),
      );

      // STEP 2: Let the panel load its narrative
      // and start automatic audio playback.
      await tester.pump();
      await tester.pump(
        const Duration(milliseconds: 250),
      );
      await tester.pump(
        const Duration(milliseconds: 250),
      );

      // STEP 3: Verify real panel output.
      final narrativeDisplayed =
          find.text(kNarrative).evaluate().length == 1;

      // STEP 4: Verify TTS was actually invoked.
      final audioStarted =
          methodsCalled.contains('speak') &&
          languagesSelected.contains('en-US');

      // STEP 5: Verify the exact narrative
      // was sent to the native TTS interface.
      final correctNarrativeSpoken =
          spokenTexts.length == 1 &&
          spokenTexts.single == kNarrative;

      final observed = <String, bool>{
        'audioStarted': audioStarted,
        'correctNarrativeSpoken':
            correctNarrativeSpoken,
      };

      printOnFailure(
        'INT-016 observed=$observed\n'
        'Narrative Displayed=$narrativeDisplayed\n'
        'TTS Methods=$methodsCalled\n'
        'Languages=$languagesSelected\n'
        'Spoken Texts=$spokenTexts',
      );

      expect(
        narrativeDisplayed,
        isTrue,
        reason:
            'The original narrative must appear '
            'in the real HeritageBot panel.',
      );

      expect(
        observed['audioStarted'],
        equals(true),
        reason:
            'INT-016: The app must request '
            'audio playback through Flutter TTS.',
      );

      expect(
        observed['correctNarrativeSpoken'],
        equals(true),
        reason:
            'INT-016: TTS must receive the '
            'correct selected narrative.',
      );

      await unmountApp(tester);
    },
  );
}
