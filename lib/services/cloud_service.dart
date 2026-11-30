import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';

// Week 6 - Activity 4: Cloud Synchronisation using Firebase (Firestore).
// Every collection used by the app is listed here.
const String tasksCollection = 'dashboard'; // Cloud Task Manager (Activity 4)
const String loginsCollection = 'logins'; // login timestamps (Exercise 6)
const String visitsCollection = 'location_visits'; // Analytics challenge
const String notificationsCollection = 'notifications_log'; // Analytics challenge

/// false when the Firebase setup is not finished yet (the app still opens).
bool firebaseReady = false;

/// Await Firebase.initializeApp(); (called once in main.dart).
Future<void> initFirebase() async {
  try {
    await Firebase.initializeApp();
    firebaseReady = true;
  } catch (_) {
    firebaseReady = false;
  }
}

CollectionReference<Map<String, dynamic>> _col(String name) =>
    FirebaseFirestore.instance.collection(name);

/// Sends a write without waiting for it, so the screen never freezes while the
/// phone is offline (Firestore keeps the write and uploads it later).
void _send(Future<dynamic> Function() write) {
  if (!firebaseReady) return;
  try {
    write().then((_) {}, onError: (_) {});
  } catch (_) {}
}

// ---------- Cloud Task Manager (Add / Edit / Delete) ----------

void addTask(String task) => _send(() => _col(tasksCollection).add({
      'task': task,
      'done': false,
      'timestamp': Timestamp.now(),
    }));

void editTask(String id, String task) =>
    _send(() => _col(tasksCollection).doc(id).update({'task': task}));

void setTaskDone(String id, bool done) =>
    _send(() => _col(tasksCollection).doc(id).update({'done': done}));

void deleteTask(String id) =>
    _send(() => _col(tasksCollection).doc(id).delete());

// ---------- Real-time streams ----------

Stream<QuerySnapshot<Map<String, dynamic>>> tasksStream() => _col(tasksCollection)
    .orderBy('timestamp', descending: true)
    .snapshots(includeMetadataChanges: true);

Stream<QuerySnapshot<Map<String, dynamic>>> loginsStream() => _col(loginsCollection)
    .orderBy('timestamp', descending: true)
    .limit(20)
    .snapshots();

/// Used by the Analytics tab (counts are calculated from these documents).
Stream<QuerySnapshot<Map<String, dynamic>>> collectionStream(String name) =>
    _col(name).snapshots(includeMetadataChanges: true);

// ---------- Records stored for the Security Center and Analytics ----------

/// Exercise 6 - every login attempt is stored with its timestamp.
void logLogin(bool success, String method) => _send(() => _col(loginsCollection).add({
      'success': success,
      'method': method,
      'timestamp': Timestamp.now(),
    }));

void logVisit(double latitude, double longitude) => _send(() => _col(visitsCollection).add({
      'latitude': latitude,
      'longitude': longitude,
      'timestamp': Timestamp.now(),
    }));

void logNotification(String category) => _send(() => _col(notificationsCollection).add({
      'category': category,
      'timestamp': Timestamp.now(),
    }));
