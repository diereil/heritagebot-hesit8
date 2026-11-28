
// HERITAGEBOT - INTEGRATION TEST INT-040
//
// Module: GPS Location + Permission Handling
// Unit: Handle Denied Location Access
// Description: Deny location permission
//
// Expected:
// 1. permissionGuidanceVisible = true
// 2. mapDidNotCrash = true
// 3. No GPS position requested after permission denial
//
// Real LocationService and GeolocationScreen.
// Fake Firebase and Geolocator only.
// No device, emulator, or live Firebase.
// No production lib/ changes.
//
// ignore_for_file: depend_on_referenced_packages

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:geolocator_platform_interface/geolocator_platform_interface.dart';

import 'package:heritagebot/main.dart' as app;

import '../support/admin_operations_flow.dart';

// --------------------------------------------------
// TEST ACCOUNT
// --------------------------------------------------

const tourist = FakeAuthAccount(
  uid: 'int040-tourist',
  email: 'int040.tourist@heritagebot.test',
  password: 'Int040TestPassword!',
  displayName: 'INT-040 Tourist',
  emailVerified: true,
);

// --------------------------------------------------
// FAKE GPS PLATFORM
// --------------------------------------------------

class DeniedLocationPlatform extends GeolocatorPlatform {
  int serviceChecks = 0;
  int permissionChecks = 0;
  int permissionRequests = 0;
  int positionRequests = 0;

  void reset() {
    serviceChecks = 0;
    permissionChecks = 0;
    permissionRequests = 0;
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
    return LocationPermission.denied;
  }

  @override
  Future<LocationPermission> requestPermission() async {
    permissionRequests++;
    return LocationPermission.denied;
  }

  @override
  Future<Position> getCurrentPosition({
    LocationSettings? locationSettings,
  }) async {
    positionRequests++;

    throw StateError(
      'INT-040: GPS position must not be requested '
      'when location permission is denied.',
    );
  }

  @override
  Stream<Position> getPositionStream({
    LocationSettings? locationSettings,
  }) {
    positionRequests++;

    return Stream<Position>.error(
      StateError(
        'INT-040: Live GPS tracking must not start '
        'when permission is denied.',
      ),
    );
  }
}

// --------------------------------------------------
// TEST BACKEND
// --------------------------------------------------

late HeritageBotTestBackend backend;
late DeniedLocationPlatform fakeGps;
late GeolocatorPlatform previousGps;

// --------------------------------------------------
// MAIN TEST
// --------------------------------------------------

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    // Initialize fake Firebase before GeolocationScreen
    // creates its JournalService.
    backend = await HeritageBotTestBackend.install(
      accounts: [tourist],
    );

    previousGps = GeolocatorPlatform.instance;
    fakeGps = DeniedLocationPlatform();

    GeolocatorPlatform.instance = fakeGps;
  });

  setUp(() async {
    await backend.reset();
    fakeGps.reset();

    GeolocatorPlatform.instance = fakeGps;
  });

  tearDownAll(() {
    GeolocatorPlatform.instance = previousGps;
  });

  testWidgets(
    'INT-040 - Handle denied location access',
    (WidgetTester tester) async {
      // --------------------------------------------
      // STEP 1: Configure test screen.
      // --------------------------------------------

      usePhoneSurface(tester);

      // --------------------------------------------
      // STEP 2: Verify real LocationService.
      // --------------------------------------------

      final locationService = app.LocationService();

      Object? permissionError;

      try {
        await locationService.ensurePermission();
      } catch (error) {
        permissionError = error;
      }

      expect(
        permissionError,
        isNotNull,
        reason:
            'INT-040: LocationService must reject '
            'denied GPS permission.',
      );

      expect(
        permissionError.toString().toLowerCase(),
        contains('permission denied'),
        reason:
            'INT-040: LocationService must explain '
            'why location access failed.',
      );

      // Reset counters before testing the real UI.
      fakeGps.reset();

      // --------------------------------------------
      // STEP 3: Open real GeolocationScreen.
      // --------------------------------------------

      await tester.pumpWidget(
        testAppShell(
          home: app.GeolocationScreen(),
        ),
      );

      // Allow post-frame location initialization.
      await tester.pump();

      // Allow permission request and UI feedback.
      for (var i = 0; i < 10; i++) {
        await tester.pump(
          const Duration(milliseconds: 200),
        );
      }

      // --------------------------------------------
      // STEP 4: Inspect the actual screen.
      // --------------------------------------------

      final screenVisible = find
          .byType(app.GeolocationScreen)
          .evaluate()
          .isNotEmpty;

      final guidanceFinder = find.byWidgetPredicate(
        (widget) {
          if (widget is! Text) return false;

          final text = (
            widget.data ??
            widget.textSpan?.toPlainText() ??
            ''
          ).toLowerCase();

          return text.contains('permission denied') ||
              text.contains('location permission') ||
              text.contains('enable it in app settings') ||
              text.contains('allow location') ||
              text.contains('location access');
        },
        skipOffstage: false,
      );

      final permissionGuidanceVisible =
          guidanceFinder.evaluate().isNotEmpty;

      // Check for unexpected Flutter exceptions.
      final unexpectedError = tester.takeException();

      final mapDidNotCrash =
          screenVisible && unexpectedError == null;

      // --------------------------------------------
      // STEP 5: Print actual observed results.
      // --------------------------------------------

      final observed = <String, bool>{
        'permissionGuidanceVisible':
            permissionGuidanceVisible,
        'mapDidNotCrash': mapDidNotCrash,
      };

      // ignore: avoid_print
      print('INT-040 observed=$observed');

      // ignore: avoid_print
      print(
        'Service Checks=${fakeGps.serviceChecks}',
      );

      // ignore: avoid_print
      print(
        'Permission Checks=${fakeGps.permissionChecks}',
      );

      // ignore: avoid_print
      print(
        'Permission Requests=${fakeGps.permissionRequests}',
      );

      // ignore: avoid_print
      print(
        'Position Requests=${fakeGps.positionRequests}',
      );

      // ignore: avoid_print
      print(
        'Guidance Visible=$permissionGuidanceVisible',
      );

      // --------------------------------------------
      // STEP 6: Validate actual behavior.
      // --------------------------------------------

      expect(
        screenVisible,
        isTrue,
        reason:
            'INT-040: Real GeolocationScreen '
            'must remain mounted.',
      );

      expect(
        unexpectedError,
        isNull,
        reason:
            'INT-040: GeolocationScreen must not '
            'throw an unexpected exception.',
      );

      expect(
        fakeGps.serviceChecks,
        greaterThanOrEqualTo(1),
        reason:
            'INT-040: Screen must check whether '
            'location services are enabled.',
      );

      expect(
        fakeGps.permissionChecks,
        greaterThanOrEqualTo(1),
        reason:
            'INT-040: Screen must check permission.',
      );

      expect(
        fakeGps.permissionRequests,
        greaterThanOrEqualTo(1),
        reason:
            'INT-040: Screen must request '
            'location access.',
      );

      expect(
        fakeGps.positionRequests,
        equals(0),
        reason:
            'INT-040: Position retrieval must '
            'not happen after denied permission.',
      );

      expect(
        permissionGuidanceVisible,
        isTrue,
        reason:
            'INT-040: Denied GPS permission '
            'must display clear guidance.',
      );

      expect(
        mapDidNotCrash,
        isTrue,
        reason:
            'INT-040: Map screen must remain stable '
            'when location permission is denied.',
      );

      await unmountApp(tester);
    },
  );
}
