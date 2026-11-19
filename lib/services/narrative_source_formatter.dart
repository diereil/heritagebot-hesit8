import '../models/historical_content.dart';

/// Text citations are intentionally tied to the *retrieved records* and the
/// IDs actually included by the Gemini response; no hard-coded "official"
/// references are added after generation.

/// One HTTPS source from the RAG reference footer of a generated narrative.
/// The footer is produced from retrieved, cited knowledge-base documents.
class NarrativeReferenceLink {
  final String citationId;
  final String title;
  final Uri url;

  const NarrativeReferenceLink({
    required this.citationId,
    required this.title,
    required this.url,
  });
}

class NarrativeSourceFormatter {
  static const marker = '\n\nREFERENCES USED BY HERITAGEBOT RAG\n';
  static final RegExp citationPattern = RegExp(r'\[H(\d+)\]');

  static String storyOnly(String narrative) {
    final index = narrative.lastIndexOf(marker);
    return index < 0 ? narrative.trim() : narrative.substring(0, index).trim();
  }

  static List<int> citedIndexes(String narrative, int documentCount) {
    final indexes = <int>[];
    final seen = <int>{};
    for (final match in citationPattern.allMatches(storyOnly(narrative))) {
      final id = int.tryParse(match.group(1) ?? '');
      if (id == null || id < 1 || id > documentCount || !seen.add(id)) continue;
      indexes.add(id - 1);
    }
    return indexes;
  }

  static bool hasValidCitations(
    String narrative,
    List<HistoricalContent> docs,
  ) {
    return citedIndexes(narrative, docs.length).any((index) {
      final item = docs[index];
      final uri = Uri.tryParse(item.sourceUrl.trim());
      return item.isApproved &&
          item.sourceTitle.trim().isNotEmpty &&
          uri != null &&
          uri.scheme == 'https' &&
          uri.host.isNotEmpty;
    });
  }

  /// Extract only the HTTPS links cited by [Hn] markers in the story itself.
  /// We never turn a placeholder or an arbitrary uncited footer link into a
  /// clickable historical reference.
  static List<NarrativeReferenceLink> clickableReferences(String narrative) {
    final footerPosition = narrative.lastIndexOf(marker);
    if (footerPosition < 0) return const <NarrativeReferenceLink>[];

    final citedIds = citationPattern
        .allMatches(storyOnly(narrative))
        .map((match) => 'H${match.group(1)}')
        .toSet();
    final footer = narrative.substring(footerPosition + marker.length);
    final entries = RegExp(
      r'^•\s*\[(H\d+)\]\s+(.+?)\s+—\s+(https://\S+)\s*$',
      multiLine: true,
    );
    final links = <NarrativeReferenceLink>[];
    final seen = <String>{};

    for (final match in entries.allMatches(footer)) {
      final citationId = match.group(1)!;
      final title = match.group(2)!.trim();
      final rawUrl = match.group(3)!.trim();
      final parsed = Uri.tryParse(rawUrl);
      if (!citedIds.contains(citationId) ||
          title.isEmpty ||
          parsed == null ||
          parsed.scheme != 'https' ||
          parsed.host.isEmpty ||
          parsed.userInfo.isNotEmpty) {
        continue;
      }
      if (seen.add('$citationId|$rawUrl')) {
        links.add(
          NarrativeReferenceLink(
            citationId: citationId,
            title: title,
            url: parsed,
          ),
        );
      }
    }
    return links;
  }

  static String attach(String narrative, List<HistoricalContent> docs) {
    final cited = citedIndexes(narrative, docs.length);
    final refs = <String>[];
    final seen = <String>{};
    for (final idx in cited) {
      final item = docs[idx];
      final uri = Uri.tryParse(item.sourceUrl.trim());
      if (!item.isApproved ||
          uri == null ||
          uri.scheme != 'https' ||
          uri.host.isEmpty ||
          item.sourceTitle.trim().isEmpty)
        continue;
      final citation =
          '[H${idx + 1}] ${item.sourceTitle.trim()} — ${item.sourceUrl.trim()}';
      if (seen.add(citation)) refs.add('• $citation');
    }
    if (refs.isEmpty) {
      return '${storyOnly(narrative)}$marker'
          '• No approved source was cited for this narrative. '
          'Historical claims must be verified before use.';
    }
    return '${storyOnly(narrative)}$marker${refs.join('\n')}';
  }
}
