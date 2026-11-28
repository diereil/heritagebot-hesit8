
// HERITAGEBOT - INTEGRATION TEST INT-002
//
// Proponent: Reil Esdrelon
// Module: Authentication + Admin Dashboard
// Unit: Verify admin login
// Description: Verify admin login
// Expected: Admin dashboard loads with authorized access
//
// TEST TYPE: Host-VM integration-style widget test.
//
// REAL CODE UNDER TEST:
// Firebase Authentication
// -> AuthGate
// -> AdminShell
// -> AdminAnalyticsScreen
// -> AdminDashboardScreen
//
// Firebase is mocked using the existing test backend.
// No device, emulator, or live Firebase required.
// No production code changes.

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:heritagebot/main.dart' as app;
import 'package:heritagebot/models/user_profile.dart';
import 'package:heritagebot/services/user_service.dart';

import '../support/admin_operations_flow.dart';

late HeritageBotTestBackend backend;

void main() {
  // --------------------------------------------------
  // SETUP
  // --------------------------------------------------

  setUpAll(() async {
    backend = await HeritageBotTestBackend.install(
      accounts: [kAdminAccount],
    );
  });

  setUp(() async {
    await backend.reset();
  });

  // --------------------------------------------------
  // INT-002
  // --------------------------------------------------

  testWidgets(
    'INT-002 - Verify admin login',
    (WidgetTester tester) async {
      usePhoneSurface(tester);

      // STEP 1: Authenticate through the
      // existing real-app admin test helper.
      await openAdminShell(tester);

      await pumpFor(
        tester,
        const Duration(milliseconds: 500),
      );

      // STEP 2: Read authenticated Firebase user.
      final signedInUser =
          FirebaseAuth.instance.currentUser;

      final authenticated =
          signedInUser != null &&
          signedInUser.uid == kAdminAccount.uid &&
          signedInUser.email == kAdminAccount.email &&
          signedInUser.emailVerified;

      // STEP 3: Verify administrator authorization.
      final authorizedEmail =
          UserService().isAuthorizedAdminEmail(
        kAdminAccount.email,
      );

      final storedAdmin = storedUsers(backend)[
          'users/${kAdminAccount.uid}'];

      final storedRole = storedAdmin?['role'];

      // STEP 4: Verify AuthGate opened AdminShell.
      final adminShellFinder = find.byType(
        app.AdminShell,
      );

      expect(
        adminShellFinder,
        findsOneWidget,
        reason:
            'INT-002: AuthGate must open '
            'the administrator shell.',
      );

      final adminShell =
          tester.widget<app.AdminShell>(
        adminShellFinder,
      );

      final adminRoleValid =
          adminShell.profile.role == UserRoles.admin &&
          storedRole == UserRoles.admin;

      final correctAdminProfile =
          adminShell.profile.uid == kAdminAccount.uid;

      // STEP 5: Verify the tourist shell is absent.
      final touristShellAbsent = find.byType(
        app.MainShell,
        skipOffstage: false,
      ).evaluate().isEmpty;

      // STEP 6: Verify the administrator's
      // Summary Dashboard loaded.
      final summaryDashboardLoaded = find.byType(
        app.AdminAnalyticsScreen,
      ).evaluate().isNotEmpty;

      // STEP 7: Locate the actual admin
      // navigation bar.
      final navFinder = find.descendant(
        of: adminShellFinder,
        matching: find.byType(NavigationBar),
      );

      expect(
        navFinder,
        findsOneWidget,
        reason:
            'INT-002: Admin navigation must exist.',
      );

      final navBar = tester.widget<NavigationBar>(
        navFinder,
      );

      final reviewTabAvailable =
          navBar.destinations.any(
        (destination) =>
            destination is NavigationDestination &&
            destination.label == 'Review',
      );

      // STEP 8: Verify administrator access.
      final adminAuthorized =
          authenticated &&
          authorizedEmail &&
          adminRoleValid &&
          correctAdminProfile &&
          touristShellAbsent;

      // STEP 9: Navigate to the real Review
      // Dashboard through AdminShell's callback.
      //
      // This uses the application's navigation
      // handler without an off-screen tap.

      expect(
        navBar.onDestinationSelected,
        isNotNull,
        reason:
            'INT-002: Admin navigation '
            'must be interactive.',
      );

      navBar.onDestinationSelected!(1);

      await pumpFor(
        tester,
        const Duration(milliseconds: 500),
      );

      // STEP 10: Verify the real admin
      // Review Dashboard is displayed.
      final reviewDashboardLoaded = find.byType(
        app.AdminDashboardScreen,
      ).evaluate().isNotEmpty;

      final updatedNavBar =
          tester.widget<NavigationBar>(
        navFinder,
      );

      final reviewTabSelected =
          updatedNavBar.selectedIndex == 1;

      // STEP 11: Evaluate dashboard access.
      final adminDashboardLoaded =
          summaryDashboardLoaded &&
          reviewTabAvailable &&
          reviewDashboardLoaded &&
          reviewTabSelected;

      // --------------------------------------------------
      // OBSERVED RESULTS
      // --------------------------------------------------

      final observed = <String, Object?>{
        'adminAuthorized': adminAuthorized,
        'adminDashboardLoaded': adminDashboardLoaded,
      };

      // --------------------------------------------------
      // FAILURE DIAGNOSTICS
      // --------------------------------------------------

      printOnFailure(
        'INT-002 observed: $observed\n'
        'authenticated=$authenticated\n'
        'signedInUid=${signedInUser?.uid}\n'
        'emailVerified=${signedInUser?.emailVerified}\n'
        'authorizedEmail=$authorizedEmail\n'
        'storedRole=$storedRole\n'
        'adminProfileRole=${adminShell.profile.role}\n'
        'correctAdminProfile=$correctAdminProfile\n'
        'touristShellAbsent=$touristShellAbsent\n'
        'summaryDashboardLoaded=$summaryDashboardLoaded\n'
        'reviewTabAvailable=$reviewTabAvailable\n'
        'reviewDashboardLoaded=$reviewDashboardLoaded\n'
        'reviewTabSelected=$reviewTabSelected',
      );

      // --------------------------------------------------
      // ORIGINAL EXPECTED RESULTS
      // --------------------------------------------------

      expect(
        observed['adminAuthorized'],
        equals(true),
        reason:
            'INT-002: Administrator must be '
            'authenticated and authorized.',
      );

      expect(
        observed['adminDashboardLoaded'],
        equals(true),
        reason:
            'INT-002: Administrator dashboard '
            'must load with authorized access.',
      );

      // STEP 12: Cleanup.
      await unmountApp(tester);
    },
  );
}
