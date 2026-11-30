import 'package:material_ui/material_ui.dart';

import '../services/notification_service.dart';
import 'icon_badge.dart';

/// Week 6 - Activity 5 + Exercise 5: notification test controls.
/// This card is now displayed inside the top-right Notifications page,
/// rather than taking up space on the Home dashboard.
class NotificationCard extends StatelessWidget {
  final Future<void> Function()? onNotificationAdded;

  const NotificationCard({
    super.key,
    this.onNotificationAdded,
  });

  Future<void> send(BuildContext context, ReminderCategory category) async {
    final ok = await notificationService.showNotification(category);
    await onNotificationAdded?.call();
    if (!context.mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          ok
              ? '${category.title} added to your notification inbox.'
              : 'Could not save the notification.',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final categories = [
      (Icons.menu_book, studyReminder),
      (Icons.assignment, assignmentReminder),
      (Icons.how_to_reg, checkInReminder),
    ];

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          children: [
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: () => send(context, testReminder),
                icon: const Icon(Icons.notifications_active_outlined),
                label: const Text('Test Notification'),
              ),
            ),
            const SizedBox(height: 4),
            for (final (icon, category) in categories)
              ListTile(
                leading: IconBadge(icon),
                title: Text(category.title),
                subtitle: Text(category.body),
                trailing: const Icon(Icons.notifications_active_outlined),
                onTap: () => send(context, category),
              ),
          ],
        ),
      ),
    );
  }
}
