
// HERITAGEBOT - TEST CASE 095 (FIXED)
// Proponent: Shawn Guillmar C. Morales
// Module: Community Contribution Review
// Unit: View Submitted Story
// Description: Open pending story
// Expected: Show story content
//
// TEST TYPE: Flutter widget test.
// Host VM only. Mocked Firebase.
//
// REAL CODE UNDER TEST:
// AdminDashboardScreen
// -> Pending Story Card
// -> AdminReviewSubmissionScreen.
//
// FIX:
// Removed invalid selectedDoc['field'] accesses.
// Verify loaded data against known seeded fixtures.
//
// NO PRODUCTION CODE CHANGES.

import 'package:flutter_test/flutter_test.dart';

import 'package:heritagebot/main.dart' as app;
import 'package:heritagebot/models/community_submission.dart';

import '../support/admin_operations_flow.dart';

// --------------------------------------------
// TEST DATA
// --------------------------------------------

const String kOpened = 'Candles at the Cross';

const String kOther = 'My Lola and the Fort Walls';

const String kSelectedId = 'case095-open';

const String kOtherId = 'case095-other';

const String kContributor = 'Maria Santos';

const String kOtherContributor = 'Jose Ramos';

const String kStory =
    'Every Friday my grandmother lit candles at the kiosk of the cross and '
    'told us how her own mother had done the same before the war. The '
    'candle vendors outside still know our family by name.';

late HeritageBotTestBackend backend;

