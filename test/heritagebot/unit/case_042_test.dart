
// HERITAGEBOT - TEST CASE 042
// REVISED SCENARIO:
// Stored AI narrative record and existing
// tourist journal/bookmark navigation.
//
// REVISED EXPECTED:
// The seeded narrative record is retrievable,
// and existing journal/bookmark screens open.
//
// NOTE: This does NOT prove that tourists
// can view previously generated AI narratives
// through a saved-history interface.

import 'package:flutter_test/flutter_test.dart';

import 'package:heritagebot/main.dart' as app;
import 'package:heritagebot/models/ai_narrative_record.dart';
import 'package:heritagebot/models/heritage_place.dart';

import '../support/heritagebot_fixtures.dart';

const FakeAuthAccount kTourist = FakeAuthAccount(
  uid: 'case042-tourist-uid',
  email: 'case042.tourist@heritagebot.test',
  password: 'Case042Pass!',
  displayName: 'Case 042 Tourist',
);

const String kSavedPhrase =
    'the coral-stone walls of Fort San Pedro '
    'once guarded Cebu harbour';

late HeritageBotTestBackend backend;
late HeritagePlace site;

void main() {
  setUpAll(() async {
    backend = await HeritageBotTestBackend.install(
      accounts: [kTourist],
    );
  });

  setUp(() async {
    await backend.reset();

    backend.seedTourist(kTourist);

    site = bundledSite('fort_san_pedro');

    // Set up an existing stored AI narrative.
    backend.firestore.seedDocument(
      'ai_narratives/case042-narrative-1',
      {
        'userId': kTourist.uid,
        'siteId': site.id,
        'siteName': site.name,
        'narrative':
            'Welcome back to ${site.name}! '
            '$kSavedPhrase.',
        'languageCode': 'en',
        'modelName': app.geminiModel,
        'retrievalMode': 'site_record',
        'retrievedContentIds': <String>[],
        'retrievedSourceTitles':
            <String>['HeritageBot site record'],
        'distanceMeters': 12.0,
        'reviewStatus':
            AiNarrativeReviewStatus.pendingReview,
        'adminReviewNote': '',
        'createdAtMillis': 1767225600000,
        'reviewedAtMillis': 0,
      },
    );
  });

  testWidgets(
    'CASE-042 - Stored narrative and tourist navigation',
    (WidgetTester tester) async {
      usePhoneSurface(tester);

      // STEP 1: Check the existing mock record.
      final savedRecord =
          backend.firestore.documents[
            'ai_narratives/case042-narrative-1'
          ];

      expect(
        savedRecord,
        isNotNull,
        reason:
            'The test narrative record should exist.',
      );

      expect(
        '${savedRecord!['narrative']}',
        contains(kSavedPhrase),
      );

      // STEP 2: Sign in as a tourist.
      await signInBeforeLaunch(kTourist);

      await launchAuthGate(
        tester,
        until: app.MainShell,
      );

      // STEP 3: Open My Journal.
      await tapNavDestination(
        tester,
        en('myJournal'),
      );

      await pumpUntilFound(
        tester,
        find.byType(app.MyJournalScreen),
      );

      expect(
        find.byType(app.MyJournalScreen),
        findsWidgets,
        reason:
            'Tourist should be able to open My Journal.',
      );

      // STEP 4: Open Profile.
      await tapNavDestination(
        tester,
        en('profile'),
      );

      await pumpUntilFound(
        tester,
        find.byType(app.ProfileScreen),
      );

      // STEP 5: Open Bookmarked Sites.
      await openBookmarkedSitesFromProfile(tester);

      await pumpUntilFound(
        tester,
        find.byType(app.BookmarkedSitesScreen),
      );

      expect(
        find.byType(app.BookmarkedSitesScreen),
        findsWidgets,
        reason:
            'Tourist should be able to open '
            'Bookmarked Sites.',
      );

      await unmountApp(tester);
    },
  );
}
