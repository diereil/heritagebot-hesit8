// HERITAGEBOT - EXTRA APP SCREENSHOTS FOR THE MANUSCRIPT'S USER GUIDE
//
// Screens of the real app that no Appendix D/E test case shows cleanly.
// Same in-memory fakes as the tests; captured to D:\UI-Screenshots\Guide.
//
//   GUIDE-001 Create Account        GUIDE-006 Review Notifications
//   GUIDE-002 Change Password       GUIDE-007 AI Narrative Monitor
//   GUIDE-003 My Journal            GUIDE-008 Add Historical Data
//   GUIDE-004 Add Journal Entry     GUIDE-009 In-App Navigation
//   GUIDE-005 Submit Heritage Story
//
// Test-only code. Nothing in lib/ is modified.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:heritagebot/main.dart' as app;
import 'package:heritagebot/models/heritage_place.dart';
import 'package:heritagebot/ui/screens/contributor_notifications_screen.dart';

import '../../test/heritagebot/support/admin_operations_flow.dart';
import '../../test/heritagebot/support/contributor_flow.dart';
import '../../test/heritagebot/support/fake_media_platforms.dart'
    show pumpWithRealIoUntil;
import '../../test/heritagebot/support/story_submission_flow.dart';

import 'support/reuse_runner.dart';
import 'support/screenshot_support.dart';

const FakeAuthAccount kGuideTourist = FakeAuthAccount(
  uid: 'guide-tourist-uid',
  email: 'andrea.villanueva@heritagebot.test',
  password: 'Heritage#2026',
  displayName: 'Andrea Villanueva',
);

const FakeAuthAccount kGuideContributor = FakeAuthAccount(
  uid: 'guide-contributor-uid',
  email: 'maria.santos@heritagebot.test',
  password: 'Heritage#2026',
  displayName: 'Maria Santos',
);

HeritagePlace get fortSanPedro => bundledSite('fort_san_pedro');

void main() => runOnDevice({
      'GUIDE-001': createAccountScene,
      'GUIDE-002': changePasswordScene,
      'GUIDE-003': myJournalScene,
      'GUIDE-004': addJournalScene,
      'GUIDE-005': submitStoryScene,
      'GUIDE-006': notificationsScene,
      'GUIDE-007': narrativeMonitorScene,
      'GUIDE-008': addHistoricalDataScene,
      'GUIDE-009': inAppNavigationScene,
    });

Future<void> _push(WidgetTester tester, Widget screen) async {
  final navigator = tester.state<NavigatorState>(find.byType(Navigator).first);
  navigator.push(MaterialPageRoute<void>(builder: (_) => screen));
  await pumpFor(tester, const Duration(milliseconds: 600));
}

// ---------------------------------------------------------------------------
void createAccountScene() {
  late HeritageBotTestBackend backend;
  setUpAll(() async => backend = await HeritageBotTestBackend.install());
  setUp(() => backend.reset());

  testWidgets('GUIDE-001 - Create Account', (tester) async {
    await launchAuthGate(tester, until: app.LoginSignupScreen);
    await tapVisible(tester, find.text(en('noAccount')));
    final fields = fieldsOf(app.LoginSignupScreen);
    await tester.enterText(fields.at(0), 'Andrea Villanueva');
    await tester.enterText(fields.at(1), 'andrea.villanueva@gmail.com');
    await tester.enterText(fields.at(2), 'Heritage#2026');
    await tester.enterText(fields.at(3), 'Heritage#2026');
    await tester.pump();
    await snap(tester, 'GUIDE-001', scrollToTop: true);
    await unmountApp(tester);
  });
}

