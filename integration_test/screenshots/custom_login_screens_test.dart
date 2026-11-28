// HERITAGEBOT - APP SCREENSHOTS: CASE-001, CASE-002, CASE-003
//
// These unit tests check the email/password validator functions directly
// (no screen). Their app screenshots show the real login screen reacting to
// the same input. Note: the login screen itself does not call those
// validator functions; it shows Firebase's message for a malformed email
// and its own message for blank fields.

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

import 'package:heritagebot/main.dart' as app;

import 'support/reuse_runner.dart'
    show restoreScreenshotLayout, useScreenshotLayout;
import 'support/screenshot_support.dart';

const FakeAuthAccount kTourist = FakeAuthAccount(
  uid: 'shot-tourist-uid',
  email: 'tourist@heritagebot.test',
  password: 'TouristPass1!',
  displayName: 'Juan Dela Cruz',
);

late HeritageBotTestBackend backend;

/// Types [email] and [password], taps Login, and captures the message.
Future<void> loginScene(
  WidgetTester tester,
  String caseId,
  String email,
  String password,
  String expectedMessage,
) async {
  await launchRealApp(tester, until: app.LoginSignupScreen);
  await submitLogin(tester, email, password);

  await pumpUntilFound(tester, snackBarWithText(expectedMessage));
  expect(FirebaseAuth.instance.currentUser, isNull);
  expect(find.byType(app.LoginSignupScreen), findsOneWidget);

  await snap(tester, caseId,
      scrollToTop: true, settle: const Duration(milliseconds: 700));
  await unmountApp(tester);
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    backend = await installDeviceBackend(accounts: [kTourist]);
  });

  setUp(() async {
    await backend.reset();
    backend.seedTourist(kTourist);
    useScreenshotLayout(); // same layout as all other app screenshots
  });
  tearDown(restoreScreenshotLayout);

  testWidgets('CASE-001 - Invalid email format', (tester) async {
    await loginScene(tester, 'CASE-001', 'not-an-email', 'Password123',
        'The email address is badly formatted.');
  });

  testWidgets('CASE-002 - Email field left blank', (tester) async {
    await loginScene(tester, 'CASE-002', '', 'Password123',
        en('enterEmailPassword'));
  });

  testWidgets('CASE-003 - Password field left blank', (tester) async {
    await loginScene(tester, 'CASE-003', kTourist.email, '',
        en('enterEmailPassword'));
  });
}
