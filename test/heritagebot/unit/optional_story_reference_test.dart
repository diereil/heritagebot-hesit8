import 'package:flutter_test/flutter_test.dart';
import 'package:heritagebot/services/optional_story_reference.dart';
import 'package:heritagebot/services/story_source_codec.dart';

void main() {
  group('Optional community story reference', () {
    test('blank URL is valid and does not add source metadata', () {
      const story = 'A first-hand account about a heritage place.';
      expect(validateOptionalStorySourceUrl(''), isNull);
      expect(validateOptionalStorySourceUrl('  '), isNull);
      final composed = composeStoryWithOptionalReference(story, '');
      expect(composed, story);
      expect(StorySourceCodec.extract(composed), isNull);
    });
    test('HTTPS source is saved in the existing metadata schema', () {
      const url = 'https://uc.edu.ph/lmcampus/';
      expect(validateOptionalStorySourceUrl(url), isNull);
      final composed = composeStoryWithOptionalReference('Historical account.', url);
      expect(StorySourceCodec.extract(composed)?.url, url);
      expect(StorySourceCodec.contentOnly(composed), 'Historical account.');
    });
    test('non-HTTPS source is rejected if supplied', () {
      expect(validateOptionalStorySourceUrl('http://example.com'), isNotNull);
      expect(validateOptionalStorySourceUrl('not a website'), isNotNull);
      expect(() => composeStoryWithOptionalReference('Story', 'http://example.com'), throwsFormatException);
    });
    test('removing a source from pending story removes old source metadata', () {
      final original = composeStoryWithOptionalReference('Original account.', 'https://uc.edu.ph/lmcampus/');
      final edited = composeStoryWithOptionalReference(original, '');
      expect(StorySourceCodec.extract(edited), isNull);
      expect(edited, 'Original account.');
    });
  });
}
