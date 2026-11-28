
 // HERITAGEBOT - TEST CASE 074
 //
 // Proponent: James Stephen O. Ramos
 // Module: Administrator Dashboard
 // Unit: Generate Report
 //
 // Description:
 // Generate a report when there are no records yet.
 //
 // Expected:
 // 1. noDataMessageVisible = true
 // 2. reportErrorFree = true
 //
 // TEST TYPE:
 // Flutter widget test (host VM).
 //
 // REAL CODE UNDER TEST:
 // Administrator Dashboard
 // -> AdminAnalyticsScreen
 // -> Generate PDF Report
 //
 // TEST SCENARIO:
 // The administrator generates a report while
 // the application database contains no
 // heritage sites, community submissions,
 // or generated AI narrative records.
 //
 // IMPORTANT:
 // The report feature does not have filtering
 // options. This test verifies empty database
 // reporting, not filtered report generation.
 //
 // Production lib/ remains unchanged.
 // Firebase and Printing are mocked.
 //
 // PDF headings such as "Official" and
 // "Testing" do not mean heritage-site
 // records actually exist.
 
 // ignore_for_file: implementation_imports
 
 import 'package:flutter_test/flutter_test.dart';
 import 'package:printing/src/interface.dart';
 
 import 'package:heritagebot/main.dart' as app;
 
 import '../support/admin_flow.dart';
 import '../support/fake_media_platforms.dart'
     show pumpWithRealIoUntil;
 import '../support/fake_printing_platform.dart';
 
 // --------------------------------------------------
 // EXPECTED EMPTY-DATA MESSAGES
 // --------------------------------------------------
 
 const String kNoViews =
     'No site-view activity has been recorded yet.';
 
 const String kNoBookmarks =
     'No heritage-site bookmarks are available yet.';
 
 // --------------------------------------------------
 // TEST BACKEND
 // --------------------------------------------------
 
 late HeritageBotTestBackend backend;
 
 final FakePrintingPlatform printer =
     FakePrintingPlatform();
 
 // --------------------------------------------------
 // MAIN TEST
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
     // Reset fake Firebase database.
     await backend.reset();
 
     // Clear previous fake printing jobs.
     printer.clear();
   });
 
   testWidgets(
     'CASE-074 - Generate a report when '
     'there are no records yet',
     (WidgetTester tester) async {
       usePhoneSurface(tester);
 
       // --------------------------------------------
       // STEP 1: OPEN ADMINISTRATOR DASHBOARD
       // --------------------------------------------
 
       await openAdminShell(tester);
 
       // --------------------------------------------
       // STEP 2: READ ACTUAL DASHBOARD SUMMARY
       // --------------------------------------------
 
       final view = await readAdminSummary(tester);
 
       final summaryTexts =
           view.sections.values.expand(
         (texts) => texts,
       ).toList();
 
       // --------------------------------------------
       // STEP 3: CHECK EMPTY-DATA MESSAGES
       // --------------------------------------------
 
       final noDataMessages = summaryTexts
           .where(
             (text) =>
                 text == kNoViews ||
                 text == kNoBookmarks,
           )
           .toSet();
 
       final emptyMessagesDisplayed =
           noDataMessages.contains(kNoViews) &&
           noDataMessages.contains(kNoBookmarks);
 
       // --------------------------------------------
       // STEP 4: VERIFY ZERO DATABASE COUNTS
       // --------------------------------------------
 
       final emptyOnScreen =
           view.metricValue(
                 'Total Heritage Sites',
               ) ==
               '0' &&
           view.metricValue(
                 'Community Submissions',
               ) ==
               '0' &&
           view.metricValue(
                 'Generated AI Narratives',
               ) ==
               '0';
 
       // --------------------------------------------
       // STEP 5: LOCATE GENERATE PDF BUTTON
       // --------------------------------------------
 
       final reportButton = find.descendant(
         of: adminSummaryScreen,
         matching: find.text(
           'Generate PDF Report',
         ),
       );
 
       await scrollUntilBuilt(
         tester,
         reportButton,
         screen: app.AdminAnalyticsScreen,
       );
 
       // --------------------------------------------
       // STEP 6: GENERATE ACTUAL PDF REPORT
       // --------------------------------------------
 
       await tapVisible(
         tester,
         reportButton,
       );
 
       final finished = await pumpWithRealIoUntil(
         tester,
         () => shownSnackBarTexts(
           tester,
         ).isNotEmpty,
       );
 
       // --------------------------------------------
       // STEP 7: READ RESULT MESSAGE
       // --------------------------------------------
 
       final messages =
           shownSnackBarTexts(tester);
 
       final exception =
           tester.takeException();
 
       // --------------------------------------------
       // STEP 8: INSPECT GENERATED PDF
       // --------------------------------------------
 
       final job = printer.jobs.length == 1
           ? printer.jobs.single
           : null;
 
       final words = job?.words ??
           const <String>{};
 
       // A PDF with zero database records can
       // still contain headings, summary tables,
       // labels, and explanatory text.
       //
       // "Official" and "Testing" are not
       // evidence of heritage-site records.
 
       final validEmptyPdf =
           job != null &&
           job.isPdf &&
           words.contains('SYSTEM') &&
           !words.contains('Recent');
 
       // --------------------------------------------
       // STEP 9: VERIFY NO-DATA REPORT OUTPUT
       // --------------------------------------------
 
       final noDataMessageVisible =
           emptyMessagesDisplayed &&
           emptyOnScreen &&
           validEmptyPdf;
 
       // --------------------------------------------
       // STEP 10: VERIFY SUCCESSFUL PDF GENERATION
       // --------------------------------------------
 
       final reportErrorFree =
           finished &&
           job != null &&
           job.isPdf &&
           exception == null &&
           messages.contains(
             'HeritageBot PDF report '
             'generated successfully.',
           ) &&
           !messages.any(
             (message) => message.startsWith(
               'Could not generate report',
             ),
           );
 
       // --------------------------------------------
       // STEP 11: FINAL OBSERVED RESULTS
       // --------------------------------------------
 
       final observed = <String, Object?>{
         'noDataMessageVisible':
             noDataMessageVisible,
         'reportErrorFree':
             reportErrorFree,
       };
 
       // --------------------------------------------
       // STEP 12: PRINT OBSERVATIONS
       // --------------------------------------------
 
       print(
         '\n========== CASE-074 RESULT ==========\n'
         'Scenario=Generate report with no records\n'
         'Observed=$observed\n'
         'No Data Messages=$noDataMessages\n'
         'Empty Messages Displayed='
         '$emptyMessagesDisplayed\n'
         'Dashboard Counts Empty=$emptyOnScreen\n'
         'Valid Empty PDF=$validEmptyPdf\n'
         'PDF Generation Finished=$finished\n'
         'PDF Jobs=${printer.jobs.length}\n'
         'Report Messages=$messages\n'
         'Unexpected Error=$exception\n'
         'PDF Words=$words\n'
         '====================================\n',
       );
 
       // Additional diagnostics on failure.
       printOnFailure(
         'CASE-074 FAILURE DETAILS\n'
         'observed=$observed\n'
         'noDataMessages=$noDataMessages\n'
         'emptyOnScreen=$emptyOnScreen\n'
         'validEmptyPdf=$validEmptyPdf\n'
         'finished=$finished\n'
         'messages=$messages\n'
         'exception=$exception\n'
         'PDF words=$words\n'
         'reportLines=${job?.lines}\n'
         'view=$view',
       );
 
       // --------------------------------------------
       // STEP 13: REQUIRED ASSERTIONS
       // --------------------------------------------
 
       expect(
         observed['noDataMessageVisible'],
         equals(true),
         reason:
             'CASE-074: The dashboard must '
             'display empty-data messages '
             'and produce an empty-record PDF.',
       );
 
       expect(
         observed['reportErrorFree'],
         equals(true),
         reason:
             'CASE-074: The administrator '
             'must be able to generate '
             'a valid PDF report when '
             'no application records exist.',
       );
 
       // --------------------------------------------
       // STEP 14: CLEANUP
       // --------------------------------------------
 
       await unmountApp(tester);
     },
   );
 }
