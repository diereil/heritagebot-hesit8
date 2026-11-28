// HERITAGEBOT - APP SCREENSHOT FOR CASE-091 (approved by the project owner)
//
// CASE-091's unit test checks a media-type validation function defined in
// the test file itself, not HeritageBot's upload code. The app screenshot
// shows how the real app handles media selection: the administrator's site
// editor only offers "Add Heritage Photos" (image picker) and
// "Select / Replace Heritage Video" (video picker), so an executable file
// cannot be chosen at all.

import 'package:flutter_test/flutter_test.dart';

import 'package:heritagebot/main.dart' as app;

import '../../test/heritagebot/support/admin_operations_flow.dart';

import 'support/reuse_runner.dart';

void main() => runOnDevice({'CASE-091': siteMediaPickerScene});

void siteMediaPickerScene() {
  late HeritageBotTestBackend backend;

  setUpAll(() async {
    backend = await HeritageBotTestBackend.install(accounts: [kAdminAccount]);
  });
  setUp(() async {
    await backend.reset();
    seedRegisteredSites(backend, [kMagellansCross]);
  });

  testWidgets('CASE-091 - Site media accepts only photos and videos',
      (tester) async {
    await openAdminShell(tester);
    await tester.pumpWidget(
      testAppShell(home: app.AdminHeritageSitesScreen()),
    );
    await pumpFor(tester, const Duration(milliseconds: 500));
    await openSiteEditor(tester, siteName: kMagellansCross.name);

    final addPhotos = find.descendant(
      of: siteEditorScreen,
      matching: find.text('Add Heritage Photos'),
    );
    final addVideo = find.descendant(
      of: siteEditorScreen,
      matching: find.text('Select / Replace Heritage Video'),
    );
    await scrollUntilBuilt(tester, addVideo,
        screen: app.HeritageSiteEditorScreen);
    await tester.ensureVisible(addVideo);
    await pumpFor(tester, const Duration(milliseconds: 300));

    expect(addPhotos, findsOneWidget);
    expect(addVideo, findsOneWidget);

    await unmountApp(tester);
  });
}
