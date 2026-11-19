import 'package:flutter_test/flutter_test.dart';
import 'package:heritagebot/services/story_source_codec.dart';
import 'package:heritagebot/services/narrative_source_formatter.dart';

void main() {
  test('older community stories remain readable and explicitly uncited', () {
    expect(StorySourceCodec.extract('Original local history'), isNull);
    expect(StorySourceCodec.contentOnly('Original local history'), 'Original local history');
  });

  test('source metadata round-trips without showing it in the story body', () {
    const source = StorySource(title: 'Cebu City Heritage Office',
      url: 'https://example.org/cebu-history', notes: 'Local history publication');
    final saved = StorySourceCodec.compose('Heritage site story.', source);
    expect(StorySourceCodec.contentOnly(saved), 'Heritage site story.');
    expect(StorySourceCodec.extract(saved)?.title, source.title);
    expect(StorySourceCodec.extract(saved)?.url, source.url);
    expect(StorySourceCodec.validationError(source), isNull);
  });

  test('oral sources require substantive provenance if no link', () {
    const incomplete = StorySource(title: 'Person interviewed', url: '', notes: 'Unknown');
    expect(StorySourceCodec.validationError(incomplete), isNotNull);
    const complete = StorySource(title: 'Local resident interviewed', url: '',
        notes: 'Recorded conversation on June 1, 2026, at the site.');
    expect(StorySourceCodec.validationError(complete), isNull);
  });

  test('narration is read without citation URLs', () {
    final cited = NarrativeSourceFormatter.attach('Narrative text.', const []);
    expect(cited.contains('REFERENCES USED'), isTrue);
    expect(NarrativeSourceFormatter.storyOnly(cited), 'Narrative text.');
  });
}
