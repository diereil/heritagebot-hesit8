import 'package:flutter_test/flutter_test.dart';
import 'package:heritagebot/models/contributor_review_notification.dart';

void main() {
  test('approved submission becomes approval notification', () {
    final notice = ContributorReviewNotification.fromMap('n1', {
      'submissionId': 's1',
      'storyTitle': 'Fort San Pedro',
      'status': 'approved',
      'adminFeedback': 'Good source.',
      'createdAtMillis': 1763590000000,
      'isRead': false,
    });
    expect(notice.isApproved, true);
    expect(notice.isRead, false);
    expect(notice.storyTitle, 'Fort San Pedro');
    expect(notice.heading, contains('approved'));
  });

  test('rejected story stays rejected and read status loads', () {
    final notice = ContributorReviewNotification.fromMap('n2', {
      'status': 'rejected',
      'isRead': true,
      'createdAtMillis': 1,
    });
    expect(notice.isRejected, true);
    expect(notice.isRead, true);
    expect(notice.heading, contains('rejected'));
  });
}
