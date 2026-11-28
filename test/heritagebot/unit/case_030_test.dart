
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:geolocator/geolocator.dart';

import 'package:heritagebot/main.dart' as app;
import 'package:heritagebot/models/heritage_place.dart';

import '../support/heritagebot_test_harness.dart';

// HERITAGEBOT - TEST CASE 030
// Proponent: Reil Esdrelon
// Module: Tourist Heritage Access
// Unit: Geolocation Detection
//
// Revised Description:
// Receive an inaccurate GPS reading outside
// all registered heritage-site detection radii.
//
// Revised Expected Result:
// Do not falsely confirm a heritage site.
//
// NOTE:
// This tests the application's existing
// distance-based detection behavior.
// It does not verify GPS accuracy warnings.

const FakeAuthAccount kTourist = FakeAuthAccount(
  uid: 'case030-tourist-uid',
  email: 'case030.tourist@heritagebot.test',
  password: 'Case030Pass!',
  displayName: 'Case 030 Tourist',
);

const double kAccuracyMeters = 3000;

late HeritageBotTestBackend backend;
late HeritagePlace site;
late double fixLat;
late double fixLng;

void main() {
  setUpAll(() async {
    backend = await HeritageBotTestBackend.install(
      accounts: [kTourist],
    );
  });

  setUp(() async {
    await backend.reset();

    backend.seedTourist(kTourist);

    site = defaultHeritagePlaces.singleWhere(
      (s) => s.id == 'cebu_heritage_monument',
    );

    // Report a GPS location well outside
    // the heritage-site detection radius.
    fixLat = site.lat;
    fixLng = site.lng - 0.35;

    backend.geolocator
      ..serviceEnabled = true
      ..permission = LocationPermission.whileInUse
      ..currentFix = fakeGpsFix(
        latitude: fixLat,
        longitude: fixLng,
        accuracy: kAccuracyMeters,
      );
  });

  testWidgets(
    'CASE-030 - Out-of-range GPS must not confirm a site',
    (WidgetTester tester) async {
      usePhoneSurface(tester);

      // STEP 1: Verify that the reported location
      // is outside every registered detection radius.
      for (final place in heritagePlaces) {
        final distance = Geolocator.distanceBetween(
          fixLat,
          fixLng,
          place.lat,
          place.lng,
        );

        expect(
          distance,
          greaterThan(place.detectionRadiusMeters),
          reason:
              'The GPS fixture must be outside '
              'the detection radius of ${place.name}.',
        );
      }

      // STEP 2: Sign in with mocked Firebase.
      await signInBeforeLaunch(kTourist);

      // STEP 3: Open the real application.
      await launchAuthGate(
        tester,
        until: app.MainShell,
      );

      // STEP 4: Navigate to Geolocation.
      await tapNavDestination(
        tester,
        en('geolocation'),
      );

      await pumpUntilFound(
        tester,
        find.byType(app.GeolocationScreen),
      );

      await pumpFor(
        tester,
        const Duration(seconds: 3),
      );

      // STEP 5: Check for false confirmation.
      final narrativeOpened =
          find.byType(BottomSheet).evaluate().isNotEmpty;

      final spokenNarratives =
          backend.channels.spokenTexts;

      printOnFailure(
        'CASE-030 observed: '
        'narrativeOpened=$narrativeOpened, '
        'spokenNarratives=${spokenNarratives.length}',
      );

      // STEP 6: Verify the app did not confirm
      // a heritage site outside the radius.
      expect(
        narrativeOpened,
        isFalse,
        reason:
            'A heritage narrative must not open '
            'when GPS is outside the detection radius.',
      );

      expect(
        spokenNarratives,
        isEmpty,
        reason:
            'No heritage narrative should be spoken '
            'for an out-of-range location.',
      );

      await unmountApp(tester);
    },
  );
}
