
// HERITAGEBOT - TEST CASE 004
//
// Proponent: Reil Esdrelon
// Module: Authenticate User
// Unit: Login
//
// Description:
// Tourist enters valid login credentials.
//
// Expected:
// Login succeeds and Tourist Home Page opens.
//
// REAL CODE UNDER TEST:
// - AuthGate
// - LoginSignupScreen
// - AuthService.loginWithEmail
// - UserService.getUserProfile
// - MainShell
// - HomeScreen
//
// MOCKED:
// - Firebase native platform
// - Firestore native platform
//
// No emulator, real Firebase, or production changes.
//
// NOTE:
// Uses a wider host test viewport to avoid the
// separately identified narrow-screen overflow.
// This is NOT a responsive-layout test.

// ignore_for_file: depend_on_referenced_packages

import 'package:cloud_firestore_platform_interface/cloud_firestore_platform_interface.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_auth_platform_interface/firebase_auth_platform_interface.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_core_platform_interface/test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:heritagebot/main.dart' as app;
import 'package:heritagebot/models/user_profile.dart';

import '../support/fake_firebase_platform.dart';
import '../support/heritagebot_test_harness.dart' show runningOnDevice, testAppShell, unmountApp;

// --------------------------------------------------
// TEST ACCOUNT
// --------------------------------------------------

const String kTouristUid =
    'case004-tourist-uid';

const String kTouristEmail =
    'case004.tourist@heritagebot.test';

const String kTouristPassword =
    'Case004Pass!';

// --------------------------------------------------
// FAKE FIREBASE
// --------------------------------------------------

late FakeFirebaseAuthPlatform fakeAuth;
late FakeFirebaseFirestorePlatform fakeFirestore;

// --------------------------------------------------
// HELPER: WAIT FOR WIDGET
// --------------------------------------------------

Future<void> pumpUntilFound(
  WidgetTester tester,
  Finder finder, {
  int maxPumps = 100,
}) async {
  for (var attempt = 0;
      attempt < maxPumps;
      attempt++) {
    await tester.pump(
      const Duration(milliseconds: 50),
    );

    if (finder.evaluate().isNotEmpty) {
      return;
    }
  }

  fail(
    'Widget did not appear after '
    '$maxPumps pumps: $finder',
  );
}

