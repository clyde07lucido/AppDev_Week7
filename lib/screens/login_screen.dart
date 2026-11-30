import 'package:material_ui/material_ui.dart';
import '../services/biometric_service.dart';
import '../services/cloud_service.dart';
import '../utils/colors.dart';
import 'dashboard_screen.dart';

/// Week 6 - Activity 6: the dashboard is locked until the user authenticates
/// (fingerprint, or the phone's PIN / pattern if no fingerprint is set up).
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  String status = 'Fingerprint Required';
  bool busy = false;

  Future<void> login() async {
    setState(() {
      busy = true;
      status = 'Place finger on sensor';
    });

    bool success = await biometricService.authenticate();
    logLogin(success, 'fingerprint'); // login timestamp saved in Firebase

    if (!mounted) return;

    if (success) {
      setState(() => status = 'Authentication Successful');
      await Future.delayed(const Duration(milliseconds: 700));
      if (!mounted) return;
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => const DashboardScreen()),
      );
    } else {
      setState(() {
        busy = false;
        status = 'Authentication Failed. Try again.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 400),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  CircleAvatar(
                    radius: 48,
                    backgroundColor: lpuRedLight,
                    child: Padding(
                      padding: const EdgeInsets.all(10),
                      child: Image.asset(
                        'assets/images/LPU_CAVITE.png',
                        fit: BoxFit.contain,
                        errorBuilder: (context, error, stackTrace) =>
                            const Icon(Icons.school, size: 48, color: lpuRed),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'LPU Smart Campus Dashboard',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 32),
                  const Icon(Icons.fingerprint, size: 96, color: lpuRed),
                  const SizedBox(height: 12),
                  Text(
                    status,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 24),
                  ElevatedButton.icon(
                    onPressed: busy ? null : login,
                    icon: const Icon(Icons.fingerprint),
                    label: const Text('Login with Fingerprint'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
