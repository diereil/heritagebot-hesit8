import 'story_source_codec.dart';

/// Empty source URL is allowed. A supplied URL must be verifiable HTTPS.
String? validateOptionalStorySourceUrl(String value) {
  final url = value.trim();
  if (url.isEmpty) return null;
  final uri = Uri.tryParse(url);
  if (uri == null ||
      uri.scheme != 'https' ||
      uri.host.isEmpty ||
      !uri.host.contains('.') ||
      uri.userInfo.isNotEmpty) {
    return 'Enter a valid HTTPS source URL or leave this field blank.';
  }
  return null;
}

/// No source metadata is appended if no reference is provided.
/// Administrators can still review and reject unsupported claims.
String composeStoryWithOptionalReference(String story, String sourceUrl) {
  final url = sourceUrl.trim();
  if (url.isEmpty) return StorySourceCodec.contentOnly(story);
  final error = validateOptionalStorySourceUrl(url);
  if (error != null) throw FormatException(error);
  final uri = Uri.parse(url);
  return StorySourceCodec.compose(
    StorySourceCodec.contentOnly(story),
    StorySource(
      title: uri.host.replaceFirst(RegExp(r'^www\.'), ''),
      url: url,
      notes: '',
    ),
  );
}
