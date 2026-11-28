// HERITAGEBOT - APP SCREENSHOTS FOR TEST CASES WITHOUT A SCREEN OF THEIR OWN
// (runs with the dummy Gemini/Cloudinary settings, like their host tests)
//
// These test cases check a service directly (no screen), so their Appendix
// D/E app screenshot comes from a short scene on the real app showing that
// result (mapping approved by the project owner):
//
//   * CASE-107, INT-012 <- CASE-103 scenario (verified source added and
//                          embedded in the AI Knowledge Base)
//   * INT-036          <- CASE-105 scenario (record edited, embedding refreshed)
//   * INT-022          <- CASE-052 scenario (photo attached to a story)
//   * CASE-109, CASE-110, INT-011, INT-013, INT-014 <- CASE-032 scenario
//                          (narrative grounded on the retrieved, approved
//                          source and cited as [H1], with its reference)
//   * CASE-108, CASE-111: scenes written below.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;

import 'package:heritagebot/main.dart' as app;

import '../../test/heritagebot/support/admin_operations_flow.dart';
import '../../test/heritagebot/support/fake_gemini_api.dart';
import '../../test/heritagebot/unit/case_032_test.dart' as case_032;
import '../../test/heritagebot/unit/case_052_test.dart' as case_052;
import '../../test/heritagebot/unit/case_103_test.dart' as case_103;
import '../../test/heritagebot/unit/case_105_test.dart' as case_105;

import 'support/reuse_runner.dart';

void main() => runOnDevice({
      'CASE-107': case_103.main,
      'INT-012': case_103.main,
      'INT-036': case_105.main,
      'INT-022': case_052.main,
      'CASE-109': case_032.main,
      'INT-013': case_032.main,
      'INT-014': case_032.main,
      'CASE-110': case_032.main,
      'INT-011': case_032.main,
      'CASE-108': emptyChunkScene,
      'CASE-111': noEvidenceScene,
    });

// ---------------------------------------------------------------------------
// CASE-108: the administrator saves historical data with an empty text
// chunk; it is rejected and no embedding is created.
// ---------------------------------------------------------------------------

void emptyChunkScene() {
  late HeritageBotTestBackend backend;
  final gemini = FakeGeminiApi();

  setUpAll(() async {
    backend = await HeritageBotTestBackend.install(accounts: [kAdminAccount]);
  });
  setUp(() async {
    await backend.reset();
    gemini.clear();
    seedRegisteredSites(backend, [kMagellansCross]);
  });

  testWidgets('CASE-108 - Empty text chunk is rejected', (tester) async {
    await http.runWithClient(() async {
      await openAdminShell(tester);
      await openKnowledgeBaseTab(tester);
      await openAddHistoricalData(tester);

      await chooseHistoricalSite(tester, kMagellansCross.name);
      await enterHistoricalField(
          tester, 'Historical Data Title', 'Planting of the Cross');
      // 'Verified Historical Content' is left empty on purpose.
      await enterHistoricalField(
          tester, 'Source / Reference', 'Antonio Pigafetta, First Voyage');
      await enterHistoricalField(
          tester, 'Source URL', 'https://www.loc.gov/item/2021666208/');
      FocusManager.instance.primaryFocus?.unfocus();

      final closed = await saveHistoricalEditor(tester);
      expect(closed, isFalse, reason: 'The empty chunk must be rejected.');
      expect(storedHistorical(backend), isEmpty);
      expect(gemini.embedRequests, isEmpty,
          reason: 'No embedding may be created for an empty chunk.');

      // Rejection message on the editor (captured as soon as it shows).
      await pumpUntilFound(tester, find.byType(SnackBar));
      noteAdminShellHeroDefect(tester);
      await unmountApp(tester);
      // Known app defect D1 (duplicate FAB hero tag) can also surface while
      // the admin screens close; recorded the same way as the host tests do.
      noteAdminShellHeroDefect(tester);
    }, gemini.client);
  });
}

// ---------------------------------------------------------------------------
// CASE-111: no approved, source-linked evidence exists for the site, so no
// narrative is generated and the tourist sees a safe explanation.
// ---------------------------------------------------------------------------

const FakeAuthAccount kTourist = FakeAuthAccount(
  uid: 'shot111-tourist-uid',
  email: 'tourist111@heritagebot.test',
  password: 'Tourist111Pass!',
  displayName: 'Liza Tan',
);

void noEvidenceScene() {
  late HeritageBotTestBackend backend;
  final gemini = FakeGeminiApi();

  setUpAll(() async {
    backend = await HeritageBotTestBackend.install(accounts: [kTourist]);
  });
  setUp(() async {
    await backend.reset();
    gemini.clear();
    backend.seedTourist(kTourist);
    seedRegisteredSites(backend, [kMagellansCross]);
    // Only an UNAPPROVED record exists for this site: not usable evidence.
    seedHistorical(
      backend,
      historicalRecord(
        id: 'shot111-unapproved',
        site: kMagellansCross,
        title: 'Unverified Claim',
        content: 'An unverified story about hidden gold under the cross.',
        sourceTitle: 'Anonymous blog',
        isApproved: false,
      ),
    );
    placeTouristAt(backend, lat: kMagellansCross.lat, lng: kMagellansCross.lng);
  });

  testWidgets('CASE-111 - No matching historical evidence', (tester) async {
    await http.runWithClient(() async {
      await signInBeforeLaunch(kTourist);
      await launchAuthGate(tester, until: app.MainShell);
      await openGeolocationTab(tester);
      await waitForNarrativePanel(tester);

      await pumpUntilFound(
        tester,
        find.textContaining(
            'No approved, source-linked historical records were retrieved'),
      );
      expect(gemini.generatePrompts, isEmpty,
          reason: 'No narrative may be generated without evidence.');

      await unmountApp(tester);
    }, gemini.client);
  });
}
