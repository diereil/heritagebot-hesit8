
// HERITAGEBOT INT-008 / INT-009 / INT-010
// Test-only GPS adapter.
// No changes to production code.

// ignore_for_file: depend_on_referenced_packages

import 'dart:math' as math;

import 'package:geolocator/geolocator.dart';
import 'package:geolocator_platform_interface/geolocator_platform_interface.dart';
import 'package:heritagebot/models/heritage_place.dart';
import 'package:heritagebot/services/heritage_site_service.dart';

import 'admin_operations_flow.dart';

const FakeAuthAccount kIntegrationGpsTourist = FakeAuthAccount(
  uid: 'int008-010-tourist',
  email: 'int008010.tourist@heritagebot.test',
  password: 'Int008010TestPass!',
  displayName: 'Integration GPS Tourist',
  emailVerified: true,
);

Position gpsAtSite(
  HeritagePlace site, {
  double latitudeOffset = 0,
}) {
  return Position(
    latitude: site.lat + latitudeOffset,
    longitude: site.lng,
    timestamp: DateTime.now(),
    accuracy: 4,
    altitude: 0,
    altitudeAccuracy: 0,
    heading: 0,
    headingAccuracy: 0,
    speed: 0,
    speedAccuracy: 0,
    isMocked: true,
  );
}

class IntegrationGpsPlatform extends GeolocatorPlatform {
  IntegrationGpsPlatform(this.position);

  Position position;

  int serviceChecks = 0;
  int permissionChecks = 0;
  int positionRequests = 0;

  void reset(Position next) {
    position = next;
    serviceChecks = 0;
    permissionChecks = 0;
    positionRequests = 0;
  }

  @override
  Future<bool> isLocationServiceEnabled() async {
    serviceChecks++;
    return true;
  }

  @override
  Future<LocationPermission> checkPermission() async {
    permissionChecks++;
    return LocationPermission.whileInUse;
  }

  @override
  Future<LocationPermission> requestPermission() async {
    return LocationPermission.whileInUse;
  }

  @override
  Future<Position> getCurrentPosition({
    LocationSettings? locationSettings,
  }) async {
    positionRequests++;
    return position;
  }

  /// Like a real device, a new location subscription first delivers the
  /// current position (the app needs two stable readings to confirm arrival).
  @override
  Stream<Position> getPositionStream({
    LocationSettings? locationSettings,
  }) {
    return Stream<Position>.value(position);
  }

  @override
  double distanceBetween(
    double startLatitude,
    double startLongitude,
    double endLatitude,
    double endLongitude,
  ) {
    const radiusMeters = 6371000.0;
    const radians = math.pi / 180.0;

    final dLat =
        (endLatitude - startLatitude) * radians;

    final dLng =
        (endLongitude - startLongitude) * radians;

    final a =
        math.pow(math.sin(dLat / 2), 2) +
        math.cos(startLatitude * radians) *
            math.cos(endLatitude * radians) *
            math.pow(math.sin(dLng / 2), 2);

    final clamped =
        (a as num).toDouble().clamp(0.0, 1.0);

    return 2 *
        radiusMeters *
        math.atan2(
          math.sqrt(clamped),
          math.sqrt(1 - clamped),
        );
  }
}

Future<void> seedIntegrationGpsSites(
  HeritageBotTestBackend backend,
) async {
  backend.seedTourist(kIntegrationGpsTourist);

  seedRegisteredSites(
    backend,
    [
      bundledSite('casa_gorordo'),
      bundledSite('fort_san_pedro'),
      kMagellansCross,
    ],
  );

  // Load registered sites into the actual
  // runtime heritage-site list.
  await HeritageSiteService().refreshRuntimeSites();
}