// ---------------------------------------------------------------------------
void changePasswordScene() {
  late HeritageBotTestBackend backend;
  setUpAll(() async =>
      backend = await HeritageBotTestBackend.install(accounts: [kGuideTourist]));
  setUp(() async {
    await backend.reset();
    backend.seedTourist(kGuideTourist);
  });

  testWidgets('GUIDE-002 - Change Password', (tester) async {
    await signInBeforeLaunch(kGuideTourist);
    await launchAuthGate(tester, until: app.MainShell);
    await openProfileTab(tester);
    await tapVisible(tester, find.text(en('changePassword')));
    await pumpUntilFound(tester, find.byType(app.ChangePasswordScreen));
    final fields = fieldsOf(app.ChangePasswordScreen);
    await tester.enterText(fields.at(0), kGuideTourist.password);
    await tester.enterText(fields.at(1), 'NewHeritage#2026');
    await tester.enterText(fields.at(2), 'NewHeritage#2026');
    await tester.pump();
    await snap(tester, 'GUIDE-002');
    await unmountApp(tester);
  });
}

// ---------------------------------------------------------------------------
void _seedJournal(HeritageBotTestBackend backend) {
  final entries = [
    (
      'journal-1',
      bundledSite('fort_san_pedro'),
      'We walked along the old fort walls at sunset. The guide told us the '
          'cannons once protected Cebu harbour from raiders.',
      1767600000000,
    ),
    (
      'journal-2',
      kMagellansCross,
      'Lit a candle at Magellan\'s Cross with my family. The painted ceiling '
          'inside the chapel shows the planting of the cross in 1521.',
      1767513600000,
    ),
  ];
  for (final (id, site, letter, millis) in entries) {
    backend.firestore.seedDocument(
      'users/${kGuideTourist.uid}/journal_entries/$id',
      <String, dynamic>{
        'id': id,
        'userId': kGuideTourist.uid,
        'placeId': site.id,
        'placeName': site.name,
        'letter': letter,
        'imagePaths': <String>[],
        'videoPaths': <String>[],
        'createdAt': DateTime.fromMillisecondsSinceEpoch(millis).toIso8601String(),
        'createdAtMillis': millis,
      },
    );
  }
}

void myJournalScene() {
  late HeritageBotTestBackend backend;
  setUpAll(() async =>
      backend = await HeritageBotTestBackend.install(accounts: [kGuideTourist]));
  setUp(() async {
    await backend.reset();
    backend.seedTourist(kGuideTourist);
    _seedJournal(backend);
  });

  testWidgets('GUIDE-003 - My Journal', (tester) async {
    await signInBeforeLaunch(kGuideTourist);
    await launchAuthGate(tester, until: app.MainShell);
    await tapNavDestination(tester, en('myJournal'));
    await pumpUntilFound(tester, find.byType(app.MyJournalScreen));
    await pumpUntilFound(tester, find.textContaining('Fort San Pedro'));
    await snap(tester, 'GUIDE-003');
    await unmountApp(tester);
  });
}

void addJournalScene() {
  late HeritageBotTestBackend backend;
  setUpAll(() async =>
      backend = await HeritageBotTestBackend.install(accounts: [kGuideTourist]));
  setUp(() async {
    await backend.reset();
    backend.seedTourist(kGuideTourist);
  });

  testWidgets('GUIDE-004 - Add Journal Entry', (tester) async {
    await signInBeforeLaunch(kGuideTourist);
    await launchAuthGate(tester, until: app.MainShell);
    await tapNavDestination(tester, en('myJournal'));
    await pumpUntilFound(tester, find.byType(app.MyJournalScreen));
    await _push(tester, app.AddJournalScreen(place: fortSanPedro));
    await pumpUntilFound(tester, find.byType(app.AddJournalScreen));
    await tester.enterText(
      fieldsOf(app.AddJournalScreen).first,
      'Our first visit to Fort San Pedro. We saw the old cannons facing the '
      'sea and learned how the fort protected the port of Cebu.',
    );
    await tester.pump();
    await snap(tester, 'GUIDE-004', scrollToTop: true);
    await unmountApp(tester);
  });
}

