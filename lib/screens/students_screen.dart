import 'package:material_ui/material_ui.dart';
import '../models/student.dart';
import '../services/storage_service.dart';
import '../utils/colors.dart';
import '../widgets/centered_list.dart';
import '../widgets/confirm_dialog.dart';
import '../widgets/info_row.dart';
import 'registration_screen.dart';

/// Week 4 - Student Records: view, add, edit, delete, search and filter.
class StudentsScreen extends StatefulWidget {
  const StudentsScreen({super.key});

  @override
  State<StudentsScreen> createState() => _StudentsScreenState();
}

class _StudentsScreenState extends State<StudentsScreen> {
  List<Student> students = [];
  String query = ''; // Exercise 5 - search text
  String filter = 'All Students'; // Exercise 6 - selected filter

  final List<String> filters = ['BSIT', 'BSCS', 'BSIS', 'All Students'];

  @override
  void initState() {
    super.initState();
    load();
  }

  // Exercise 7 - records are loaded automatically.
  Future<void> load() async {
    final data = await loadStudents();
    if (mounted) setState(() => students = data);
  }

  // Exercises 5 and 6 - search by ID or name, and filter by course.
  bool matches(Student s) {
    final text = query.toLowerCase();
    final inCourse = filter == 'All Students' || s.course.startsWith(filter);
    final inSearch =
        s.id.toLowerCase().contains(text) || s.name.toLowerCase().contains(text);
    return inCourse && inSearch;
  }

  // Create - opens the registration form.
  Future<void> add() async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const RegistrationScreen()),
    );
    load();
  }

  // Update - opens the form filled with the saved details.
  Future<void> edit(Student s) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) =>
            RegistrationScreen(student: s, index: students.indexOf(s)),
      ),
    );
    load();
  }

  // Delete - asks first, then removes the student and saves the list.
  Future<void> delete(Student s) async {
    final ok = await confirmDialog(
      context,
      'Delete Student',
      'Delete ${s.name} (${s.id})?',
    );
    if (!ok) return;

    setState(() {
      students.removeAt(students.indexOf(s));
    });
    await saveStudents(students);
    try {
      await exportStudentFile(); // keep student_info.txt up to date
    } catch (_) {}

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Student deleted.')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final shown = [
      for (final s in students)
        if (matches(s)) s,
    ];

    return Scaffold(
      appBar: AppBar(title: Text('Student Records (${students.length})')),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: lpuRed,
        foregroundColor: lpuWhite,
        onPressed: add,
        icon: const Icon(Icons.person_add),
        label: const Text('Add Student'),
      ),
      body: CenteredList(
        children: [
          TextField(
            decoration: inputDecoration(
              'Search by Student ID or Name',
              Icons.search,
            ),
            onChanged: (value) => setState(() => query = value),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            children: [
              for (final f in filters)
                ChoiceChip(
                  label: Text(f),
                  selected: filter == f,
                  onSelected: (_) => setState(() => filter = f),
                ),
            ],
          ),
          const SizedBox(height: 8),
          if (shown.isEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 60),
              child: Column(
                children: [
                  const Icon(Icons.groups, size: 70, color: lpuRed),
                  const SizedBox(height: 12),
                  Text(
                    students.isEmpty
                        ? 'No registered students yet.'
                        : 'No students match your search.',
                  ),
                ],
              ),
            ),
          for (final s in shown)
            Card(
              child: Column(
                children: [
                  ListTile(
                    leading: CircleAvatar(
                      backgroundColor: lpuRed,
                      foregroundColor: lpuWhite,
                      child: Text(s.name[0].toUpperCase()),
                    ),
                    title: Text(
                      s.name,
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    // Exercise 3 - ID, Name, Course, Grade and Email in a Card.
                    subtitle: Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          InfoRow(icon: Icons.badge, text: s.id),
                          InfoRow(icon: Icons.school, text: s.course),
                          InfoRow(
                            icon: Icons.calendar_today,
                            text: s.yearLevel,
                          ),
                          InfoRow(
                            icon: Icons.grade,
                            text: 'Grade: ${s.grade.toStringAsFixed(2)}',
                          ),
                          InfoRow(icon: Icons.email_outlined, text: s.email),
                        ],
                      ),
                    ),
                  ),
                  // Exercise 4 - Edit and Delete buttons.
                  Padding(
                    padding: const EdgeInsets.only(right: 8, bottom: 4),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        TextButton.icon(
                          onPressed: () => edit(s),
                          icon: const Icon(Icons.edit, size: 18),
                          label: const Text('Edit'),
                        ),
                        TextButton.icon(
                          onPressed: () => delete(s),
                          icon: const Icon(Icons.delete, size: 18),
                          label: const Text('Delete'),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          const SizedBox(height: 72), // space so the button never covers a card
        ],
      ),
    );
  }
}
