
// HERITAGEBOT - INTEGRATION TEST INT-001
// Proponent: Reil Esdrelon
// Module: Authentication + Tourist Home
// Expected: Tourist home loads for authenticated tourist
//
// Host-VM Flutter widget test.
// Real AuthGate, MainShell, and HomeScreen.
// Firebase is mocked. No production changes.

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:heritagebot/main.dart' as app;
import 'package:heritagebot/models/user_profile.dart';

import '../support/admin_operations_flow.dart';

const FakeAuthAccount kInt001Tourist = FakeAuthAccount(
  uid: 'int001-tourist-uid',
  email: 'int001.tourist@heritagebot.test',
  password: 'Int001TouristPass!',
  displayName: 'INT-001 Tourist',
);

late HeritageBotTestBackend backend;

void main() {
  setUpAll(() async {
    backend = await HeritageBotTestBackend.install(
      accounts: [kInt001Tourist],
    );
  });

  setUp(() async {
    await backend.reset();
    backend.seedTourist(kInt001Tourist);
  });

  testWidgets(
    'INT-001 - Verify tourist login',
    (WidgetTester tester) async {
      usePhoneSurface(tester);

      // STEP 1: Authenticate using fake Firebase.
      await signInBeforeLaunch(kInt001Tourist);

      final signedInUser =
          FirebaseAuth.instance.currentUser;

      final authenticated =
          signedInUser != null &&
          signedInUser.uid == kInt001Tourist.uid &&
          signedInUser.email == kInt001Tourist.email &&
          signedInUser.emailVerified;

      // STEP 2: Launch the real HeritageBot AuthGate.
      await launchAuthGate(
        tester,
        until: app.MainShell,
      );

      await pumpFor(
        tester,
        const Duration(milliseconds: 500),
      );

      // STEP 3: Check the actual tourist shell.
      final mainShellFinder = find.byType(app.MainShell);

      final mainShellPresent =
          mainShellFinder.evaluate().length == 1;

      final shellRole = mainShellPresent
          ? tester
              .widget<app.MainShell>(mainShellFinder)
              .userRole
          : null;

      // STEP 4: Verify the stored account role.
      final storedRole = storedUsers(backend)[
          'users/${kInt001Tourist.uid}']?['role'];

      // STEP 5: Verify tourist HomeScreen loaded.
      final touristHomeVisible =
          find.byType(app.HomeScreen)
              .evaluate()
              .isNotEmpty;

      // STEP 6: Verify admin shell is inaccessible.
      final adminShellVisible = find
          .byType(
            app.AdminShell,
            skipOffstage: false,
          )
          .evaluate()
          .isNotEmpty;

      // STEP 7: Evaluate actual results.
      final touristHomeLoaded =
          mainShellPresent &&
          touristHomeVisible &&
          shellRole == UserRoles.tourist &&
          storedRole == UserRoles.tourist &&
          !adminShellVisible;

      final observed = <String, Object?>{
        'authenticated': authenticated,
        'touristHomeLoaded': touristHomeLoaded,
      };

      // STEP 8: Diagnostics.
      printOnFailure(
        'INT-001 observed: $observed\n'
        'signedInUid=${signedInUser?.uid}\n'
        'emailVerified=${signedInUser?.emailVerified}\n'
        'shellRole=$shellRole\n'
        'storedRole=$storedRole\n'
        'mainShellPresent=$mainShellPresent\n'
        'touristHomeVisible=$touristHomeVisible\n'
        'adminShellVisible=$adminShellVisible',
      );

      // STEP 9: Expected results.
      expect(
        observed['authenticated'],
        equals(true),
        reason:
            'INT-001: Verified tourist must '
            'be authenticated.',
      );

      expect(
        observed['touristHomeLoaded'],
        equals(true),
        reason:
            'INT-001: AuthGate must show '
            'the tourist home.',
      );

      // STEP 10: Cleanup.
      await unmountApp(tester);
    },
  );
}
