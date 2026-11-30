import 'dart:io';

import 'package:ar_flutter_plugin_plus/ar_flutter_plugin_plus.dart';
import 'package:ar_flutter_plugin_plus/widgets/ar_view.dart';
import 'package:ar_flutter_plugin_plus/managers/ar_anchor_manager.dart';
import 'package:ar_flutter_plugin_plus/managers/ar_location_manager.dart';
import 'package:ar_flutter_plugin_plus/managers/ar_object_manager.dart';
import 'package:ar_flutter_plugin_plus/managers/ar_session_manager.dart';
import 'package:ar_flutter_plugin_plus/datatypes/config_planedetection.dart';
import 'package:intl/intl.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../models/campus_marker.dart';
import '../models/tour_location.dart';
import '../models/tour_stop.dart';
import '../models/visit_history.dart';
import '../services/connectivity_service.dart';
import '../services/tour_data_service.dart';
import '../utils/colors.dart';

/// Optional Week 7 extension: AR guide, QR checkpoints, guided tour,
/// progress analytics, offline visit records and simulated AR labels.
class ARGuideScreen extends StatefulWidget {
  const ARGuideScreen({super.key});

  @override
  State<ARGuideScreen> createState() => _ARGuideScreenState();
}

class _ARGuideScreenState extends State<ARGuideScreen> {
  static const List<TourStop> _tourStops = [
    TourStop(
      location: 'Main Building',
      nextLocation: 'Library',
      instructions: 'Begin the guided campus tour at the Main Building.',
    ),
    TourStop(
      location: 'Library',
      nextLocation: 'Computer Laboratory',
      instructions: 'Continue from the Library to the Computer Laboratory.',
      distance: '120m',
      estimatedWalk: '2 Minutes',
    ),
    TourStop(
      location: 'Computer Laboratory',
      nextLocation: 'Student Center',
      instructions: 'Proceed to the Student Center.',
    ),
    TourStop(
      location: 'Student Center',
      nextLocation: 'Auditorium',
      instructions: 'Continue to the Auditorium for the final tour stop.',
    ),
    TourStop(
      location: 'Auditorium',
      nextLocation: 'Tour Completed',
      instructions: 'You have reached the final stop of the guided campus tour.',
    ),
  ];

  /// Distances and positions below are the simulated AR labels in the PDF.
  static const List<CampusMarker> _markers = [
    CampusMarker(
      title: 'Library',
      locationId: 'library',
      x: 0.04,
      y: 0.16,
      distance: '50m',
    ),
    CampusMarker(
      title: 'Registrar',
      locationId: 'registrar',
      x: 0.66,
      y: 0.30,
      distance: '25m',
    ),
    CampusMarker(
      title: 'Student Center',
      locationId: 'student-center',
      x: 0.06,
      y: 0.66,
      distance: '75m',
    ),
    CampusMarker(
      title: 'Auditorium',
      locationId: 'auditorium',
      x: 0.65,
      y: 0.77,
      distance: '100m',
    ),
  ];

  final ConnectivityService _connectivity = ConnectivityService();
  final ImagePicker _imagePicker = ImagePicker();
  List<TourLocation> _locations = [];
  List<VisitHistory> _visits = [];
  bool _loading = true;
  bool _online = false;
  bool _showLiveAR = false;
  bool _syncing = false;
  ARSessionManager? _arSessionManager;

  @override
  void initState() {
    super.initState();
    _initializeTourGuide();
    _connectivity.startMonitoring((online) {
      if (mounted) setState(() => _online = online);
      if (online) _syncVisitsSilently();
    });
  }

  Future<void> _initializeTourGuide() async {
    await _loadTourData();
    await _checkConnectivity();
  }

  @override
  void dispose() {
    _connectivity.dispose();
    _arSessionManager?.dispose();
    super.dispose();
  }

