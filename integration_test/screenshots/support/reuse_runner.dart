// HERITAGEBOT - UI SCREENSHOTS FROM THE EXISTING TESTS
//
// Runs existing unit/integration tests (test/heritagebot/...) unchanged on a
// phone, one group per Test Case ID. Each case is captured:
//   * just before the test closes the app (unmountApp), or
//   * the moment a result message (SnackBar) the test waits for appears.
//
// Several test files share one app process on the phone, so before each
// test the per-process state that a fresh host run would not have is reset.

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

import 'package:heritagebot/main.dart' as app;
import 'package:heritagebot/models/heritage_place.dart';

import '../../../test/heritagebot/support/heritagebot_fixtures.dart'
    show kMagellansCross;

import 'device_http.dart';
import 'screenshot_support.dart';

final Set<String> _captured = <String>{};
final Map<String, DateTime> _signalledAt = <String, DateTime>{};
String? _currentCaseId;

/// Runs each `main` of [tests] (keyed by the Test Case ID the screenshot is
/// for) on the device and captures one screenshot per test case.
void runOnDevice(Map<String, void Function()> tests) {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  HttpOverrides.global = DeviceHttpOverrides();
  appShellHook = rememberZoneFakeClient;

  // The test's final screen, just before it closes the app.
  beforeUnmountHook = (WidgetTester tester) async {
    final id = _currentCaseId;
    if (id == null) return;
    // A message capture was signalled moments ago: keep the screen up until
    // the host has taken it.
    final signalled = _signalledAt[id];
    if (signalled != null) {
      final wait = const Duration(milliseconds: 2500) -
          DateTime.now().difference(signalled);
      if (wait > Duration.zero) await pumpFor(tester, wait);
    }
    if (_captured.contains(id)) return;
    _captured.add(id);
    await snap(tester, id, settle: const Duration(seconds: 2));
  };

  // A result message (SnackBar) the test waited for: it disappears after
  // about four seconds and the test still checks it afterwards, so the host
  // is told to capture now and the test continues without pausing.
  messageShownHook = (WidgetTester tester) async {
    final id = _currentCaseId;
    if (id == null || _captured.contains(id)) return;
    _captured.add(id);
    await signalSnap(tester, id);
    _signalledAt[id] = DateTime.now();
  };

  tests.forEach((id, testMain) {
    group(id, () {
      setUp(() {
        _currentCaseId = id;
        deviceFakeClient = null;
        _rearmArrivalTracker();
        _useHostLogicalScreenSize();
        // Typing goes through the test keyboard (as on the host), so the
        // phone's real on-screen keyboard never opens and shrinks the screen.
        TestWidgetsFlutterBinding.instance.testTextInput.register();
      });
      tearDown(_restoreScreenDensity);
      testMain();
    });
  });
}

/// The host tests lay screens out on a 411 x 914 logical-pixel phone
/// surface (usePhoneSurface) with no system bars. This phone is 720 x 1600
/// physical pixels at density 2.0 (360 x 800 logical) and also reserves
/// room for the status and navigation bars, so lists show fewer items and
/// fields further down are not built. Rendering at density 1.6 (450 x 1000
/// logical) gives at least the usable area the tests were written for.
void useScreenshotLayout() => _useHostLogicalScreenSize();
void restoreScreenshotLayout() => _restoreScreenDensity();

void _useHostLogicalScreenSize() {
  final view = TestWidgetsFlutterBinding.instance.platformDispatcher.views.first
      as TestFlutterView;
  view.devicePixelRatio = view.physicalSize.width / 450;
}

void _restoreScreenDensity() {
  final view = TestWidgetsFlutterBinding.instance.platformDispatcher.views.first
      as TestFlutterView;
  view.resetDevicePixelRatio();
}

/// The app remembers which sites already announced an arrival; a new host
/// process starts empty, so do the same here (public API: a reading far away
/// from a site re-arms it).
void _rearmArrivalTracker() {
  final ids = <String>{
    ...defaultHeritagePlaces.map((s) => s.id),
    ...heritagePlaces.map((s) => s.id),
    kMagellansCross.id,
  };
  for (final id in ids) {
    app.heritageVisitTracker.observe(
      siteId: id,
      distanceMeters: 1e9,
      accuracyMeters: 5,
    );
  }
}
