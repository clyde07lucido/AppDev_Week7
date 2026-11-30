import 'dart:io';

import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../models/tour_location.dart';
import '../models/visit_history.dart';
import '../services/connectivity_service.dart';
import '../services/tour_data_service.dart';
import '../utils/colors.dart';

/// Week 7 - Campus Locations, Bookmarks and Visit History.
/// This screen is opened from the existing Home dashboard / Campus drawer.
class CampusTourScreen extends StatefulWidget {
  const CampusTourScreen({super.key});

  @override
  State<CampusTourScreen> createState() => _CampusTourScreenState();
}

class _CampusTourScreenState extends State<CampusTourScreen> {
  final TextEditingController searchController = TextEditingController();
  List<TourLocation> locations = [];
  List<VisitHistory> visits = [];
  String searchText = '';
  bool loading = true;

  @override
  void initState() {
    super.initState();
    loadTourData();
  }

  @override
  void dispose() {
    searchController.dispose();
    super.dispose();
  }

  Future<void> loadTourData() async {
    final savedLocations = await TourDataService.loadLocations();
    final savedVisits = await TourDataService.loadVisits();
    if (!mounted) return;
    setState(() {
      locations = savedLocations;
      visits = savedVisits;
      loading = false;
    });
  }

  List<TourLocation> get filteredLocations {
    final query = searchText.trim().toLowerCase();
    return locations.where((location) {
      final matchesSearch = query.isEmpty ||
          location.title.toLowerCase().contains(query) ||
          location.description.toLowerCase().contains(query);
      return matchesSearch;
    }).toList();
  }

  List<TourLocation> get bookmarkedLocations =>
      filteredLocations.where((location) => location.bookmarked).toList();

  Future<void> toggleBookmark(TourLocation location) async {
    await TourDataService.setBookmarked(location, !location.bookmarked);
    try {
      if (await ConnectivityService().checkNow()) {
        await TourDataService.syncPendingRecords();
      }
    } catch (_) {
      // Keep the bookmark in local storage; it remains queued for the next sync.
    }
    await loadTourData();
  }

  Future<void> recordVisit(TourLocation location) async {
    // Save on the phone first. This succeeds even when the device is offline.
    await TourDataService.recordVisit(location.title);

    String message = 'Visit saved on this device.';
    try {
      final isOnline = await ConnectivityService().checkNow();
      if (isOnline) {
        final result = await TourDataService.syncPendingRecords();
        if (result.recordsSynced > 0) {
          message = 'Visit recorded and synchronized.';
        } else {
          message = 'Visit recorded. There are no pending records.';
        }
      } else {
        message = 'Visit saved offline. It will sync when you are online.';
      }
    } catch (_) {
      message = 'Visit saved locally. Synchronization is still pending.';
    }

    await loadTourData();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  Future<void> showLocationDetails(TourLocation location) async {
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        titlePadding: const EdgeInsets.fromLTRB(22, 22, 22, 8),
        contentPadding: const EdgeInsets.fromLTRB(22, 8, 22, 8),
        actionsPadding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
        title: Row(
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: lpuRedLight,
                borderRadius: BorderRadius.circular(13),
              ),
              child: const Icon(Icons.location_on_rounded, color: lpuRed),
            ),
            const SizedBox(width: 12),
            Expanded(child: Text(location.title)),
          ],
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              buildLocationImage(location, height: 150),
              const SizedBox(height: 14),
              Text(location.description),
              const SizedBox(height: 14),
              const Text(
                'Operating Hours',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 4),
              Text(location.operatingHours),
              if (location.qrCode != null) ...[
                const SizedBox(height: 10),
                Text(
                  'QR Checkpoint: ${location.qrCode}',
                  style: const TextStyle(
                    color: lpuRed,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
              const SizedBox(height: 8),
              Text(
                location.visited ? 'Already visited' : 'Not visited yet',
                style: TextStyle(
                  color: location.visited ? Colors.green.shade700 : Colors.blueGrey,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Close'),
          ),
          FilledButton.icon(
            onPressed: () async {
              Navigator.pop(dialogContext);
              await recordVisit(location);
            },
            icon: const Icon(Icons.check_circle_outline),
            label: const Text('Record Visit'),
          ),
        ],
      ),
    );
  }

  Widget buildLocationImage(TourLocation location, {double height = 120}) {
    final path = location.imagePath;
    if (path != null && path.trim().isNotEmpty) {
      final fallback = Container(
        height: height,
        width: double.infinity,
        color: const Color(0xFFFFE9EC),
        child: Icon(locationIcon(location), size: 44, color: lpuRed),
      );
      final image = path.startsWith('assets/')
          ? Image.asset(
              path,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => fallback,
            )
          : Image.file(
              File(path),
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => fallback,
            );
      return ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: SizedBox(
          width: double.infinity,
          height: height,
          child: image,
        ),
      );
    }

