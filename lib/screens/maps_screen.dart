import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:material_ui/material_ui.dart';
import '../services/location_service.dart';
import '../utils/colors.dart';

/// Week 6 - Activity 2: Google Maps (current location marker) and
/// Exercise 2 (Home, School and Workplace markers shown together).
class MapScreen extends StatefulWidget {
  const MapScreen({super.key});

  @override
  State<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends State<MapScreen> {
  // Exercise 2 - CHANGE these three places to your own coordinates.
  static const LatLng home = LatLng(14.3499423,120.8560135);
  static const LatLng school = LatLng(14.2908, 120.9156); // LPU Cavite
  static const LatLng workplace = LatLng(14.4297, 120.9367);

  LatLng? current;
  String? error;
  bool loading = true;

  @override
  void initState() {
    super.initState();
    loadLocation();
  }

  Future<void> loadLocation() async {
    try {
      final p = await LocationService().getCurrentLocation();
      if (!mounted) return;
      setState(() {
        current = LatLng(p.latitude, p.longitude);
        loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        error = e is String ? e : 'Could not get your location.';
        loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final here = current;

    return Scaffold(
      appBar: AppBar(title: const Text('Map')),
      body: loading
          ? const Center(child: CircularProgressIndicator(color: lpuRed))
          : Column(
              children: [
                if (error != null)
                  Padding(
                    padding: const EdgeInsets.all(8),
                    child: Text(
                      '$error - showing the saved places only.',
                      style: const TextStyle(color: lpuRed),
                    ),
                  ),
                Expanded(
                  child: GoogleMap(
                    // The lab uses zoom 16 for one marker. Zoom 12 lets the
                    // current location, home, school and workplace show together.
                    initialCameraPosition: CameraPosition(
                      target: here ?? school,
                      zoom: 16,
                    ),
                    markers: {
                      if (here != null)
                        Marker(
                          markerId: const MarkerId("Current"),
                          position: here,
                          infoWindow: const InfoWindow(title: 'Current Location'),
                        ),
                      Marker(
                        markerId: const MarkerId('Home'),
                        position: home,
                        infoWindow: const InfoWindow(title: 'Home'),
                        icon: BitmapDescriptor.defaultMarkerWithHue(
                          BitmapDescriptor.hueGreen,
                        ),
                      ),
                      Marker(
                        markerId: const MarkerId('School'),
                        position: school,
                        infoWindow: const InfoWindow(title: 'School'),
                        icon: BitmapDescriptor.defaultMarkerWithHue(
                          BitmapDescriptor.hueBlue,
                        ),
                      ),
                      Marker(
                        markerId: const MarkerId('Workplace'),
                        position: workplace,
                        infoWindow: const InfoWindow(title: 'Workplace'),
                        icon: BitmapDescriptor.defaultMarkerWithHue(
                          BitmapDescriptor.hueOrange,
                        ),
                      ),
                    },
                  ),
                ),
              ],
            ),
    );
  }
}
