// HERITAGEBOT - UI SCREENSHOT SUPPORT (Appendix D / Appendix E figures)
//
// Runs the REAL HeritageBot widgets on an Android device or emulator, using
// the same in-memory fakes as the unit/integration tests
// (test/heritagebot/support/). When a test case's expected state is on
// screen, snap() prints a marker line; tool/screenshots/capture_screenshots.py
// sees it and takes a real phone screenshot with `adb exec-out screencap`.
//
// Test-only code. Nothing in lib/ is modified.

// ignore_for_file: avoid_print, depend_on_referenced_packages

import 'package:firebase_auth_platform_interface/firebase_auth_platform_interface.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:heritagebot/main.dart' as app;
import 'package:heritagebot/ui/theme/heritagebot_theme.dart';

import '../../../test/heritagebot/support/heritagebot_test_harness.dart';

export '../../../test/heritagebot/support/heritagebot_test_harness.dart';

/// Same MaterialApp configuration as the production HeritageBotApp
/// (title, theme, no debug banner), without the splash animation.
Widget heritageBotAppUnderTest({Widget home = const app.AuthGate()}) =>
    MaterialApp(
      title: 'HeritageBot',
      debugShowCheckedModeBanner: false,
      theme: HeritageBotTheme.light,
      home: home,
    );

/// Opens the real app entry point (AuthGate) and waits for [until].
Future<void> launchRealApp(WidgetTester tester, {required Type until}) async {
  await tester.pumpWidget(heritageBotAppUnderTest());
  await pumpUntilFound(tester, find.byType(until), maxPumps: 300);
}

/// Lets the screen settle, then asks the host script to capture it as
/// D:\UI-Screenshots\<Unit|Integration>\<caseId>.png and holds the screen
/// still while the capture is taken.
///
/// [scrollToTop] scrolls every vertical list on screen back to its start
/// first (e.g. the login form scrolls down when Login is tapped, which would
/// cut off the logo and title).
Future<void> snap(
  WidgetTester tester,
  String caseId, {
  Duration settle = const Duration(milliseconds: 1200),
  bool scrollToTop = false,
}) async {
  FocusManager.instance.primaryFocus?.unfocus();
  if (scrollToTop) {
    for (final state in tester.stateList<ScrollableState>(
      find.byType(Scrollable),
    )) {
      final position = state.position;
      if (position.axis == Axis.vertical &&
          position.pixels != position.minScrollExtent) {
        position.jumpTo(position.minScrollExtent);
      }
    }
    await tester.pump();
  }
  await pumpFor(tester, settle);
  final folder = caseId.startsWith('INT-')
      ? 'Integration'
      : (caseId.startsWith('GUIDE-') ? 'Guide' : 'Unit');
  print('HB_SNAP::$folder::$caseId');
  await tester.runAsync(
    () => Future<void>.delayed(const Duration(seconds: 4)),
  );
}

/// Like [snap], but does not hold the screen: lets the message finish
/// sliding in, asks the host to capture, and returns at once (the host's
/// capture takes under a second; the message stays about four seconds).
Future<void> signalSnap(WidgetTester tester, String caseId) async {
  FocusManager.instance.primaryFocus?.unfocus(); // hide the phone keyboard
  await pumpFor(tester, const Duration(milliseconds: 400));
  final folder = caseId.startsWith('INT-')
      ? 'Integration'
      : (caseId.startsWith('GUIDE-') ? 'Guide' : 'Unit');
  print('HB_SNAP::$folder::$caseId');
}

/// Shared fake auth, but answering a malformed e-mail the way the real
/// Firebase Authentication service does (code 'invalid-email'), so the
/// screenshot shows the message a real user would see.
class DeviceRealisticFakeAuth extends FakeFirebaseAuthPlatform {
  DeviceRealisticFakeAuth({super.accounts}) : super.fresh();

  static final RegExp _emailShape = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

  @override
  Future<UserCredentialPlatform> signInWithEmailAndPassword(
    String email,
    String password,
  ) {
    if (!_emailShape.hasMatch(email.trim())) {
      signInCalls.add(FakeSignInCall(email, password));
      throw FirebaseAuthException(
        code: 'invalid-email',
        message: 'The email address is badly formatted.',
      );
    }
    return super.signInWithEmailAndPassword(email, password);
  }
}

/// Installs the shared fake backend and swaps in [DeviceRealisticFakeAuth].
Future<HeritageBotTestBackend> installDeviceBackend({
  List<FakeAuthAccount> accounts = const [],
}) async {
  final backend = await HeritageBotTestBackend.install(accounts: accounts);
  FirebaseAuthPlatform.instance = DeviceRealisticFakeAuth(accounts: accounts);
  return backend;
}

/// Finds the real Login button on LoginSignupScreen.
Finder get loginButton => find.ancestor(
      of: find.byIcon(Icons.login_rounded),
      matching: find.byType(ElevatedButton),
    );

/// Types [email] and [password] into the real login form and taps Login.
Future<void> submitLogin(
  WidgetTester tester,
  String email,
  String password,
) async {
  final fields = fieldsOf(app.LoginSignupScreen);
  await tester.enterText(fields.at(0), email);
  await tester.enterText(fields.at(1), password);
  await tester.pump();
  await tapVisible(tester, loginButton);
}
