
// HERITAGEBOT - INTEGRATION TEST INT-022
//
// Proponent: James Stephen O. Ramos
// Module: Story Submission + Media Storage
// Description: Upload supporting photo or video
// Expected: Media attaches to correct submission
//
// FIX: Use test(), NOT testWidgets().
// Real temporary files need real asynchronous I/O.
//
// Real CommunityMediaService and
// CommunitySubmissionService.
// Simulated Cloudinary HTTP response.
// In-memory Firebase.
// No production lib/ changes.

import 'dart:convert';
import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:image_picker/image_picker.dart';

import 'package:heritagebot/models/community_submission.dart';
import 'package:heritagebot/models/user_profile.dart';
import 'package:heritagebot/services/community_media_service.dart';
import 'package:heritagebot/services/community_submission_service.dart';
import 'package:heritagebot/services/user_service.dart';

import '../support/admin_operations_flow.dart';

const account = FakeAuthAccount(
  uid: 'int022-contributor',
  email: 'int022.contributor@heritagebot.test',
  password: 'Int022TestPassword!',
  displayName: 'INT-022 Contributor',
  emailVerified: true,
);

const submissionId = 'int022-story';

const photoUrl =
    'https://res.cloudinary.com/heritagebot-test/'
    'image/upload/int022/heritage-photo.png';

const storyText =
    'During my visit to Fort San Pedro, I explored '
    'the historical surroundings and learned why '
    'protecting heritage sites is important for Cebu. '
    'This personal experience encouraged me to '
    'appreciate local cultural history and landmarks.';

late HeritageBotTestBackend backend;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    backend = await HeritageBotTestBackend.install(
      accounts: [account],
    );
  });

  setUp(() async {
    await backend.reset();
  });

  // IMPORTANT:
  // test() uses normal async I/O.
  // testWidgets() may hang on File.writeAsBytes().
  test(
    'INT-022 - Upload supporting photo or video',
    () async {
      const cloudName = String.fromEnvironment(
        'CLOUDINARY_CLOUD_NAME',
      );

      const uploadPreset = String.fromEnvironment(
        'CLOUDINARY_UPLOAD_PRESET',
      );

      expect(
        cloudName,
        'heritagebot-test',
      );

      expect(
        uploadPreset,
        'heritagebot-test-preset',
      );

      // 1. Authenticate contributor.
      print('INT-022: Authenticating contributor...');

      await signInBeforeLaunch(account);

      await UserService().savePublicProfile(
        firebaseUser: FirebaseAuth.instance.currentUser!,
        fullName: 'INT-022 Contributor',
        role: UserRoles.communityContributor,
        preferredLanguage: 'en',
      );

      // 2. Create a real temporary PNG file.
      print('INT-022: Creating temporary image...');

      final tempDir =
          await Directory.systemTemp.createTemp(
        'heritagebot-int022-',
      ).timeout(const Duration(seconds: 15));

      final photo = File(
        '${tempDir.path}${Platform.pathSeparator}'
        'heritage-photo.png',
      );

      const pngBase64 =
          'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJ'
          'AAAADUlEQVQIHWP4z8DwHwAFgAI/ScL/nwAAAABJRU5ErkJggg==';

      await photo.writeAsBytes(
        base64Decode(pngBase64),
        flush: true,
      ).timeout(const Duration(seconds: 15));

      expect(await photo.exists(), isTrue);
      expect(await photo.length(), greaterThan(0));

      var uploadCalls = 0;
      var uploadedBody = '';
      var uploadEndpoint = '';

      // 3. Simulate the Cloudinary HTTP response.
      final mockClient = MockClient(
        (http.Request request) async {
          final url = request.url;

          if (url.host == 'api.cloudinary.com' &&
              url.path.endsWith('/image/upload')) {
            uploadCalls++;
            uploadEndpoint = url.toString();

            uploadedBody = latin1.decode(
              request.bodyBytes,
            );

            print(
              'INT-022: Mock Cloudinary request received.',
            );

            return http.Response(
              jsonEncode({
                'secure_url': photoUrl,
                'public_id':
                    'heritagebot/community_submissions/'
                    '${account.uid}/$submissionId/'
                    'images/heritage-photo',
              }),
              200,
              headers: const {
                'content-type': 'application/json',
              },
            );
          }

          throw StateError(
            'INT-022 unexpected HTTP request: $url',
          );
        },
      );

      try {
        await http.runWithClient(() async {
          // 4. Call the actual media upload service.
          print('INT-022: Calling real media service...');

          final imageUrls =
              await CommunityMediaService().uploadImages(
            submissionId: submissionId,
            images: [XFile(photo.path)],
          ).timeout(const Duration(seconds: 15));

          print(
            'INT-022: Upload response received: $imageUrls',
          );

          // 5. Attach the uploaded URL
          // using the real submission service.
          final submission =
              await CommunitySubmissionService()
                  .submitStory(
            submissionId: submissionId,
            contributorName: 'INT-022 Contributor',
            heritagePlaceId: 'fort_san_pedro',
            heritagePlaceName: 'Fort San Pedro',
            title: 'INT-022 Heritage Photo Submission',
            story: storyText,
            imageUrls: imageUrls,
            videoUrls: const [],
          ).timeout(const Duration(seconds: 15));

          print('INT-022: Submission saved.');

          // 6. Read Firestore directly.
          final doc = await FirebaseFirestore.instance
              .collection('community_submissions')
              .doc(submissionId)
              .get();

          final data = doc.data();

          // 7. Verify an actual upload request
          // reached the mocked Cloudinary endpoint.
          final correctFolder =
              uploadedBody.contains(
            'heritagebot/community_submissions/'
            '${account.uid}/$submissionId/images',
          );

          final mediaUploaded =
              uploadCalls == 1 &&
              uploadEndpoint.contains('/image/upload') &&
              uploadedBody.contains('upload_preset') &&
              uploadedBody.contains(
                'heritagebot-test-preset',
              ) &&
              correctFolder &&
              imageUrls.length == 1 &&
              imageUrls.single == photoUrl;

          // 8. Verify the returned media URL
          // is associated with the correct story.
          final correctSubmissionAssociation =
              doc.exists &&
              submission.id == submissionId &&
              submission.status ==
                  CommunitySubmissionStatus.pending &&
              data?['contributorId'] == account.uid &&
              data?['heritagePlaceId'] ==
                  'fort_san_pedro' &&
              data?['imageUrls'] is List &&
              (data!['imageUrls'] as List).contains(
                photoUrl,
              );

          printOnFailure(
            'INT-022 results:\n'
            'mediaUploaded=$mediaUploaded\n'
            'correctSubmissionAssociation='
            '$correctSubmissionAssociation\n'
            'Upload calls=$uploadCalls\n'
            'Endpoint=$uploadEndpoint\n'
            'Correct folder=$correctFolder\n'
            'Saved record=$data',
          );

          // 9. Original expected results.
          expect(
            mediaUploaded,
            isTrue,
            reason:
                'INT-022: Photo upload must '
                'return a valid Cloudinary URL.',
          );

          expect(
            correctSubmissionAssociation,
            isTrue,
            reason:
                'INT-022: Photo URL must be saved '
                'with the correct pending submission.',
          );

          print('INT-022: All assertions passed.');
        }, () => mockClient);
      } finally {
        mockClient.close();

        if (await tempDir.exists()) {
          await tempDir.delete(recursive: true);
        }
      }
    },
  );
}
