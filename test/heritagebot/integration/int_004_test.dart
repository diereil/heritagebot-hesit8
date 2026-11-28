// HERITAGEBOT - INTEGRATION TEST INT-004
// Proponent: Reil Esdrelon
// Module: Role Selection + Contributor Profile
// Description: Register contributor account
// Expected: Contributor role saved and contributor profile available
//
// Host-VM integration-style Flutter widget test.
// Exercises real LoginSignupScreen, AuthService, UserService, AuthGate,
// EmailVerificationScreen and MainShell, using in-memory Firebase fakes.
// No physical device, live Firebase, integration_test plugin, or lib/ changes.
// ignore_for_file: depend_on_referenced_packages

import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_auth_platform_interface/firebase_auth_platform_interface.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:heritagebot/main.dart' as app;
import 'package:heritagebot/models/user_profile.dart';
import 'package:heritagebot/services/user_service.dart';

import '../support/admin_operations_flow.dart';
import '../support/fake_firebase_platform.dart' show FakeFirebaseAuthPlatform;

const String kEmail = 'int004.contributor@heritagebot.test';
const String kPassword = 'Int004StrongPass!';
const String kFullName = 'INT-004 Contributor';

late HeritageBotTestBackend backend;

void main() {
  setUpAll(() async {
    // INT-004 must register a new account rather than use a seeded account.
    backend = await HeritageBotTestBackend.install(accounts: []);
  });

  setUp(() async {
    await backend.reset();
  });

  testWidgets('INT-004 - Register contributor account', (tester) async {
    usePhoneSurface(tester);

    final platform = FirebaseAuthPlatform.instance;
    expect(platform, isA<FakeFirebaseAuthPlatform>());
    final fakeAuth = platform as FakeFirebaseAuthPlatform;
    expect(fakeAuth.accountByEmail(kEmail), isNull);

    // 1. Launch the real AuthGate and Login/Signup screen.
    await launchAuthGate(tester, until: app.LoginSignupScreen);
    final loginScreen = find.byType(app.LoginSignupScreen);
    expect(loginScreen, findsOneWidget);

    // 2. Switch from Login to Sign Up using its actual callback.
    // The last TextButton in the login form is the signup toggle.
    final toggles = find.descendant(
      of: loginScreen,
      matching: find.byType(TextButton),
    );
    expect(toggles, findsWidgets);
    final toggle = tester.widget<TextButton>(toggles.last);
    expect(toggle.onPressed, isNotNull);
    toggle.onPressed!();
    await tester.pump();

    // 3. Select Community Contributor from the REAL Account Type field.
    // The callback is used to avoid an off-screen pointer miss.
    final roleFinder = find.descendant(
      of: loginScreen,
      matching: find.byWidgetPredicate(
        (widget) =>
            widget is DropdownButtonFormField<String> &&
            widget.decoration.labelText == 'Account Type',
      ),
    );
    expect(roleFinder, findsOneWidget);
    final roleField = tester.widget<DropdownButtonFormField<String>>(
      roleFinder,
    );
    expect(roleField.onChanged, isNotNull);
    roleField.onChanged!(UserRoles.communityContributor);
    await tester.pump();

    // 4. Enter full name, email, password, and confirmation.
    final fields = find.descendant(
      of: loginScreen,
      matching: find.byType(TextField),
    );
    expect(fields, findsNWidgets(4));
    await tester.enterText(fields.at(0), kFullName);
    await tester.enterText(fields.at(1), kEmail);
    await tester.enterText(fields.at(2), kPassword);
    await tester.enterText(fields.at(3), kPassword);
    await tester.pump();

    // 5. Submit through the real Create and Send Link callback.
    final createFinder = find.descendant(
      of: loginScreen,
      matching: find.byType(ElevatedButton),
    );
    expect(createFinder, findsOneWidget);
    final createButton = tester.widget<ElevatedButton>(createFinder);
    expect(createButton.onPressed, isNotNull);
    createButton.onPressed!();

    await pumpFor(tester, const Duration(milliseconds: 600));
    await pumpFor(tester, const Duration(milliseconds: 600));

    // 6. Confirm that the real signup flow wrote a contributor profile.
    final created = fakeAuth.accountByEmail(kEmail);
    final saved = created == null
        ? null
        : storedUsers(backend)['users/${created.uid}'];
    final links = fakeAuth.verificationLinks
        .where((link) => link.email == kEmail)
        .toList();

    final contributorRoleSaved =
        fakeAuth.createUserCalls.contains(kEmail) &&
        created != null &&
        !created.emailVerified &&
        created.displayName == kFullName &&
        saved != null &&
        saved['uid'] == created.uid &&
        saved['email'] == kEmail &&
        saved['fullName'] == kFullName &&
        saved['role'] == UserRoles.communityContributor &&
        saved['accountStatus'] == 'active' &&
        links.length == 1;

    printOnFailure(
      'INT-004 registration diagnostics:\n'
      'createdUid=${created?.uid}\n'
      'savedProfile=$saved\n'
      'verificationLinkCount=${links.length}\n'
      'verificationScreenVisible='
      '${find.byType(app.EmailVerificationScreen).evaluate().isNotEmpty}',
    );

    expect(
      contributorRoleSaved,
      isTrue,
      reason: 'INT-004: Signup must save a community_contributor profile.',
    );
    expect(
      find.byType(app.EmailVerificationScreen),
      findsOneWidget,
      reason: 'INT-004: A new email/password account must be verified.',
    );

    // 7. Simulate opening the one-time verification link in email.
    final link = links.single;
    await FirebaseAuth.instance.applyActionCode(link.oobCode);
    expect(link.used, isTrue);

    // 8. Run the application's own "I Already Verified" action.
    final verifyFinder = find.ancestor(
      of: find.text('I Already Verified'),
      matching: find.byType(ElevatedButton),
    );
    expect(verifyFinder, findsOneWidget);
    final verifyButton = tester.widget<ElevatedButton>(verifyFinder);
    expect(verifyButton.onPressed, isNotNull);
    verifyButton.onPressed!();

    await pumpFor(tester, const Duration(milliseconds: 600));
    await pumpFor(tester, const Duration(milliseconds: 600));

    // 9. Read the actual contributor profile using production UserService.
    final refreshed = fakeAuth.accountByEmail(kEmail);
    final signedInUser = FirebaseAuth.instance.currentUser;
    final loadedProfile = created == null
        ? null
        : await UserService().getUserProfile(created.uid);

    final mainShellFinder = find.byType(app.MainShell);
    final shell = mainShellFinder.evaluate().length == 1
        ? tester.widget<app.MainShell>(mainShellFinder)
        : null;

    final contributorProfileLoaded =
        refreshed != null &&
        refreshed.emailVerified &&
        signedInUser?.uid == refreshed.uid &&
        (signedInUser?.emailVerified ?? false) &&
        loadedProfile != null &&
        loadedProfile.uid == refreshed.uid &&
        loadedProfile.email == kEmail &&
        loadedProfile.fullName == kFullName &&
        loadedProfile.role == UserRoles.communityContributor &&
        shell?.userRole == UserRoles.communityContributor &&
        find.byType(app.EmailVerificationScreen).evaluate().isEmpty &&
        find.byType(app.AdminShell, skipOffstage: false).evaluate().isEmpty;

    final observed = <String, Object?>{
      'contributorRoleSaved': contributorRoleSaved,
      'contributorProfileLoaded': contributorProfileLoaded,
    };

    printOnFailure(
      'INT-004 observed=$observed\n'
      'linkUsed=${link.used}\n'
      'verifiedInBackend=${refreshed?.emailVerified}\n'
      'verifiedCurrentUser=${signedInUser?.emailVerified}\n'
      'loadedProfileRole=${loadedProfile?.role}\n'
      'shellRole=${shell?.userRole}\n'
      'mainShellFound=${mainShellFinder.evaluate().length}',
    );

    expect(
      observed['contributorRoleSaved'],
      equals(true),
      reason: 'INT-004: contributorRoleSaved does not match the real result.',
    );
    expect(
      observed['contributorProfileLoaded'],
      equals(true),
      reason: 'INT-004: contributorProfileLoaded does not match the real result.',
    );

    await unmountApp(tester);
  });
}
