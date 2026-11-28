import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/community_submission.dart';

class CommunitySubmissionService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> get _collection =>
      _firestore.collection('community_submissions');

  String createSubmissionId() => _collection.doc().id;

  User get _currentUser {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      throw FirebaseAuthException(
        code: 'not-logged-in',
        message: 'Please log in before using community submissions.',
      );
    }

    return user;
  }

  Future<List<CommunitySubmission>> getMySubmissions() async {
    final user = _currentUser;

    final snapshot = await _collection
        .where('contributorId', isEqualTo: user.uid)
        .get();

    final submissions = snapshot.docs
        .map(
          (doc) => CommunitySubmission.fromMap(doc.data(), documentId: doc.id),
        )
        .toList();

    submissions.sort((a, b) => b.createdAtMillis.compareTo(a.createdAtMillis));

    return submissions;
  }

  Future<CommunitySubmission> submitStory({
    required String submissionId,
    required String contributorName,
    required String heritagePlaceId,
    required String heritagePlaceName,
    required String title,
    required String story,
    required List<String> imageUrls,
    required List<String> videoUrls,
  }) async {
    final user = _currentUser;

    final reference = _collection.doc(submissionId);
    final now = DateTime.now().millisecondsSinceEpoch;

    final submission = CommunitySubmission(
      id: submissionId,
      contributorId: user.uid,
      contributorName: contributorName.trim().isEmpty
          ? (user.displayName?.trim().isNotEmpty == true
                ? user.displayName!.trim()
                : 'Community Contributor')
          : contributorName.trim(),
      contributorEmail: user.email?.trim() ?? '',
      heritagePlaceId: heritagePlaceId,
      heritagePlaceName: heritagePlaceName,
      title: title.trim(),
      story: story.trim(),
      status: CommunitySubmissionStatus.pending,
      adminFeedback: '',
      imageUrls: imageUrls,
      videoUrls: videoUrls,
      createdAtMillis: now,
      updatedAtMillis: now,
    );

    await reference.set(submission.toMap());

    return submission;
  }

  Future<void> updatePendingSubmission({
    required CommunitySubmission submission,
    required String heritagePlaceId,
    required String heritagePlaceName,
    required String title,
    required String story,
    required List<String> imageUrls,
    required List<String> videoUrls,
  }) async {
    final user = _currentUser;

    if (submission.contributorId != user.uid) {
      throw FirebaseException(
        plugin: 'cloud_firestore',
        code: 'permission-denied',
        message: 'You can only edit your own submission.',
      );
    }

    if (submission.status != CommunitySubmissionStatus.pending) {
      throw StateError('Only pending submissions can be edited.');
    }

    final safeTitle = title.trim();
    final safeStory = story.trim();

    if (safeTitle.length < 3) {
      throw ArgumentError('Please enter a story title.');
    }

    if (safeStory.length < 20) {
      throw ArgumentError(
        'Please write a more complete heritage story before saving.',
      );
    }

    await _collection.doc(submission.id).update({
      'heritagePlaceId': heritagePlaceId,
      'heritagePlaceName': heritagePlaceName,
      'title': safeTitle,
      'story': safeStory,
      'imageUrls': imageUrls,
      'videoUrls': videoUrls,
      'status': CommunitySubmissionStatus.pending,
      'updatedAtMillis': DateTime.now().millisecondsSinceEpoch,
    });
  }

  Future<void> deletePendingSubmission(CommunitySubmission submission) async {
    final user = _currentUser;

    if (submission.contributorId != user.uid) {
      throw FirebaseException(
        plugin: 'cloud_firestore',
        code: 'permission-denied',
        message: 'You can only delete your own submission.',
      );
    }

    if (submission.status != CommunitySubmissionStatus.pending) {
      throw StateError('Only pending submissions can be deleted.');
    }

    await _collection.doc(submission.id).delete();
  }

  /// Removes a community submission from the administrator review screen.
  ///
  /// Firestore Security Rules enforce that reviewed/approved stories can
  /// only be deleted by an authorized administrator. This retains the
  /// method called by the existing Admin review UI.
  Future<void> deleteSubmissionAsAdmin(String submissionId) async {
    _currentUser; // Require an authenticated account.

    if (submissionId.trim().isEmpty) {
      throw ArgumentError('Submission ID is required.');
    }

    await _collection.doc(submissionId).delete();
  }

  Future<List<CommunitySubmission>> getApprovedSubmissions() async {
    _currentUser;

    final snapshot = await _collection
        .where('status', isEqualTo: CommunitySubmissionStatus.approved)
        .get();

    final submissions = snapshot.docs
        .map(
          (doc) => CommunitySubmission.fromMap(doc.data(), documentId: doc.id),
        )
        .toList();

    submissions.sort((a, b) => b.updatedAtMillis.compareTo(a.updatedAtMillis));

    return submissions;
  }

  Future<List<CommunitySubmission>> getAllSubmissions() async {
    _currentUser;

    final snapshot = await _collection.get();

    final submissions = snapshot.docs
        .map(
          (doc) => CommunitySubmission.fromMap(doc.data(), documentId: doc.id),
        )
        .toList();

    submissions.sort((a, b) => b.createdAtMillis.compareTo(a.createdAtMillis));

    return submissions;
  }

  /// Review a submission and write its contributor bell notification atomically.
  ///
  /// Both records are stored through the signed-in administrator's Firestore
  /// client, so Firebase Spark works without Cloud Functions or Gmail SMTP.
  /// The matching Firestore Security Rules must be published first.
  Future<void> reviewSubmission({
    required String submissionId,
    required String status,
    required String adminFeedback,
  }) async {
    _currentUser;

    if (status != CommunitySubmissionStatus.approved &&
        status != CommunitySubmissionStatus.rejected) {
      throw ArgumentError('Review status must be approved or rejected.');
    }

    final submissionRef = _collection.doc(submissionId);
    final feedback = adminFeedback.trim();

    await _firestore.runTransaction<void>((transaction) async {
      // Every document read must be before the transaction's writes.
      final snapshot = await transaction.get(submissionRef);
      if (!snapshot.exists || snapshot.data() == null) {
        throw StateError('The community story no longer exists.');
      }
      final current = snapshot.data()!;
      final previousStatus = current['status']?.toString() ?? '';
      final contributorId = current['contributorId']?.toString().trim() ?? '';
      final title = current['title']?.toString().trim() ?? '';
      if (contributorId.isEmpty) {
        throw StateError('Cannot notify a story without a contributor.');
      }

      final now = DateTime.now().millisecondsSinceEpoch;
      transaction.update(submissionRef, {
        'status': status,
        'adminFeedback': feedback,
        'updatedAtMillis': now,
      });

      // Only an actual status change creates a new notification.
      // This stops repeated reviews or feedback-only edits from spamming users.
      if (previousStatus != status) {
        final noticeRef = _firestore
            .collection('contributor_notifications')
            .doc(contributorId)
            .collection('items')
            .doc();
        transaction.set(noticeRef, {
          'submissionId': submissionId,
          'storyTitle': title.isEmpty ? 'Heritage story' : title,
          'status': status,
          'adminFeedback': feedback,
          'createdAtMillis': now,
          'isRead': false,
          'readAtMillis': 0,
        });
      }
    });
  }
}
