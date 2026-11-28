
// HERITAGEBOT - INTEGRATION TEST INT-005
//
// Proponent: Reil Esdrelon
// Module: Google Sign-In + Role-Based Navigation
// Unit: Authenticate using Google
// Expected: Correct role-specific page opens
//
// TYPE: Host-VM Flutter widget test.
//
// REAL CODE UNDER TEST:
// LoginSignupScreen
// -> AuthService.signInWithGoogle()
// -> GoogleSignIn
// -> FirebaseAuth
// -> AuthGate
// -> MainShell
// -> HomeScreen
//
// MOCKED:
// Google Sign-In platform interface
// Firebase Auth and Firestore platform interfaces
//
// No physical device, live Google, live Firebase,
// or changes to production lib/ files.

// ignore_for_file: depend_on_referenced_packages

import 'package:firebase_auth/firebase_auth.dart';

import 'package:firebase_auth_platform_interface/firebase_auth_platform_interface.dart';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:google_sign_in/google_sign_in.dart';

import 'package:google_sign_in_platform_interface/google_sign_in_platform_interface.dart';

import 'package:heritagebot/main.dart' as app;

import 'package:heritagebot/models/user_profile.dart';

import '../support/admin_operations_flow.dart';

import '../support/fake_firebase_platform.dart'
    show FakeFirebaseAuthPlatform;

// --------------------------------------------------
// TEST DATA
// --------------------------------------------------

const String kGoogleIdToken =
    'int005-fake-google-id-token';

const String kGoogleEmail =
    'int005.google.tourist@heritagebot.test';

const FakeAuthAccount kGoogleTourist = FakeAuthAccount(
  uid: 'int005-google-tourist-uid',
  email: kGoogleEmail,
  password: 'unused-google-fixture-password',
  displayName: 'INT-005 Google Tourist',
  providerId: 'google.com',
  emailVerified: true,
);

// --------------------------------------------------
// FAKE GOOGLE SIGN-IN PLATFORM
// --------------------------------------------------
//
// Implements the GoogleSignInPlatform interface.
// The real GoogleSignIn and production AuthService
// remain unchanged.

class _Int005FakeGooglePlatform
    extends GoogleSignInPlatform {

  bool initialized = false;

  int signOutCalls = 0;

  int authenticateCalls = 0;

  // STEP 1: Initialize fake Google Sign-In.

  @override
  Future<void> init(
    InitParameters params,
  ) async {
    initialized = true;
  }

  // STEP 2: Simulate no existing Google session.

  @override
  Future<AuthenticationResults?>
      attemptLightweightAuthentication(
    AttemptLightweightAuthenticationParameters params,
  ) async {
    return null;
  }

  // STEP 3: Support interactive authentication.

  @override
  bool supportsAuthenticate() {
    return true;
  }

  // STEP 4: Return valid fake Google credentials.

  @override
  Future<AuthenticationResults> authenticate(
    AuthenticateParameters params,
  ) async {

    if (!initialized) {
      throw StateError(
        'Google Sign-In was not initialized.',
      );
    }

    authenticateCalls++;

    return const AuthenticationResults(
      user: GoogleSignInUserData(
        id: 'int005-google-account-id',
        email: kGoogleEmail,
        displayName: 'INT-005 Google Tourist',
      ),
      authenticationTokens: AuthenticationTokenData(
        idToken: kGoogleIdToken,
      ),
    );
  }

  // STEP 5: Authorization interaction support.

  @override
  bool authorizationRequiresUserInteraction() {
    return false;
  }

  // STEP 6: Mock client authorization.

  @override
  Future<ClientAuthorizationTokenData?>
      clientAuthorizationTokensForScopes(
    ClientAuthorizationTokensForScopesParameters params,
  ) async {
    return null;
  }

  // STEP 7: Mock server authorization.

  @override
  Future<ServerAuthorizationTokenData?>
      serverAuthorizationTokensForScopes(
    ServerAuthorizationTokensForScopesParameters params,
  ) async {
    return null;
  }

  // STEP 8: Clear authorization token.

  @override
  Future<void> clearAuthorizationToken(
    ClearAuthorizationTokenParams params,
  ) async {
    // No cached tokens in this fake.
  }

  // STEP 9: Simulate signing out of Google.

  @override
  Future<void> signOut(
    SignOutParams params,
  ) async {

    if (!initialized) {
      throw StateError(
        'Google Sign-In was not initialized.',
      );
    }

    signOutCalls++;
  }

  // STEP 10: Simulate Google disconnection.

  @override
  Future<void> disconnect(
    DisconnectParams params,
  ) async {
    // No remote Google connection to disconnect.
  }
}

// --------------------------------------------------
// TEST BACKEND
// --------------------------------------------------

late HeritageBotTestBackend backend;

late _Int005FakeGooglePlatform googlePlatform;

// --------------------------------------------------
// TEST SETUP
// --------------------------------------------------

