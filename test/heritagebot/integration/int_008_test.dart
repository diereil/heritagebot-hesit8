
// HERITAGEBOT - INTEGRATION TEST INT-008
// Proponent: Reil Esdrelon
// Module: GPS Location + Heritage Site Coordinates
// Description: Detect proximity to heritage site
// Expected: Nearby site is correctly identified

// ignore_for_file: depend_on_referenced_packages

import 'package:flutter_test/flutter_test.dart';
import 'package:geolocator/geolocator.dart';
import 'package:geolocator_platform_interface/geolocator_platform_interface.dart';

import 'package:heritagebot/main.dart' as app;
import 'package:heritagebot/services/heritage_site_service.dart';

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

    fakeGps.reset(
      gpsAtSite(
        kMagellansCross,
        latitudeOffset: 0.00001,
      ),
    );
  });

  tearDownAll(() {
    GeolocatorPlatform.instance = previousGps;
  });

  testWidgets(
    'INT-008 - Detect proximity to heritage site',
    (tester) async {
      usePhoneSurface(tester);

      await signInBeforeLaunch(
        kIntegrationGpsTourist,
      );

      // STEP 1: Use the real LocationService.
      final service = app.LocationService();

      // STEP 2: Request the GPS position.
      final actualPosition =
          await service.getCurrentPosition();

      // STEP 3: Identify nearest heritage site.
      final nearest =
          service.nearestPlace(actualPosition);

      // STEP 4: Calculate proximity.
      final distanceMeters =
          service.distanceToPlace(
        actualPosition,
        nearest,
      );

      // STEP 5: Verify the registered site.
      final firestoreSites =
          await HeritageSiteService().getAllSites();

      final matched = firestoreSites
          .where((site) => site.id == nearest.id)
          .toList();

      // STEP 6: Verify detection.
      final nearbySiteDetected =
          fakeGps.serviceChecks > 0 &&
          fakeGps.permissionChecks > 0 &&
          fakeGps.positionRequests > 0 &&
          nearest.id == kMagellansCross.id &&
          nearest.isActive &&
          distanceMeters >= 0 &&
          distanceMeters <=
              nearest.detectionRadiusMeters;

      // STEP 7: Verify coordinates.
      final correctCoordinatesUsed =
          matched.length == 1 &&
          matched.single.lat == kMagellansCross.lat &&
          matched.single.lng == kMagellansCross.lng &&
          nearest.lat == matched.single.lat &&
          nearest.lng == matched.single.lng &&
          actualPosition.latitude ==
              fakeGps.position.latitude &&
          actualPosition.longitude ==
              fakeGps.position.longitude &&
          Geolocator.distanceBetween(
                actualPosition.latitude,
                actualPosition.longitude,
                nearest.lat,
                nearest.lng,
              ) ==
              distanceMeters;

      // OBSERVATIONS
      final observed = <String, Object?>{
        'nearbySiteDetected': nearbySiteDetected,
        'correctCoordinatesUsed':
            correctCoordinatesUsed,
      };

      printOnFailure(
        'INT-008 observed=$observed\n'
        'GPS=${actualPosition.latitude},'
        '${actualPosition.longitude}\n'
        'Site=${nearest.name}\n'
        'Site Coordinates=${nearest.lat},${nearest.lng}\n'
        'Distance=$distanceMeters\n'
        'Detection Radius='
        '${nearest.detectionRadiusMeters}\n'
        'GPS Requests=${fakeGps.positionRequests}',
      );

      // ORIGINAL EXPECTED RESULTS
      expect(
        observed['nearbySiteDetected'],
        equals(true),
        reason:
            'INT-008: Nearby heritage site '
            'must be detected.',
      );

      expect(
        observed['correctCoordinatesUsed'],
        equals(true),
        reason:
            'INT-008: GPS and registered '
            'heritage coordinates must match '
            'the proximity calculation.',
      );
    },
  );
}
