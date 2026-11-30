import 'dart:async';
import 'dart:math';

import 'package:material_ui/material_ui.dart';
import 'package:sensors_plus/sensors_plus.dart';
import '../services/device_service.dart';
import '../widgets/centered_list.dart';
import '../widgets/icon_badge.dart';
import '../widgets/info_row.dart';
import '../widgets/log_card.dart';
import '../widgets/photo_image.dart';
import '../widgets/section_title.dart';
import '../widgets/xyz_card.dart';
import 'accelerometer_screen.dart';
import 'camera_screen.dart';
import 'cloud_screen.dart';
import 'compass_screen.dart';
import 'gallery_screen.dart';
import 'gyroscope_screen.dart';
import 'location_screen.dart';
import 'maps_screen.dart';

/// Week 5 - Part 7 + Integrated Challenge: Device Monitoring Dashboard
/// (photos, live sensors, sensor status, statistics, logs and activity).
class DeviceDashboard extends StatefulWidget {
  const DeviceDashboard({super.key});

  @override
  State<DeviceDashboard> createState() => _DeviceDashboardState();
}

class _DeviceDashboardState extends State<DeviceDashboard> {
  static const List<String> directions = [
    'N', 'NE', 'E', 'SE', 'S', 'SW', 'W', 'NW',
  ];

  final List<StreamSubscription> subscriptions = [];

  // Live sensor values + status (Waiting... / Active / Not available).
  double? ax, ay, az, gx, gy, gz;
  String direction = '--';
  int heading = 0;
  String accelStatus = 'Waiting...';
  String gyroStatus = 'Waiting...';
  String compassStatus = 'Waiting...';

  // Saved data (loaded from local storage).
  List<Map<String, dynamic>> photos = []; // camera + gallery, newest first
  int cameraCount = 0;
  int galleryCount = 0;
  Map<String, List<String>> logs = {};

  @override
  void initState() {
    super.initState();
    loadSaved();

    const slow = Duration(milliseconds: 500);

    subscriptions.add(accelerometerEventStream(samplingPeriod: slow).listen(
      (e) => setState(() {
        ax = e.x;
        ay = e.y;
        az = e.z;
        accelStatus = 'Active';
      }),
      onError: (_) => setState(() => accelStatus = 'Not available'),
    ));

    subscriptions.add(gyroscopeEventStream(samplingPeriod: slow).listen(
      (e) => setState(() {
        gx = e.x;
        gy = e.y;
        gz = e.z;
        gyroStatus = 'Active';
      }),
      onError: (_) => setState(() => gyroStatus = 'Not available'),
    ));

    subscriptions.add(magnetometerEventStream(samplingPeriod: slow).listen(
      (e) => setState(() {
        final degrees = (atan2(-e.x, e.y) * 180 / pi + 360) % 360;
        heading = degrees.round();
        direction = directions[((degrees + 22.5) ~/ 45) % 8];
        compassStatus = 'Active';
      }),
      onError: (_) => setState(() => compassStatus = 'Not available'),
    ));
  }

  @override
  void dispose() {
    for (final s in subscriptions) {
      s.cancel();
    }
    super.dispose();
  }

  Future<void> loadSaved() async {
    final camera = await loadPhotos(cameraKey);
    final gallery = await loadPhotos(galleryKey);
    final all = [...camera, ...gallery]
      ..sort((a, b) => ((b['ms'] ?? 0) as int).compareTo((a['ms'] ?? 0) as int));

    final saved = {
      for (final key in [accelKey, gyroKey, directionKey, activityKey])
        key: await loadList(key),
    };

    if (!mounted) return;
    setState(() {
      photos = all;
      cameraCount = camera.length;
      galleryCount = gallery.length;
      logs = saved;
    });
  }