    return Container(
      height: height,
      width: double.infinity,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        gradient: const LinearGradient(
          colors: [Color(0xFFFFE9EC), Color(0xFFF8D4D8), Color(0xFFF9F1E8)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(locationIcon(location), size: 44, color: lpuRed),
          const SizedBox(height: 6),
          const Text(
            'Campus image can be added here',
            style: TextStyle(color: lpuDarkRed, fontSize: 12),
          ),
        ],
      ),
    );
  }

  Widget buildSearchField() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
      child: TextField(
        controller: searchController,
        onChanged: (value) => setState(() => searchText = value),
        decoration: InputDecoration(
          hintText: 'Search campus locations',
          prefixIcon: const Icon(Icons.search_rounded),
          suffixIcon: searchText.isEmpty
              ? null
              : IconButton(
                  tooltip: 'Clear search',
                  onPressed: () {
                    searchController.clear();
                    setState(() => searchText = '');
                  },
                  icon: const Icon(Icons.close_rounded),
                ),
        ),
      ),
    );
  }

  Widget buildLocationTile(TourLocation location) {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      child: ListTile(
        contentPadding: const EdgeInsets.fromLTRB(14, 7, 8, 7),
        leading: Container(
          width: 46,
          height: 46,
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFFFFE8EA), Color(0xFFF8D1D5)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(14),
          ),
          child: Icon(locationIcon(location), color: lpuRed),
        ),
        title: Text(
          location.title,
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Text(
            location.description,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
        ),
        trailing: IconButton(
          tooltip: location.bookmarked ? 'Remove bookmark' : 'Bookmark location',
          onPressed: () => toggleBookmark(location),
          icon: Icon(
            location.bookmarked ? Icons.bookmark_rounded : Icons.bookmark_border_rounded,
            color: location.bookmarked ? lpuRed : Colors.blueGrey,
          ),
        ),
        onTap: () => showLocationDetails(location),
      ),
    );
  }

  IconData locationIcon(TourLocation location) {
    switch (location.id) {
      case 'main-building':
        return Icons.account_balance_rounded;
      case 'library':
        return Icons.local_library_rounded;
      case 'registrar':
        return Icons.assignment_ind_rounded;
      case 'computer-laboratory':
        return Icons.computer_rounded;
      case 'student-center':
        return Icons.groups_rounded;
      case 'auditorium':
        return Icons.theater_comedy_rounded;
      default:
        return Icons.location_on_rounded;
    }
  }

  Widget buildLocationsTab({required bool bookmarksOnly}) {
    final items = bookmarksOnly ? bookmarkedLocations : filteredLocations;

    return Column(
      children: [
        buildSearchField(),
        Expanded(
          child: loading
              ? const Center(child: CircularProgressIndicator())
              : items.isEmpty
                  ? Center(
                      child: Padding(
                        padding: const EdgeInsets.all(28),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              bookmarksOnly
                                  ? Icons.bookmark_border_rounded
                                  : Icons.search_off_rounded,
                              size: 48,
                              color: Colors.blueGrey.shade300,
                            ),
                            const SizedBox(height: 12),
                            Text(
                              bookmarksOnly
                                  ? 'No bookmarked locations yet.'
                                  : 'No campus locations found.',
                              textAlign: TextAlign.center,
                              style: TextStyle(color: Colors.blueGrey.shade600),
                            ),
                          ],
                        ),
                      ),
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.only(bottom: 20),
                      itemCount: items.length,
                      itemBuilder: (context, index) => buildLocationTile(items[index]),
                    ),
        ),
      ],
    );
  }

  Widget buildVisitHistoryTab() {
    if (loading) return const Center(child: CircularProgressIndicator());
    if (visits.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.history_rounded, size: 48, color: Colors.blueGrey.shade300),
              const SizedBox(height: 12),
              Text(
                'No visits recorded yet. Open a location and tap Record Visit.',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.blueGrey.shade600),
              ),
            ],
          ),
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: loadTourData,
      child: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: visits.length,
        itemBuilder: (context, index) {
          final visit = visits[index];
          final time = DateFormat('MMM d, yyyy  •  h:mm a').format(visit.visitDate);
          return Card(
            margin: const EdgeInsets.only(bottom: 10),
            child: ListTile(
              leading: Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: lpuRedLight,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Icon(Icons.place_rounded, color: lpuRed),
              ),
              title: Text(
                visit.location,
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              subtitle: Text(time),
              trailing: Icon(
                visit.synced ? Icons.cloud_done_rounded : Icons.cloud_upload_outlined,
                color: visit.synced ? Colors.green.shade700 : Colors.orange.shade800,
              ),
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Smart Campus Tour Guide'),
          bottom: const TabBar(
            tabs: [
              Tab(icon: Icon(Icons.location_on_outlined), text: 'Locations'),
              Tab(icon: Icon(Icons.history_rounded), text: 'Visit History'),
              Tab(icon: Icon(Icons.bookmark_border_rounded), text: 'Bookmarks'),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            buildLocationsTab(bookmarksOnly: false),
            buildVisitHistoryTab(),
            buildLocationsTab(bookmarksOnly: true),
          ],
        ),
      ),
    );
  }
}
