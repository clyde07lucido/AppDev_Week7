import 'dart:convert';
import 'dart:io';

import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

// Week 5 - local storage keys (everything is saved with SharedPreferences).
const String cameraKey = 'camera_photos';
const String galleryKey = 'gallery_history';
const String accelKey = 'accel_log';
const String gyroKey = 'gyro_log';
const String directionKey = 'direction_log';
const String activityKey = 'activity_log';

String _two(int n) => n.toString().padLeft(2, '0');

/// Time like "10:35:15 AM".
String clock([DateTime? time]) {
  final t = time ?? DateTime.now();
  final hour = t.hour % 12 == 0 ? 12 : t.hour % 12;
  return '$hour:${_two(t.minute)}:${_two(t.second)} ${t.hour < 12 ? 'AM' : 'PM'}';
}

/// Date + time like "2026-11-08 10:35:15 AM" (capture timestamp).
String stamp([DateTime? time]) {
  final t = time ?? DateTime.now();
  return '${t.year}-${_two(t.month)}-${_two(t.day)} ${clock(t)}';
}

String formatSize(int bytes) {
  if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
  return '${(bytes / (1024 * 1024)).toStringAsFixed(2)} MB';
}

// ---------- saved lists (photos, sensor logs, activity) ----------

Future<List<String>> loadList(String key) async {
  final prefs = await SharedPreferences.getInstance();
  return prefs.getStringList(key) ?? [];
}

Future<void> saveList(String key, List<String> items) async {
  final prefs = await SharedPreferences.getInstance();
  await prefs.setStringList(key, items);
}

/// Puts a new line (with the time) at the top of the list; keeps the newest ones.
void addEntry(List<String> list, String text, {int max = 20}) {
  list.insert(0, '${clock()}  $text');
  if (list.length > max) list.removeRange(max, list.length);
}

/// Loads a saved list, adds one line and saves it again.
Future<void> addLog(String key, String text, {int max = 30}) async {
  final list = await loadList(key);
  addEntry(list, text, max: max);
  await saveList(key, list);
}

// ---------- photos ----------

final ImagePicker _picker = ImagePicker();

/// Opens the camera or the gallery. Returns the photo details, or null if cancelled.
Future<Map<String, dynamic>?> pickPhoto(ImageSource source) async {
  final picked = await _picker.pickImage(source: source);
  if (picked == null) return null;

  // Copy into the app folder so the saved path still works later.
  final folder = await getApplicationDocumentsDirectory();
  final now = DateTime.now();
  final saved = await File(picked.path)
      .copy('${folder.path}/${now.millisecondsSinceEpoch}_${picked.name}');

  return {
    'path': saved.path,
    'name': picked.name,
    'size': await saved.length(),
    'time': stamp(now),
    'ms': now.millisecondsSinceEpoch,
  };
}

Future<List<Map<String, dynamic>>> loadPhotos(String key) async {
  return [
    for (final item in await loadList(key))
      jsonDecode(item) as Map<String, dynamic>,
  ];
}

Future<void> savePhotos(String key, List<Map<String, dynamic>> photos) {
  return saveList(key, [for (final p in photos) jsonEncode(p)]);
}
