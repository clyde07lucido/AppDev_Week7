import 'package:geolocator/geolocator.dart';

/// Week 6 - Activity 1: GPS / Location Services.
class LocationService {
  Future<Position> getCurrentLocation() async {
    bool serviceEnabled = await Geolocator.isLocationServiceEnabled();

    if (!serviceEnabled) {
      return Future.error('Location services disabled');
    }

    LocationPermission permission = await Geolocator.checkPermission();

    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }

    if (permission == LocationPermission.denied ||
        permission == LocationPermission.deniedForever) {
      return Future.error('Location permission denied');
    }

    // Stops waiting after 20 seconds (for example when GPS has no signal).
    return await Geolocator.getCurrentPosition()
        .timeout(const Duration(seconds: 20));
  }
}
