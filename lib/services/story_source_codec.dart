import 'dart:convert';

/// Backwards-compatible source storage within community_submissions.story.
/// Does not change existing Firestore schema, permissions, or service APIs.
class StorySource {
  final String title;
  final String url;
  final String notes;
  const StorySource({
    required this.title,
    required this.url,
    required this.notes,
  });
  bool get isProvided =>
      title.trim().isNotEmpty &&
      (url.trim().isNotEmpty || notes.trim().isNotEmpty);
}

class StorySourceCodec {
  static const marker = '\n\n[HERITAGEBOT_SOURCE_V1]';

  static StorySource? extract(String story) {
    final index = story.lastIndexOf(marker);
    if (index < 0) return null;
    try {
      final data = jsonDecode(story.substring(index + marker.length).trim());
      if (data is! Map) return null;
      return StorySource(
        title: data['title']?.toString() ?? '',
        url: data['url']?.toString() ?? '',
        notes: data['notes']?.toString() ?? '',
      );
    } catch (_) {
      return null;
    }
  }

  static String contentOnly(String story) {
    final index = story.lastIndexOf(marker);
    return index < 0 || extract(story) == null
        ? story.trim()
        : story.substring(0, index).trim();
  }

  static String compose(String content, StorySource source) {
    return '${contentOnly(content)}$marker\n${jsonEncode({'title': source.title.trim(), 'url': source.url.trim(), 'notes': source.notes.trim()})}';
  }

  static String? validationError(StorySource source) {
    if (source.title.trim().length < 5) {
      return 'Name the source (publication, institution, or interviewee).';
    }
    final link = source.url.trim();
    if (link.isNotEmpty) {
      final parsed = Uri.tryParse(link);
      if (parsed == null || parsed.scheme != 'https' || parsed.host.isEmpty) {
        return 'Enter a valid https:// reference link.';
      }
    } else if (source.notes.trim().length < 30) {
      return 'Without a link, describe who supplied the oral/first-hand source and when (at least 30 characters).';
    }
    return null;
  }

  static String readable(StorySource? source) {
    if (source == null || !source.isProvided) {
      return 'Source missing. This older story needs a reference before approval.';
    }
    final lines = ['Source: ${source.title.trim()}'];
    lines.add(
      source.url.trim().isEmpty
          ? 'Type: Oral or first-hand source (not independently verified)'
          : 'Reference link: ${source.url.trim()}',
    );
    if (source.notes.trim().isNotEmpty)
      lines.add('Source details: ${source.notes.trim()}');
    return lines.join('\n');
  }
}
