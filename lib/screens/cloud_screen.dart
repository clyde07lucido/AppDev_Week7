import 'package:cloud_firestore/cloud_firestore.dart'
    show QueryDocumentSnapshot, QuerySnapshot, Timestamp;
import 'package:material_ui/material_ui.dart';
import '../services/cloud_service.dart';
import '../services/device_service.dart';
import '../utils/colors.dart';
import '../widgets/centered_list.dart';
import '../widgets/confirm_dialog.dart';
import '../widgets/firebase_notice.dart';
import '../widgets/info_row.dart';
import '../widgets/section_title.dart';

/// Week 6 - Activity 4 + Exercise 4: Cloud Task Manager
/// (Add / Edit / Delete tasks with real-time updates from Firebase).
class CloudScreen extends StatefulWidget {
  const CloudScreen({super.key});

  @override
  State<CloudScreen> createState() => _CloudScreenState();
}

class _CloudScreenState extends State<CloudScreen> {
  final TextEditingController controller = TextEditingController();
  Stream<QuerySnapshot<Map<String, dynamic>>>? stream;

  // Last time Firebase confirmed the tasks (shown as "Last Sync").
  QuerySnapshot<Map<String, dynamic>>? lastSnapshot;
  DateTime? lastSync;

  @override
  void initState() {
    super.initState();
    if (firebaseReady) stream = tasksStream();
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  void add() {
    final text = controller.text.trim();
    if (text.isEmpty) return;
    addTask(text);
    controller.clear();
  }

  Future<void> edit(String id, String current) async {
    String text = current;
    final result = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Edit Task'),
        content: TextFormField(
          initialValue: current,
          autofocus: true,
          onChanged: (value) => text = value,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, text.trim()),
            child: const Text('Save'),
          ),
        ],
      ),
    );
    if (result != null && result.isNotEmpty) editTask(id, result);
  }

  Future<void> remove(String id) async {
    final ok = await confirmDialog(
      context,
      'Delete Task',
      'Are you sure you want to delete this task?',
    );
    if (ok) deleteTask(id);
  }

  Widget taskTile(QueryDocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data();
    final String task = '${data['task'] ?? ''}';
    final bool done = data['done'] == true;
    final time = data['timestamp'];

    return Card(
      child: ListTile(
        leading: Checkbox(
          value: done,
          activeColor: lpuRed,
          onChanged: (value) => setTaskDone(doc.id, value ?? false),
        ),
        title: Text(
          task,
          style: TextStyle(
            decoration: done ? TextDecoration.lineThrough : null,
          ),
        ),
        subtitle: Text(time is Timestamp ? stamp(time.toDate()) : '--'),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              tooltip: 'Edit task',
              icon: const Icon(Icons.edit),
              onPressed: () => edit(doc.id, task),
            ),
            IconButton(
              tooltip: 'Delete task',
              icon: const Icon(Icons.delete, color: lpuRed),
              onPressed: () => remove(doc.id),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Cloud Task Manager')),
      body: stream == null
          ? const CenteredList(children: [FirebaseNotice()])
          : StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream: stream,
              builder: (context, snapshot) {
                final data = snapshot.data;
                final docs = data?.docs ?? [];

                // Cloud sync status (real-time).
                String status = 'Syncing...';
                if (snapshot.hasError) {
                  status = 'Sync Failed';
                } else if (data != null) {
                  if (data.metadata.hasPendingWrites) {
                    status = 'Syncing...';
                  } else if (data.metadata.isFromCache) {
                    status = 'Offline (showing saved data)';
                  } else {
                    status = 'Synced';
                    if (data != lastSnapshot) {
                      lastSnapshot = data;
                      lastSync = DateTime.now();
                    }
                  }
                }

                return CenteredList(
                  children: [
                    TextField(
                      controller: controller,
                      decoration: const InputDecoration(
                        labelText: 'New task',
                        border: OutlineInputBorder(),
                      ),
                      onSubmitted: (_) => add(),
                    ),
                    const SizedBox(height: 8),
                    ElevatedButton.icon(
                      onPressed: add,
                      icon: const Icon(Icons.add),
                      label: const Text('Add Task'),
                    ),
                    const SizedBox(height: 16),
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            InfoRow(
                              icon: Icons.cloud_sync,
                              text: 'Cloud Sync: $status',
                            ),
                            InfoRow(
                              icon: Icons.access_time,
                              text:
                                  'Last Sync: ${lastSync == null ? '--' : clock(lastSync)}',
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    const SectionTitle('Dashboard Notes'),
                    const SizedBox(height: 8),
                    if (docs.isEmpty) const Text('No tasks yet. Add one above.'),
                    for (final doc in docs) taskTile(doc),
                  ],
                );
              },
            ),
    );
  }
}
