/// Week 4 - Activity 2: Student model (the Week 3 form data + a grade).
class Student {
  String id;
  String name;
  String course;
  double grade;
  String email;
  String yearLevel;
  String contact;
  String address;

  Student({
    required this.id,
    required this.name,
    required this.course,
    required this.grade,
    required this.email,
    required this.yearLevel,
    this.contact = '',
    this.address = '',
  });

  /// Activity 4.1 - object to JSON (jsonEncode calls this automatically).
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'course': course,
      'grade': grade,
      'email': email,
      'yearLevel': yearLevel,
      'contact': contact,
      'address': address,
    };
  }

  /// Activity 4.2 - JSON back to an object when the records are loaded.
  factory Student.fromJson(Map<String, dynamic> json) {
    return Student(
      id: json['id'],
      name: json['name'],
      course: json['course'],
      grade: (json['grade'] as num).toDouble(),
      email: json['email'],
      yearLevel: json['yearLevel'],
      contact: json['contact'] ?? '',
      address: json['address'] ?? '',
    );
  }

  /// Labelled details for the Review cards and student_info.txt.
  Map<String, String> get details => {
        'Name': name,
        'ID': id,
        'Program': course,
        'Year': yearLevel,
        'Grade': grade.toStringAsFixed(2),
        'Email': email,
        'Contact': contact.isEmpty ? 'N/A' : contact,
        'Address': address.isEmpty ? 'N/A' : address,
      };
}
