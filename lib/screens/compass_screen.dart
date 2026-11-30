import 'dart:async';
import 'dart:math';

import 'package:material_ui/material_ui.dart';
import 'package:sensors_plus/sensors_plus.dart';
import '../services/device_service.dart';
import '../utils/colors.dart';
import '../widgets/centered_list.dart';
import '../widgets/info_row.dart';
import '../widgets/log_card.dart';
import '../widgets/xyz_card.dart';

/// Week 5 - Part 6: Compass (Exercise 5: heading, direction, live
/// orientation, direction history and statistics). Hold the phone flat.
class CompassScreen extends StatefulWidget {
  const CompassScreen({super.key});

  @override
  State<CompassScreen> createState() => _CompassScreenState();
}

class _CompassScreenState extends State<CompassScreen> {
  static const List<String> directions = [
    'N', 'NE', 'E', 'SE', 'S', 'SW', 'W', 'NW',
  ];

  StreamSubscription? subscription;
  double? x, y, z;
  double heading = 0; // degrees, 0 = North
  String direction = '--';
  double strength = 0; // magnetic field strength (µT)
  int readings = 0;
  int changes = 0;
  List<String> history = [];

  @override
  void initState() {
    super.initState();
    loadList(directionKey).then((data) {
      if (mounted) setState(() => history = data);
    });
    addLog(activityKey, 'Opened Compass');

    subscription = magnetometerEventStream(
      samplingPeriod: const Duration(milliseconds: 200),
    ).listen((e) {
      // Compass heading calculation from the magnetic X and Y values.
      final double degrees = (atan2(-e.x, e.y) * 180 / pi + 360) % 360;
      final String dir = directions[((degrees + 22.5) ~/ 45) % 8];
      final bool changed = dir != direction;

      setState(() {
        x = e.x;
        y = e.y;
        z = e.z;
        heading = degrees;
        strength = sqrt(e.x * e.x + e.y * e.y + e.z * e.z);
        readings++;
        if (changed) {
          if (direction != '--') changes++;
          addEntry(history, 'Facing $dir (${degrees.round()}°)');
        }
        direction = dir;
      });
      if (changed) saveList(directionKey, history); // direction history log
    }, onError: (_) => setState(() => direction = 'Not available'));
  }

  @override
  void dispose() {
    subscription?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Compass')),
      body: CenteredList(
        children: [
          // Live orientation: the needle always points to North.
          Center(
            child: Container(
              width: 220,
              height: 220,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: lpuRed, width: 3),
              ),
              child: Stack(
                alignment: Alignment.center,
                children: [
                  const Positioned(
                    top: 8,
                    child: Text('N', style: TextStyle(fontWeight: FontWeight.bold)),
                  ),
                  Transform.rotate(
                    angle: -heading * pi / 180,
                    child: const Icon(Icons.navigation, size: 110, color: lpuRed),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Text(
            direction,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 40, fontWeight: FontWeight.bold),
          ),
          Text(
            'Heading: ${heading.toStringAsFixed(0)}°',
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 12),
          XyzCard(
            title: 'Magnetometer (µT)',
            x: x,
            y: y,
            z: z,
            live: x != null,
          ),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Dashboard Statistics',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  InfoRow(icon: Icons.sensors, text: 'Readings: $readings'),
                  InfoRow(
                    icon: Icons.swap_horiz,
                    text: 'Direction changes: $changes',
                  ),
                  InfoRow(
                    icon: Icons.bolt,
                    text: 'Field strength: ${strength.toStringAsFixed(1)} µT',
                  ),
                ],
              ),
            ),
          ),
          LogCard(title: 'Direction History (saved)', entries: history),
        ],
      ),
    );
  }
}
