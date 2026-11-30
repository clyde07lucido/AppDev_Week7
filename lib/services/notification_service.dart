import 'dart:convert';

import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'cloud_service.dart';

/// One notification category (Exercise 5 needs at least 3).
class ReminderCategory {
  final int id;
  final String channelId;
  final String name;
  final String title;
  final String body;

  const ReminderCategory({
    required this.id,
    required this.channelId,
    required this.name,
    required this.title,
    required this.body,
  });
}

// Activity 5 - the "Test Notification" from the lab.
const ReminderCategory testReminder = ReminderCategory(
  id: 0,
  channelId: 'channel',
  name: 'reminder',
  title: 'Dashboard Reminder',
  body: 'You have pending tasks',
);

// Exercise 5 - the 3 notification categories.
const ReminderCategory studyReminder = ReminderCategory(
  id: 1,
  channelId: 'study',
  name: 'Study Reminders',
  title: 'Study Reminder',
  body: 'Time to review your lessons.',
);

const ReminderCategory assignmentReminder = ReminderCategory(
  id: 2,
  channelId: 'assignment',
  name: 'Assignment Reminders',
  title: 'Assignment Reminder',
  body: 'You have an assignment due soon.',
);

const ReminderCategory checkInReminder = ReminderCategory(
  id: 3,
  channelId: 'checkin',
  name: 'Daily Check-In Reminders',
  title: 'Daily Check-In Reminder',
  body: 'Open the dashboard and check in for today.',
);

/// A notification saved in the app's own notification inbox.
/// It is kept locally so the inbox and badge work after the app is reopened.
class AppNotification {
  final String id;
  final String title;
  final String body;
  final String category;
  final DateTime createdAt;

  const AppNotification({
    required this.id,
    required this.title,
    required this.body,
    required this.category,
    required this.createdAt,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'body': body,
        'category': category,
        'createdAt': createdAt.toIso8601String(),
      };

  factory AppNotification.fromJson(Map<String, dynamic> json) {
    return AppNotification(
      id: json['id']?.toString() ?? '',
      title: json['title']?.toString() ?? 'Notification',
      body: json['body']?.toString() ?? '',
      category: json['category']?.toString() ?? 'General',
      createdAt: DateTime.tryParse(json['createdAt']?.toString() ?? '') ??
          DateTime.now(),
    );
  }
}

const String _appNotificationsKey = 'week7_app_notifications';

/// Week 6 - Activity 5 and the app notification inbox used by Week 7.
class NotificationService {
  final FlutterLocalNotificationsPlugin notificationsPlugin =
      FlutterLocalNotificationsPlugin();

  bool ready = false;
  bool askedPermission = false;

  Future<void> init() async {
    try {
      await notificationsPlugin.initialize(
        settings: const InitializationSettings(
          android: AndroidInitializationSettings('@mipmap/ic_launcher'),
        ),
      );
      ready = true;
    } catch (_) {
      ready = false;
    }
  }

  /// Returns the saved notifications, newest first.
  Future<List<AppNotification>> loadAppNotifications() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_appNotificationsKey);
    if (raw == null || raw.isEmpty) return [];

    try {
      final decoded = jsonDecode(raw) as List<dynamic>;
      final items = decoded
          .map((item) => AppNotification.fromJson(
                Map<String, dynamic>.from(item as Map),
              ))
          .toList();
      items.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return items;
    } catch (_) {
      return [];
    }
  }

  /// The badge counts the notification items currently shown in the inbox.
  Future<int> getAppNotificationCount() async {
    final items = await loadAppNotifications();
    return items.length;
  }

  Future<bool> _saveAppNotification(ReminderCategory category) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final items = await loadAppNotifications();
      final now = DateTime.now();
      items.insert(
        0,
        AppNotification(
          id: now.microsecondsSinceEpoch.toString(),
          title: category.title,
          body: category.body,
          category: category.name,
          createdAt: now,
        ),
      );
      return await prefs.setString(
        _appNotificationsKey,
        jsonEncode(items.map((item) => item.toJson()).toList()),
      );
    } catch (_) {
      return false;
    }
  }

  /// Saves the notification to the in-app inbox and also attempts to show
  /// the Android system notification. A denied OS notification permission
  /// does not prevent the in-app inbox from recording the test notification.
  Future<bool> showNotification(ReminderCategory category) async {
    final saved = await _saveAppNotification(category);
    if (!saved) return false;

    if (ready) {
      try {
        // Android 13+ asks the user for permission the first time.
        if (!askedPermission) {
          askedPermission = true;
          await notificationsPlugin
              .resolvePlatformSpecificImplementation<
                  AndroidFlutterLocalNotificationsPlugin>()
              ?.requestNotificationsPermission();
        }

        final android = AndroidNotificationDetails(
          category.channelId,
          category.name,
          importance: Importance.high,
          priority: Priority.high,
        );

        await notificationsPlugin.show(
          id: DateTime.now().microsecondsSinceEpoch % 2147483647,
          title: category.title,
          body: category.body,
          notificationDetails: NotificationDetails(android: android),
        );
      } catch (_) {
        // The in-app notification remains saved even if the OS alert fails.
      }
    }

    // Keep the existing Week 6 notification analytics logging.
    logNotification(category.name);
    return true;
  }

  /// Clears the in-app inbox, badge count, and visible Android notifications.
  Future<void> clearAllNotifications() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_appNotificationsKey);
    try {
      await notificationsPlugin.cancelAll();
    } catch (_) {}
  }
}

final NotificationService notificationService = NotificationService();
