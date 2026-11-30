import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/connectivity_log.dart';
import '../models/tour_location.dart';
import '../models/visit_history.dart';
import 'cloud_service.dart';

const String _locationsKey = 'week7_tour_locations';
const String _visitsKey = 'week7_visit_history';
const String _connectivityLogsKey = 'week7_connectivity_logs';
const String _completedSyncsKey = 'week7_completed_syncs';
const String _lastSyncKey = 'week7_last_sync';

/// The six sample places listed in the Week 7 laboratory guide.
/// QR checkpoints are assigned to the five locations listed in Exercise 9.
const List<TourLocation> _defaultLocations = [
  TourLocation(
    id: 'main-building',
    title: 'Main Building',
    description: 'Main campus building.',
    qrCode: 'UC001',
    synced: true,
  ),
  TourLocation(
    id: 'library',
    title: 'Library',
    description: 'Learning and Research Center.',
    qrCode: 'UC002',
    operatingHours: '7:00 AM – 8:00 PM',
    synced: true,
  ),
  TourLocation(
    id: 'registrar',
    title: 'Registrar',
    description: 'Registrar office and student records location.',
    qrCode: 'UC003',
    synced: true,
  ),
  TourLocation(
    id: 'computer-laboratory',
    title: 'Computer Laboratory',
    description: 'Computer laboratory for practical learning activities.',
    qrCode: 'UC004',
    synced: true,
  ),
  TourLocation(
    id: 'student-center',
    title: 'Student Center',
    description: 'Student center and campus activity area.',
    qrCode: 'UC005',
    synced: true,
  ),
  TourLocation(
    id: 'auditorium',
    title: 'Auditorium',
    description: 'Campus auditorium and event venue.',
    synced: true,
  ),
];

class SyncResult {
  final int recordsSynced;
  final DateTime? lastSync;

  const SyncResult({required this.recordsSynced, required this.lastSync});
}

/// Week 7 local-first storage and Firestore synchronization.
class TourDataService {
  static Future<List<TourLocation>> loadLocations() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString(_locationsKey);

    if (saved == null) {
      await saveLocations(_defaultLocations);
      return List<TourLocation>.from(_defaultLocations);
    }

