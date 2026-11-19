import 'package:flutter_test/flutter_test.dart';
import 'package:heritagebot/models/historical_content.dart';
import 'package:heritagebot/services/narrative_source_formatter.dart';

HistoricalContent record(String title, String url) => HistoricalContent(
  id: title, siteId: 'casa_gorordo', siteName: 'Casa Gorordo',
  title: title, content: 'Museum in historic Cebu.',
  sourceTitle: title, sourceUrl: url,
  category: 'historical_background', languageCode: 'en', sourceType: 'curated',
  sourceRefId: '', isApproved: true, embedding: const [0.2, 0.4],
  embeddingModel: 'test', createdAtMillis: 1, updatedAtMillis: 1,
);

void main() {
  final records = [
    record('Museum Official', 'https://www.casagorordomuseum.org/'),
    record('NHCP', 'https://philhistoricsites.nhcp.gov.ph/registry_database/casa-gorordo/'),
  ];
  test('only cites documents explicitly tagged in the generated story', () {
    final text = NarrativeSourceFormatter.attach('The museum is in Cebu [H1].', records);
    expect(text, contains('Museum Official'));
    expect(text, isNot(contains('• [H2] NHCP')));
    expect(NarrativeSourceFormatter.hasValidCitations('Fact [H1]', records), isTrue);
  });
  test('does not claim that uncited text has external references', () {
    final text = NarrativeSourceFormatter.attach('Uncited historical text', records);
    expect(text, contains('No approved source was cited'));
    expect(NarrativeSourceFormatter.hasValidCitations('Uncited historical text', records), isFalse);
  });
  test('does not accept fabricated source IDs', () {
    expect(NarrativeSourceFormatter.hasValidCitations('Fact [H9]', records), isFalse);
  });
  test('does not accept HTTP-only or missing source URL', () {
    final invalid = [record('Unlinked', '')];
    expect(NarrativeSourceFormatter.hasValidCitations('Claim [H1]', invalid), isFalse);
    expect(NarrativeSourceFormatter.attach('Claim [H1]', invalid),
       contains('No approved source was cited'));
  });
  test('does not duplicate citations after formatting multiple times', () {
    final formatted = NarrativeSourceFormatter.attach('Claim [H1]', records);
    expect(NarrativeSourceFormatter.attach(formatted, records).split('• [H1]').length, 2);
  });

  test('parses clickable links only for cited HTTPS evidence', () {
    final story = NarrativeSourceFormatter.attach('History backed by a source [H2].', records);
    final refs = NarrativeSourceFormatter.clickableReferences(story);
    expect(refs.length, 1);
    expect(refs.single.citationId, 'H2');
    expect(refs.single.title, 'NHCP');
    expect(refs.single.url.scheme, 'https');
    expect(refs.single.url.host, 'philhistoricsites.nhcp.gov.ph');
  });
  test('does not turn fallback text into tappable source links', () {
    final story = NarrativeSourceFormatter.attach('No evidence available.', records);
    expect(NarrativeSourceFormatter.clickableReferences(story), isEmpty);
  });
  test('rejects uncited or unsafe reference footer URLs', () {
    const forged = 'Claim [H1].\n\nREFERENCES USED BY HERITAGEBOT RAG\n'
      '• [H1] HTTP link — http://example.com/fake\n'
      '• [H2] Uncited — https://example.com/uncited\n'
      '• [H1] User-info — https://user@example.com/unsafe';
    expect(NarrativeSourceFormatter.clickableReferences(forged), isEmpty);
  });
  test('keeps source links after translation with preserved footer', () {
    final story = NarrativeSourceFormatter.attach('Ang museyo [H1].', records);
    expect(NarrativeSourceFormatter.clickableReferences(story).single.url.host,
      'www.casagorordomuseum.org');
  });
}
