/// A simulated AR navigation label positioned inside the AR camera view.
class CampusMarker {
  final String title;
  final String locationId;
  final double x;
  final double y;
  final String distance;

  const CampusMarker({
    required this.title,
    required this.locationId,
    required this.x,
    required this.y,
    required this.distance,
  });
}
