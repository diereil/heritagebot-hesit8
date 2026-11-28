
// HERITAGEBOT - INTEGRATION TEST INT-006
//
// Proponent: Reil Esdrelon
// Module: Forgot Password + Authentication
// Unit: Complete Password Reset
// Description: Complete password reset
// Expected: New password permits login
//
// TEST TYPE: Host-VM Flutter widget test.
//
// REAL CODE UNDER TEST:
// LoginSignupScreen
// -> AuthService.sendPasswordResetEmail()
// -> Firebase Auth password-reset request
// -> Firebase Auth login
// -> AuthGate
// -> MainShell
// -> HomeScreen
//
// MOCKED:
// Firebase Auth and Firestore.
//
// IMPORTANT:
// The existing fake Firebase backend does not
// implement password-reset action codes.
//
// This test simulates Firebase's hosted reset
// completion using the fake account's
// updatePassword() method.
//
// It verifies password-reset request integration,
// credential replacement, and new-password login.
//
// No physical device, live Firebase,
// or production lib/ changes.

// ignore_for_file: depend_on_referenced_packages

import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_auth_platform_interface/firebase_auth_platform_interface.dart';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:heritagebot/main.dart' as app;
import 'package:heritagebot/models/user_profile.dart';

import '../support/admin_operations_flow.dart';

import '../support/fake_firebase_platform.dart'
    show FakeFirebaseAuthPlatform;

// --------------------------------------------------
// TEST DATA
// --------------------------------------------------

const String kEmail =
    'int006.tourist@heritagebot.test';

const String kOldPassword =
    'Int006OldPassword!';

const String kNewPassword =
    'Int006NewPassword!';

const FakeAuthAccount kResetAccount = FakeAuthAccount(
  uid: 'int006-tourist-uid',
  email: kEmail,
  password: kOldPassword,
  displayName: 'INT-006 Tourist',
  emailVerified: true,
);

// --------------------------------------------------
// TEST BACKEND
// --------------------------------------------------

late HeritageBotTestBackend backend;

// --------------------------------------------------
// TEST SETUP
// --------------------------------------------------