// ---------------------------------------------------------------------------
void submitStoryScene() {
  late HeritageBotTestBackend backend;
  setUpAll(() async => backend =
      await HeritageBotTestBackend.install(accounts: [kGuideContributor]));
  setUp(() async {
    await backend.reset();
    seedContributor(backend, kGuideContributor);
    seedRegisteredSites(backend, [fortSanPedro, kMagellansCross]);
  });

  testWidgets('GUIDE-005 - Submit Heritage Story', (tester) async {
    await signInBeforeLaunch(kGuideContributor);
    await openSubmitStoryScreen(tester);
    await chooseHeritagePlace(tester,
        screen: app.SubmitCommunityStoryScreen, placeName: fortSanPedro.name);
    final fields = fieldsOf(app.SubmitCommunityStoryScreen);
    await tester.enterText(fields.at(0), 'The Bell Ringers of the Old Fort');
    await tester.enterText(
      fields.at(1),
      'When I was a child, my grandfather worked near Fort San Pedro and told '
      'us how families gathered by the walls during fiestas to watch the '
      'boats arrive in the harbour.',
    );
    await tester.pump();
    await snap(tester, 'GUIDE-005', scrollToTop: true);
    await unmountApp(tester);
  });
}

// ---------------------------------------------------------------------------
void notificationsScene() {
  late HeritageBotTestBackend backend;
  setUpAll(() async => backend =
      await HeritageBotTestBackend.install(accounts: [kGuideContributor]));
  setUp(() async {
    await backend.reset();
    seedContributor(backend, kGuideContributor);
    final items = [
      ('n1', 'The Bells of the Old Parian Church', 'approved',
          'Approved by Administrator. Thank you for sharing.', 1767600000000, false),
      ('n2', 'A Rumour About a Hidden Tunnel', 'rejected',
          'Please add a credible reference and the year of the event.', 1767513600000, false),
      ('n3', 'Fiesta Memories at Fort San Pedro', 'approved',
          'Approved by Administrator.', 1767427200000, true),
    ];
    for (final (id, title, status, feedback, millis, read) in items) {
      backend.firestore.seedDocument(
        'contributor_notifications/${kGuideContributor.uid}/items/$id',
        <String, dynamic>{
          'submissionId': 'story-$id',
          'storyTitle': title,
          'status': status,
          'adminFeedback': feedback,
          'createdAtMillis': millis,
          'isRead': read,
          'readAtMillis': read ? millis + 1000 : 0,
        },
      );
    }
  });

  testWidgets('GUIDE-006 - Review Notifications', (tester) async {
    await signInBeforeLaunch(kGuideContributor);
    await launchAuthGate(tester, until: app.MainShell);
    await _push(tester, const ContributorNotificationsScreen());
    await pumpUntilFound(tester, find.textContaining('Hidden Tunnel'));
    await snap(tester, 'GUIDE-006');
    await unmountApp(tester);
  });
}

// ---------------------------------------------------------------------------
void narrativeMonitorScene() {
  late HeritageBotTestBackend backend;
  setUpAll(() async =>
      backend = await HeritageBotTestBackend.install(accounts: [kAdminAccount]));
  setUp(() async {
    await backend.reset();
    seedRegisteredSites(backend, [fortSanPedro, kMagellansCross]);
    final records = [
      ('ai-1', fortSanPedro, 'verified', 1767600000000,
          'Welcome to Fort San Pedro, the oldest triangular bastion fort in the '
              'Philippines, built to defend Cebu against raiders.'),
      ('ai-2', kMagellansCross, 'pending_review', 1767513600000,
          "Welcome to Magellan's Cross, planted by the expedition of Ferdinand "
              'Magellan when it arrived in Cebu in 1521.'),
      ('ai-3', fortSanPedro, 'needs_review', 1767427200000,
          'Fort San Pedro served as a military defence structure during the '
              'Spanish colonial period.'),
    ];
    for (final (id, site, status, millis, text) in records) {
      backend.firestore.seedDocument('ai_narratives/$id', <String, dynamic>{
        'userId': 'guide-tourist-uid',
        'siteId': site.id,
        'siteName': site.name,
        'narrative': text,
        'languageCode': 'en',
        'modelName': app.geminiModel,
        'retrievalMode': 'knowledge_base',
        'retrievedContentIds': <String>['hc-${site.id}'],
        'retrievedSourceTitles': <String>['Verified Historical Record of ${site.name}'],
        'distanceMeters': 12.0,
        'reviewStatus': status,
        'adminReviewNote': '',
        'createdAtMillis': millis,
        'reviewedAtMillis': status == 'pending_review' ? 0 : millis + 1000,
      });
    }
  });

  testWidgets('GUIDE-007 - AI Narrative Monitor', (tester) async {
    await signInBeforeLaunch(kAdminAccount);
    await openAdminShell(tester);
    await openSettingsTab(tester);
    await waitForSettings(tester);
    await tapVisible(tester, find.text('Monitor AI Narratives'));
    await pumpUntilFound(tester, find.byType(app.AdminNarrativeMonitorScreen));
    await pumpUntilFound(tester, find.textContaining('Fort San Pedro'));
    await snap(tester, 'GUIDE-007');
    await unmountApp(tester);
  });
}