void main() {
  // --------------------------------------------
  // SETUP
  // --------------------------------------------

  setUpAll(() async {
    backend = await HeritageBotTestBackend.install(
      accounts: [kAdminAccount],
    );
  });

  setUp(() async {
    await backend.reset();

    seedRegisteredSites(
      backend,
      [
        kMagellansCross,
        bundledSite('fort_san_pedro'),
      ],
    );

    // Selected pending story.
    seedStory(
      backend,
      storyFixture(
        id: kSelectedId,
        title: kOpened,
        status: CommunitySubmissionStatus.pending,
        site: kMagellansCross,
        contributorName: kContributor,
        story: kStory,
      ),
    );

    // Other pending story.
    seedStory(
      backend,
      storyFixture(
        id: kOtherId,
        title: kOther,
        status: CommunitySubmissionStatus.pending,
        site: bundledSite('fort_san_pedro'),
        contributorId: 'fixture-contributor-2',
        contributorName: kOtherContributor,
      ),
    );
  });

  // --------------------------------------------
  // TEST CASE 095
  // --------------------------------------------

  testWidgets(
    'CASE-095 - Open pending story',
    (WidgetTester tester) async {
      // STEP 1: Configure phone display.
      usePhoneSurface(tester);

      // STEP 2: Verify seeded records exist.
      final stored = storedSubmissions(backend);

      final selectedPath =
          'community_submissions/$kSelectedId';

      final otherPath =
          'community_submissions/$kOtherId';

      expect(
        stored.containsKey(selectedPath),
        isTrue,
        reason:
            'The selected pending story must '
            'exist in mocked Firestore.',
      );

      expect(
        stored.containsKey(otherPath),
        isTrue,
        reason:
            'The other pending story must '
            'exist in mocked Firestore.',
      );

      // STEP 3: Authenticate administrator.
      await openAdminShell(tester);

      // STEP 4: Get authenticated admin profile.
      final shellFinder = find.byType(
        app.AdminShell,
      );

      expect(
        shellFinder,
        findsOneWidget,
      );

      final adminProfile =
          tester.widget<app.AdminShell>(
        shellFinder,
      ).profile;

      // STEP 5: Open actual Review dashboard.
      // Avoid the previous Hero navigation issue.
      await tester.pumpWidget(
        testAppShell(
          home: app.AdminDashboardScreen(
            profile: adminProfile,
          ),
        ),
      );

      await tester.pump();

      await tester.pump(
        const Duration(milliseconds: 500),
      );

      // STEP 6: Verify the Review dashboard.
      expect(
        find.byType(app.AdminDashboardScreen),
        findsOneWidget,
      );

      // STEP 7: Confirm selected story is listed.
      expect(
        find.text(kOpened),
        findsOneWidget,
        reason:
            'Candles at the Cross must appear '
            'in the pending story list.',
      );

      // STEP 8: Open the actual story card.
      await openReviewCard(
        tester,
        kOpened,
      );

      await tester.pump();

      await tester.pump(
        const Duration(milliseconds: 400),
      );

      // STEP 9: Verify the detail screen.
      final detailFinder = find.byType(
        app.AdminReviewSubmissionScreen,
      );

      expect(
        detailFinder,
        findsOneWidget,
        reason:
            'The real story details screen '
            'must open.',
      );

      // STEP 10: Read the loaded submission.
      final detail =
          tester.widget<app.AdminReviewSubmissionScreen>(
        detailFinder,
      );

      final loaded = detail.submission;

      // STEP 11: Read actual displayed text.
      final texts = textsUnder(
        tester,
        detailFinder,
      );

      // STEP 12: Check heading and story.
      final headingVisible =
          texts.contains(kOpened) &&
          texts.contains(kMagellansCross.name);

      final storyVisible =
          texts.contains(kStory);

      // STEP 13: Read contributor card.
      final contributorCards = infoCardsTitled(
        tester,
        'Contributor',
      );

      final contributorVisible =
          contributorCards.length == 1 &&
          contributorCards.single.body.contains(
            kContributor,
          );

      // STEP 14: Read timestamp card.
      final timestampCards = infoCardsTitled(
        tester,
        'Submission Timestamp',
      );

      final timestampVisible =
          timestampCards.length == 1 &&
          timestampCards.single.body.contains(
            'Submitted ',
          ) &&
          timestampCards.single.body.contains(
            'Last updated ',
          );

      // STEP 15: Scroll to Current Status.
      final statusLabel = find.text(
        'Current Status',
      );

      await scrollUntilBuilt(
        tester,
        statusLabel,
        screen: app.AdminReviewSubmissionScreen,
      );

      // STEP 16: Read status card.
      final statusCards = infoCardsTitled(
        tester,
        'Current Status',
      );

      final expectedStatus =
          CommunitySubmissionStatus.label(
        CommunitySubmissionStatus.pending,
      );

      final statusVisible =
          statusCards.length == 1 &&
          statusCards.single.body == expectedStatus;

      // STEP 17: Verify the actual loaded
      // submission against seeded test data.
      //
      // FIX:
      // No selectedDoc['field'] access.
      //
      // The real loaded CommunitySubmission
      // is compared directly with the
      // controlled fixture values.

      final correctStory =
          loaded.id == kSelectedId &&
          loaded.title == kOpened &&
          loaded.story == kStory &&
          loaded.contributorName == kContributor &&
          loaded.heritagePlaceId ==
              kMagellansCross.id &&
          loaded.heritagePlaceName ==
              kMagellansCross.name &&
          loaded.status ==
              CommunitySubmissionStatus.pending &&
          loaded.createdAtMillis > 0 &&
          loaded.updatedAtMillis > 0;

      // STEP 18: Confirm no other story loaded.
      final otherStoryNotLoaded =
          loaded.id != kOtherId &&
          loaded.title != kOther &&
          loaded.contributorName !=
              kOtherContributor;

      // STEP 19: Record actual observations.
      final observed = <String, Object?>{
        'submittedStoryVisible':
            headingVisible &&
            storyVisible &&
            contributorVisible &&
            timestampVisible &&
            statusVisible,

        'correctStoryLoaded':
            correctStory &&
            otherStoryNotLoaded,
      };

      // STEP 20: Print diagnostics on failure.
      printOnFailure(
        'CASE-095 observed: $observed\n'
        'headingVisible=$headingVisible\n'
        'storyVisible=$storyVisible\n'
        'contributorVisible=$contributorVisible\n'
        'timestampVisible=$timestampVisible\n'
        'statusVisible=$statusVisible\n'
        'correctStory=$correctStory\n'
        'otherStoryNotLoaded=$otherStoryNotLoaded\n'
        'loadedId=${loaded.id}\n'
        'loadedTitle=${loaded.title}\n'
        'loadedStory=${loaded.story}\n'
        'loadedContributor=${loaded.contributorName}\n'
        'loadedStatus=${loaded.status}\n'
        'contributorCards=$contributorCards\n'
        'timestampCards=$timestampCards\n'
        'statusCards=$statusCards\n'
        'texts=$texts',
      );

      // STEP 21: Expected result 1.
      expect(
        observed['submittedStoryVisible'],
        equals(true),
        reason:
            'CASE-095: the selected pending '
            'story content, contributor, '
            'timestamp and status must appear.',
      );

      // STEP 22: Expected result 2.
      expect(
        observed['correctStoryLoaded'],
        equals(true),
        reason:
            'CASE-095: the correct pending '
            'story must be opened.',
      );

      // STEP 23: Clean up.
      await unmountApp(tester);
    },
  );
}
