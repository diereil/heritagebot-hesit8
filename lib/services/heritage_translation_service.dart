import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import 'language_service.dart';

/// Translates display text without changing Firestore or journal records.
/// Does not translate URLs, emails, or proper names that must remain stable.
/// Unlike static UI labels, this needs an active connection and Gemini key.
class HeritageTranslationService {
  static const String _apiKey = String.fromEnvironment('GEMINI_API_KEY');
  static const String _model = 'gemini-3.1-flash-lite';
  static final Map<String, Future<String>> _cached = <String, Future<String>>{};

  Future<String> translateForDisplay({
    required String text,
    required String languageCode,
  }) {
    final code = languageByCode(languageCode).code;
    if (code == 'en' ||
        text.trim().isEmpty ||
        text.trim().startsWith('https://') ||
        text.trim().startsWith('mailto:')) {
      return Future<String>.value(text);
    }
    if (_apiKey.isEmpty) {
      return Future<String>.error(
        StateError('Gemini translation is not configured.'),
      );
    }
    final key = '$code\u001f$text';
    if (_cached.length > 150) _cached.clear();
    return _cached.putIfAbsent(
      key,
      () => _translate(text, code).catchError((Object error) {
        _cached.remove(key);
        throw error;
      }),
    );
  }

  Future<String> _translate(String text, String code) async {
    final language = languageByCode(code);
    final prompt =
        '''
Translate the following HeritageBot display content faithfully into
${language.storyInstruction}. It is cultural heritage information or a
user-written journal entry. Do not add or invent historical facts, claims,
locations, dates, or advice. Preserve names, URLs, numerical values and any
[H1], [H2] etc. citation markers exactly. Maintain paragraph breaks and tone.
Return only the translated text, without any heading or explanation.
If the content is already in the target language, return it unchanged.

CONTENT:
$text
''';
    final response = await http
        .post(
          Uri.parse(
            'https://generativelanguage.googleapis.com/v1beta/models/'
            '$_model:generateContent',
          ),
          headers: <String, String>{
            'Content-Type': 'application/json',
            'x-goog-api-key': _apiKey,
          },
          body: jsonEncode({
            'contents': [
              {
                'parts': [
                  {'text': prompt},
                ],
              },
            ],
            'generationConfig': {'temperature': 0.1, 'maxOutputTokens': 1100},
          }),
        )
        .timeout(const Duration(seconds: 30));
    if (response.statusCode != 200) {
      throw StateError(
        'Gemini translation unavailable (${response.statusCode})',
      );
    }
    final data = jsonDecode(response.body);
    final raw = data['candidates']?[0]?['content']?['parts']?[0]?['text'];
    if (raw is! String || raw.trim().isEmpty) {
      throw StateError('Empty translated content');
    }
    final translated = raw.trim();
    final originalCitations = RegExp(
      r'\[H\d+\]',
    ).allMatches(text).map((m) => m.group(0)!).toSet();
    if (!originalCitations.every(translated.contains)) {
      throw StateError('Translation lost reference citations');
    }
    debugPrint('HeritageBot: translated display content ($code).');
    return translated;
  }
}
