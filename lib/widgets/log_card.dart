import 'package:material_ui/material_ui.dart';

/// Card listing the newest saved log lines (history, sensor logs, activity).
class LogCard extends StatelessWidget {
  final String title;
  final List<String> entries;
  final int max;

  const LogCard({
    super.key,
    required this.title,
    required this.entries,
    this.max = 10,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            if (entries.isEmpty) const Text('No records yet.'),
            for (final line in entries.take(max))
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 2),
                child: Text(line, style: const TextStyle(fontSize: 13)),
              ),
          ],
        ),
      ),
    );
  }
}
