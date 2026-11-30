import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:sensors_plus/sensors_plus.dart';
import '../services/device_service.dart';
import '../widgets/centered_list.dart';
import '../widgets/log_card.dart';
import '../widgets/xyz_card.dart';

/// Week 5 - Part 5: Gyroscope (Exercise 4: live indicator, saved readings,
/// maximum values, current vs previous, rotational movement logs).
class GyroscopeScreen extends StatefulWidget {
  const GyroscopeScreen({super.key});

  @override
  State<GyroscopeScreen> createState() => _GyroscopeScreenState();
}

class _GyroscopeScreenState extends State<GyroscopeScreen> {
  StreamSubscription? subscription;
  double? x, y, z; // current
  double? px, py, pz; // previous
  double maxX = 0, maxY = 0, maxZ = 0; // biggest rotation speed (ignoring +/-)
  DateTime? lastUpdate;
  List<String> logs = [];

  @override
  void initState() {
    super.initState();
    loadList(gyroKey).then((data) {
      if (mounted) setState(() => logs = data);
    });
    addLog(activityKey, 'Opened Gyroscope');

    subscription = gyroscopeEventStream(
      samplingPeriod: const Duration(milliseconds: 500),
    ).listen((e) {
      // Only log it when the phone is really turning.
      final bool turning =
          e.x.abs() > 0.5 || e.y.abs() > 0.5 || e.z.abs() > 0.5;

      setState(() {
        px = x;
        py = y;
        pz = z;
        x = e.x;
        y = e.y;
        z = e.z;
        if (e.x.abs() > maxX) maxX = e.x.abs();
        if (e.y.abs() > maxY) maxY = e.y.abs();
        if (e.z.abs() > maxZ) maxZ = e.z.abs();
        lastUpdate = DateTime.now();
        if (turning) {
          addEntry(
            logs,
            'Rotating  X: ${e.x.toStringAsFixed(2)}  Y: ${e.y.toStringAsFixed(2)}  Z: ${e.z.toStringAsFixed(2)}',
          );
        }
      });
      if (turning) saveList(gyroKey, logs); // save the recorded readings
    }, onError: (_) => setState(() => lastUpdate = null));
  }

  @override
  void dispose() {
    subscription?.cancel();
    super.dispose();
  }

  // Current vs previous value, with an arrow showing the change.
  String compare(String axis, double? now, double? before) {
    if (now == null) return '$axis: --';
    final String text = '$axis: ${now.toStringAsFixed(2)}';
    if (before == null) return text;
    final String arrow = now > before ? '▲' : (now < before ? '▼' : '=');
    return '$text   (previous ${before.toStringAsFixed(2)})  $arrow';
  }

  @override
  Widget build(BuildContext context) {
    final bool hasData = x != null;
    final updated = lastUpdate;

    return Scaffold(
      appBar: AppBar(title: const Text('Gyroscope')),
      body: CenteredList(
        children: [
          XyzCard(
            title: 'Rotation Speed (rad/s)',
            x: x,
            y: y,
            z: z,
            live: updated != null,
          ),
          if (updated != null)
            Padding(
              padding: const EdgeInsets.only(left: 4, bottom: 4),
              child: Text('Last update: ${clock(updated)}'),
            ),
          XyzCard(
            title: 'Maximum Values',
            x: hasData ? maxX : null,
            y: hasData ? maxY : null,
            z: hasData ? maxZ : null,
          ),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Current vs Previous',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  Text(compare('X', x, px)),
                  Text(compare('Y', y, py)),
                  Text(compare('Z', z, pz)),
                ],
              ),
            ),
          ),
          LogCard(title: 'Rotational Movement Log (saved)', entries: logs),
        ],
      ),
    );
  }
}