  // Opens a device module, then reloads the saved data when we come back.
  Widget moduleButton(IconData icon, String label, Widget page) {
    return ElevatedButton.icon(
      onPressed: () => Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => page),
      ).then((_) => loadSaved()),
      icon: Icon(icon),
      label: Text(label),
    );
  }

  @override
  Widget build(BuildContext context) {
    final List<String> noLogs = [];

    return CenteredList(
      children: [
        const SectionTitle('Device Modules'),
        const SizedBox(height: 8),
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 8,
          crossAxisSpacing: 8,
          childAspectRatio: 2.6,
          children: [
            moduleButton(Icons.camera_alt, 'Camera', const CameraScreen()),
            moduleButton(Icons.photo_library, 'Gallery', const GalleryScreen()),
            moduleButton(Icons.speed, 'Accelerometer', const AccelerometerScreen()),
            moduleButton(Icons.screen_rotation, 'Gyroscope', const GyroscopeScreen()),
            moduleButton(Icons.explore, 'Compass', const CompassScreen()),
            // Week 6 - GPS and Maps.
            moduleButton(Icons.my_location, 'GPS Location', const LocationScreen()),
            moduleButton(Icons.map, 'Map', const MapScreen()),
            moduleButton(Icons.cloud_sync, 'Cloud Tasks', const CloudScreen()),
          ],
        ),
        const SizedBox(height: 16),
        const SectionTitle('Latest Image'),
        const SizedBox(height: 8),
        if (photos.isEmpty)
          const Card(
            child: ListTile(
              leading: IconBadge(Icons.image),
              title: Text('No image yet'),
            ),
          )
        else ...[
          Center(child: PhotoImage(photos.first['path'], size: 220)),
          const SizedBox(height: 4),
          Text(
            '${photos.first['time']}',
            textAlign: TextAlign.center,
          ),
        ],
        const SizedBox(height: 16),

        const SectionTitle('Movement Data'),
        XyzCard(
          title: 'Accelerometer',
          x: ax,
          y: ay,
          z: az,
          live: accelStatus == 'Active',
        ),
        XyzCard(
          title: 'Gyroscope',
          x: gx,
          y: gy,
          z: gz,
          live: gyroStatus == 'Active',
        ),
        Card(
          child: ListTile(
            leading: const IconBadge(Icons.explore),
            title: const Text('Compass'),
            subtitle: Text('Direction: $direction ($heading°)'),
          ),
        ),
        const SizedBox(height: 16),

        const SectionTitle('Sensor Status'),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const InfoRow(icon: Icons.camera_alt, text: 'Camera: Active'),
                InfoRow(icon: Icons.speed, text: 'Accelerometer: $accelStatus'),
                InfoRow(
                  icon: Icons.screen_rotation,
                  text: 'Gyroscope: $gyroStatus',
                ),
                InfoRow(icon: Icons.explore, text: 'Compass: $compassStatus'),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),

        // Level 3 - Sensor Statistics Dashboard.
        const SectionTitle('Sensor Statistics'),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                InfoRow(icon: Icons.camera_alt, text: 'Photos captured: $cameraCount'),
                InfoRow(icon: Icons.photo_library, text: 'Gallery images saved: $galleryCount'),
                InfoRow(
                  icon: Icons.speed,
                  text: 'Accelerometer logs: ${(logs[accelKey] ?? noLogs).length}',
                ),
                InfoRow(
                  icon: Icons.screen_rotation,
                  text: 'Gyroscope logs: ${(logs[gyroKey] ?? noLogs).length}',
                ),
                InfoRow(
                  icon: Icons.explore,
                  text: 'Direction logs: ${(logs[directionKey] ?? noLogs).length}',
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),

        // Level 3 - Latest Image History.
        const SectionTitle('Latest Image History'),
        const SizedBox(height: 8),
        if (photos.isEmpty) const Text('No images yet.'),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final p in photos.take(6)) PhotoImage(p['path'], size: 90),
          ],
        ),
        const SizedBox(height: 16),

        // Level 3 - Sensor Logs, Direction History and Activity Tracking.
        LogCard(
          title: 'Sensor Log - Accelerometer',
          entries: logs[accelKey] ?? noLogs,
          max: 3,
        ),
        LogCard(
          title: 'Sensor Log - Gyroscope',
          entries: logs[gyroKey] ?? noLogs,
          max: 3,
        ),
        LogCard(
          title: 'Direction History',
          entries: logs[directionKey] ?? noLogs,
          max: 5,
        ),
        LogCard(
          title: 'Activity Tracking',
          entries: logs[activityKey] ?? noLogs,
          max: 5,
        ),
      ],
    );
  }
}
