class ContributorReviewNotification {
  final String id;
  final String submissionId;
  final String storyTitle;
  final String status;
  final String adminFeedback;
  final int createdAtMillis;
  final bool isRead;

  const ContributorReviewNotification({
    required this.id,
    required this.submissionId,
    required this.storyTitle,
    required this.status,
    required this.adminFeedback,
    required this.createdAtMillis,
    required this.isRead,
  });

  bool get isApproved => status == 'approved';
  bool get isRejected => status == 'rejected';

  String get heading => isApproved
      ? 'Your heritage story was approved'
      : isRejected
      ? 'Your heritage story was rejected'
      : 'Heritage story review update';

  factory ContributorReviewNotification.fromMap(
    String documentId,
    Map<String, dynamic> map,
  ) {
    final rawTime = map['createdAtMillis'];
    return ContributorReviewNotification(
      id: documentId,
      submissionId: map['submissionId']?.toString() ?? '',
      storyTitle: map['storyTitle']?.toString() ?? 'Heritage story',
      status: map['status']?.toString() ?? '',
      adminFeedback: map['adminFeedback']?.toString() ?? '',
      createdAtMillis: rawTime is num ? rawTime.toInt() : 0,
      isRead: map['isRead'] == true,
    );
  }
}
