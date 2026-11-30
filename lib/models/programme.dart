import 'student.dart';

/// Challenges 2 & 3 - CCS programme statistics (static data).
class Programme {
  final String code;
  final String name;
  final int students;

  const Programme(this.code, this.name, this.students);

  /// Starting count + students registered in the app under this programme.
  /// A saved student's course looks like "BSIT-WM - Web and Mobile ...".
  int totalWith(List<Student> registered) {
    return students + registered.where((s) => s.course.startsWith(code)).length;
  }
}

const List<Programme> programmes = [
  Programme('BSIT-NS', 'Network and Security', 120),
  Programme('BSIT-WM', 'Web and Mobile Development', 150),
  Programme('BSCS-DS', 'Data Science', 100),
  Programme('BSCS-SE', 'Software Engineering', 90),
  // Week 4: added so the BSIS filter has students to show (starts at 0).
  Programme('BSIS', 'Information Systems', 0),
];