    try {
      final decoded = jsonDecode(saved) as List<dynamic>;
      final existing = decoded
          .map((item) => TourLocation.fromJson(item as Map<String, dynamic>))
          .toList();

      // Migrate Week 7 records created before QR/image/AR fields were added.
      final existingById = {for (final item in existing) item.id: item};
      var needsMigration = false;
      final merged = _defaultLocations.map((defaults) {
        final old = existingById[defaults.id];
        if (old == null) {
          needsMigration = true;
          return defaults;
        }
        final updated = old.copyWith(
          qrCode: old.qrCode ?? defaults.qrCode,
          imagePath: old.imagePath ?? defaults.imagePath,
          operatingHours: old.operatingHours ==
                      'Not specified in the laboratory guide.' &&
                  defaults.operatingHours != 'Not specified in the laboratory guide.'
              ? defaults.operatingHours
              : old.operatingHours,
          visited: old.visited,
        );
        if (updated.qrCode != old.qrCode ||
            updated.operatingHours != old.operatingHours ||
            updated.imagePath != old.imagePath) {
          needsMigration = true;
        }
        return updated;
      }).toList();

      // Preserve any future/custom locations that were already saved locally.
      final knownIds = _defaultLocations.map((item) => item.id).toSet();
      final customLocations = existing.where((item) => !knownIds.contains(item.id)).toList();
      if (customLocations.isNotEmpty) {
        merged.addAll(customLocations);
      }
      if (needsMigration) await saveLocations(merged);
      return merged;
    } catch (_) {
      // Restore the supplied sample locations if the saved data is damaged.
      await saveLocations(_defaultLocations);
      return List<TourLocation>.from(_defaultLocations);
    }
  }

  static Future<void> saveLocations(List<TourLocation> locations) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _locationsKey,
      jsonEncode(locations.map((item) => item.toJson()).toList()),
    );
  }

  /// Saves a local building photo path so it remains available offline.
  static Future<void> updateLocationImage(String locationId, String imagePath) async {
    final locations = await loadLocations();
    final updated = [
      for (final item in locations)
        if (item.id == locationId)
          item.copyWith(imagePath: imagePath)
        else
          item,
    ];
    await saveLocations(updated);
  }

  static Future<TourLocation?> findLocationByQrCode(String qrCode) async {
    final locations = await loadLocations();
    for (final location in locations) {
      if (location.qrCode == qrCode.trim().toUpperCase()) return location;
    }
    return null;
  }

  static Future<void> setBookmarked(TourLocation location, bool bookmarked) async {
    final locations = await loadLocations();
    final updated = [
      for (final item in locations)
        if (item.id == location.id)
          item.copyWith(bookmarked: bookmarked, synced: false)
        else
          item,
    ];
    await saveLocations(updated);
  }

  static Future<List<VisitHistory>> loadVisits() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString(_visitsKey);
    if (saved == null) return [];

    try {
      final decoded = jsonDecode(saved) as List<dynamic>;
      final visits = decoded
          .map((item) => VisitHistory.fromJson(item as Map<String, dynamic>))
          .toList();
      visits.sort((a, b) => b.visitDate.compareTo(a.visitDate));
      return visits;
    } catch (_) {
      return [];
    }
  }

  static Future<void> saveVisits(List<VisitHistory> visits) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _visitsKey,
      jsonEncode(visits.map((item) => item.toJson()).toList()),
    );
  }

  /// Saves a visit and visited flag on the phone first, even while offline.
  static Future<VisitHistory> recordVisit(String location) async {
    final visits = await loadVisits();
    final now = DateTime.now();
    final visit = VisitHistory(
      id: '${now.microsecondsSinceEpoch}_${location.hashCode}',
      location: location,
      visitDate: now,
      synced: false,
    );
    visits.insert(0, visit);
    await saveVisits(visits);

    final locations = await loadLocations();
    final updatedLocations = [
      for (final item in locations)
        if (item.title.toLowerCase() == location.toLowerCase())
          item.copyWith(visited: true, synced: false)
        else
          item,
    ];
    await saveLocations(updatedLocations);
    return visit;
  }

  static Future<int> pendingVisitUploads() async {
    final visits = await loadVisits();
    return visits.where((visit) => !visit.synced).length;
  }

  static Future<List<ConnectivityLog>> loadConnectivityLogs() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString(_connectivityLogsKey);
    if (saved == null) return [];

    try {
      final decoded = jsonDecode(saved) as List<dynamic>;
      final logs = decoded
          .map((item) => ConnectivityLog.fromJson(item as Map<String, dynamic>))
          .toList();
      logs.sort((a, b) => b.timestamp.compareTo(a.timestamp));
      return logs;
    } catch (_) {
      return [];
    }
  }

  static Future<void> addConnectivityLog(bool isOnline) async {
    final logs = await loadConnectivityLogs();
    logs.insert(
      0,
      ConnectivityLog(
        status: isOnline ? 'ONLINE' : 'OFFLINE',
        timestamp: DateTime.now(),
      ),
    );
    if (logs.length > 20) logs.removeRange(20, logs.length);

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _connectivityLogsKey,
      jsonEncode(logs.map((item) => item.toJson()).toList()),
    );
  }

  static Future<int> loadCompletedSyncs() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getInt(_completedSyncsKey) ?? 0;
  }

  static Future<DateTime?> loadLastSync() async {
    final prefs = await SharedPreferences.getInstance();
    final milliseconds = prefs.getInt(_lastSyncKey);
    return milliseconds == null
        ? null
        : DateTime.fromMillisecondsSinceEpoch(milliseconds);
  }

  /// Uploads pending location and visit records to Firestore, then marks them
  /// as synced. Nothing is removed from the offline queue when an upload fails.
  static Future<SyncResult>? _syncOperation;

  static Future<SyncResult> syncPendingRecords() {
    if (_syncOperation != null) return _syncOperation!;
    final operation = _performSyncPendingRecords();
    _syncOperation = operation;
    return operation.whenComplete(() {
      _syncOperation = null;
    });
  }

  static Future<SyncResult> _performSyncPendingRecords() async {
    final locations = await loadLocations();
    final visits = await loadVisits();
    final pendingLocations = locations.where((item) => !item.synced).toList();
    final pendingVisits = visits.where((item) => !item.synced).toList();
    final pendingCount = pendingLocations.length + pendingVisits.length;
    final previousSync = await loadLastSync();

    if (pendingCount == 0) {
      return SyncResult(recordsSynced: 0, lastSync: previousSync);
    }

    if (!firebaseReady) {
      throw StateError('Firebase is not ready. Check the Week 7 Firebase setup.');
    }

    final firestore = FirebaseFirestore.instance;
    final batch = firestore.batch();
    final locationCollection = firestore.collection('campus_tour_locations');
    final visitCollection = firestore.collection('campus_tour_visits');

    for (final location in pendingLocations) {
      batch.set(locationCollection.doc(location.id), {
        'title': location.title,
        'description': location.description,
        'bookmarked': location.bookmarked,
        'visited': location.visited,
        'qrCode': location.qrCode,
        'operatingHours': location.operatingHours,
        'syncedAt': FieldValue.serverTimestamp(),
      });
    }

    for (final visit in pendingVisits) {
      batch.set(visitCollection.doc(visit.id), {
        'location': visit.location,
        'visitDate': Timestamp.fromDate(visit.visitDate),
        'syncedAt': FieldValue.serverTimestamp(),
      });
    }

    // Wait for the cloud write to finish before clearing the offline queue.
    await batch.commit();

    final pendingLocationIds = pendingLocations.map((item) => item.id).toSet();
    final pendingVisitIds = pendingVisits.map((item) => item.id).toSet();
    await saveLocations([
      for (final location in locations)
        if (pendingLocationIds.contains(location.id))
          location.copyWith(synced: true)
        else
          location,
    ]);
    await saveVisits([
      for (final visit in visits)
        if (pendingVisitIds.contains(visit.id))
          visit.copyWith(synced: true)
        else
          visit,
    ]);

    final now = DateTime.now();
    final prefs = await SharedPreferences.getInstance();
    final completed = (prefs.getInt(_completedSyncsKey) ?? 0) + pendingCount;
    await prefs.setInt(_completedSyncsKey, completed);
    await prefs.setInt(_lastSyncKey, now.millisecondsSinceEpoch);

    return SyncResult(recordsSynced: pendingCount, lastSync: now);
  }
}