// ---------------------------------------------------------------------------
void addHistoricalDataScene() {
  late HeritageBotTestBackend backend;
  setUpAll(() async =>
      backend = await HeritageBotTestBackend.install(accounts: [kAdminAccount]));
  setUp(() async {
    await backend.reset();
    seedRegisteredSites(backend, [fortSanPedro, kMagellansCross]);
  });

  testWidgets('GUIDE-008 - Add Historical Data', (tester) async {
    await signInBeforeLaunch(kAdminAccount);
    await openAdminShell(tester);
    await openKnowledgeBaseTab(tester);
    await waitForKnowledgeBase(tester);
    await openAddHistoricalData(tester);
    await chooseHistoricalSite(tester, fortSanPedro.name);
    await enterHistoricalField(
        tester, 'Historical Data Title', 'Construction of Fort San Pedro');
    await enterHistoricalField(
      tester,
      'Verified Historical Content',
      'Fort San Pedro was first built of wood in 1565 under Miguel Lopez de '
          'Legazpi and later rebuilt in stone. It is the smallest and oldest '
          'triangular bastion fort in the Philippines.',
    );
    await enterHistoricalField(
        tester, 'Source / Reference', 'NHCP Philippine Historic Sites');
    await enterHistoricalField(
        tester, 'Source URL', 'https://philhistoricsites.nhcp.gov.ph/');
    FocusManager.instance.primaryFocus?.unfocus();
    await snap(tester, 'GUIDE-008', scrollToTop: true);
    await unmountApp(tester);
  });
}

// ---------------------------------------------------------------------------
void inAppNavigationScene() {
  late HeritageBotTestBackend backend;
  setUpAll(() async =>
      backend = await HeritageBotTestBackend.install(accounts: [kGuideTourist]));
  setUp(() async {
    await backend.reset();
    backend.seedTourist(kGuideTourist);
    seedRegisteredSites(backend, [fortSanPedro, kMagellansCross]);
    // The tourist stands at Magellan's Cross, about 500 m from the fort.
    placeTouristAt(backend, lat: 10.29353, lng: 123.90187);
  });

  testWidgets('GUIDE-009 - In-App Navigation', (tester) async {
    await signInBeforeLaunch(kGuideTourist);
    await launchAuthGate(tester, until: app.MainShell);
    await openSiteDetailFromSearch(
        tester, query: 'Fort San', siteName: fortSanPedro.name);
    await tapVisible(tester, find.text('Navigate'));
    await pumpUntilFound(tester, find.byType(app.InAppNavigationScreen));
    // The walking route comes from the real routing service and the map
    // tiles from OpenStreetMap, so give the phone's network time.
    await pumpWithRealIoUntil(
      tester,
      () => find.text('Current Direction').evaluate().isNotEmpty ||
          find.text('Route Could Not Be Loaded').evaluate().isNotEmpty,
      maxRounds: 600,
    );
    await tester.runAsync(() => Future<void>.delayed(const Duration(seconds: 5)));
    await pumpFor(tester, const Duration(milliseconds: 500));
    await snap(tester, 'GUIDE-009');
    await unmountApp(tester);
  });
}
