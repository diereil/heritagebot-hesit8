
// HERITAGEBOT - INTEGRATION TEST INT-009
//
// Proponent: Reil Esdrelon
// Module: GPS Location + AI Narrative Generator
// Unit: Trigger Location-Based Narrative
// Description: Trigger location-based narrative
//
// Expected:
// 1. Correct heritage site is detected.
// 2. Correct site narrative is offered.
//
// TEST TYPE: Flutter widget test (host VM).
//
// REAL CODE UNDER TEST:
// LocationService
// -> GeolocationScreen
// -> GPS Radius Detection
// -> GeminiStoryService
// -> KnowledgeBaseService / RAG
// -> NarrativeAutoPlaybackPanel
//
// MOCKED:
// Firebase, GPS, and Gemini HTTP endpoint.
//
// FIX:
// Mock Gemini response now includes [H1],
// matching the retrieved approved source ID.
//
// No live Gemini or Firebase.
// No production lib/ changes.

// ignore_for_file: depend_on_referenced_packages

import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:geolocator_platform_interface/geolocator_platform_interface.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:heritagebot/main.dart' as app;
import 'package:heritagebot/services/gemini_embedding_service.dart';

import '../support/admin_operations_flow.dart';
import '../support/int_008_010_gps_support.dart';

// --------------------------------------------------
// TEST DATA
// --------------------------------------------------

const String kSourceId = 'int009-approved-source';

const String kSourceTitle =
    'INT-009 Approved Heritage Reference';

const String kHistoricalContent =
    "Magellan's Cross is a heritage landmark "
    "located in Cebu City. The site is associated "
    "with the Magellan expedition and the early "
    "history of Christianity in Cebu.";

late HeritageBotTestBackend backend;

late IntegrationGpsPlatform fakeGps;

late GeolocatorPlatform previousGps;

// --------------------------------------------------
// TEST SETUP
// --------------------------------------------------

