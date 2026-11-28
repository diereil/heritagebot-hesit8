import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/contributor_review_notification.dart';

class ContributorNotificationService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> get _mine {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      throw StateError('Sign in to view contributor notifications.');
    }
    return _firestore
        .collection('contributor_notifications')
        .doc(user.uid)
        .collection('items');
  }

  Stream<List<ContributorReviewNotification>> watchMine() {
    return _mine
        .orderBy('createdAtMillis', descending: true)
        .limit(150)
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map(
                (doc) =>
                    ContributorReviewNotification.fromMap(doc.id, doc.data()),
              )
              .toList(),
        );
  }

  Future<void> setRead(String notificationId, {required bool read}) async {
    await _mine.doc(notificationId).update({
      'isRead': read,
      'readAtMillis': read ? DateTime.now().millisecondsSinceEpoch : 0,
    });
  }

  Future<void> deleteOne(String notificationId) =>
      _mine.doc(notificationId).delete();

  Future<void> markAllRead() async {
    // Firestore batched writes are intentionally kept under 500 operations.
    while (true) {
      final snapshot = await _mine
          .where('isRead', isEqualTo: false)
          .limit(300)
          .get();
      if (snapshot.docs.isEmpty) return;
      final batch = _firestore.batch();
      final now = DateTime.now().millisecondsSinceEpoch;
      for (final doc in snapshot.docs) {
        batch.update(doc.reference, {'isRead': true, 'readAtMillis': now});
      }
      await batch.commit();
    }
  }

  Future<void> clearAll() async {
    while (true) {
      final snapshot = await _mine.limit(300).get();
      if (snapshot.docs.isEmpty) return;
      final batch = _firestore.batch();
      for (final doc in snapshot.docs) {
        batch.delete(doc.reference);
      }
      await batch.commit();
    }
  }
}
