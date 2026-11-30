import 'package:material_ui/material_ui.dart';
import '../widgets/centered_list.dart';
import '../widgets/location_card.dart';

/// Week 6 - Activity 1: GPS / Location Services page.
class LocationScreen extends StatelessWidget {
  const LocationScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('GPS Location')),
      body: const CenteredList(children: [LocationCard()]),
    );
  }
}
