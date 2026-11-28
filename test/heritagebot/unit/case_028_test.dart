
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

// ignore: depend_on_referenced_packages
import 'package:geolocator_platform_interface/geolocator_platform_interface.dart';

import 'package:heritagebot/main.dart' as app;
import 'package:heritagebot/models/heritage_place.dart';

import '../support/heritagebot_test_harness.dart';

// HERITAGEBOT - TEST CASE 028
// Proponent: Reil Esdrelon
// Module: Tourist Heritage Access
// Unit: Geolocation Detection
//
// Description:
// Enter configured heritage site radius.
//
// Expected Result:
// Detect nearby site and offer narrative.
//
// Test Environment:
// Fake Firebase + Fake GPS
// No live Gemini requests
// No production lib/ modifications
//
// This test verifies site detection and that
// a narrative interface is offered.
// It does not assert successful AI generation.

const FakeAuthAccount kTourist = FakeAuthAccount(
  uid: 'case028-tourist-uid',
  email: 'case028.tourist@heritagebot.test',
  password: 'Case028Pass!',
  displayName: 'Case 028 Tourist',
);

late HeritageBotTestBackend backend;
late HeritagePlace site;

void main() {
  setUpAll(() async {
    backend = await HeritageBotTestBackend.install(
      accounts: [kTourist],
    );
  });

  setUp(() async {
    await backend.reset();

    backend.seedTourist(kTourist);

    // STEP 1: Select official heritage site.
    site = defaultHeritagePlaces.singleWhere(
      (s) => s.id == 'cebu_heritage_monument',
    );

    // STEP 2: Simulate GPS at the heritage site.
    backend.geolocator
      ..serviceEnabled = true
      ..permission = LocationPermission.whileInUse
      ..currentFix = fakeGpsFix(
        latitude: site.lat,
        longitude: site.lng,
        accuracy: 5,
      );
  });

  testWidgets(
    'CASE-028 - Enter heritage site radius: '
    'nearby site is detected and a narrative is offered',
    (WidgetTester tester) async {
      usePhoneSurface(tester);

      // STEP 3: Sign in as tourist.
      await signInBeforeLaunch(kTourist);

      await launchAuthGate(
        tester,
        until: app.MainShell,
      );

      // STEP 4: Open Geolocation screen.
      await tapNavDestination(
        tester,
        en('geolocation'),
      );

      await pumpUntilFound(
        tester,
        find.byType(app.GeolocationScreen),
      );

      // STEP 5: Wait for detected-site popup.
      await pumpUntilFound(
        tester,
        find.byType(
          app.NarrativeAutoPlaybackPanel,
        ),
      );

      await pumpUntilFound(
        tester,
        find.text(en('contextStoryTitle')),
      );

      await pumpFor(
        tester,
        const Duration(milliseconds: 500),
      );

      // STEP 6: Verify popup exists.
      final sheet = find.byType(BottomSheet);

      final popupOpened =
          sheet.evaluate().isNotEmpty;

      // STEP 7: Verify narrative panel is
      // actually inside the popup.
      final narrativePanelFinder = find.descendant(
        of: sheet,
        matching: find.byType(
          app.NarrativeAutoPlaybackPanel,
        ),
      );

      final siteDetected =
          popupOpened &&
          narrativePanelFinder.evaluate().isNotEmpty;

      // STEP 8: Verify correct heritage site.
      final detectedSiteFinder = find.descendant(
        of: sheet,
        matching: find.text(site.name),
      );

      final correctSiteDetected =
          detectedSiteFinder.evaluate().isNotEmpty;

      // STEP 9: Verify narrative is offered.
      final narrativeTitleVisible =
          find.text(en('contextStoryTitle'))
              .evaluate()
              .isNotEmpty;

      final narrativeOffered =
          narrativePanelFinder.evaluate().isNotEmpty &&
          narrativeTitleVisible;

      // STEP 10: Read narrative information.
      final storyCards = infoCardsTitled(
        tester,
        en('contextStoryTitle'),
      );

      final panelMessage = storyCards.isEmpty
          ? ''
          : storyCards.single.body;

      // The test does not claim this error
      // is a successful generated narrative.
      final aiUnavailable = panelMessage.contains(
        'Gemini AI is not configured',
      );

      final verifiedNarrativeGenerated =
          panelMessage.trim().isNotEmpty &&
          !aiUnavailable;

      // STEP 11: Collect observed results.
      final observed = <String, bool>{
        'siteDetected': siteDetected,
        'correctSiteDetected': correctSiteDetected,
        'narrativeOffered': narrativeOffered,
      };

      print('CASE-028 observed=$observed');
      print('CASE-028 detectedSite=${site.name}');
      print('CASE-028 aiUnavailable=$aiUnavailable');
      print(
        'CASE-028 verifiedNarrativeGenerated='
        '$verifiedNarrativeGenerated',
      );

      printOnFailure(
        'CASE-028 diagnostics:\n'
        'observed=$observed\n'
        'site=${site.name}\n'
        'panelMessage=$panelMessage',
      );

      // STEP 12: Verify nearby site detection.
      expect(
        observed['siteDetected'],
        isTrue,
        reason:
            'CASE-028: The nearby heritage site '
            'must trigger a detection popup.',
      );

      // STEP 13: Verify detected site identity.
      expect(
        observed['correctSiteDetected'],
        isTrue,
        reason:
            'CASE-028: The popup must identify '
            'the correct heritage site.',
      );

      // STEP 14: Verify narrative interface.
      expect(
        observed['narrativeOffered'],
        isTrue,
        reason:
            'CASE-028: A narrative panel '
            'must be offered to the tourist.',
      );

      // STEP 15: Cleanup.
      await unmountApp(tester);
    },
  );
}
