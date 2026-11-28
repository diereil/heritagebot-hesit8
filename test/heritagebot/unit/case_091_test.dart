
// HERITAGEBOT - TEST CASE 091
//
// Proponent: Shawn Guillmar C. Morales
// Module: Heritage Site Management
// Unit: Upload Heritage Media
//
// Description:
// Validate supported and unsupported media file types.
//
// Expected:
// 1. Invalid media files are rejected.
// 2. Supported image files are accepted.
// 3. Supported video files are accepted.
//
// TEST TYPE:
// Unit Test - Test-Only Media Validation
//
// IMPORTANT:
// This tests a validation function defined
// inside the test file, NOT the production
// HeritageBot upload implementation.
//
// No Firebase.
// No Cloudinary.
// No emulator.
// No production lib/ modifications.

import 'package:flutter_test/flutter_test.dart';

// --------------------------------------------------
// TEST-ONLY MEDIA VALIDATOR
// --------------------------------------------------

bool isSupportedHeritageMedia(String filename) {
  final normalized = filename.trim().toLowerCase();

  // Reject filenames without a valid extension.
  final dotIndex = normalized.lastIndexOf('.');

  if (dotIndex <= 0 ||
      dotIndex == normalized.length - 1) {
    return false;
  }

  final extension = normalized.substring(dotIndex + 1);

  const supportedExtensions = <String>{
    'jpg',
    'jpeg',
    'png',
    'webp',
    'heic',
    'mp4',
    'mov',
  };

  return supportedExtensions.contains(extension);
}

// --------------------------------------------------
// MAIN TEST
// --------------------------------------------------

void main() {
  group('CASE-091 - Media file type validation', () {
    test(
      'CASE-091 - Reject invalid media files',
      () {
        // STEP 1: Prepare invalid media.
        const invalidFiles = <String>[
          'fort_tour_installer.exe',
          'heritage_report.pdf',
          'database_backup.zip',
          'malicious_script.js',
          'setup.bat',
          'document.docx',
          'unknown_file',
          'invalid.xyz',
        ];

        // STEP 2: Validate each file.
        final rejectedFiles = invalidFiles.where(
          (file) => !isSupportedHeritageMedia(file),
        ).toList();

        final invalidMediaRejected =
            rejectedFiles.length == invalidFiles.length;

        // STEP 3: Print observed results.
        print('CASE-091 Invalid Files=$invalidFiles');
        print('CASE-091 Rejected Files=$rejectedFiles');

        // STEP 4: Assert expected result.
        expect(
          invalidMediaRejected,
          isTrue,
          reason:
              'CASE-091: All unsupported media '
              'file extensions must be rejected.',
        );
      },
    );

    test(
      'CASE-091 - Accept supported image files',
      () {
        const validImages = <String>[
          'fort_san_pedro.jpg',
          'magellans_cross.jpeg',
          'casa_gorordo.png',
          'heritage_monument.webp',
          'historical_photo.heic',
        ];

        final acceptedImages = validImages.where(
          isSupportedHeritageMedia,
        ).toList();

        final supportedImagesAccepted =
            acceptedImages.length == validImages.length;

        print('CASE-091 Accepted Images=$acceptedImages');

        expect(
          supportedImagesAccepted,
          isTrue,
          reason:
              'CASE-091: Supported image '
              'extensions must be accepted.',
        );
      },
    );

    test(
      'CASE-091 - Accept supported video files',
      () {
        const validVideos = <String>[
          'fort_san_pedro.mp4',
          'heritage_tour.mov',
        ];

        final acceptedVideos = validVideos.where(
          isSupportedHeritageMedia,
        ).toList();

        final supportedVideosAccepted =
            acceptedVideos.length == validVideos.length;

        print('CASE-091 Accepted Videos=$acceptedVideos');

        expect(
          supportedVideosAccepted,
          isTrue,
          reason:
              'CASE-091: Supported video '
              'extensions must be accepted.',
        );
      },
    );

    test(
      'CASE-091 - Verify complete media validation',
      () {
        // Invalid executable.
        const invalidFile = 'fort_tour_installer.exe';

        // Valid photo.
        const validImage = 'fort_san_pedro.jpg';

        // Valid video.
        const validVideo = 'heritage_tour.mp4';

        final invalidMediaRejected =
            !isSupportedHeritageMedia(invalidFile);

        final validImageAccepted =
            isSupportedHeritageMedia(validImage);

        final validVideoAccepted =
            isSupportedHeritageMedia(validVideo);

        final observed = <String, bool>{
          'invalidMediaRejected': invalidMediaRejected,
          'validImageAccepted': validImageAccepted,
          'validVideoAccepted': validVideoAccepted,
        };

        print(
          '\n========== CASE-091 RESULT ==========\n'
          'Observed=$observed\n'
          'Invalid File=$invalidFile\n'
          'Valid Image=$validImage\n'
          'Valid Video=$validVideo\n'
          '====================================\n',
        );

        expect(
          observed['invalidMediaRejected'],
          equals(true),
        );

        expect(
          observed['validImageAccepted'],
          equals(true),
        );

        expect(
          observed['validVideoAccepted'],
          equals(true),
        );
      },
    );
  });
}
