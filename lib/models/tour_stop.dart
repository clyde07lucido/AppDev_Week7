/// One stop in the guided campus tour route from the Week 7 laboratory guide.
class TourStop {
  final String location;
  final String nextLocation;
  final String instructions;
  final String distance;
  final String estimatedWalk;

  const TourStop({
    required this.location,
    required this.nextLocation,
    required this.instructions,
    this.distance = '--',
    this.estimatedWalk = '--',
  });
}