void main() {

  setUpAll(() async {

    // Install the fake Firebase backend.
    backend = await HeritageBotTestBackend.install(
      accounts: [
        kGoogleTourist,
      ],
    );

    // Replace Google's platform implementation.
    googlePlatform = _Int005FakeGooglePlatform();

    GoogleSignInPlatform.instance = googlePlatform;

    // Initialize the real GoogleSignIn singleton.
    await GoogleSignIn.instance.initialize();
  });

  setUp(() async {

    await backend.reset();

    // Register a tourist profile in fake Firestore.
    backend.seedTourist(kGoogleTourist);

    // Register the fake Google ID token with Firebase.
    final firebasePlatform =
        FirebaseAuthPlatform.instance;

    expect(
      firebasePlatform,
      isA<FakeFirebaseAuthPlatform>(),
    );

    final fakeFirebase =
        firebasePlatform as FakeFirebaseAuthPlatform;

    fakeFirebase.registerOAuthIdToken(
      kGoogleIdToken,
      kGoogleTourist.uid,
    );
  });

  // --------------------------------------------------
  // INT-005 INTEGRATION TEST
  // --------------------------------------------------

  testWidgets(
    'INT-005 - Authenticate using Google',
    (WidgetTester tester) async {

      usePhoneSurface(tester);

      // STEP 1: Launch the real HeritageBot app.

      await launchAuthGate(
        tester,
        until: app.LoginSignupScreen,
      );

      expect(
        find.byType(app.LoginSignupScreen),
        findsOneWidget,
      );

      // Confirm nobody is signed in yet.
      expect(
        FirebaseAuth.instance.currentUser,
        isNull,
      );

      // --------------------------------------------------
      // GOOGLE SIGN-IN
      // --------------------------------------------------

      // STEP 2: Find the real Gmail button.

      final googleButtonFinder = find.ancestor(
        of: find.byIcon(
          Icons.g_mobiledata_rounded,
        ),
        matching: find.byType(OutlinedButton),
      );

      expect(
        googleButtonFinder,
        findsOneWidget,
        reason:
            'INT-005: Continue with Gmail '
            'button must exist.',
      );

      // STEP 3: Execute the real button callback.
      //
      // This avoids an off-screen pointer miss.

      final googleButton =
          tester.widget<OutlinedButton>(
        googleButtonFinder,
      );

      expect(
        googleButton.onPressed,
        isNotNull,
      );

      googleButton.onPressed!();

      // STEP 4: Process asynchronous login.

      await pumpFor(
        tester,
        const Duration(milliseconds: 500),
      );

      await pumpFor(
        tester,
        const Duration(milliseconds: 500),
      );

      // --------------------------------------------------
      // AUTHENTICATION VALIDATION
      // --------------------------------------------------

      // STEP 5: Retrieve Firebase authentication.

      final firebasePlatform =
          FirebaseAuthPlatform.instance
              as FakeFirebaseAuthPlatform;

      final signedIn =
          FirebaseAuth.instance.currentUser;

      // STEP 6: Check the Google provider.

      final googleProviderValid =
          signedIn != null &&
          signedIn.providerData.any(
            (provider) =>
                provider.providerId == 'google.com',
          );

      // STEP 7: Check the real credential exchange.

      final googleAuthenticated =
          googlePlatform.initialized &&
          googlePlatform.signOutCalls == 1 &&
          googlePlatform.authenticateCalls == 1 &&
          firebasePlatform.credentialSignInCalls
              .contains('google.com') &&
          signedIn != null &&
          signedIn.uid == kGoogleTourist.uid &&
          signedIn.email == kGoogleEmail &&
          googleProviderValid;

      // --------------------------------------------------
      // ROLE-BASED NAVIGATION
      // --------------------------------------------------

      // STEP 8: Check AuthGate's navigation.

      final shellFinder = find.byType(
        app.MainShell,
      );

      final shellFound =
          shellFinder.evaluate().length == 1;

      // STEP 9: Read the actual shell role.

      final loadedRole = shellFound
          ? tester.widget<app.MainShell>(
              shellFinder,
            ).userRole
          : null;

      // STEP 10: Read saved Firestore role.

      final storedRole = storedUsers(backend)[
          'users/${kGoogleTourist.uid}']?['role'];

      // STEP 11: Check tourist HomeScreen.

      final homeFound = find.byType(
        app.HomeScreen,
      ).evaluate().isNotEmpty;

      // STEP 12: Ensure AdminShell is absent.

      final adminShellAbsent = find.byType(
        app.AdminShell,
        skipOffstage: false,
      ).evaluate().isEmpty;

      // STEP 13: Check role-specific navigation.

      final correctRolePageOpened =
          shellFound &&
          loadedRole == UserRoles.tourist &&
          storedRole == UserRoles.tourist &&
          homeFound &&
          adminShellAbsent;

      // --------------------------------------------------
      // OBSERVED RESULTS
      // --------------------------------------------------

      final observed = <String, Object?>{
        'googleAuthenticated': googleAuthenticated,
        'correctRolePageOpened': correctRolePageOpened,
      };

      // --------------------------------------------------
      // FAILURE DIAGNOSTICS
      // --------------------------------------------------

      printOnFailure(
        'INT-005 observed=$observed\n'
        'googleInitialized=${googlePlatform.initialized}\n'
        'googleSignOutCalls=${googlePlatform.signOutCalls}\n'
        'googleAuthenticateCalls='
        '${googlePlatform.authenticateCalls}\n'
        'firebaseCredentialCalls='
        '${firebasePlatform.credentialSignInCalls}\n'
        'signedInUid=${signedIn?.uid}\n'
        'signedInEmail=${signedIn?.email}\n'
        'googleProviderValid=$googleProviderValid\n'
        'storedRole=$storedRole\n'
        'loadedRole=$loadedRole\n'
        'shellFound=$shellFound\n'
        'homeFound=$homeFound\n'
        'adminShellAbsent=$adminShellAbsent',
      );

      // --------------------------------------------------
      // EXPECTED RESULTS
      // --------------------------------------------------

      expect(
        observed['googleAuthenticated'],
        equals(true),
        reason:
            'INT-005: Google Sign-In must '
            'authenticate using Firebase.',
      );

      expect(
        observed['correctRolePageOpened'],
        equals(true),
        reason:
            'INT-005: AuthGate must open '
            'the correct tourist Home page.',
      );

      // --------------------------------------------------
      // CLEANUP
      // --------------------------------------------------

      await unmountApp(tester);
    },
  );
}
