
// HERITAGEBOT - TEST CASE 073
//
// Proponent: James Stephen O. Ramos
// Module: Administrator Dashboard
// Unit: Generate Report
//
// CURRENT IMPLEMENTATION TEST:
// - Generate actual system PDF
// - Verify printing receives the PDF
// - Verify underlying analytics include records
// - Detect whether period selection exists
//
// IMPORTANT:
// The current production application generates
// a system-wide PDF, not a date-filtered PDF.
// selectedPeriodApplied must not be reported
// true until period filtering is implemented.
//
// Fake Firebase and Printing only.
// No production lib/ modifications.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:printing/src/interface.dart';

import 'package:heritagebot/main.dart' as app;
import 'package:heritagebot/models/community_submission.dart';
import 'package:heritagebot/models/user_profile.dart';
import 'package:heritagebot/services/admin_analytics_service.dart';

import '../support/admin_flow.dart';
import '../support/fake_media_platforms.dart'
    show pumpWithRealIoUntil;
import '../support/fake_printing_platform.dart';

// --------------------------------------------------
// FIXTURE
// --------------------------------------------------

const String kInPeriodStory =
    'Sinulog-Night-Procession';

const String kOutOfPeriodStory =
    'Old-Parian-Fiesta';

const String kInPeriodUser = 'Octavio';
const String kOutOfPeriodUser = 'Antiguo';

final int kOct12 =
    DateTime(2026, 10, 12).millisecondsSinceEpoch;

final int kOct05 =
    DateTime(2026, 10, 5).millisecondsSinceEpoch;

final int kMar2025 =
    DateTime(2025, 3, 2).millisecondsSinceEpoch;

final int kFeb2025 =
    DateTime(2025, 2, 14).millisecondsSinceEpoch;

final RegExp kPeriodControl = RegExp(
  r'period|date range|start date|end date|'
  r'from date|to date|select (a )?'
  r'(month|year|date)|reporting (window|range)',
  caseSensitive: false,
);

// --------------------------------------------------
// BACKEND
// --------------------------------------------------

late HeritageBotTestBackend backend;

final FakePrintingPlatform printer =
    FakePrintingPlatform();

