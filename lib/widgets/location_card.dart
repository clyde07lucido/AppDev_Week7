import 'package:geolocator/geolocator.dart' show Position;
import 'package:material_ui/material_ui.dart';
import '../screens/maps_screen.dart';
import '../services/cloud_service.dart';
import '../services/location_service.dart';
import '../utils/colors.dart';
import 'icon_badge.dart';
import 'info_row.dart';

/// Week 6 - Activity 1 + Exercise 1: dashboard card with the current
/// coordinates, speed, altitude and accuracy. Activity 2: "Open Map" button.
class LocationCard extends StatefulWidget {
  /// Tells the dashboard if the GPS gave a position (for the GPS status card).
  final ValueChanged<bool>? onStatus;

  const LocationCard({super.key, this.onStatus});

  @override
  State<LocationCard> createState() => _LocationCardState();
}

class _LocationCardState extends State<LocationCard> {
  final LocationService locationService = LocationService();
  Position? position;
  String? error;
  bool loading = true;

  @override
  void initState() {
    super.initState();
    getLocation();
  }

  Future<void> getLocation() async {
    try {
      final p = await locationService.getCurrentLocation();
      if (!mounted) return;
      setState(() {
        position = p;
        error = null;
        loading = false;
      });
      widget.onStatus?.call(true);
      logVisit(p.latitude, p.longitude); // counted as a location visit
    } catch (e) {
      if (!mounted) return;
      setState(() {
        error = e is String ? e : 'Could not get your location. Try again.';
        loading = false;
      });
      widget.onStatus?.call(false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = position;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              children: [
                IconBadge(Icons.location_on),
                SizedBox(width: 12),
                Text(
                  'Current Location',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
              ],
            ),
            const Divider(height: 20),
            if (loading)
              const Row(
                children: [
                  SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2, color: lpuRed),
                  ),
                  SizedBox(width: 12),
                  Text('Getting your location...'),
                ],
              )
            else if (error != null)
              Text(error!, style: const TextStyle(color: lpuRed))
            else if (p != null) ...[
              InfoRow(
                icon: Icons.swap_vert,
                text: 'Latitude: ${p.latitude.toStringAsFixed(4)}',
              ),
              InfoRow(
                icon: Icons.swap_horiz,
                text: 'Longitude: ${p.longitude.toStringAsFixed(4)}',
              ),
              InfoRow(
                icon: Icons.speed,
                text: 'Speed: ${p.speed.toStringAsFixed(2)} m/s',
              ),
              InfoRow(
                icon: Icons.terrain,
                text: 'Altitude: ${p.altitude.toStringAsFixed(1)} m',
              ),
              InfoRow(
                icon: Icons.gps_fixed,
                text: 'Accuracy: ${p.accuracy.toStringAsFixed(1)} m',
              ),
            ],
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () {
                      setState(() => loading = true);
                      getLocation();
                    },
                    icon: const Icon(Icons.refresh),
                    label: const Text('Refresh'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => const MapScreen()),
                      );
                    },
                    icon: const Icon(Icons.map),
                    label: const Text('Open Map'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
