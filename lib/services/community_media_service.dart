import 'dart:convert';
import 'dart:io';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';

class CommunityMediaService {
  static const int maxImages = 5;
  static const int maxVideos = 2;
  static const int maxImageBytes = 10 * 1024 * 1024;
  static const int maxVideoBytes = 60 * 1024 * 1024;

  static const String _cloudName = String.fromEnvironment(
    'CLOUDINARY_CLOUD_NAME',
  );

  static const String _uploadPreset = String.fromEnvironment(
    'CLOUDINARY_UPLOAD_PRESET',
  );

  // ============================================================
  // IMAGE FORMAT VALIDATION
  // FIX FOR TEST CASE 054
  // ============================================================

  static const String _unsupportedImageMessage =
      'Unsupported image file type. '
      'Only JPG, JPEG, PNG, WebP, HEIC, and HEIF '
      'images are allowed.';

  static bool _startsWith(List<int> bytes, List<int> signature) {
    if (bytes.length < signature.length) {
      return false;
    }

    for (var i = 0; i < signature.length; i++) {
      if (bytes[i] != signature[i]) {
        return false;
      }
    }

    return true;
  }

  static Future<void> _validateImageFormat(File file) async {
    const allowedExtensions = {'jpg', 'jpeg', 'png', 'webp', 'heic', 'heif'};

    final fileName = file.path.split(RegExp(r'[/\\]')).last;
    final extension = fileName.contains('.')
        ? fileName.split('.').last.toLowerCase()
        : '';

    // STEP 1: Reject unsupported extensions.
    // Example: heritage_tour_setup.exe

    if (!allowedExtensions.contains(extension)) {
      throw const FormatException(_unsupportedImageMessage);
    }

    // STEP 2: Read the first 16 bytes to verify
    // the actual image format.
    //
    // This prevents an executable renamed to
    // image.png from being accepted.

    final reader = await file.open(mode: FileMode.read);

    late final List<int> header;

    try {
      header = await reader.read(16);
    } finally {
      await reader.close();
    }

    // PNG signature
    final isPng = _startsWith(header, [137, 80, 78, 71, 13, 10, 26, 10]);

    // JPEG signature
    final isJpeg = _startsWith(header, [255, 216, 255]);

    // WebP signature
    final isWebp =
        header.length >= 12 &&
        utf8.decode(header.sublist(0, 4), allowMalformed: true) == 'RIFF' &&
        utf8.decode(header.sublist(8, 12), allowMalformed: true) == 'WEBP';

    // HEIC / HEIF container signature
    final isHeif =
        header.length >= 12 &&
        utf8.decode(header.sublist(4, 8), allowMalformed: true) == 'ftyp' &&
        {
          'heic',
          'heix',
          'hevc',
          'hevx',
          'mif1',
          'msf1',
        }.contains(utf8.decode(header.sublist(8, 12), allowMalformed: true));

    final bool validFormat;

    switch (extension) {
      case 'png':
        validFormat = isPng;
        break;

      case 'jpg':
      case 'jpeg':
        validFormat = isJpeg;
        break;

      case 'webp':
        validFormat = isWebp;
        break;

      case 'heic':
      case 'heif':
        validFormat = isHeif;
        break;

      default:
        validFormat = false;
    }

    if (!validFormat) {
      throw const FormatException(_unsupportedImageMessage);
    }
  }

  // ============================================================
  // FIREBASE AUTHENTICATION
  // ============================================================

  User get _currentUser {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      throw FirebaseAuthException(
        code: 'not-logged-in',
        message: 'Please log in before uploading media.',
      );
    }

