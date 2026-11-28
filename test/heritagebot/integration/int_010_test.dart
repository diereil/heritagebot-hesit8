
// HERITAGEBOT - INTEGRATION TEST INT-010
// Proponent: Reil Esdrelon
// Module: Interactive Map + Heritage Site Details
// Description: Open selected site marker
// Expected: Correct heritage record opens
//
// Real GeolocationScreen + FlutterMap marker layer.
// GPS and Firebase are mocked.

// ignore_for_file: depend_on_referenced_packages

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator_platform_interface/geolocator_platform_interface.dart';

import 'package:heritagebot/main.dart' as app;

import '../support/admin_operations_flow.dart';
import '../support/int_008_010_gps_support.dart';

late HeritageBotTestBackend backend;
late IntegrationGpsPlatform fakeGps;
late GeolocatorPlatform previousGps;

void main() {
  setUpAll(() async {
    backend = await HeritageBotTestBackend.install(
      accounts: [kIntegrationGpsTourist],
    );

    previousGps = GeolocatorPlatform.instance;

    fakeGps = IntegrationGpsPlatform(
      gpsAtSite(kMagellansCross),
    );

    GeolocatorPlatform.instance = fakeGps;
  });

  setUp(() async {
    await backend.reset();
    await seedIntegrationGpsSites(backend);

    // Use a distant simulated location
    // so the automatic narrative popup
    // does not interfere with marker selection.
    fakeGps.reset(
      gpsAtSite(
        kMagellansCross,
        latitudeOffset: 0.08,
      ),
    );
  });

  tearDownAll(() {
    GeolocatorPlatform.instance = previousGps;
  });

  testWidgets(
    'INT-010 - Open selected site marker',
    (tester) async {
      usePhoneSurface(tester);

      await signInBeforeLaunch(
        kIntegrationGpsTourist,
      );

      // STEP 1: Open the real map screen.
      await tester.pumpWidget(
        testAppShell(
          home: app.GeolocationScreen(),
        ),
      );

      await pumpFor(
        tester,
        const Duration(milliseconds: 350),
      );

      // STEP 2: Read the real FlutterMap markers.
      final markerLayerFinder = find.byType(
        MarkerLayer,
      );

      expect(
        markerLayerFinder,
        findsOneWidget,
      );

      final markerLayer =
          tester.widget<MarkerLayer>(
        markerLayerFinder,
      );

      // STEP 3: Find the Magellan's Cross marker
      // using its real coordinates.
      final matches = markerLayer.markers.where(
        (marker) =>
            marker.point.latitude ==
                kMagellansCross.lat &&
            marker.point.longitude ==
                kMagellansCross.lng,
      ).toList();

      final correctMarkerSelected =
          matches.length == 1 &&
          matches.single.child is GestureDetector &&
          (matches.single.child as GestureDetector)
                  .onTap !=
              null;

      expect(
        correctMarkerSelected,
        isTrue,
        reason:
            'INT-010: Map must contain '
            'a selectable Magellan\'s Cross marker.',
      );

      // STEP 4: Execute the real marker callback.
      //
      // This avoids off-screen pointer problems
      // in the artificial test viewport.
      (matches.single.child as GestureDetector)
          .onTap!();

      await pumpFor(
        tester,
        const Duration(milliseconds: 350),
      );

      // STEP 5: Find the View Details action.
      final viewDetailsFinder = find.ancestor(
        of: find.text('View Details'),
        matching: find.byType(OutlinedButton),
      );

      expect(
        viewDetailsFinder,
        findsOneWidget,
        reason:
            'INT-010: Selecting a marker '
            'must offer View Details.',
      );

      final detailsAction =
          tester.widget<OutlinedButton>(
        viewDetailsFinder,
      );

      expect(
        detailsAction.onPressed,
        isNotNull,
      );

      // STEP 6: Open the real site details page.
      detailsAction.onPressed!();

      await pumpFor(
        tester,
        const Duration(milliseconds: 450),
      );

      // STEP 7: Verify the opened heritage record.
      final detailFinder = find.byType(
        app.HeritageSiteDetailScreen,
      );

      final detailsFound =
          detailFinder.evaluate().length == 1;

      final opened = detailsFound
          ? tester
              .widget<app.HeritageSiteDetailScreen>(
                detailFinder,
              )
              .site
          : null;

      final matchingSiteDetailsOpened =
          detailsFound &&
          opened?.id == kMagellansCross.id &&
          opened?.name == kMagellansCross.name &&
          opened?.lat == kMagellansCross.lat &&
          opened?.lng == kMagellansCross.lng &&
          opened?.historicalFacts ==
              kMagellansCross.historicalFacts;

      // OBSERVATIONS
      final observed = <String, Object?>{
        'correctMarkerSelected':
            correctMarkerSelected,
        'matchingSiteDetailsOpened':
            matchingSiteDetailsOpened,
      };

      printOnFailure(
        'INT-010 observed=$observed\n'
        'Marker count=${markerLayer.markers.length}\n'
        'Selected site=${opened?.id}\n'
        'Expected site=${kMagellansCross.id}',
      );

      // ORIGINAL EXPECTED RESULTS
      expect(
        observed['correctMarkerSelected'],
        equals(true),
        reason:
            'INT-010: The selected marker '
            'must match the registered site.',
      );

      expect(
        observed['matchingSiteDetailsOpened'],
        equals(true),
        reason:
            'INT-010: Selected marker must '
            'open its matching heritage record.',
      );

      await unmountApp(tester);
    },
  );
}