void main() {
  setUpAll(() async {
    backend = await HeritageBotTestBackend.install(
      accounts: [
        kResetAccount,
      ],
    );
  });

  setUp(() async {
    await backend.reset();

    backend.seedTourist(kResetAccount);
  });

  // --------------------------------------------------
  // INT-006 TEST
  // --------------------------------------------------

  testWidgets(
    'INT-006 - Complete password reset',
    (WidgetTester tester) async {
      usePhoneSurface(tester);

      // STEP 1: Get the fake Firebase platform.

      final platform =
          FirebaseAuthPlatform.instance;

      expect(
        platform,
        isA<FakeFirebaseAuthPlatform>(),
      );

      final fakeAuth =
          platform as FakeFirebaseAuthPlatform;

      // STEP 2: Confirm registered account exists.

      final beforeAccount =
          fakeAuth.accountByEmail(kEmail);

      expect(
        beforeAccount,
        isNotNull,
        reason:
            'INT-006: Registered account '
            'must exist before reset.',
      );

      expect(
        beforeAccount!.password,
        equals(kOldPassword),
      );

      // STEP 3: Launch the real login screen.

      await launchAuthGate(
        tester,
        until: app.LoginSignupScreen,
      );

      final loginScreen = find.byType(
        app.LoginSignupScreen,
      );

      expect(
        loginScreen,
        findsOneWidget,
      );

      // STEP 4: Enter the registered email.

      final fields = find.descendant(
        of: loginScreen,
        matching: find.byType(TextField),
      );

      expect(
        fields,
        findsNWidgets(2),
      );

      await tester.enterText(
        fields.at(0),
        kEmail,
      );

      await tester.pump();

      // STEP 5: Find the real Forgot Password button.

      final forgotPasswordText = find.textContaining(
        RegExp(
          r'forgot',
          caseSensitive: false,
        ),
      );

      final forgotButtonFinder = find.ancestor(
        of: forgotPasswordText,
        matching: find.byType(TextButton),
      );

      expect(
        forgotButtonFinder,
        findsOneWidget,
        reason:
            'INT-006: Forgot Password '
            'button must exist.',
      );

      // STEP 6: Execute the real Forgot Password
      // button callback.

      final forgotButton =
          tester.widget<TextButton>(
        forgotButtonFinder,
      );

      expect(
        forgotButton.onPressed,
        isNotNull,
      );

      forgotButton.onPressed!();

      await pumpFor(
        tester,
        const Duration(milliseconds: 500),
      );

      // STEP 7: Verify the real application
      // requested a Firebase password reset.

      final resetRequested =
          fakeAuth.passwordResetRequests
              .contains(kEmail);

      expect(
        resetRequested,
        isTrue,
        reason:
            'INT-006: Forgot Password must '
            'request a reset for the '
            'registered email.',
      );

      // STEP 8: Verify the account is
      // unchanged until reset completion.

      final beforeCompletion =
          fakeAuth.accountByEmail(kEmail);

      expect(
        beforeCompletion?.password,
        equals(kOldPassword),
      );

      // --------------------------------------------------
      // SIMULATE EXTERNAL FIREBASE RESET COMPLETION
      // --------------------------------------------------
      //
      // Firebase normally handles the reset
      // link on a hosted web page.
      //
      // The existing fake does not support
      // reset action codes.
      //
      // This test models the resulting password
      // change using the fake Firebase account.
      //
      // This step does NOT test actual reset
      // link validity or expiration.

      // STEP 9: Access the fixture account
      // to simulate backend password replacement.

      await FirebaseAuth.instance
          .signInWithEmailAndPassword(
        email: kEmail,
        password: kOldPassword,
      );

      final accountForReset =
          FirebaseAuth.instance.currentUser;

      expect(
        accountForReset,
        isNotNull,
      );

      // STEP 10: Update the mock account password.

      await accountForReset!.updatePassword(
        kNewPassword,
      );

      // STEP 11: Sign out after password replacement.

      await FirebaseAuth.instance.signOut();

      expect(
        FirebaseAuth.instance.currentUser,
        isNull,
      );

      // STEP 12: Verify password changed
      // in the fake Firebase backend.

      final afterReset =
          fakeAuth.accountByEmail(kEmail);

      final passwordChanged =
          afterReset != null &&
          afterReset.password == kNewPassword &&
          afterReset.password != kOldPassword;

      expect(
        passwordChanged,
        isTrue,
        reason:
            'INT-006: Fake Firebase account '
            'must have the new password.',
      );

      // --------------------------------------------------
      // VERIFY OLD PASSWORD IS REJECTED
      // --------------------------------------------------

      // STEP 13: Attempt authentication
      // using the previous password.

      var oldPasswordRejected = false;

      try {
        await FirebaseAuth.instance
            .signInWithEmailAndPassword(
          email: kEmail,
          password: kOldPassword,
        );
      } on FirebaseAuthException catch (error) {
        oldPasswordRejected =
            error.code == 'invalid-credential' ||
            error.code == 'wrong-password';
      }

      expect(
        oldPasswordRejected,
        isTrue,
        reason:
            'INT-006: The old password '
            'must no longer allow login.',
      );

      // --------------------------------------------------
      // TEST NEW PASSWORD THROUGH REAL LOGIN SCREEN
      // --------------------------------------------------

      // STEP 14: Reopen AuthGate while signed out.

      await launchAuthGate(
        tester,
        until: app.LoginSignupScreen,
      );

      expect(
        find.byType(app.LoginSignupScreen),
        findsOneWidget,
      );

      // STEP 15: Find real login fields.

      final newLoginScreen = find.byType(
        app.LoginSignupScreen,
      );

      final loginFields = find.descendant(
        of: newLoginScreen,
        matching: find.byType(TextField),
      );

      expect(
        loginFields,
        findsNWidgets(2),
      );

      // STEP 16: Enter registered email.

      await tester.enterText(
        loginFields.at(0),
        kEmail,
      );

      // STEP 17: Enter the NEW password.

      await tester.enterText(
        loginFields.at(1),
        kNewPassword,
      );

      await tester.pump();

      // STEP 18: Find the real Login button.

      final loginButtonFinder = find.descendant(
        of: newLoginScreen,
        matching: find.byType(ElevatedButton),
      );

      expect(
        loginButtonFinder,
        findsOneWidget,
      );

      final loginButton =
          tester.widget<ElevatedButton>(
        loginButtonFinder,
      );

      expect(
        loginButton.onPressed,
        isNotNull,
      );

      // STEP 19: Execute the REAL login callback.

      loginButton.onPressed!();

      await pumpFor(
        tester,
        const Duration(milliseconds: 500),
      );

      await pumpFor(
        tester,
        const Duration(milliseconds: 500),
      );

      // --------------------------------------------------
      // AUTHENTICATION RESULT
      // --------------------------------------------------

      // STEP 20: Read the actual authenticated account.

      final signedIn =
          FirebaseAuth.instance.currentUser;

      final authenticated =
          signedIn != null &&
          signedIn.uid == kResetAccount.uid &&
          signedIn.email == kEmail &&
          signedIn.emailVerified;

      // STEP 21: Verify fake Firebase received
      // the new-password login attempt.

      final newPasswordUsed =
          fakeAuth.signInCalls.any(
        (call) =>
            call.email == kEmail &&
            call.password == kNewPassword,
      );

      // --------------------------------------------------
      // VERIFY ROLE-BASED NAVIGATION
      // --------------------------------------------------

      // STEP 22: Verify tourist MainShell.

      final shellFinder = find.byType(
        app.MainShell,
      );

      final shellLoaded =
          shellFinder.evaluate().length == 1;

      final shellRole = shellLoaded
          ? tester.widget<app.MainShell>(
              shellFinder,
            ).userRole
          : null;

      // STEP 23: Verify the tourist home.

      final homeLoaded = find.byType(
        app.HomeScreen,
      ).evaluate().isNotEmpty;

      // STEP 24: Check saved Firestore profile.

      final storedRole = storedUsers(backend)[
          'users/${kResetAccount.uid}']?['role'];

      // STEP 25: Check admin shell is absent.

      final adminShellAbsent = find.byType(
        app.AdminShell,
        skipOffstage: false,
      ).evaluate().isEmpty;

      // --------------------------------------------------
      // OBSERVED RESULTS
      // --------------------------------------------------

      final passwordResetComplete =
          resetRequested &&
          passwordChanged &&
          oldPasswordRejected;

      final newPasswordLoginAccepted =
          authenticated &&
          newPasswordUsed &&
          shellLoaded &&
          homeLoaded &&
          shellRole == UserRoles.tourist &&
          storedRole == UserRoles.tourist &&
          adminShellAbsent;

      final observed = <String, Object?>{
        'passwordResetComplete':
            passwordResetComplete,

        'newPasswordLoginAccepted':
            newPasswordLoginAccepted,
      };

      // --------------------------------------------------
      // FAILURE DIAGNOSTICS
      // --------------------------------------------------

      printOnFailure(
        'INT-006 observed=$observed\n'
        'resetRequested=$resetRequested\n'
        'passwordChanged=$passwordChanged\n'
        'oldPasswordRejected=$oldPasswordRejected\n'
        'authenticated=$authenticated\n'
        'newPasswordUsed=$newPasswordUsed\n'
        'signedInUid=${signedIn?.uid}\n'
        'shellLoaded=$shellLoaded\n'
        'homeLoaded=$homeLoaded\n'
        'shellRole=$shellRole\n'
        'storedRole=$storedRole\n'
        'adminShellAbsent=$adminShellAbsent\n'
        'resetRequestCount='
        '${fakeAuth.passwordResetRequests.length}',
      );

      // --------------------------------------------------
      // ORIGINAL EXPECTED RESULTS
      // --------------------------------------------------

      expect(
        observed['passwordResetComplete'],
        equals(true),
        reason:
            'INT-006: Password replacement '
            'must be completed in the fake '
            'Firebase backend after the reset request.',
      );

      expect(
        observed['newPasswordLoginAccepted'],
        equals(true),
        reason:
            'INT-006: The real login screen '
            'must accept the new password '
            'and open Tourist Home.',
      );

      // --------------------------------------------------
      // CLEANUP
      // --------------------------------------------------

      await unmountApp(tester);
    },
  );
}