  Future<void> _loadTourData() async {
    final locations = await TourDataService.loadLocations();
    final visits = await TourDataService.loadVisits();
    if (!mounted) return;
    setState(() {
      _locations = locations;
      _visits = visits;
      _loading = false;
    });
  }

  Future<void> _checkConnectivity() async {
    try {
      final online = await _connectivity.checkNow();
      if (mounted) setState(() => _online = online);
      if (online) await _syncVisitsSilently();
    } catch (_) {
      if (mounted) setState(() => _online = false);
    }
  }

  Set<String> get _visitedNames => _visits.map((visit) => visit.location).toSet();

  int get _visitedTourStops =>
      _tourStops.where((stop) => _visitedNames.contains(stop.location)).length;

  double get _progressValue => _visitedTourStops / _tourStops.length;

  int get _currentStopIndex {
    // The current stop is the first location that has not yet been visited.
    // After Main Building is scanned, the dashboard advances to Library,
    // matching the Week 7 guided-tour example.
    for (var i = 0; i < _tourStops.length; i++) {
      if (!_visitedNames.contains(_tourStops[i].location)) return i;
    }
    return _tourStops.length - 1;
  }

  TourStop get _currentStop => _tourStops[_currentStopIndex];

  int get _pendingVisitUploads => _visits.where((visit) => !visit.synced).length;

