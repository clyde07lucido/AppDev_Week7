import 'package:material_ui/material_ui.dart';
import 'icon_badge.dart';

/// Shown instead of Firebase data when the Firebase setup is not finished.
class FirebaseNotice extends StatelessWidget {
  const FirebaseNotice({super.key});

  @override
  Widget build(BuildContext context) {
    return const Card(
      child: ListTile(
        leading: IconBadge(Icons.cloud_off),
        title: Text('Firebase is not connected'),
        subtitle: Text('Finish the Firebase setup steps, then restart the app.'),
      ),
    );
  }
}
