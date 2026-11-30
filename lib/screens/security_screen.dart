import 'package:cloud_firestore/cloud_firestore.dart'
    show QuerySnapshot, Timestamp;
import 'package:local_auth/local_auth.dart' show BiometricType;
import 'package:material_ui/material_ui.dart';
import '../services/biometric_service.dart';
import '../services/cloud_service.dart';
import '../services/device_service.dart';
import '../utils/colors.dart';
import '../widgets/centered_list.dart';
import '../widgets/firebase_notice.dart';
import '../widgets/icon_badge.dart';

/// Week 6 - Exercise 6: Security Center (Fingerprint Login, Face
/// Authentication, Last Login Time and Access Status from Firebase).
class SecurityScreen extends StatefulWidget {
  const SecurityScreen({super.key});

  @override
  State<SecurityScreen> createState() => _SecurityScreenState();
}

class _SecurityScreenState extends State<SecurityScreen> {
  List<BiometricType> types = [];
  bool loaded = false;
  Stream<QuerySnapshot<Map<String, dynamic>>>? stream;

  @override
  void initState() {
    super.initState();
    if (firebaseReady) stream = loginsStream();
    biometricService.availableTypes().then((list) {
      if (mounted) {
        setState(() {
          types = list;
          loaded = true;
        });
      }
    });
  }

  bool get hasFingerprint =>
      types.contains(BiometricType.fingerprint) ||
      types.contains(BiometricType.strong) ||
      types.contains(BiometricType.weak);

  bool get hasFace => types.contains(BiometricType.face);

  // Runs the phone's biometric prompt and stores the attempt in Firebase.
  Future<void> test(String method) async {
    final ok = await biometricService.authenticate();
    logLogin(ok, method);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(ok ? 'Authentication Successful' : 'Authentication Failed'),
      ),
    );
  }

  Widget methodCard(
    IconData icon,
    String title,
    String status,
    String method,
  ) {
    return Card(
      child: ListTile(
        leading: IconBadge(icon),
        title: Text(title),
        subtitle: Text(status),
        trailing: TextButton(
          onPressed: () => test(method),
          child: const Text('Test'),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Security Center')),
      body: CenteredList(
        children: [
          methodCard(
            Icons.fingerprint,
            'Fingerprint Login',
            !loaded
                ? 'Checking...'
                : (hasFingerprint ? 'Enabled' : 'Not set up on this phone'),
            'fingerprint',
          ),
          methodCard(
            Icons.face,
            'Face Authentication',
            !loaded
                ? 'Checking...'
                : (hasFace ? 'Enabled' : 'Not available on this phone'),
            'face',
          ),
          if (stream == null)
            const FirebaseNotice()
          else
            StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream: stream,
              builder: (context, snapshot) {
                final docs = snapshot.data?.docs ?? [];

                // Last successful login = newest record with success == true.
                DateTime? lastLogin;
                for (final d in docs) {
                  if (d.data()['success'] == true) {
                    final t = d.data()['timestamp'];
                    if (t is Timestamp) lastLogin = t.toDate();
                    break;
                  }
                }

                // Access status = result of the newest attempt.
                String access = 'No attempts yet';
                Color? accessColor;
                if (docs.isNotEmpty) {
                  final granted = docs.first.data()['success'] == true;
                  access = granted ? 'Access Granted' : 'Access Denied';
                  accessColor = granted ? Colors.green.shade700 : lpuRed;
                }

                return Column(
                  children: [
                    Card(
                      child: ListTile(
                        leading: const IconBadge(Icons.access_time),
                        title: const Text('Last Login Time'),
                        subtitle: Text(
                          lastLogin == null ? '--' : stamp(lastLogin),
                        ),
                      ),
                    ),
                    Card(
                      child: ListTile(
                        leading: const IconBadge(Icons.verified_user),
                        title: const Text('Access Status'),
                        subtitle: Text(
                          access,
                          style: TextStyle(
                            color: accessColor,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
        ],
      ),
    );
  }
}
