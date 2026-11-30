import 'dart:convert';
import 'dart:io';

import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/student.dart';

const String _studentsKey = 'students';

/// Activity 4.2 / Exercise 7 - load every saved student (runs on app start).
Future<List<Student>> loadStudents() async {
  final prefs = await SharedPreferences.getInstance();
  try {
    String? data = prefs.getString(_studentsKey);
    if (data == null) return [];
    return [
      for (final item in jsonDecode(data) as List) Student.fromJson(item),
    ];
  } catch (_) {
    return []; // old Week 3 format (or damaged data) - start with an empty list
  }
}

/// Activity 4.1 - save the whole list as one JSON string.
Future<void> saveStudents(List<Student> studentList) async {
  final prefs = await SharedPreferences.getInstance();
  await prefs.setString("students", jsonEncode(studentList));
}

/// Settings > Reset Database - delete every saved student.
Future<void> clearStudents() async {
  final prefs = await SharedPreferences.getInstance();
  await prefs.remove(_studentsKey);
}

/// Week 3 Part 6 - write student_info.txt (all registered students) and return it.
/// It goes to the phone's Documents folder. If that folder cannot be written,
/// the app's own folder is used instead.
Future<File> exportStudentFile() async {
  final students = await loadStudents();

  final blocks = [
    for (final s in students)
      'STUDENT INFORMATION\n\n'
          '${s.details.entries.map((e) => '${e.key}: ${e.value}').join('\n')}',
  ];
  final text = blocks.join('\n\n----------------------------\n\n');

  try {
    final file = await File('/storage/emulated/0/Documents/student_info.txt')
        .create(recursive: true);
    return await file.writeAsString(text);
  } catch (_) {
    final directory = await getExternalStorageDirectory() ??
        await getApplicationDocumentsDirectory();
    return File('${directory.path}/student_info.txt').writeAsString(text);
  }
}
