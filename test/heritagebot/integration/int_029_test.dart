
// HERITAGEBOT - INTEGRATION TEST INT-029
//
// Proponent: Shawn Guillmar C. Morales
// Module: Heritage Site Management + Tourist Site Directory
// Unit: Publish Updated Site Details
//
// Expected:
// 1. heritageRecordUpdated = true
// 2. touristDirectoryUpdated = true
//
// Real HeritageSiteService, runtime heritagePlaces,
// and HeritageSiteDetailScreen.
// Fake Firebase only.
// No production lib/ changes.

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:heritagebot/main.dart' as app;
import 'package:heritagebot/models/heritage_place.dart';
import 'package:heritagebot/services/heritage_site_service.dart';

import '../support/admin_operations_flow.dart';

const String kUpdatedLocation =
    'INT029 Updated Heritage Location, Cebu City';

const String kUpdatedFacts =
    'This heritage site has updated historical '
    'information published by an authorized '
    'HeritageBot administrator for tourists.';

late HeritageBotTestBackend backend;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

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
  });

  testWidgets(
    'INT-029 - Publish updated site details',
    (WidgetTester tester) async {
      usePhoneSurface(tester);

      // STEP 1: Authenticate administrator.
      await signInBeforeLaunch(kAdminAccount);

      expect(
        FirebaseAuth.instance.currentUser?.uid,
        equals(kAdminAccount.uid),
      );

      final siteService = HeritageSiteService();

      // STEP 2: Retrieve existing site.
      final beforeSites = await siteService.getAllSites();

      final original = beforeSites.singleWhere(
        (site) => site.id == kMagellansCross.id,
      );

      expect(original.isActive, isTrue);

      // STEP 3: Prepare updated heritage details.
      final updated = original.copyWith(
        location: kUpdatedLocation,
        historicalFacts: kUpdatedFacts,
        clearVideoAsset: true,
        imageUrls: const [],
      );

      // STEP 4: Save via actual production service.
      await siteService.updateSite(updated);

      // STEP 5: Read updated Firestore document.
      final storedDocument =
          await FirebaseFirestore.instance
              .collection('heritage_sites')
              .doc(original.id)
              .get();

      final stored = storedDocument.data();

      final heritageRecordUpdated =
          storedDocument.exists &&
          stored?['location'] == kUpdatedLocation &&
          stored?['historicalFacts'] == kUpdatedFacts;

      // STEP 6: Check runtime list after refresh.
      await siteService.refreshRuntimeSites();

      final runtimeMatches = heritagePlaces.any(
        (site) =>
            site.id == original.id &&
            site.location == kUpdatedLocation &&
            site.historicalFacts == kUpdatedFacts,
      );

      // STEP 7: Retrieve tourist-visible site.
      final publishedSites =
          await siteService.getAllSites();

      final touristSite = publishedSites.singleWhere(
        (site) => site.id == original.id,
      );

      // STEP 8: Open real tourist site-detail screen.
      await tester.pumpWidget(
        testAppShell(
          home: app.HeritageSiteDetailScreen(
            site: touristSite,
          ),
        ),
      );

      await tester.pump();

      for (var i = 0; i < 5; i++) {
        await tester.pump(
          const Duration(milliseconds: 200),
        );
      }

      // STEP 9: Inspect the real rendered detail.
      final detailScreenVisible =
          find
              .byType(app.HeritageSiteDetailScreen)
              .evaluate()
              .isNotEmpty;

      final locationVisible = find
          .textContaining(
            kUpdatedLocation,
            skipOffstage: false,
          )
          .evaluate()
          .isNotEmpty;

      final factsVisible = find
          .text(
            kUpdatedFacts,
            skipOffstage: false,
          )
          .evaluate()
          .isNotEmpty;

      final touristDirectoryUpdated =
          runtimeMatches &&
          touristSite.location == kUpdatedLocation &&
          touristSite.historicalFacts == kUpdatedFacts &&
          detailScreenVisible &&
          locationVisible &&
          factsVisible;

      // STEP 10: Observations.
      final observed = <String, bool>{
        'heritageRecordUpdated':
            heritageRecordUpdated,
        'touristDirectoryUpdated':
            touristDirectoryUpdated,
      };

      print('INT-029 observed=$observed');

      expect(
        observed['heritageRecordUpdated'],
        isTrue,
        reason:
            'INT-029: Updated heritage details '
            'must be saved in Firestore.',
      );

      expect(
        observed['touristDirectoryUpdated'],
        isTrue,
        reason:
            'INT-029: Tourist-facing heritage details '
            'must reflect the updated record.',
      );

      await unmountApp(tester);
    },
  );
}