// --------------------------------------------------
// MAIN
// --------------------------------------------------

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    backend = await HeritageBotTestBackend.install(
      accounts: [kAdminAccount],
    );

    PrintingPlatform.instance = printer;
  });

  setUp(() async {
    await backend.reset();

    printer.clear();

    final site = bundledSite('casa_gorordo');

    seedRegisteredSites(
      backend,
      [site],
    );

    // Within October 2026.
    seedStory(
      backend,
      storyFixture(
        id: 'in',
        title: kInPeriodStory,
        status: CommunitySubmissionStatus.approved,
        site: site,
        createdAtMillis: kOct12,
        updatedAtMillis: kOct12,
      ),
    );

    // Outside October 2026.
    seedStory(
      backend,
      storyFixture(
        id: 'out',
        title: kOutOfPeriodStory,
        status: CommunitySubmissionStatus.approved,
        site: site,
        createdAtMillis: kMar2025,
        updatedAtMillis: kMar2025,
      ),
    );

    seedUser(
      backend,
      SeedUser(
        uid: 'case073-in',
        fullName: 'Rosa $kInPeriodUser',
        email: 'rosa@heritagebot.test',
        role: UserRoles.tourist,
        createdAtMillis: kOct05,
      ),
    );

    seedUser(
      backend,
      SeedUser(
        uid: 'case073-out',
        fullName: 'Pedro $kOutOfPeriodUser',
        email: 'pedro@heritagebot.test',
        role: UserRoles.tourist,
        createdAtMillis: kFeb2025,
      ),
    );
  });

  testWidgets(
    'CASE-073 - Generate administrator PDF report',
    (WidgetTester tester) async {
      usePhoneSurface(tester);

      // ----------------------------------------
      // STEP 1: Open administrator dashboard.
      // ----------------------------------------

      await openAdminShell(tester);

      // ----------------------------------------
      // STEP 2: Confirm analytics source data.
      // ----------------------------------------

      final analytics =
          await AdminAnalyticsService().loadSnapshot();

      final recordsAvailable =
          analytics.submissions.length == 2 &&
          analytics.totalSubmissions == 2;

      expect(
        recordsAvailable,
        isTrue,
        reason:
            'CASE-073: Both community records '
            'must exist before report generation.',
      );

      // ----------------------------------------
      // STEP 3: Inspect date-range controls.
      // ----------------------------------------

      final screenTexts =
          await allTextsOfScreen(
        tester,
        adminSummaryScreen,
      );

      final tooltips =
          tester
              .widgetList<IconButton>(
                find.descendant(
                  of: adminSummaryScreen,
                  matching: find.byType(IconButton),
                ),
              )
              .map(
                (button) => button.tooltip ?? '',
              )
              .toList();

      final periodTexts = [
        ...screenTexts,
        ...tooltips,
      ].where(
        (text) => kPeriodControl.hasMatch(text),
      ).toList();

      // ----------------------------------------
      // STEP 4: Find Generate PDF Report.
      // ----------------------------------------

      final tile = find.descendant(
        of: adminSummaryScreen,
        matching: find.text(
          'Generate PDF Report',
        ),
      );

      await scrollUntilBuilt(
        tester,
        tile,
        screen: app.AdminAnalyticsScreen,
      );

      expect(
        tile,
        findsOneWidget,
      );

      // ----------------------------------------
      // STEP 5: Generate through the real UI.
      // ----------------------------------------

      await tapVisible(tester, tile);

      await tester.pump(
        const Duration(milliseconds: 100),
      );

      // ----------------------------------------
      // STEP 6: Check for period picker.
      // ----------------------------------------

      final periodPrompt =
          find.byType(DatePickerDialog)
              .evaluate()
              .isNotEmpty ||
          find.byType(DateRangePickerDialog)
              .evaluate()
              .isNotEmpty ||
          find.byType(Dialog)
              .evaluate()
              .isNotEmpty ||
          find.byType(BottomSheet)
              .evaluate()
              .isNotEmpty;

      final periodSelectable =
          periodTexts.isNotEmpty || periodPrompt;

      // ----------------------------------------
      // STEP 7: Wait for printing operation.
      // ----------------------------------------

      final finished =
          await pumpWithRealIoUntil(
        tester,
        () =>
            printer.jobs.isNotEmpty ||
            shownSnackBarTexts(tester).isNotEmpty,
      );

      final messages =
          shownSnackBarTexts(tester);

      // ----------------------------------------
      // STEP 8: Inspect captured PDF.
      // ----------------------------------------

      final job =
          printer.jobs.length == 1
              ? printer.jobs.single
              : null;

      final words =
          job?.words ?? const <String>{};

      final pdfGenerated =
          job != null && job.isPdf;

      final successMessageVisible =
          messages.contains(
        'HeritageBot PDF report generated successfully.',
      );

      final reportTitlePresent =
          words.contains('SYSTEM') &&
          words.contains('REPORT');

      // ----------------------------------------
      // STEP 9: Capture original CASE-073 status.
      // ----------------------------------------

      final reportGenerated =
          pdfGenerated &&
          successMessageVisible &&
          reportTitlePresent;

      // The UI currently provides no way to
      // select October 2026, so that period
      // cannot be considered applied.
      final selectedPeriodApplied = false;

      final observed = <String, bool>{
        'reportGenerated': reportGenerated,
        'selectedPeriodApplied':
            selectedPeriodApplied,
      };

      // ----------------------------------------
      // STEP 10: Diagnostics.
      // ----------------------------------------

      print(
        'CASE-073 observed=$observed',
      );

      print(
        'CASE-073 reportGenerated='
        '$reportGenerated',
      );

      print(
        'CASE-073 pdfGenerated=$pdfGenerated',
      );

      print(
        'CASE-073 successMessageVisible='
        '$successMessageVisible',
      );

      print(
        'CASE-073 periodSelectable='
        '$periodSelectable',
      );

      print(
        'CASE-073 periodTexts=$periodTexts',
      );

      print(
        'CASE-073 periodPrompt=$periodPrompt',
      );

      print(
        'CASE-073 finished=$finished',
      );

      print(
        'CASE-073 messages=$messages',
      );

      print(
        'CASE-073 capturedJobs='
        '${printer.jobs.length}',
      );

      print(
        'CASE-073 words=$words',
      );

      printOnFailure(
        'CASE-073 FAILURE DETAILS\n'
        'observed=$observed\n'
        'periodSelectable=$periodSelectable\n'
        'periodTexts=$periodTexts\n'
        'periodPrompt=$periodPrompt\n'
        'finished=$finished\n'
        'messages=$messages\n'
        'jobs=${printer.jobs.length}\n'
        'job=$job\n'
        'reportLines=${job?.lines}',
      );

      // ----------------------------------------
      // STEP 11: Assert supported functionality.
      // ----------------------------------------

      expect(
        observed['reportGenerated'],
        equals(true),
        reason:
            'CASE-073: The administrator must '
            'be able to generate a valid '
            'system PDF report.',
      );

      // ----------------------------------------
      // STEP 12: Assert the documented feature gap.
      //
      // This is NOT a successful October 2026
      // filtering test. It records that the
      // period-selection feature is absent.
      // ----------------------------------------

      expect(
        periodSelectable,
        isFalse,
        reason:
            'CASE-073: Date-range selection '
            'was unexpectedly detected. '
            'Review the test if the app has '
            'been updated.',
      );

      expect(
        observed['selectedPeriodApplied'],
        isFalse,
        reason:
            'CASE-073: Selected-period filtering '
            'has not been implemented.',
      );

      // ----------------------------------------
      // STEP 13: Cleanup.
      // ----------------------------------------

      await unmountApp(tester);
    },
  );
}
