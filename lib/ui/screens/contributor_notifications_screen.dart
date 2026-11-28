import 'package:flutter/material.dart';
import '../widgets/heritage_localized_text.dart';
import '../widgets/heritage_translated_content.dart';

import '../../core/constants/app_colors.dart';
import '../../models/contributor_review_notification.dart';
import '../../services/contributor_notification_service.dart';

class ContributorNotificationsScreen extends StatefulWidget {
  const ContributorNotificationsScreen({super.key});

  @override
  State<ContributorNotificationsScreen> createState() =>
      _ContributorNotificationsScreenState();
}

class _ContributorNotificationsScreenState
    extends State<ContributorNotificationsScreen> {
  final ContributorNotificationService _service =
      ContributorNotificationService();
  late final Stream<List<ContributorReviewNotification>> _notifications;

  @override
  void initState() {
    super.initState();
    _notifications = _service.watchMine();
  }

  void _showError(Object error) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: HeritageLocalizedText('Notification action failed: $error'),
      ),
    );
  }

  Future<void> _setRead(
    ContributorReviewNotification notification,
    bool read,
  ) async {
    try {
      await _service.setRead(notification.id, read: read);
    } catch (error) {
      _showError(error);
    }
  }

  Future<void> _delete(ContributorReviewNotification notification) async {
    try {
      await _service.deleteOne(notification.id);
    } catch (error) {
      _showError(error);
    }
  }

  Future<void> _markAllRead() async {
    try {
      await _service.markAllRead();
    } catch (error) {
      _showError(error);
    }
  }

  Future<void> _clearAll() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const HeritageLocalizedText('Clear all notifications?'),
        content: const HeritageLocalizedText(
          'All review notifications will be deleted from your account. '
          'Your submissions and administrator feedback will remain available.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const HeritageLocalizedText('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const HeritageLocalizedText('Clear all'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await _service.clearAll();
    } catch (error) {
      _showError(error);
    }
  }

  Future<void> _openNotification(
    ContributorReviewNotification notification,
  ) async {
    if (!notification.isRead) await _setRead(notification, true);
    if (!mounted) return;
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: HeritageTranslatedContent(text: notification.heading),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              HeritageLocalizedText(
                notification.storyTitle,
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 12),
              HeritageLocalizedText(
                notification.isApproved
                    ? 'Your story has been approved by the administrator.'
                    : 'Your story has been rejected by the administrator.',
              ),
              if (notification.adminFeedback.trim().isNotEmpty) ...[
                const SizedBox(height: 14),
                const HeritageLocalizedText(
                  'Administrator feedback',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 4),
                HeritageTranslatedContent(text: notification.adminFeedback),
              ],
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const HeritageLocalizedText('Close'),
          ),
        ],
      ),
    );
  }

  String _dateLabel(int millis) {
    if (millis <= 0) return 'Recently';
    final date = DateTime.fromMillisecondsSinceEpoch(millis).toLocal();
    final hour = date.hour % 12 == 0 ? 12 : date.hour % 12;
    final min = date.minute.toString().padLeft(2, '0');
    final meridiem = date.hour >= 12 ? 'PM' : 'AM';
    return '${date.month}/${date.day}/${date.year}  $hour:$min $meridiem';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.notifications_rounded, color: AppColors.gold, size: 22),
            SizedBox(width: 8),
            HeritageLocalizedText('Notifications'),
          ],
        ),
        actions: [
          PopupMenuButton<String>(
            tooltip: 'Notification actions',
            onSelected: (action) {
              if (action == 'readAll') _markAllRead();
              if (action == 'clearAll') _clearAll();
            },
            itemBuilder: (_) => const [
              PopupMenuItem(
                value: 'readAll',
                child: HeritageLocalizedText('Mark all as read'),
              ),
              PopupMenuItem(
                value: 'clearAll',
                child: HeritageLocalizedText('Clear all notifications'),
              ),
            ],
            icon: const Icon(Icons.more_vert_rounded),
          ),
        ],
      ),
      body: StreamBuilder<List<ContributorReviewNotification>>(
        stream: _notifications,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.cloud_off_rounded, size: 48),
                    const SizedBox(height: 12),
                    const HeritageLocalizedText(
                      'Cannot load notifications',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 18,
                      ),
                    ),
                    const SizedBox(height: 8),
                    const HeritageLocalizedText(
                      'Check your internet connection and the contributor_notifications '
                      'Firestore security rules.',
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            );
          }

          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          final notifications = snapshot.data!;
          if (notifications.isEmpty) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 28),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.notifications_none_rounded,
                      color: AppColors.gold,
                      size: 56,
                    ),
                    const SizedBox(height: 12),
                    const HeritageLocalizedText(
                      'No notifications yet',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 8),
                    HeritageLocalizedText(
                      'When an administrator approves or rejects your story, '
                      'the update will appear here.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: AppColors.textMuted, height: 1.4),
                    ),
                  ],
                ),
              ),
            );
          }

          final unreadCount = notifications.where((n) => !n.isRead).length;
          return ListView.builder(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
            itemCount: notifications.length + 1,
            itemBuilder: (context, index) {
              if (index == 0) {
                return Padding(
                  padding: const EdgeInsets.only(bottom: 12, left: 6),
                  child: HeritageLocalizedText(
                    '$unreadCount unread  •  ${notifications.length} total',
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                );
              }
              final notification = notifications[index - 1];
              return Card(
                color: notification.isRead
                    ? AppColors.card
                    : AppColors.surfaceMuted,
                margin: const EdgeInsets.only(bottom: 10),
                child: ListTile(
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  onTap: () => _openNotification(notification),
                  leading: CircleAvatar(
                    backgroundColor: notification.isApproved
                        ? Colors.green.withValues(alpha: 0.12)
                        : Colors.redAccent.withValues(alpha: 0.12),
                    child: Icon(
                      notification.isApproved
                          ? Icons.check_circle_rounded
                          : Icons.cancel_rounded,
                      color: notification.isApproved
                          ? Colors.green
                          : Colors.redAccent,
                    ),
                  ),
                  title: HeritageTranslatedContent(
                    text: notification.heading,
                    style: TextStyle(
                      color: AppColors.textPrimary,
                      fontWeight: notification.isRead
                          ? FontWeight.w700
                          : FontWeight.w900,
                    ),
                  ),
                  subtitle: Padding(
                    padding: const EdgeInsets.only(top: 5),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        HeritageTranslatedContent(
                          text: notification.storyTitle,
                        ),
                        if (notification.adminFeedback.isNotEmpty)
                          HeritageTranslatedContent(
                            text: 'Feedback: ${notification.adminFeedback}',
                          ),
                        const SizedBox(height: 4),
                        HeritageLocalizedText(
                          _dateLabel(notification.createdAtMillis),
                          style: const TextStyle(fontSize: 11),
                        ),
                      ],
                    ),
                  ),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (!notification.isRead)
                        const Icon(
                          Icons.circle,
                          size: 9,
                          color: AppColors.gold,
                        ),
                      PopupMenuButton<String>(
                        tooltip: 'Notification options',
                        onSelected: (action) {
                          if (action == 'toggle') {
                            _setRead(notification, !notification.isRead);
                          } else if (action == 'delete') {
                            _delete(notification);
                          }
                        },
                        itemBuilder: (_) => [
                          PopupMenuItem(
                            value: 'toggle',
                            child: HeritageLocalizedText(
                              notification.isRead
                                  ? 'Mark as unread'
                                  : 'Mark as read',
                            ),
                          ),
                          const PopupMenuItem(
                            value: 'delete',
                            child: HeritageLocalizedText('Delete notification'),
                          ),
                        ],
                        icon: const Icon(Icons.more_horiz_rounded),
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
