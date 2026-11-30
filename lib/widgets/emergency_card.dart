import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';
import 'icon_badge.dart';

// Exercise 3 - CHANGE these to your real numbers / email.
const String securityNumber = '+639123456789';
const String adviserNumber = '+639273544887';
const String supportEmail = 'clydelucido07@email.com';
const String sosNumber = '+639123456789';
const String sosMessage = 'SOS! I need help. Please contact me right away.';

/// Week 6 - Activity 3 + Exercise 3: Emergency Contacts dashboard card
/// (phone dialer, SMS and email using url_launcher).
class EmergencyCard extends StatelessWidget {
  const EmergencyCard({super.key});

  Future<void> open(BuildContext context, String url) async {
    bool opened = false;
    try {
      opened = await launchUrl(Uri.parse(url));
    } catch (_) {}

    if (!opened && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not open this on your phone.')),
      );
    }
  }

  Widget contact(
    BuildContext context,
    IconData icon,
    String title,
    String url,
  ) {
    return ListTile(
      leading: IconBadge(icon),
      title: Text(title),
      onTap: () => open(context, url),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Column(
        children: [
          contact(context, Icons.local_police, 'Call Security', 'tel:$securityNumber'),
          contact(context, Icons.phone, 'Call Adviser', 'tel:$adviserNumber'),
          contact(context, Icons.email, 'Email Support', 'mailto:$supportEmail'),
          contact(
            context,
            Icons.sms,
            'Send SOS SMS',
            'sms:$sosNumber?body=${Uri.encodeComponent(sosMessage)}',
          ),
        ],
      ),
    );
  }
}
