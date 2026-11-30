import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:sensors_plus/sensors_plus.dart';
import '../services/device_service.dart';
import '../widgets/centered_list.dart';
import '../widgets/log_card.dart';
import '../widgets/xyz_card.dart';

/// Week 5 - Part 4: Accelerometer (Exercise 3: highest X/Y/Z, movement
/// history, readings stored in local storage).
class AccelerometerScreen extends StatefulWidget {
  const AccelerometerScreen({super.key});

  @override
  State<AccelerometerScreen> createState() => _AccelerometerScreenState();
}

class _AccelerometerScreenState extends State<AccelerometerScreen> {
  StreamSubscription? subscription;
  double? x, y, z;
  double maxX = -double.infinity;
  double maxY = -double.infinity;
  double maxZ = -double.infinity;
  List<String> history = [];
  bool live = false;

  @override
  void initState() {
    super.initState();
    loadList(accelKey).then((data) {
      if (mounted) setState(() => history = data);
    });
    addLog(activityKey, 'Opened Accelerometer');

    // Update every 1000 ms, like the lab.
    subscription = accelerometerEventStream(
      samplingPeriod: const Duration(seconds: 1),
    ).listen((e) {
      setState(() {
        x = e.x;
        y = e.y;
        z = e.z;
        if (e.x > maxX) maxX = e.x;
        if (e.y > maxY) maxY = e.y;
        if (e.z > maxZ) maxZ = e.z;
        live = true;
        addEntry(
          history,
          'X: ${e.x.toStringAsFixed(2)}  Y: ${e.y.toStringAsFixed(2)}  Z: ${e.z.toStringAsFixed(2)}',
        );
      });
      saveList(accelKey, history); // store the readings
    }, onError: (_) => setState(() => live = false));
  }

  @override
  void dispose() {
    subscription?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bool hasData = x != null;

    return Scaffold(
      appBar: AppBar(title: const Text('Accelerometer')),
      body: CenteredList(
        children: [
          XyzCard(title: 'Current Reading (m/s²)', x: x, y: y, z: z, live: live),
          XyzCard(
            title: 'Highest Values',
            x: hasData ? maxX : null,
            y: hasData ? maxY : null,
            z: hasData ? maxZ : null,
          ),
          LogCard(title: 'Movement History (saved)', entries: history),
        ],
      ),
    );
  }
}
