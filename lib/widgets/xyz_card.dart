import 'package:material_ui/material_ui.dart';

/// Card showing X, Y and Z values. Pass live (true/false) to show a LIVE dot.
class XyzCard extends StatelessWidget {
  final String title;
  final double? x;
  final double? y;
  final double? z;
  final bool? live;

  const XyzCard({
    super.key,
    required this.title,
    this.x,
    this.y,
    this.z,
    this.live,
  });

  Widget axis(String name, double? value) {
    return Column(
      children: [
        Text(name, style: const TextStyle(color: Colors.black54)),
        Text(
          value == null ? '--' : value.toStringAsFixed(2),
          style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    title,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                if (live != null) ...[
                  Icon(
                    Icons.circle,
                    size: 12,
                    color: live! ? Colors.green : Colors.grey,
                  ),
                  const SizedBox(width: 4),
                  Text(live! ? 'LIVE' : 'Waiting...'),
                ],
              ],
            ),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [axis('X', x), axis('Y', y), axis('Z', z)],
            ),
          ],
        ),
      ),
    );
  }
}
