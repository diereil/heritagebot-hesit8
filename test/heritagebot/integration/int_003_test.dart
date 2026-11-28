// HERITAGEBOT - INTEGRATION TEST INT-003
// Proponent: Reil Esdrelon
// Module: Sign Up + Email Verification
// Description: Create new account and verify email
// Expected: Verification updates registered account
//
// Host-VM integration-style widget test.
// Real LoginSignupScreen, AuthService, UserService, AuthGate and
// EmailVerificationScreen. Firebase Auth/Firestore are in-memory fakes.
// No integration_test plugin, live Firebase, device or lib/ changes.

// ignore_for_file: depend_on_referenced_packages

import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_auth_platform_interface/firebase_auth_platform_interface.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:heritagebot/main.dart' as app;
import 'package:heritagebot/models/user_profile.dart';

import '../support/admin_operations_flow.dart';
import '../support/fake_firebase_platform.dart' show FakeFirebaseAuthPlatform;

const String kEmail = 'int003.new.tourist@heritagebot.test';
const String kPassword = 'Int003StrongPass!';
const String kFullName = 'INT-003 Tourist';

late HeritageBotTestBackend backend;

void main() {
  setUpAll(() async {
    // The registration account must NOT exist before the test.
    backend = await HeritageBotTestBackend.install(accounts: []);
  });

  setUp(() async {
    await backend.reset();
  });

  testWidgets('INT-003 - Create new account and verify email', (tester) async {
    usePhoneSurface(tester);

    final authPlatform = FirebaseAuthPlatform.instance;
    expect(authPlatform, isA<FakeFirebaseAuthPlatform>());
    final fakeAuth = authPlatform as FakeFirebaseAuthPlatform;
    expect(fakeAuth.accountByEmail(kEmail), isNull);

    // 1. Open the real login/signup screen via AuthGate.
    await launchAuthGate(tester, until: app.LoginSignupScreen);
    final signupScreen = find.byType(app.LoginSignupScreen);
    expect(signupScreen, findsOneWidget);

    // 2. Switch Login -> Sign Up using the real toggle callback.
    //    The toggle appears as the last TextButton in this screen.
    final textButtons = find.descendant(
      of: signupScreen,
      matching: find.byType(TextButton),
    );
    expect(textButtons, findsWidgets);
    final signupToggle = tester.widget<TextButton>(textButtons.last);
    expect(signupToggle.onPressed, isNotNull);
    signupToggle.onPressed!();
    await tester.pump();

    // 3. Enter a real registration form (full name, email, passwords).
    final fields = find.descendant(
      of: signupScreen,
      matching: find.byType(TextField),
    );
    expect(fields, findsNWidgets(4));
   await tester.enterText(fields.at(0), kFullName);
await tester.enterText(fields.at(1), kEmail);
await tester.enterText(fields.at(2), kPassword);
await tester.enterText(fields.at(3), kPassword);

await tester.pump();
    // 4. Execute the real Create and Send Link button callback.
    //    Invoking the callback avoids an off-screen pointer miss on phones.
    final createButton = find.descendant(
      of: signupScreen,
      matching: find.byType(ElevatedButton),
    );
    expect(createButton, findsOneWidget);
    final submit = tester.widget<ElevatedButton>(createButton);
    expect(submit.onPressed, isNotNull);
    submit.onPressed!();

    await pumpFor(tester, const Duration(milliseconds: 600));
    await pumpFor(tester, const Duration(milliseconds: 600));

    // 5. Verify AuthService created the Firebase account and sent a link.
    final created = fakeAuth.accountByEmail(kEmail);
    final links = fakeAuth.verificationLinks
        .where((link) => link.email == kEmail)
        .toList();
    final signedIn = FirebaseAuth.instance.currentUser;
    final profile = created == null
        ? null
        : storedUsers(backend)['users/${created.uid}'];

    final registrationSaved =
        fakeAuth.createUserCalls.contains(kEmail) &&
        created != null &&
        created.email == kEmail &&
        !created.emailVerified &&
        created.displayName == kFullName &&
        signedIn?.uid == created.uid &&
        profile != null &&
        profile['email'] == kEmail &&
        profile['fullName'] == kFullName &&
        profile['role'] == UserRoles.tourist &&
        links.length == 1;

    // 6. The real app should require email verification.
    final verificationScreen = find.byType(app.EmailVerificationScreen);
    final verificationScreenShown =
        verificationScreen.evaluate().isNotEmpty;

    expect(
      registrationSaved,
      isTrue,
      reason: 'INT-003: Registration must create an Auth account, '
          'save its tourist profile, and issue a verification link.',
    );
    expect(
      verificationScreenShown,
      isTrue,
      reason: 'INT-003: An unverified signup must show the '
          'Email Verification screen.',
    );

    // 7. Simulate the user opening the received Firebase email link.
    //    This executes the fake Firebase backend's real action-code path.
    final link = links.single;
    await FirebaseAuth.instance.applyActionCode(link.oobCode);
    expect(link.used, isTrue);

    // 8. Press the real "I Already Verified" action. Its callback calls
    //    AuthService.reloadAndCheckVerified and reopens AuthGate.
    final checkedButton = find.ancestor(
      of: find.text('I Already Verified'),
      matching: find.byType(ElevatedButton),
    );
    expect(checkedButton, findsOneWidget);
    final verify = tester.widget<ElevatedButton>(checkedButton);
    expect(verify.onPressed, isNotNull);
    verify.onPressed!();

    await pumpFor(tester, const Duration(milliseconds: 600));
    await pumpFor(tester, const Duration(milliseconds: 600));

    // 9. Verify that the newly created account became verified.
    final refreshed = fakeAuth.accountByEmail(kEmail);
    final current = FirebaseAuth.instance.currentUser;
    final emailVerified =
        link.used &&
        refreshed != null &&
        refreshed.emailVerified &&
        current?.uid == refreshed.uid &&
        (current?.emailVerified ?? false) &&
        find.byType(app.EmailVerificationScreen).evaluate().isEmpty;

    final observed = <String, Object?>{
      'registrationSaved': registrationSaved,
      'emailVerified': emailVerified,
    };

    printOnFailure(
      'INT-003 observed=$observed\n'
      'createdUid=${created?.uid}\n'
      'profile=$profile\n'
      'verificationLinkCount=${links.length}\n'
      'linkUsed=${link.used}\n'
      'verificationScreenShown=$verificationScreenShown\n'
      'currentEmailVerified=${current?.emailVerified}\n'
      'backendEmailVerified=${refreshed?.emailVerified}',
    );

    expect(
      observed['registrationSaved'],
      equals(true),
      reason: 'INT-003: registrationSaved does not match the real result.',
    );
    expect(
      observed['emailVerified'],
      equals(true),
      reason: 'INT-003: emailVerified does not match the real result.',
    );

    await unmountApp(tester);
  });
}
