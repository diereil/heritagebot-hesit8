
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:heritagebot/main.dart' as app;
import 'package:heritagebot/models/heritage_place.dart';

import '../support/heritagebot_test_harness.dart';

// HERITAGEBOT - TEST CASE 024
// Proponent: Reil Esdrelon
// Module: Tourist Heritage Access
// Unit: View Heritage Site Information
// Description: Select listed heritage site.
// Expected: Display verified site details.
//
// Real production UI and site information.
// Fake Firebase only.
// No changes to lib/.

const FakeAuthAccount kTourist = FakeAuthAccount(
  uid: 'case024-tourist-uid',
  email: 'case024.tourist@heritagebot.test',
  password: 'Case024Pass!',
  displayName: 'Case 024 Tourist',
);

late HeritageBotTestBackend backend;

void main() {
  setUpAll(() async {
    backend = await HeritageBotTestBackend.install(
      accounts: [kTourist],
    );
  });

  setUp(() async {
    await backend.reset();
    backend.seedTourist(kTourist);
  });

  testWidgets(
    'CASE-024 - Select listed heritage site: '
    'verified site details are displayed',
    (WidgetTester tester) async {
      usePhoneSurface(tester);

      // STEP 1: Obtain the real official heritage site.

      final registered = defaultHeritagePlaces.singleWhere(
        (site) => site.id == 'cebu_heritage_monument',
      );

      expect(
        registered.isOfficial,
        isTrue,
        reason: 'The selected site must be official.',
      );

      // STEP 2: Sign in as a tourist.

      await signInBeforeLaunch(kTourist);

      await launchAuthGate(
        tester,
        until: app.HomeScreen,
      );

      // STEP 3: Open heritage search.

      await tapVisible(
        tester,
        find.text('Explore Heritage by Location'),
      );

      await pumpUntilFound(
        tester,
        find.byType(app.HeritageSiteSearchScreen),
      );

      // STEP 4: Search for the listed heritage site.

      await tester.enterText(
        fieldsOf(app.HeritageSiteSearchScreen).first,
        'Heritage of Cebu',
      );

      await tester.pump();

      // STEP 5: Select the matching result.

      await tapVisible(
        tester,
        find.descendant(
          of: find.byType(ListTile),
          matching: find.text(registered.name),
        ),
      );

      await pumpUntilFound(
        tester,
        find.byType(app.HeritageSiteDetailScreen),
      );

      await pumpFor(
        tester,
        const Duration(milliseconds: 500),
      );

      // STEP 6: Verify the actual detail screen.

      final detail =
          tester.widget<app.HeritageSiteDetailScreen>(
        find.byType(app.HeritageSiteDetailScreen),
      );

      expect(
        detail.site.id,
        registered.id,
        reason: 'The correct heritage site must open.',
      );

      expect(
        detail.site.isOfficial,
        isTrue,
      );

      // STEP 7: Verify official site badge.

      final officialBadgeVisible =
          find.text('OFFICIAL SITE').evaluate().isNotEmpty;

      // STEP 8: Locate the real location card.
      //
      // IMPORTANT FIX:
      // Production title is "Location & Geofence",
      // NOT "Location".

      await scrollUntilBuilt(
        tester,
        find.text('Location & Geofence'),
        screen: app.HeritageSiteDetailScreen,
      );

      final locationCards = infoCardsTitled(
        tester,
        'Location & Geofence',
      );

      expect(
        locationCards,
        hasLength(1),
        reason:
            'CASE-024: Location & Geofence card '
            'must exist.',
      );

      final locationBody = locationCards.single.body;

      // STEP 9: Verify correct site location.

      final locationCorrect =
          locationBody.contains(registered.location);

      final latitudeCorrect = locationBody.contains(
        'Latitude: ${registered.lat.toStringAsFixed(5)}',
      );

      final longitudeCorrect = locationBody.contains(
        'Longitude: ${registered.lng.toStringAsFixed(5)}',
      );

      // STEP 10: Locate historical information.

      await scrollUntilBuilt(
        tester,
        find.text('Historical Information'),
        screen: app.HeritageSiteDetailScreen,
      );

      final historyCards = infoCardsTitled(
        tester,
        'Historical Information',
      );

      expect(
        historyCards,
        hasLength(1),
        reason:
            'CASE-024: Historical Information '
            'card must exist.',
      );

      final historyCorrect =
          historyCards.single.body ==
          registered.historicalFacts;

      // STEP 11: Verify learning information.

      await scrollUntilBuilt(
        tester,
        find.text('What You Can Learn'),
        screen: app.HeritageSiteDetailScreen,
      );

      final learningCards = infoCardsTitled(
        tester,
        'What You Can Learn',
      );

      expect(
        learningCards,
        hasLength(1),
        reason:
            'CASE-024: Learning information '
            'must be available.',
      );

      // STEP 12: Verify visit information.

      await scrollUntilBuilt(
        tester,
        find.text('Why Visit This Place'),
        screen: app.HeritageSiteDetailScreen,
      );

      final visitCards = infoCardsTitled(
        tester,
        'Why Visit This Place',
      );

      expect(
        visitCards,
        hasLength(1),
        reason:
            'CASE-024: Visit information '
            'must be available.',
      );

      // STEP 13: Verify the official site details.

      final heritageDetailsVisible =
          officialBadgeVisible &&
          locationCards.length == 1 &&
          historyCards.length == 1 &&
          learningCards.length == 1 &&
          visitCards.length == 1;

      final verifiedSiteShown =
          detail.site.id == registered.id &&
          detail.site.isOfficial &&
          locationCorrect &&
          latitudeCorrect &&
          longitudeCorrect &&
          historyCorrect;

      // STEP 14: Collect diagnostics.

      final observed = <String, bool>{
        'heritageDetailsVisible':
            heritageDetailsVisible,
        'verifiedSiteShown':
            verifiedSiteShown,
      };

      print('CASE-024 observed=$observed');

      print(
        'CASE-024 locationCorrect=$locationCorrect',
      );

      print(
        'CASE-024 latitudeCorrect=$latitudeCorrect',
      );

      print(
        'CASE-024 longitudeCorrect=$longitudeCorrect',
      );

      print(
        'CASE-024 historyCorrect=$historyCorrect',
      );

      printOnFailure(
        'CASE-024 diagnostic information:\n'
        'siteId=${detail.site.id}\n'
        'expectedSiteId=${registered.id}\n'
        'officialBadgeVisible=$officialBadgeVisible\n'
        'locationCards=${locationCards.length}\n'
        'historyCards=${historyCards.length}\n'
        'learningCards=${learningCards.length}\n'
        'visitCards=${visitCards.length}\n'
        'locationCorrect=$locationCorrect\n'
        'latitudeCorrect=$latitudeCorrect\n'
        'longitudeCorrect=$longitudeCorrect\n'
        'historyCorrect=$historyCorrect',
      );

      // STEP 15: Assert expected results.

      expect(
        observed['heritageDetailsVisible'],
        isTrue,
        reason:
            'CASE-024: Site details must be displayed.',
      );

      expect(
        observed['verifiedSiteShown'],
        isTrue,
        reason:
            'CASE-024: Official heritage details '
            'must match the registered record.',
      );

      // STEP 16: Confirm a site-view event.
      //
      // Allow a short period for asynchronous analytics
      // writes to reach the fake Firestore backend.

      List<Map<String, dynamic>> views = [];

      for (var attempt = 0; attempt < 20; attempt++) {
        await tester.pump(
          const Duration(milliseconds: 100),
        );

        views = backend.firestore.documents.entries
            .where(
              (entry) =>
                  entry.key.startsWith('usage_events/'),
            )
            .map((entry) => entry.value)
            .where(
              (data) =>
                  data['eventType'] == 'site_view',
            )
            .toList();

        if (views.isNotEmpty) {
          break;
        }
      }

      expect(
        views,
        hasLength(1),
        reason:
            'CASE-024: Site view must be recorded.',
      );

      expect(
        views.single['siteId'],
        registered.id,
      );

      expect(
        views.single['userId'],
        kTourist.uid,
      );

      expect(
        find.text('TEST SITE'),
        findsNothing,
      );

      await unmountApp(tester);
    },
  );
}