// --------------------------------------------------
// MAIN TEST
// --------------------------------------------------

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  // ------------------------------------------------
  // SETUP ALL
  // ------------------------------------------------

  setUpAll(() async {
    setupFirebaseCoreMocks();

    fakeAuth = FakeFirebaseAuthPlatform(
      accounts: const [
        FakeAuthAccount(
          uid: kTouristUid,
          email: kTouristEmail,
          password: kTouristPassword,
          displayName: 'Case 004 Tourist',
          emailVerified: true,
        ),
      ],
    );

    FirebaseAuthPlatform.instance = fakeAuth;

    fakeFirestore =
        FakeFirebaseFirestorePlatform();

    FirebaseFirestorePlatform.instance =
        fakeFirestore;

    await Firebase.initializeApp();
  });

  // ------------------------------------------------
  // SETUP
  // ------------------------------------------------

  setUp(() async {
    SharedPreferences.setMockInitialValues(
      <String, Object>{},
    );

    await FirebaseAuth.instance.signOut();

    fakeAuth.signInCalls.clear();

    fakeFirestore.documents.clear();

    fakeFirestore.seedDocument(
      'users/$kTouristUid',
      <String, dynamic>{
        'uid': kTouristUid,
        'fullName': 'Case 004 Tourist',
        'email': kTouristEmail,
        'role': UserRoles.tourist,
        'preferredLanguage': 'en',
        'accountStatus': 'active',
        'createdAtMillis': 0,
      },
    );
  });

  // ------------------------------------------------
  // CASE-004
  // ------------------------------------------------

  testWidgets(
    'CASE-004 - Valid tourist credentials: '
    'login succeeds and opens Tourist Home Page',
    (WidgetTester tester) async {
      // ----------------------------------------
      // STEP 1: Configure test viewport.
      //
      // FIX:
      // Previous viewport:
      // 1080 / 2.75 = ~393 logical pixels.
      //
      // New viewport:
      // 1800 / 3 = 600 logical pixels.
      //
      // This tests authentication without the
      // narrow-screen RenderFlex overflow.
      // ----------------------------------------

      if (!runningOnDevice) {
        tester.view.physicalSize =
            const Size(1800, 2700);

        tester.view.devicePixelRatio = 3.0;

        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });
      }

      // ----------------------------------------
      // STEP 2: Verify logged-out precondition.
      // ----------------------------------------

      expect(
        FirebaseAuth.instance.currentUser,
        isNull,
        reason:
            'CASE-004: Test must begin logged out.',
      );

      // ----------------------------------------
      // STEP 3: Open real AuthGate.
      // ----------------------------------------

      await tester.pumpWidget(
        testAppShell(
          home: app.AuthGate(),
        ),
      );

      // ----------------------------------------
      // STEP 4: Wait for actual Login screen.
      // ----------------------------------------

      await pumpUntilFound(
        tester,
        find.byType(
          app.LoginSignupScreen,
        ),
      );

      expect(
        find.byType(
          app.LoginSignupScreen,
        ),
        findsOneWidget,
      );

      expect(
        find.byType(app.MainShell),
        findsNothing,
      );

      print(
        'CASE-004 loginScreenVisible=true',
      );

      // ----------------------------------------
      // STEP 5: Locate actual email/password.
      // ----------------------------------------

      final loginScreen =
          find.byType(
        app.LoginSignupScreen,
      );

      final textFields = find.descendant(
        of: loginScreen,
        matching: find.byType(TextField),
      );

      expect(
        textFields,
        findsNWidgets(2),
        reason:
            'CASE-004: Login screen must '
            'contain email and password fields.',
      );

      // ----------------------------------------
      // STEP 6: Enter valid email.
      // ----------------------------------------

      await tester.enterText(
        textFields.at(0),
        kTouristEmail,
      );

      await tester.pump();

      // ----------------------------------------
      // STEP 7: Enter valid password.
      // ----------------------------------------

      await tester.enterText(
        textFields.at(1),
        kTouristPassword,
      );

      await tester.pump();

      // ----------------------------------------
      // STEP 8: Verify input values.
      // ----------------------------------------

      final emailField =
          tester.widget<TextField>(
        textFields.at(0),
      );

      final passwordField =
          tester.widget<TextField>(
        textFields.at(1),
      );

      expect(
        emailField.controller?.text,
        equals(kTouristEmail),
      );

      expect(
        passwordField.controller?.text,
        equals(kTouristPassword),
      );

      print(
        'CASE-004 validCredentialsEntered=true',
      );

      // ----------------------------------------
      // STEP 9: Find actual Login button.
      // ----------------------------------------

      final loginButton = find.ancestor(
        of: find.byIcon(
          Icons.login_rounded,
        ),
        matching:
            find.byType(ElevatedButton),
      );

      expect(
        loginButton,
        findsOneWidget,
        reason:
            'CASE-004: Login button '
            'must exist on LoginSignupScreen.',
      );

      // ----------------------------------------
      // STEP 10: Ensure button is visible.
      // ----------------------------------------

      await tester.ensureVisible(
        loginButton,
      );

      await tester.pump();

      // ----------------------------------------
      // STEP 11: Tap Login.
      // ----------------------------------------

      await tester.tap(
        loginButton,
      );

      await tester.pump();

      // ----------------------------------------
      // STEP 12: Wait for actual tourist shell.
      // ----------------------------------------

      await pumpUntilFound(
        tester,
        find.byType(app.MainShell),
      );

      // ----------------------------------------
      // STEP 13: Verify real authentication call.
      // ----------------------------------------

      final authenticationCalled =
          fakeAuth.signInCalls.length == 1;

      final emailMatches =
          authenticationCalled &&
          fakeAuth.signInCalls.single.email ==
              kTouristEmail;

      final passwordMatches =
          authenticationCalled &&
          fakeAuth.signInCalls.single.password ==
              kTouristPassword;

      // ----------------------------------------
      // STEP 14: Verify Firebase current user.
      // ----------------------------------------

      final user =
          FirebaseAuth.instance.currentUser;

      final loginSucceeded =
          user != null &&
          user.uid == kTouristUid &&
          user.email == kTouristEmail;

      // ----------------------------------------
      // STEP 15: Verify actual tourist role.
      // ----------------------------------------

      final shell =
          tester.widget<app.MainShell>(
        find.byType(app.MainShell),
      );

      final touristRoleApplied =
          shell.userRole == UserRoles.tourist;

      // ----------------------------------------
      // STEP 16: Verify Tourist Home Page.
      // ----------------------------------------

      final touristHomeOpened =
          find.byType(app.HomeScreen)
              .evaluate()
              .isNotEmpty;

      // ----------------------------------------
      // STEP 17: Verify home-page content.
      // ----------------------------------------

      final touristHomeContentVisible =
          find.text(
            'Explore Heritage by Location',
          ).evaluate().isNotEmpty;

      // ----------------------------------------
      // STEP 18: Verify login screen is gone.
      // ----------------------------------------

      final loginScreenClosed =
          find.byType(
            app.LoginSignupScreen,
          ).evaluate().isEmpty;

      // ----------------------------------------
      // STEP 19: Verify restricted/admin screens
      // are not shown for a tourist.
      // ----------------------------------------

      final adminScreenExcluded =
          find.byType(app.AdminShell)
              .evaluate()
              .isEmpty;

      final contributorScreenExcluded =
          find.byType(
            app.ContributorDashboardScreen,
          ).evaluate().isEmpty;

      final emailVerificationExcluded =
          find.byType(
            app.EmailVerificationScreen,
          ).evaluate().isEmpty;

      final roleSetupExcluded =
          find.byType(app.RoleSetupScreen)
              .evaluate().isEmpty;

      // ----------------------------------------
      // STEP 20: Calculate expected results.
      // ----------------------------------------

      final credentialsAccepted =
          authenticationCalled &&
          emailMatches &&
          passwordMatches &&
          loginSucceeded;

      final correctHomePageOpened =
          touristRoleApplied &&
          touristHomeOpened &&
          touristHomeContentVisible &&
          loginScreenClosed &&
          adminScreenExcluded &&
          contributorScreenExcluded &&
          emailVerificationExcluded &&
          roleSetupExcluded;

      final observed = <String, bool>{
        'credentialsAccepted':
            credentialsAccepted,
        'touristHomeOpened':
            correctHomePageOpened,
      };

      // ----------------------------------------
      // STEP 21: Diagnostics.
      // ----------------------------------------

      print(
        'CASE-004 observed=$observed',
      );

      print(
        'CASE-004 authenticationCalled='
        '$authenticationCalled',
      );

      print(
        'CASE-004 emailMatches=$emailMatches',
      );

      print(
        'CASE-004 passwordMatches='
        '$passwordMatches',
      );

      print(
        'CASE-004 loginSucceeded='
        '$loginSucceeded',
      );

      print(
        'CASE-004 touristRoleApplied='
        '$touristRoleApplied',
      );

      print(
        'CASE-004 touristHomeOpened='
        '$touristHomeOpened',
      );

      print(
        'CASE-004 touristHomeContentVisible='
        '$touristHomeContentVisible',
      );

      print(
        'CASE-004 loginScreenClosed='
        '$loginScreenClosed',
      );

      // ----------------------------------------
      // STEP 22: Failure diagnostics.
      // ----------------------------------------

      printOnFailure(
        'CASE-004 FAILURE DETAILS\n'
        'observed=$observed\n'
        'authenticationCalled='
        '$authenticationCalled\n'
        'emailMatches=$emailMatches\n'
        'passwordMatches=$passwordMatches\n'
        'loginSucceeded=$loginSucceeded\n'
        'touristRoleApplied=$touristRoleApplied\n'
        'touristHomeOpened=$touristHomeOpened\n'
        'touristHomeContentVisible='
        '$touristHomeContentVisible\n'
        'loginScreenClosed=$loginScreenClosed\n'
        'adminScreenExcluded=$adminScreenExcluded\n'
        'contributorScreenExcluded='
        '$contributorScreenExcluded\n'
        'signInCalls=${fakeAuth.signInCalls.length}\n'
        'currentUser=${user?.uid}',
      );

      // ----------------------------------------
      // STEP 23: Assert valid login succeeded.
      // ----------------------------------------

      expect(
        observed['credentialsAccepted'],
        equals(true),
        reason:
            'CASE-004: Valid tourist credentials '
            'must be accepted by Firebase Auth.',
      );

      // ----------------------------------------
      // STEP 24: Assert correct role routing.
      // ----------------------------------------

      expect(
        observed['touristHomeOpened'],
        equals(true),
        reason:
            'CASE-004: Tourist must be routed '
            'to the Tourist Home Page after login.',
      );

      // ----------------------------------------
      // STEP 25: Clean up widget tree.
      // ----------------------------------------

      await unmountApp(tester);
    },
  );
}
