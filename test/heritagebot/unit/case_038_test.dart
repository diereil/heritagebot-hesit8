
// HERITAGEBOT - TEST CASE 038
// REVISED SCENARIO:
// Tourist selects Filipino, an existing supported language.
//
// REVISED EXPECTED:
// Language preference is applied and saved,
// and the narrative screen still displays content.
//
// NOTE: This does not verify Cebuano support
// or the linguistic accuracy of translation.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:heritagebot/main.dart' as app;
import 'package:heritagebot/models/heritage_place.dart';
import 'package:heritagebot/services/language_service.dart';

import '../support/fake_video_player_platform.dart';
import '../support/heritagebot_fixtures.dart';

const FakeAuthAccount kTourist = FakeAuthAccount(
  uid: 'case038-tourist-uid',
  email: 'case038.tourist@heritagebot.test',
  password: 'Case038Pass!',
  displayName: 'Case 038 Tourist',
);

const String kTargetLanguageCode = 'fil';

late HeritageBotTestBackend backend;
late FakeVideoPlayerPlatform video;
late HeritagePlace site;

void main() {
  setUpAll(() async {
    backend = await HeritageBotTestBackend.install(
      accounts: [kTourist],
    );

    video = await FakeVideoPlayerPlatform.install();
  });

  setUp(() async {
    await backend.reset();
    video.clear();

    backend.seedTourist(kTourist);

    site = bundledSite('fort_san_pedro');

    placeTouristAt(
      backend,
      lat: site.lat,
      lng: site.lng,
    );
  });

  testWidgets(
    'CASE-038 - Select Filipino and load a narrative',
    (WidgetTester tester) async {
      usePhoneSurface(tester);

      // Confirm Filipino is supported by the application.
      expect(
        supportedLanguages.any(
          (language) =>
              language.code == kTargetLanguageCode,
        ),
        isTrue,
      );

      await signInBeforeLaunch(kTourist);

      await launchAuthGate(
        tester,
        until: app.MainShell,
      );

      // Open Profile.
      await tapNavDestination(
        tester,
        en('profile'),
      );

      await pumpUntilFound(
        tester,
        find.byType(app.ProfileScreen),
      );

      final dropdown = find.descendant(
        of: find.byType(app.ProfileScreen),
        matching:
            find.byType(DropdownButtonFormField<String>),
      );

      await scrollUntilBuilt(
        tester,
        dropdown,
        screen: app.ProfileScreen,
      );

      await tapVisible(tester, dropdown);

      await pumpFor(
        tester,
        const Duration(milliseconds: 500),
      );

      // Find the Filipino option.
      final filipinoOption = find.descendant(
        of: find.byType(DropdownMenuItem<String>),
        matching: find.textContaining(
          RegExp(
            r'filipino|tagalog',
            caseSensitive: false,
          ),
        ),
      );

      expect(
        filipinoOption,
        findsWidgets,
        reason:
            'Filipino should be available in the '
            'language selector.',
      );

      await tester.tap(filipinoOption.last);

      await pumpFor(
        tester,
        const Duration(milliseconds: 600),
      );

      // Verify selected language.
      expect(
        LanguageController.current.value.code,
        kTargetLanguageCode,
      );

      // Verify saved preferred language.
      final savedLanguage =
          await LanguageService().getPreferredLanguage();

      expect(
        savedLanguage.code,
        kTargetLanguageCode,
      );

      // Open narrative screen.
      await openGeolocationTab(tester);
      await waitForNarrativePanel(tester);

      final card = narrativeCard(tester);

      expect(
        card,
        isNotNull,
        reason: 'A narrative card should be displayed.',
      );

      expect(
        card!.body.trim(),
        isNotEmpty,
        reason:
            'The narrative should contain content.',
      );

      await unmountApp(tester);
    },
  );
}
