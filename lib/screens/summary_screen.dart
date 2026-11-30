import 'package:material_ui/material_ui.dart';
import '../models/student.dart';
import '../services/storage_service.dart';
import '../utils/colors.dart';
import '../widgets/centered_list.dart';
import 'file_stored_screen.dart';

/// Part 4 - receives the form data through its constructor and shows it in Cards.
class SummaryScreen extends StatelessWidget {
  final Student student;
  final int? editIndex; // set when editing a saved student

  const SummaryScreen({super.key, required this.student, this.editIndex});

  // Week 4 CRUD (Create / Update) + Parts 5 and 6: save, then update student_info.txt.
  Future<void> saveAndExport(BuildContext context) async {
    try {
      final students = await loadStudents();

      if (editIndex == null) {
        students.add(student); // Create
      } else {
        students[editIndex!] = student; // Update
      }

      await saveStudents(students);
      final file = await exportStudentFile();

      if (!context.mounted) return;
      Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => FileStoredScreen(path: file.path)),
      );
    } catch (error) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not save: $error')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Review Registration')),
      body: CenteredList(
        children: [
          Center(
            child: CircleAvatar(
              radius: 36,
              backgroundColor: lpuRed,
              foregroundColor: lpuWhite,
              child: Text(
                student.name[0].toUpperCase(),
                style: const TextStyle(fontSize: 32),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            student.name,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
          ),
          Text(student.course, textAlign: TextAlign.center),
          const SizedBox(height: 16),

          // Exercise 4 - every detail in its own Card + ListTile.
          for (final e in student.details.entries)
            Card(
              child: ListTile(
                title: Text(e.key),
                subtitle: Text(e.value),
              ),
            ),

          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Edit'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: ElevatedButton(
                  onPressed: () => saveAndExport(context),
                  child: const Text('Save Student'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