  Future<void> _recordVisit(TourLocation location) async {
    await TourDataService.recordVisit(location.title);

    var message = 'Visit saved on this device.';
    try {
      final online = await _connectivity.checkNow();
      if (online) {
        final result = await TourDataService.syncPendingRecords();
        message = result.recordsSynced > 0
            ? 'Visit recorded and synchronized.'
            : 'Visit recorded. No pending records remain.';
      } else {
        message = 'Visit saved offline. It will upload when you are online.';
      }
    } catch (_) {
      message = 'Visit saved locally. Upload is still pending.';
    }

    await _loadTourData();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _syncVisitsSilently() async {
    if (_syncing || !_online || _pendingVisitUploads == 0) return;
    try {
      await TourDataService.syncPendingRecords();
      await _loadTourData();
    } catch (_) {
      // Keep local records pending. The dashboard also provides SYNC NOW.
    }
  }

  Future<void> _scanCheckpoint() async {
    final code = await Navigator.of(context).push<String>(
      MaterialPageRoute(builder: (_) => const _QrScannerScreen()),
    );
    if (code == null || code.trim().isEmpty) return;

    final location = await TourDataService.findLocationByQrCode(code);
    if (location == null) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Checkpoint $code was not found.')),
      );
      return;
    }
    await _recordVisit(location);
  }

  Future<void> _showQrCheckpoints() async {
    final checkpoints = _locations.where((location) => location.qrCode != null).toList();
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 4, 18, 20),
          child: SizedBox(
            height: MediaQuery.of(sheetContext).size.height * 0.72,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'QR Checkpoints',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 14),
                Expanded(
                  child: GridView.builder(
                    itemCount: checkpoints.length,
                    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      crossAxisSpacing: 12,
                      mainAxisSpacing: 12,
                      // Give each checkpoint card enough vertical room for the QR
                      // image and both labels on narrow screens.
                      childAspectRatio: 0.78,
                    ),
                    itemBuilder: (context, index) {
                      final location = checkpoints[index];
                      return Card(
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(18),
                          side: const BorderSide(color: Color(0xFFE2E7EF)),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.all(10),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              QrImageView(
                                data: location.qrCode!,
                                size: 96,
                                backgroundColor: Colors.white,
                              ),
                              const SizedBox(height: 8),
                              Text(
                                location.title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                textAlign: TextAlign.center,
                                style: const TextStyle(fontWeight: FontWeight.w700),
                              ),
                              Text(
                                location.qrCode!,
                                maxLines: 1,
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  color: lpuRed,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _onARViewCreated(
    ARSessionManager sessionManager,
    ARObjectManager objectManager,
    ARAnchorManager anchorManager,
    ARLocationManager locationManager,
  ) async {
    _arSessionManager = sessionManager;
    try {
      await sessionManager.onInitialize(
        showFeaturePoints: false,
        showPlanes: true,
        showWorldOrigin: false,
      );
    } catch (_) {
      if (mounted) {
        setState(() => _showLiveAR = false);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Live AR is unavailable on this device. Use the simulated guide instead.'),
          ),
        );
      }
    }
  }

  Future<void> _showMarkerDetails(CampusMarker marker) async {
    TourLocation? matchedLocation;
    for (final item in _locations) {
      if (item.id == marker.locationId) {
        matchedLocation = item;
        break;
      }
    }
    if (matchedLocation == null) return;
    final location = matchedLocation;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _locationImage(location, height: 170),
              const SizedBox(height: 8),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton.icon(
                  onPressed: () async {
                    Navigator.pop(sheetContext);
                    await _pickCampusPhoto(location);
                  },
                  icon: const Icon(Icons.add_a_photo_outlined, size: 18),
                  label: Text(
                    location.imagePath == null ? 'ADD BUILDING PHOTO' : 'CHANGE BUILDING PHOTO',
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                location.title,
                style: const TextStyle(fontSize: 21, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 6),
              Text(location.description),
              const SizedBox(height: 14),
              _detailRow(Icons.access_time_rounded, 'Opening Hours', location.operatingHours),
              _detailRow(Icons.navigation_rounded, 'Simulated Direction', '↑ ${marker.title} (${marker.distance})'),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: () async {
                    Navigator.pop(sheetContext);
                    await _recordVisit(location);
                  },
                  icon: const Icon(Icons.check_circle_outline_rounded),
                  label: const Text('RECORD VISIT'),
                ),
              ),
              const SizedBox(height: 4),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _pickCampusPhoto(TourLocation location) async {
    try {
      final picked = await _imagePicker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 88,
      );
      if (picked == null) return;

      // Copy the selected image to app documents storage rather than relying
      // on the temporary gallery/cache path. This keeps it available offline.
      final appDirectory = await getApplicationDocumentsDirectory();
      final extension = picked.path.contains('.')
          ? picked.path.split('.').last.toLowerCase()
          : 'jpg';
      final permanentPath = '${appDirectory.path}/campus_${location.id}.$extension';
      final savedFile = await File(picked.path).copy(permanentPath);
      await TourDataService.updateLocationImage(location.id, savedFile.path);
      await _loadTourData();

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('${location.title} photo saved for offline viewing.')),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('The campus photo could not be saved. Please try again.')),
      );
    }
  }

  Future<void> _showInformationOverlay(TourLocation location) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (sheetContext) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              _locationImage(location, height: 170),
              const SizedBox(height: 8),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton.icon(
                  onPressed: () async {
                    Navigator.pop(sheetContext);
                    await _pickCampusPhoto(location);
                  },
                  icon: const Icon(Icons.add_a_photo_outlined, size: 18),
                  label: Text(
                    location.imagePath == null ? 'ADD BUILDING PHOTO' : 'CHANGE BUILDING PHOTO',
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                location.title,
                style: const TextStyle(fontSize: 21, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 6),
              Text(location.description),
              const SizedBox(height: 14),
              _detailRow(Icons.access_time_rounded, 'Opening Hours', location.operatingHours),
              if (location.qrCode != null)
                _detailRow(Icons.qr_code_rounded, 'QR Checkpoint', location.qrCode!),
              _detailRow(
                location.visited ? Icons.check_circle_rounded : Icons.radio_button_unchecked_rounded,
                'Visit Status',
                location.visited ? 'Visited' : 'Not visited yet',
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: () async {
                    Navigator.pop(sheetContext);
                    await _recordVisit(location);
                  },
                  icon: const Icon(Icons.check_circle_outline_rounded),
                  label: const Text('RECORD VISIT'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildInformationOverlays() {
    final checkpointLocations = _locations
        .where((location) => location.qrCode != null)
        .toList();

    return _panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.info_outline_rounded, color: lpuRed),
              SizedBox(width: 8),
              Text('Campus Information Overlays', style: TextStyle(fontWeight: FontWeight.w800)),
            ],
          ),
          const SizedBox(height: 5),
          Text(
            'Tap a campus location to view its details, image, opening hours and checkpoint code.',
            style: TextStyle(color: Colors.blueGrey.shade600, fontSize: 12),
          ),
          const SizedBox(height: 8),
          for (final location in checkpointLocations)
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: CircleAvatar(
                backgroundColor: const Color(0xFFFFE9EC),
                child: Icon(_locationIcon(location.id), color: lpuRed),
              ),
              title: Text(location.title, style: const TextStyle(fontWeight: FontWeight.w700)),
              subtitle: Text('Checkpoint ${location.qrCode}'),
              trailing: const Icon(Icons.open_in_new_rounded, size: 18),
              onTap: () => _showInformationOverlay(location),
            ),
        ],
      ),
    );
  }

  Widget _detailRow(IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 19, color: lpuRed),
          const SizedBox(width: 9),
          SizedBox(
            width: 112,
            child: Text(label, style: const TextStyle(fontWeight: FontWeight.w700)),
          ),
          Expanded(child: Text(value)),
        ],
      ),
    );
  }

  IconData _locationIcon(String id) {
    switch (id) {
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

  Widget _locationImage(TourLocation location, {double height = 130}) {
    final path = location.imagePath;
    if (path != null && path.trim().isNotEmpty) {
      final fallback = Container(
        height: height,
        width: double.infinity,
        color: const Color(0xFFFFE9EC),
        child: Icon(_locationIcon(location.id), size: 46, color: lpuRed),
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
        borderRadius: BorderRadius.circular(18),
        child: SizedBox(
          height: height,
          width: double.infinity,
          child: image,
        ),
      );
    }

    return Container(
      height: height,
      width: double.infinity,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        gradient: const LinearGradient(
          colors: [Color(0xFF5B1720), Color(0xFFB5121B), Color(0xFFE6A7AA)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(_locationIcon(location.id), size: 48, color: Colors.white),
          const SizedBox(height: 7),
          const Text(
            'Campus photo not supplied',
            style: TextStyle(color: Colors.white70, fontSize: 12),
          ),
        ],
      ),
    );
  }

  Widget _buildStage() {
    return Container(
      height: 340,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: const Color(0xFF18212B),
        borderRadius: BorderRadius.circular(24),
      ),
      child: Stack(
        children: [
          if (_showLiveAR)
            ARView(
              onARViewCreated: _onARViewCreated,
              planeDetectionConfig: PlaneDetectionConfig.horizontalAndVertical,
            )
          else
            Positioned.fill(
              child: DecoratedBox(
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    colors: [Color(0xFF1D2936), Color(0xFF344D5B), Color(0xFF18212B)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                ),
                child: const Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.view_in_ar_rounded, size: 62, color: Colors.white70),
                      SizedBox(height: 10),
                      Text(
                        'SIMULATED AR CAMPUS VIEW',
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 1.1,
                        ),
                      ),
                      SizedBox(height: 5),
                      Text(
                        'Tap a floating label to view location details',
                        style: TextStyle(color: Colors.white70, fontSize: 11),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          Positioned(
            top: 12,
            left: 12,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.45),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: Colors.white24),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    _showLiveAR ? Icons.camera_alt_rounded : Icons.layers_rounded,
                    color: Colors.white,
                    size: 15,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    _showLiveAR ? 'LIVE AR VIEW' : 'SIMULATION MODE',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
            ),
          ),
          LayoutBuilder(
            builder: (context, constraints) {
              return Stack(
                children: [
                  for (final marker in _markers)
                    Positioned(
                      left: marker.x * (constraints.maxWidth - 132),
                      top: marker.y * (constraints.maxHeight - 42),
                      child: _floatingMarker(marker),
                    ),
                ],
              );
            },
          ),
          Positioned(
            right: 12,
            bottom: 12,
            child: OutlinedButton.icon(
              onPressed: () {
                setState(() => _showLiveAR = !_showLiveAR);
              },
              style: OutlinedButton.styleFrom(
                foregroundColor: Colors.white,
                side: const BorderSide(color: Colors.white70),
                backgroundColor: Colors.black.withValues(alpha: 0.30),
              ),
              icon: Icon(_showLiveAR ? Icons.layers_rounded : Icons.camera_alt_rounded),
              label: Text(_showLiveAR ? 'SIMULATION' : 'ACTIVATE AR CAMERA'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _floatingMarker(CampusMarker marker) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(15),
        onTap: () => _showMarkerDetails(marker),
        child: Container(
          constraints: const BoxConstraints(maxWidth: 132),
          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 8),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.94),
            borderRadius: BorderRadius.circular(15),
            border: Border.all(color: lpuGold, width: 1.2),
            boxShadow: const [
              BoxShadow(color: Colors.black26, blurRadius: 9, offset: Offset(0, 3)),
            ],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.north_rounded, color: lpuRed, size: 17),
              const SizedBox(width: 4),
              Flexible(
                child: Text(
                  '${marker.title} (${marker.distance})',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Color(0xFF26313B),
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildProgressCard() {
    return _panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text('Tour Progress', style: TextStyle(fontWeight: FontWeight.w800)),
              ),
              Text(
                '$_visitedTourStops / ${_tourStops.length} Locations',
                style: const TextStyle(color: lpuRed, fontWeight: FontWeight.w800),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: LinearProgressIndicator(
              value: _progressValue,
              minHeight: 11,
              backgroundColor: const Color(0xFFF1DADD),
              valueColor: const AlwaysStoppedAnimation<Color>(lpuRed),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            '${(_progressValue * 100).round()}% completed',
            style: TextStyle(color: Colors.blueGrey.shade600, fontSize: 12),
          ),
        ],
      ),
    );
  }

  Widget _buildGuidedTourCard() {
    final current = _currentStop;
    final isComplete = _visitedTourStops == _tourStops.length;
    final distance = current.location == 'Library' ? current.distance : '--';
    final walkTime = current.location == 'Library' ? current.estimatedWalk : '--';

    return _panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.route_rounded, color: lpuRed),
              SizedBox(width: 8),
              Text('Guided Campus Tour', style: TextStyle(fontWeight: FontWeight.w800)),
            ],
          ),
          const SizedBox(height: 14),
          _routeInfo('Current Stop', isComplete ? 'Tour Completed' : current.location),
          const SizedBox(height: 9),
          _routeInfo('Next Stop', isComplete ? '—' : current.nextLocation),
          const Divider(height: 22),
          Row(
            children: [
              Expanded(child: _routeStat('DISTANCE', isComplete ? '--' : distance)),
              const SizedBox(width: 10),
              Expanded(child: _routeStat('ESTIMATED WALK', isComplete ? '--' : walkTime)),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            isComplete ? 'All five guided tour stops have been visited.' : current.instructions,
            style: TextStyle(color: Colors.blueGrey.shade600, fontSize: 12),
          ),
          const SizedBox(height: 12),
          for (var i = 0; i < _tourStops.length; i++)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(
                children: [
                  Icon(
                    _visitedNames.contains(_tourStops[i].location)
                        ? Icons.check_circle_rounded
                        : Icons.radio_button_unchecked_rounded,
                    size: 17,
                    color: _visitedNames.contains(_tourStops[i].location)
                        ? Colors.green.shade700
                        : Colors.blueGrey.shade300,
                  ),
                  const SizedBox(width: 8),
                  Expanded(child: Text(_tourStops[i].location)),
                  if (i < _tourStops.length - 1)
                    const Icon(Icons.arrow_downward_rounded, size: 14, color: Colors.blueGrey),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _routeInfo(String label, String value) {
    return Row(
      children: [
        SizedBox(width: 96, child: Text(label, style: TextStyle(color: Colors.blueGrey.shade600, fontSize: 12))),
        Expanded(child: Text(value, style: const TextStyle(fontWeight: FontWeight.w800))),
      ],
    );
  }

  Widget _routeStat(String label, String value) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF4F4),
        borderRadius: BorderRadius.circular(15),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(fontSize: 9, color: Colors.blueGrey, fontWeight: FontWeight.w800)),
          const SizedBox(height: 5),
          Text(value, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
        ],
      ),
    );
  }

  Widget _buildQuickActions() {
    return Row(
      children: [
        Expanded(
          child: _actionButton(
            icon: Icons.qr_code_scanner_rounded,
            label: 'SCAN QR',
            onPressed: _scanCheckpoint,
          ),
        ),
        const SizedBox(width: 9),
        Expanded(
          child: _actionButton(
            icon: Icons.qr_code_2_rounded,
            label: 'QR CODES',
            onPressed: _showQrCheckpoints,
          ),
        ),
        const SizedBox(width: 9),
        Expanded(
          child: _actionButton(
            icon: Icons.view_in_ar_rounded,
            label: 'AR VIEW',
            onPressed: () {
              setState(() => _showLiveAR = !_showLiveAR);
            },
          ),
        ),
      ],
    );
  }

  Widget _actionButton({required IconData icon, required String label, required VoidCallback onPressed}) {
    return OutlinedButton(
      onPressed: onPressed,
      style: OutlinedButton.styleFrom(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 4),
        side: const BorderSide(color: Color(0x33B5121B)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: lpuRed, size: 21),
          const SizedBox(height: 5),
          Text(label, style: const TextStyle(fontSize: 9, fontWeight: FontWeight.w800)),
        ],
      ),
    );
  }

  Widget _buildOfflineSyncCard() {
    return _panel(
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: _online ? const Color(0xFFE7F6ED) : const Color(0xFFFFF0D8),
              borderRadius: BorderRadius.circular(13),
            ),
            child: Icon(
              _online ? Icons.cloud_done_rounded : Icons.cloud_off_rounded,
              color: _online ? Colors.green.shade700 : Colors.orange.shade800,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Pending Visit Uploads', style: TextStyle(fontWeight: FontWeight.w800)),
                Text(
                  '$_pendingVisitUploads ${_pendingVisitUploads == 1 ? 'record' : 'records'} waiting to upload',
                  style: TextStyle(color: Colors.blueGrey.shade600, fontSize: 12),
                ),
              ],
            ),
          ),
          if (_pendingVisitUploads > 0)
            IconButton(
              tooltip: 'Sync visits now',
              onPressed: _syncing
                  ? null
                  : () async {
                      setState(() => _syncing = true);
                      try {
                        final result = await TourDataService.syncPendingRecords();
                        await _loadTourData();
                        if (mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text('${result.recordsSynced} record(s) synchronized.')),
                          );
                        }
                      } catch (_) {
                        if (mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('Sync could not finish. Your visits remain saved offline.')),
                          );
                        }
                      } finally {
                        if (mounted) setState(() => _syncing = false);
                      }
                    },
              icon: _syncing
                  ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                  : const Icon(Icons.sync_rounded, color: lpuRed),
            ),
        ],
      ),
    );
  }

  Widget _buildRecentVisits() {
    final recent = _visits.take(3).toList();
    return _panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Recent Tour Activity', style: TextStyle(fontWeight: FontWeight.w800)),
          const SizedBox(height: 10),
          if (recent.isEmpty)
            Text('No visits have been recorded yet.', style: TextStyle(color: Colors.blueGrey.shade600))
          else
            for (final visit in recent)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 5),
                child: Row(
                  children: [
                    const Icon(Icons.place_rounded, color: lpuRed, size: 18),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(visit.location, style: const TextStyle(fontWeight: FontWeight.w700)),
                          Text(
                            DateFormat('MMM d, yyyy • h:mm a').format(visit.visitDate),
                            style: TextStyle(color: Colors.blueGrey.shade600, fontSize: 11),
                          ),
                        ],
                      ),
                    ),
                    Icon(
                      visit.synced ? Icons.cloud_done_rounded : Icons.cloud_upload_outlined,
                      color: visit.synced ? Colors.green.shade700 : Colors.orange.shade800,
                      size: 19,
                    ),
                  ],
                ),
              ),
        ],
      ),
    );
  }

  Widget _panel({required Widget child}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFE3E8EF)),
        boxShadow: const [
          BoxShadow(color: Color(0x09000000), blurRadius: 12, offset: Offset(0, 4)),
        ],
      ),
      child: child,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Smart Campus AR Tour Guide'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 14),
            child: Center(
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: _online ? Colors.green.shade50 : Colors.orange.shade50,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  children: [
                    Icon(
                      _online ? Icons.wifi_rounded : Icons.wifi_off_rounded,
                      size: 14,
                      color: _online ? Colors.green.shade800 : Colors.orange.shade900,
                    ),
                    const SizedBox(width: 5),
                    Text(
                      _online ? 'ONLINE' : 'OFFLINE',
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                        color: _online ? Colors.green.shade800 : Colors.orange.shade900,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _loadTourData,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
                children: [
                  Container(
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [lpuDarkRed, lpuRed, Color(0xFFD75B63)],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(22),
                    ),
                    child: const Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Explore LPU Cavite',
                          style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w800),
                        ),
                        SizedBox(height: 6),
                        Text(
                          'Scan a campus checkpoint, follow the guided route and keep your visits even when offline.',
                          style: TextStyle(color: Colors.white70, height: 1.35),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  _buildQuickActions(),
                  const SizedBox(height: 18),
                  const Text('AR Campus View', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 10),
                  _buildStage(),
                  const SizedBox(height: 14),
                  _buildInformationOverlays(),
                  const SizedBox(height: 16),
                  _buildProgressCard(),
                  const SizedBox(height: 12),
                  _buildGuidedTourCard(),
                  const SizedBox(height: 12),
                  _buildOfflineSyncCard(),
                  const SizedBox(height: 12),
                  _buildRecentVisits(),
                ],
              ),
            ),
    );
  }
}

