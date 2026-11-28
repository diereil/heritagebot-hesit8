
// HERITAGEBOT - INTEGRATION TEST INT-030
//
// Proponent: Shawn Guillmar C. Morales
// Module: Heritage Coordinates + Geolocation Detection
// Unit: Update Site Detection Location
//
// Expected:
// 1. coordinatesUpdated = true
// 2. newCoordinatesUsedByDetection = true
//
// Real HeritageSiteService and LocationService.
// Fake Firebase and simulated GPS Position.
// No emulator, physical device, or live Firebase.
// No production lib/ changes.
//
// ignore_for_file: depend_on_referenced_packages

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:geolocator/geolocator.dart';

import 'package:heritagebot/main.dart' as app;
import 'package:heritagebot/models/heritage_place.dart';
import 'package:heritagebot/services/heritage_site_service.dart';

import '../support/admin_operations_flow.dart';

// --------------------------------------------------
// UPDATED COORDINATES
// --------------------------------------------------

const double kNewLatitude = 10.31000;
const double kNewLongitude = 123.92000;
const double kDetectionRadius = 200.0;

late HeritageBotTestBackend backend;

// --------------------------------------------------
// SIMULATED GPS POSITION
// --------------------------------------------------

Position createTestPosition({
  required double latitude,
  required double longitude,
}) {
  return Position(
    latitude: latitude,
    longitude: longitude,
    timestamp: DateTime.now(),
    accuracy: 5.0,
    altitude: 0.0,
    heading: 0.0,
    speed: 0.0,
    speedAccuracy: 0.0,
    altitudeAccuracy: 0.0,
    headingAccuracy: 0.0,
  );
}

// --------------------------------------------------
// MAIN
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

    // Register two separate heritage sites.
    seedRegisteredSites(
      backend,
      [
        kMagellansCross,
        bundledSite('fort_san_pedro'),
      ],
    );
  });

  testWidgets(
    'INT-030 - Update site detection location',
    (WidgetTester tester) async {
      // --------------------------------------------
      // STEP 1: Authenticate administrator.
      // --------------------------------------------

      await signInBeforeLaunch(kAdminAccount);

      expect(
        FirebaseAuth.instance.currentUser?.uid,
        equals(kAdminAccount.uid),
      );

      // --------------------------------------------
      // STEP 2: Load original heritage site.
      // --------------------------------------------

      final siteService = HeritageSiteService();

      final originalSites =
          await siteService.getAllSites();

      final original = originalSites.singleWhere(
        (site) => site.id == kMagellansCross.id,
      );

      // --------------------------------------------
      // STEP 3: Update site coordinates.
      // --------------------------------------------

      final updatedSite = original.copyWith(
        lat: kNewLatitude,
        lng: kNewLongitude,
        detectionRadiusMeters: kDetectionRadius,
      );

      await siteService.updateSite(updatedSite);

      // --------------------------------------------
      // STEP 4: Verify Firestore persistence.
      // --------------------------------------------

      final document =
          await FirebaseFirestore.instance
              .collection('heritage_sites')
              .doc(original.id)
              .get();

      expect(
        document.exists,
        isTrue,
      );

      final stored = document.data();

      final coordinatesUpdated =
          document.exists &&
          (stored?['lat'] as num?)?.toDouble() ==
              kNewLatitude &&
          (stored?['lng'] as num?)?.toDouble() ==
              kNewLongitude &&
          (stored?['detectionRadiusMeters']
                      as num?)
                  ?.toDouble() ==
              kDetectionRadius;

      // --------------------------------------------
      // STEP 5: Refresh real runtime sites.
      // --------------------------------------------

      await siteService.refreshRuntimeSites();

      final runtimeSite = heritagePlaces.singleWhere(
        (site) => site.id == original.id,
      );

      final runtimeCoordinatesUpdated =
          runtimeSite.lat == kNewLatitude &&
          runtimeSite.lng == kNewLongitude &&
          runtimeSite.detectionRadiusMeters ==
              kDetectionRadius;

      // --------------------------------------------
      // STEP 6: Simulate tourist GPS at updated site.
      // --------------------------------------------

      final simulatedPosition = createTestPosition(
        latitude: kNewLatitude,
        longitude: kNewLongitude,
      );

      // --------------------------------------------
      // STEP 7: Exercise real location detection.
      // --------------------------------------------

      final locationService = app.LocationService();

      final detectedSite =
          locationService.nearestPlace(
        simulatedPosition,
      );

      final detectedDistance =
          locationService.distanceToPlace(
        simulatedPosition,
        detectedSite,
      );

      // --------------------------------------------
      // STEP 8: Verify new coordinates are used.
      // --------------------------------------------

      final correctSiteDetected =
          detectedSite.id == original.id;

      final withinDetectionRadius =
          detectedDistance <= kDetectionRadius;

      final detectedCoordinatesMatch =
          detectedSite.lat == kNewLatitude &&
          detectedSite.lng == kNewLongitude;

      final newCoordinatesUsedByDetection =
          runtimeCoordinatesUpdated &&
          correctSiteDetected &&
          withinDetectionRadius &&
          detectedCoordinatesMatch;

      // --------------------------------------------
      // STEP 9: Record actual observations.
      // --------------------------------------------

      final observed = <String, bool>{
        'coordinatesUpdated':
            coordinatesUpdated,
        'newCoordinatesUsedByDetection':
            newCoordinatesUsedByDetection,
      };

      print('INT-030 observed=$observed');

      print(
        'Stored Latitude=${stored?['lat']}',
      );

      print(
        'Stored Longitude=${stored?['lng']}',
      );

      print(
        'Detected Site=${detectedSite.name}',
      );

      print(
        'Detected Distance=$detectedDistance',
      );

      print(
        'Detection Radius=$kDetectionRadius',
      );

      // --------------------------------------------
      // STEP 10: Final assertions.
      // --------------------------------------------

      expect(
        observed['coordinatesUpdated'],
        equals(true),
        reason:
            'INT-030: New heritage coordinates '
            'must be saved in Firestore.',
      );

      expect(
        observed['newCoordinatesUsedByDetection'],
        equals(true),
        reason:
            'INT-030: Real LocationService must '
            'detect the site using updated coordinates.',
      );
    },
  );
}
