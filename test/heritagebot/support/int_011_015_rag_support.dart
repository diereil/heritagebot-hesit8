
// Shared, TEST-ONLY setup for HeritageBot INT-011 through INT-015.
// Place in test/heritagebot/support/.
// Never put fake data in lib/.

import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:heritagebot/services/gemini_embedding_service.dart';
import 'package:heritagebot/services/heritage_site_service.dart';

import 'admin_operations_flow.dart';

const FakeAuthAccount kRagTourist = FakeAuthAccount(
  uid: 'int011-015-tourist-uid',
  email: 'int011015.tourist@heritagebot.test',
  password: 'Int011015Pass!',
  displayName: 'INT-011-015 Tourist',
  emailVerified: true,
);

const String kRagDocumentId = 'int011-015-source';

const String kRagTitle =
    'Magellan Cross Historical Background';

const String kRagSource =
    'INT-011-015 Approved Test Reference';

const String kRagUrl =
    'https://www.loc.gov/item/2021666208/';

const String kRagContent =
    "Magellan's Cross is a heritage landmark located in Cebu City. "
    'The site is associated with the Magellan expedition and the early '
    'history of Christianity in Cebu.';

const String kRagNarrative =
    "You are now at Magellan's Cross, located in Magallanes Street, "
    'Cebu City. [H1]\n\n'
    '$kRagContent [H1]';

const String kTagalogNarrative =
    "Kasalukuyan kang nasa Magellan's Cross sa Magallanes Street, "
    'Cebu City. [H1]\n\n'
    "Ang Magellan's Cross ay isang pook-pamana sa Cebu City. "
    'Nauugnay ang lugar sa ekspedisyon ni Magellan at sa maagang '
    'kasaysayan ng Kristiyanismo sa Cebu. [H1]';

List<double> ragTestVector() => List<double>.generate(
  GeminiEmbeddingService.outputDimensions,
  (index) => index == 0 ? 1.0 : 0.0,
);

Future<void> setUpRagSites(
  HeritageBotTestBackend backend,
) async {
  backend.seedTourist(kRagTourist);

  seedRegisteredSites(
    backend,
    [
      bundledSite('fort_san_pedro'),
      kMagellansCross,
    ],
  );

  await HeritageSiteService().refreshRuntimeSites();
}

// Synthetic approved source used only for testing.
// This does NOT independently verify historical facts.
Future<void> seedIndexedRagSource() async {
  final now = DateTime.now().millisecondsSinceEpoch;

  await FirebaseFirestore.instance
      .collection('historical_contents')
      .doc(kRagDocumentId)
      .set(<String, dynamic>{
    'siteId': kMagellansCross.id,
    'siteName': kMagellansCross.name,
    'title': kRagTitle,
    'content': kRagContent,
    'sourceTitle': kRagSource,
    'sourceUrl': kRagUrl,
    'category': 'historical_background',
    'languageCode': 'en',
    'sourceType': 'curated',
    'sourceRefId': kRagDocumentId,
    'isApproved': true,
    'embedding': ragTestVector(),
    'embeddingModel': GeminiEmbeddingService.modelName,
    'createdAtMillis': now,
    'updatedAtMillis': now,
  });
}

// Mock Gemini API for embedding, RAG narrative,
// and translation integration tests.
class RagGeminiMock {
  int embedCalls = 0;
  int generationCalls = 0;
  int translationCalls = 0;

  final List<String> embeddingBodies = <String>[];
  final List<String> narrativeBodies = <String>[];
  final List<String> translationBodies = <String>[];
  final List<String> unexpectedUrls = <String>[];

  late final MockClient client = MockClient(_respond);

  Future<http.Response> _respond(
    http.Request request,
  ) async {
    final url = request.url;

    if (url.host != 'generativelanguage.googleapis.com') {
      unexpectedUrls.add(url.toString());

      return http.Response(
        'Not mocked in RAG tests',
        404,
      );
    }

    // Gemini vector embedding endpoint.
    if (url.path.contains('embedContent')) {
      embedCalls++;
      embeddingBodies.add(request.body);

      return _ok(<String, dynamic>{
        'embedding': <String, dynamic>{
          'values': ragTestVector(),
        },
      });
    }

    // Gemini narrative generation or translation.
    if (url.path.contains('generateContent')) {
      final isTranslation =
          request.body.contains('translation component');

      if (isTranslation) {
        translationCalls++;
        translationBodies.add(request.body);
      } else {
        generationCalls++;
        narrativeBodies.add(request.body);
      }

      return _ok(<String, dynamic>{
        'candidates': [
          <String, dynamic>{
            'content': <String, dynamic>{
              'role': 'model',
              'parts': [
                <String, String>{
                  'text': isTranslation
                      ? kTagalogNarrative
                      : kRagNarrative,
                },
              ],
            },
            'finishReason': 'STOP',
          },
        ],
      });
    }

    unexpectedUrls.add(url.toString());

    return http.Response(
      'Unknown Gemini request',
      404,
    );
  }

  http.Response _ok(
    Map<String, dynamic> data,
  ) =>
      http.Response(
        jsonEncode(data),
        200,
        headers: const {
          'content-type': 'application/json',
        },
      );
}