class _QrScannerScreen extends StatefulWidget {
  const _QrScannerScreen();

  @override
  State<_QrScannerScreen> createState() => _QrScannerScreenState();
}

class _QrScannerScreenState extends State<_QrScannerScreen> {
  final MobileScannerController _controller = MobileScannerController(
    detectionSpeed: DetectionSpeed.noDuplicates,
    facing: CameraFacing.back,
  );
  bool _handled = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _onDetect(BarcodeCapture capture) {
    if (_handled) return;
    for (final barcode in capture.barcodes) {
      final value = barcode.rawValue;
      if (value != null && value.trim().isNotEmpty) {
        _handled = true;
        _controller.stop();
        Navigator.of(context).pop(value.trim());
        return;
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        title: const Text('Scan Campus Checkpoint'),
      ),
      body: Stack(
        fit: StackFit.expand,
        children: [
          MobileScanner(controller: _controller, onDetect: _onDetect),
          Center(
            child: Container(
              width: 260,
              height: 220,
              decoration: BoxDecoration(
                border: Border.all(color: lpuGold, width: 3),
                borderRadius: BorderRadius.circular(22),
              ),
            ),
          ),
          Positioned(
            left: 24,
            right: 24,
            bottom: 46,
            child: Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.62),
                borderRadius: BorderRadius.circular(16),
              ),
              child: const Text(
                'Place the campus QR checkpoint inside the frame.',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