void main() {
  setUpAll(() async {
    backend = await HeritageBotTestBackend.install(
      accounts: [kIntegrationGpsTourist],
    );

    previousGps = GeolocatorPlatform.instance;

    fakeGps = IntegrationGpsPlatform(
      gpsAtSite(kMagellansCross),
    );

    GeolocatorPlatform.instance = fakeGps;
  });

  setUp(() async {
    await backend.reset();

    await seedIntegrationGpsSites(backend);

    // Simulate a tourist standing exactly
    // at Magellan's Cross.
    fakeGps.reset(
      gpsAtSite(kMagellansCross),
    );

    // --------------------------------------------------
    // SEED APPROVED HISTORICAL CONTENT
    // --------------------------------------------------

    final now = DateTime.now().millisecondsSinceEpoch;

    final embedding = List<double>.generate(
      GeminiEmbeddingService.outputDimensions,
      (index) => index == 0 ? 1.0 : 0.0,
    );

    await FirebaseFirestore.instance
        .collection('historical_contents')
        .doc(kSourceId)
        .set({
      'siteId': kMagellansCross.id,
      'siteName': kMagellansCross.name,
      'title': 'Magellan Cross Historical Background',
      'content': kHistoricalContent,
      'sourceTitle': kSourceTitle,
      'sourceUrl':
          'https://www.loc.gov/item/2021666208/',
      'category': 'historical_background',
      'languageCode': 'en',
      'sourceType': 'curated',
      'sourceRefId': kSourceId,
      'isApproved': true,
      'embedding': embedding,
      'embeddingModel':
          GeminiEmbeddingService.modelName,
      'createdAtMillis': now,
      'updatedAtMillis': now,
    });
  });

  tearDownAll(() {
    GeolocatorPlatform.instance = previousGps;
  });

  // --------------------------------------------------
  // INT-009 TEST
  // --------------------------------------------------

  testWidgets(
    'INT-009 - Trigger location-based narrative',
    (WidgetTester tester) async {
      // STEP 1: Verify dummy Gemini key exists.
      expect(
        app.geminiApiKey,
        isNotEmpty,
        reason:
            'Run with --dart-define=GEMINI_API_KEY='
            'heritagebot-test-gemini-key',
      );

      var embeddingCalls = 0;
      var generationCalls = 0;

      String? generationRequestBody;

      final unexpectedRequests = <String>[];

      // --------------------------------------------------
      // MOCK GEMINI HTTP CLIENT
      // --------------------------------------------------

      final geminiClient = MockClient(
        (http.Request request) async {
          final url = request.url.toString();

          // ----------------------------------------------
          // MOCK GEMINI EMBEDDING
          // ----------------------------------------------

          if (url.contains('embedContent')) {
            embeddingCalls++;

            final values = List<double>.generate(
              GeminiEmbeddingService.outputDimensions,
              (index) => index == 0 ? 1.0 : 0.0,
            );

            return http.Response(
              jsonEncode({
                'embedding': {
                  'values': values,
                },
              }),
              200,
              headers: {
                'content-type': 'application/json',
              },
            );
          }

          // ----------------------------------------------
          // MOCK GEMINI NARRATIVE GENERATION
          // ----------------------------------------------

          if (url.contains('generateContent')) {
            generationCalls++;

            generationRequestBody = request.body;

            // FIX:
            // HeritageBot's RAG system assigned
            // the approved source the ID H1.
            //
            // Historical claims must cite [H1].
            // Without this citation, HeritageBot
            // correctly rejects the narrative.

            final narrative =
                'You are now at ${kMagellansCross.name}, '
                'located in ${kMagellansCross.location}. '
                'You are standing within the recognized '
                'heritage-site area. [H1]\n\n'
                '$kHistoricalContent [H1]\n\n'
                'This location connects visitors '
                'with the cultural heritage of Cebu. '
                'The historical information above '
                'is supported by the retrieved '
                'reference [H1].';

            return http.Response(
              jsonEncode({
                'candidates': [
                  {
                    'content': {
                      'role': 'model',
                      'parts': [
                        {
                          'text': narrative,
                        },
                      ],
                    },
                    'finishReason': 'STOP',
                  },
                ],
              }),
              200,
              headers: {
                'content-type': 'application/json',
              },
            );
          }

          // Unrelated image/reference requests
          // are not counted as Gemini generation.

          unexpectedRequests.add(url);

          return http.Response(
            jsonEncode({
              'error': 'Not mocked for INT-009',
            }),
            404,
          );
        },
      );

      // --------------------------------------------------
      // RUN THE REAL APPLICATION WITH MOCK HTTP
      // --------------------------------------------------

      try {
        await http.runWithClient(() async {
          usePhoneSurface(tester);

          // ----------------------------------------------
          // STEP 2: SIGN IN TOURIST
          // ----------------------------------------------

          await signInBeforeLaunch(
            kIntegrationGpsTourist,
          );

          // ----------------------------------------------
          // STEP 3: OPEN REAL GEOLOCATION SCREEN
          // ----------------------------------------------

          await tester.pumpWidget(
            testAppShell(
              home: app.GeolocationScreen(),
            ),
          );

          await pumpFor(
            tester,
            const Duration(milliseconds: 500),
          );

          await pumpFor(
            tester,
            const Duration(milliseconds: 500),
          );

          // ----------------------------------------------
          // STEP 4: VERIFY GPS DETECTION
          // ----------------------------------------------

          final location = app.LocationService();

          final position = fakeGps.position;

          final detectedSite =
              location.nearestPlace(position);

          final distanceMeters =
              location.distanceToPlace(
            position,
            detectedSite,
          );

          final heritageSiteDetected =
              fakeGps.positionRequests > 0 &&
              detectedSite.id == kMagellansCross.id &&
              distanceMeters <=
                  detectedSite.detectionRadiusMeters;

          // ----------------------------------------------
          // STEP 5: VERIFY NARRATIVE POPUP
          // ----------------------------------------------

          final popupShown = find.byType(
            DraggableScrollableSheet,
          ).evaluate().isNotEmpty;

          final panelFinder = find.byType(
            app.NarrativeAutoPlaybackPanel,
          );

          final panelFound =
              panelFinder.evaluate().length == 1;

          // ----------------------------------------------
          // STEP 6: READ REAL GENERATED NARRATIVE
          // ----------------------------------------------

          String narrative = '';

          if (panelFound) {
            final panel = tester.widget<
                app.NarrativeAutoPlaybackPanel>(
              panelFinder,
            );

            narrative = await panel.storyFuture;

            await tester.pump();
          }

          // ----------------------------------------------
          // STEP 7: VERIFY GENERATION SUCCEEDED
          // ----------------------------------------------

          final containsCitation =
              narrative.contains('[H1]');

          final narrativeGenerated =
              generationCalls > 0 &&
              narrative.trim().isNotEmpty &&
              containsCitation &&
              !narrative.contains(
                'Gemini AI is not configured',
              ) &&
              !narrative.contains(
                'No approved source was cited',
              ) &&
              !narrative.contains(
                'did not provide a valid citation',
              );

          // ----------------------------------------------
          // STEP 8: VERIFY RAG SOURCE WAS USED
          // ----------------------------------------------

          final sourceUsedForGeneration =
              generationRequestBody != null &&
              generationRequestBody!
                  .contains(kSourceTitle) &&
              generationRequestBody!
                  .contains(kHistoricalContent) &&
              generationRequestBody!
                  .contains('SOURCE_ID: H1');

          // ----------------------------------------------
          // STEP 9: VERIFY CORRECT SITE NARRATIVE
          // ----------------------------------------------

          final correctSiteNarrativeOffered =
              popupShown &&
              panelFound &&
              narrativeGenerated &&
              sourceUsedForGeneration &&
              embeddingCalls > 0 &&
              narrative.contains(
                kMagellansCross.name,
              ) &&
              narrative.contains(
                kMagellansCross.location,
              );

          // ----------------------------------------------
          // OBSERVED RESULTS
          // ----------------------------------------------

          final observed = <String, Object?>{
            'heritageSiteDetected':
                heritageSiteDetected,
            'correctSiteNarrativeOffered':
                correctSiteNarrativeOffered,
          };

          // ----------------------------------------------
          // FAILURE DIAGNOSTICS
          // ----------------------------------------------

          printOnFailure(
            'INT-009 observed=$observed\n'
            'GPS Requests=${fakeGps.positionRequests}\n'
            'Detected Site=${detectedSite.id}\n'
            'Distance=$distanceMeters\n'
            'Popup Shown=$popupShown\n'
            'Panel Found=$panelFound\n'
            'Embedding Calls=$embeddingCalls\n'
            'Generation Calls=$generationCalls\n'
            'Contains Citation=$containsCitation\n'
            'Source Used=$sourceUsedForGeneration\n'
            'Narrative Generated=$narrativeGenerated\n'
            'Generation Request=$generationRequestBody\n'
            'Narrative=$narrative\n'
            'Unexpected Requests=$unexpectedRequests',
          );

          // ----------------------------------------------
          // ORIGINAL EXPECTED RESULTS
          // ----------------------------------------------

          expect(
            observed['heritageSiteDetected'],
            equals(true),
            reason:
                'INT-009: GPS must detect '
                'the correct heritage site.',
          );

          expect(
            observed['correctSiteNarrativeOffered'],
            equals(true),
            reason:
                'INT-009: The application must '
                'offer a correctly cited '
                'location-based narrative.',
          );

          // ----------------------------------------------
          // CLEANUP
          // ----------------------------------------------

          if (popupShown) {
            Navigator.of(
              tester.element(
                find.byType(app.GeolocationScreen),
              ),
            ).pop();

            await pumpFor(
              tester,
              const Duration(milliseconds: 300),
            );
          }

          await unmountApp(tester);
        }, () => geminiClient);
      } finally {
        geminiClient.close();
      }
    },
  );
}
