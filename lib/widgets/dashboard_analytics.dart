import 'package:cloud_firestore/cloud_firestore.dart'
    show QuerySnapshot, Timestamp;
import 'package:material_ui/material_ui.dart';
import '../services/cloud_service.dart';
import 'firebase_notice.dart';
import 'section_title.dart';
import 'stat_card.dart';

typedef CloudSnapshot = QuerySnapshot<Map<String, dynamic>>;

/// Week 6 - Challenge Activity: Dashboard Analytics. Every number is read
/// live from Firebase.
class DashboardAnalytics extends StatelessWidget {
  const DashboardAnalytics({super.key});

  bool isToday(Object? value) {
    if (value is! Timestamp) return false;
    final t = value.toDate();
    final now = DateTime.now();
    return t.year == now.year && t.month == now.month && t.day == now.day;
  }

  @override
  Widget build(BuildContext context) {
    if (!firebaseReady) {
      return const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SectionTitle('Dashboard Analytics'),
          FirebaseNotice(),
        ],
      );
    }

    final int columns = MediaQuery.of(context).size.width > 600 ? 4 : 2;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SectionTitle('Dashboard Analytics (Firebase)'),
        GridView.count(
          crossAxisCount: columns,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          childAspectRatio: 1.0,
          children: [
            CloudStat(
              icon: Icons.location_on,
              label: "Today's Location Visits",
              collection: visitsCollection,
              value: (s) =>
                  '${s.docs.where((d) => isToday(d.data()['timestamp'])).length}',
            ),
            CloudStat(
              icon: Icons.task_alt,
              label: 'Total Tasks Completed',
              collection: tasksCollection,
              value: (s) =>
                  '${s.docs.where((d) => d.data()['done'] == true).length}',
            ),
            CloudStat(
              icon: Icons.cloud_sync,
              label: 'Cloud Sync Status',
              collection: tasksCollection,
              value: (s) => s.metadata.hasPendingWrites
                  ? 'Syncing'
                  : (s.metadata.isFromCache ? 'Offline' : 'Synced'),
            ),
            CloudStat(
              icon: Icons.notifications_active,
              label: 'Notifications Sent',
              collection: notificationsCollection,
              value: (s) => '${s.docs.length}',
            ),
            CloudStat(
              icon: Icons.lock_open,
              label: 'Authentication Attempts',
              collection: loginsCollection,
              value: (s) => '${s.docs.length}',
            ),
          ],
        ),
      ],
    );
  }
}

/// One analytics card whose value comes from a live Firebase collection.
class CloudStat extends StatefulWidget {
  final IconData icon;
  final String label;
  final String collection;
  final String Function(CloudSnapshot snapshot) value;

  const CloudStat({
    super.key,
    required this.icon,
    required this.label,
    required this.collection,
    required this.value,
  });

  @override
  State<CloudStat> createState() => _CloudStatState();
}

class _CloudStatState extends State<CloudStat> {
  // Created once, so the card is not reconnected on every rebuild.
  late final Stream<CloudSnapshot> stream = collectionStream(widget.collection);

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<CloudSnapshot>(
      stream: stream,
      builder: (context, snapshot) {
        String text = '...';
        if (snapshot.hasError) {
          text = 'Error';
        } else if (snapshot.hasData) {
          text = widget.value(snapshot.data!);
        }
        return StatCard(icon: widget.icon, label: widget.label, value: text);
      },
    );
  }
}
