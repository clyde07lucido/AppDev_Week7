import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

const String apiUrl = 'https://jsonplaceholder.typicode.com/users';

/// Week 4 - Activity 5.2: retrieves the online users from the API.
Future<List<dynamic>> fetchUsers() async {
  final response =
      await http.get(Uri.parse(apiUrl)).timeout(const Duration(seconds: 15));

  debugPrint('Status code: ${response.statusCode}');

  if (response.statusCode == 200) {
    return jsonDecode(response.body) as List<dynamic>;
  }

  throw Exception('API Error (status ${response.statusCode})');
}
