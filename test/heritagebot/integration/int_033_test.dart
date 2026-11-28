
// HERITAGEBOT - INTEGRATION TEST INT-033
//
// Proponent: James Stephen O. Ramos
// Module: User Profile + Protected Screens
// Description: End authenticated session
//
// Expected:
// 1. sessionEnded = true
// 2. protectedScreensRequireLogin = true
//
// Real ProfileScreen, Firebase Authentication,
// AuthService, and AuthGate.
// Fake Firebase only.
// No production lib/ changes.

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:heritagebot/main.dart' as app;

import '../support/admin_operations_flow.dart';

const tourist = FakeAuthAccount(
  uid: 'int033-tourist',
  email: 'int033@heritagebot.test',
  password: 'Int033TestPass!',
  displayName: 'INT033 Tourist',
  emailVerified: true,
);

late HeritageBotTestBackend backend;

void main() {
  setUpAll(() async {
    backend = await HeritageBotTestBackend.install(
      accounts: [tourist],
    );
  });

  setUp(() async {
    await backend.reset();

    backend.seedTourist(tourist);
  });

  testWidgets(
    'INT-033 - End authenticated session',
    (WidgetTester tester) async {
      usePhoneSurface(tester);

      // STEP 1: Authenticate tourist.
      await signInBeforeLaunch(tourist);

      expect(
        FirebaseAuth.instance.currentUser?.uid,
        tourist.uid,
      );

      // STEP 2: Open the real ProfileScreen.
      await tester.pumpWidget(
        testAppShell(
          home: app.ProfileScreen(),
        ),
      );

      await tester.pump();

      // STEP 3: Find logout button.
      final logoutButton = find.byIcon(
        Icons.logout_rounded,
      );

      expect(
        logoutButton,
        findsOneWidget,
        reason:
            'INT-033: Profile must show logout.',
      );

      // STEP 4: Tap logout.
      await tester.ensureVisible(logoutButton);

      await tester.tap(logoutButton);

      await tester.pump();

      await tester.pump(
        const Duration(milliseconds: 300),
      );

      // STEP 5: Verify session ended.
      final sessionEnded =
          FirebaseAuth.instance.currentUser == null;

      expect(
        sessionEnded,
        isTrue,
        reason:
            'INT-033: Firebase session must '
            'end after logout.',
      );

      // STEP 6: Restart the real AuthGate.
      await unmountApp(tester);

      await launchAuthGate(
        tester,
        until: app.LoginSignupScreen,
      );

      await tester.pump();

      // STEP 7: Verify protected pages
      // are inaccessible.
      final protectedScreensRequireLogin =
          find
              .byType(app.LoginSignupScreen)
              .evaluate()
              .isNotEmpty &&
          find
              .byType(
                app.MainShell,
                skipOffstage: false,
              )
              .evaluate()
              .isEmpty &&
          find
              .byType(
                app.AdminShell,
                skipOffstage: false,
              )
              .evaluate()
              .isEmpty;

      // STEP 8: Observed results.
      final observed = <String, bool>{
        'sessionEnded': sessionEnded,
        'protectedScreensRequireLogin':
            protectedScreensRequireLogin,
      };

      printOnFailure('INT-033 observed=$observed');

      // STEP 9: Assertions.
      expect(
        observed['sessionEnded'],
        equals(true),
        reason:
            'INT-033: Authenticated session '
            'must be terminated.',
      );

      expect(
        observed['protectedScreensRequireLogin'],
        equals(true),
        reason:
            'INT-033: Protected screens must '
            'require reauthentication.',
      );

      await unmountApp(tester);
    },
  );
}
