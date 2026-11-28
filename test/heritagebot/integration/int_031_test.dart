
// HERITAGEBOT - INTEGRATION TEST INT-031
//
// Proponent: Shawn Guillmar C. Morales
// Module: Heritage Media Management + Tourist Media Viewer
// Description: Publish media for heritage site
//
// Expected:
// 1. publishedMediaSaved = true
// 2. touristMediaVisible = true
//
// Real HeritageSiteService and HeritageSiteDetailScreen.
// Fake Firebase only. No production lib/ changes.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:heritagebot/main.dart' as app;
import 'package:heritagebot/services/heritage_site_service.dart';

import '../support/admin_operations_flow.dart';

late HeritageBotTestBackend backend;

const publishedUrl =
    'https://example.test/heritagebot/int031-image.jpg';

void main() {
  setUpAll(() async {
    backend = await HeritageBotTestBackend.install(
      accounts: [kAdminAccount],
    );
  });

  setUp(() async {
    await backend.reset();
  });

  testWidgets(
    'INT-031 - Publish media for heritage site',
    (WidgetTester tester) async {
      usePhoneSurface(tester);

      // STEP 1: Publish a media URL through
      // the real HeritageSiteService.
      final sites = HeritageSiteService();

      final site = await sites.createSite(
        name: 'INT031 Heritage Media Site',
        location: 'Cebu City, Philippines',
        lat: 10.296,
        lng: 123.900,
        historicalFacts:
            'This test heritage site contains a '
            'curated photograph for tourists.',
        videoTitle: '',
        videoAsset: null,
        wikipediaTitle: '',
        detectionRadiusMeters: 200,
        imageUrls: const [publishedUrl],
        isTesting: true,
        isActive: true,
      );

      // STEP 2: Read the published site
      // back from Firestore.
      final stored = (await sites.getAllSites())
          .where((candidate) => candidate.id == site.id)
          .single;

      final publishedMediaSaved =
          stored.imageUrls.length == 1 &&
          stored.imageUrls.single == publishedUrl;

      // STEP 3: Open the real tourist detail screen.
      await tester.pumpWidget(
        testAppShell(
          home: app.HeritageSiteDetailScreen(
            site: stored,
          ),
        ),
      );

      await tester.pump();
      await tester.pump(
        const Duration(milliseconds: 300),
      );

      // STEP 4: Verify the media gallery exists.
      final galleryHeading = find.text(
        'Heritage Photos',
        skipOffstage: false,
      );

      final mediaWidget = find.byWidgetPredicate(
        (widget) =>
            widget is Image &&
            widget.image is NetworkImage &&
            (widget.image as NetworkImage).url ==
                publishedUrl,
        skipOffstage: false,
      );

      final touristMediaVisible =
          galleryHeading.evaluate().isNotEmpty &&
          mediaWidget.evaluate().isNotEmpty;

      // STEP 5: Record real observations.
      final observed = <String, bool>{
        'publishedMediaSaved': publishedMediaSaved,
        'touristMediaVisible': touristMediaVisible,
      };

      printOnFailure('INT-031 observed=$observed');

      // STEP 6: Assertions.
      expect(
        observed['publishedMediaSaved'],
        equals(true),
        reason:
            'INT-031: Published media must be '
            'saved to the correct heritage site.',
      );

      expect(
        observed['touristMediaVisible'],
        equals(true),
        reason:
            'INT-031: Tourist media gallery must '
            'display the published media.',
      );

      await unmountApp(tester);
    },
  );
}