    return user;
  }

  // ============================================================
  // CLOUDINARY CONFIGURATION
  // ============================================================

  void _ensureConfigured() {
    if (_cloudName.trim().isEmpty || _uploadPreset.trim().isEmpty) {
      throw Exception(
        'Cloudinary is not configured. Run HeritageBot with '
        '--dart-define=CLOUDINARY_CLOUD_NAME=YOUR_CLOUD_NAME and '
        '--dart-define=CLOUDINARY_UPLOAD_PRESET=YOUR_UNSIGNED_PRESET.',
      );
    }
  }

  // ============================================================
  // UPLOAD IMAGES
  // ============================================================

  Future<List<String>> uploadImages({
    required String submissionId,
    required List<XFile> images,
    void Function(int uploaded, int total)? onProgress,
  }) async {
    _ensureConfigured();

    if (images.length > maxImages) {
      throw ArgumentError('You can upload up to $maxImages photos.');
    }

    final user = _currentUser;
    final urls = <String>[];

    for (var index = 0; index < images.length; index++) {
      final image = images[index];
      final file = File(image.path);

      // Check whether the file exists.
      if (!await file.exists()) {
        throw Exception('A selected photo could not be found.');
      }

      // Check the 10 MB image-size limit.
      final size = await file.length();

      if (size > maxImageBytes) {
        throw Exception('Each photo must be 10 MB or smaller.');
      }

      // FIX FOR CASE-054:
      // Validate the file type before uploading.
      //
      // Unsupported files such as .exe are rejected
      // here and never reach Cloudinary.

      await _validateImageFormat(file);

      // Upload only validated images.
      final url = await _uploadFile(
        file: file,
        resourceType: 'image',
        folder:
            'heritagebot/community_submissions/'
            '${user.uid}/$submissionId/images',
      );

      urls.add(url);

      onProgress?.call(index + 1, images.length);
    }

    return urls;
  }

  // ============================================================
  // UPLOAD VIDEOS
  // ============================================================

  Future<List<String>> uploadVideos({
    required String submissionId,
    required List<XFile> videos,
    void Function(int uploaded, int total)? onProgress,
  }) async {
    _ensureConfigured();

    if (videos.length > maxVideos) {
      throw ArgumentError('You can upload up to $maxVideos videos.');
    }

    final user = _currentUser;
    final urls = <String>[];

    for (var index = 0; index < videos.length; index++) {
      final video = videos[index];
      final file = File(video.path);

      if (!await file.exists()) {
        throw Exception('A selected video could not be found.');
      }

      final size = await file.length();

      if (size > maxVideoBytes) {
        throw Exception('Each video must be 60 MB or smaller.');
      }

      final url = await _uploadFile(
        file: file,
        resourceType: 'video',
        folder:
            'heritagebot/community_submissions/'
            '${user.uid}/$submissionId/videos',
      );

      urls.add(url);

      onProgress?.call(index + 1, videos.length);
    }

    return urls;
  }

  // ============================================================
  // CLOUDINARY FILE UPLOAD
  // ============================================================

  Future<String> _uploadFile({
    required File file,
    required String resourceType,
    required String folder,
  }) async {
    final endpoint = Uri.parse(
      'https://api.cloudinary.com/v1_1/'
      '$_cloudName/$resourceType/upload',
    );

    final request = http.MultipartRequest('POST', endpoint)
      ..fields['upload_preset'] = _uploadPreset
      ..fields['folder'] = folder
      ..files.add(await http.MultipartFile.fromPath('file', file.path));

    final streamedResponse = await request.send();

    final responseBody = await streamedResponse.stream.bytesToString();

    Map<String, dynamic> decoded = {};

    try {
      decoded = jsonDecode(responseBody) as Map<String, dynamic>;
    } catch (_) {
      // Keep decoded empty and report
      // the raw HTTP failure below.
    }

    if (streamedResponse.statusCode < 200 ||
        streamedResponse.statusCode >= 300) {
      final cloudinaryMessage = (decoded['error'] is Map<String, dynamic>)
          ? (decoded['error'] as Map<String, dynamic>)['message']?.toString()
          : null;

      throw Exception(
        cloudinaryMessage?.trim().isNotEmpty == true
            ? cloudinaryMessage!
            : 'Cloudinary upload failed with HTTP '
                  '${streamedResponse.statusCode}.',
      );
    }

    final secureUrl = decoded['secure_url']?.toString().trim() ?? '';

    if (secureUrl.isEmpty) {
      throw Exception(
        'Cloudinary uploaded the file but did not '
        'return a secure URL.',
      );
    }

    return secureUrl;
  }

  // ============================================================
  // DELETE MEDIA
  // ============================================================

  Future<void> deleteMediaUrls(Iterable<String> urls) async {
    // Cloudinary unsigned client uploads do not
    // safely expose destructive account credentials
    // in the Flutter application.
    //
    // The Firestore submission can still be deleted.
    //
    // Media cleanup can be performed from the
    // Cloudinary Media Library or moved to
    // a secure backend later.
  }
}
