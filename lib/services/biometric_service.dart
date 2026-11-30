import 'package:local_auth/local_auth.dart';

/// Week 6 - Activity 6: Biometric Authentication.
class BiometricService {
  final LocalAuthentication auth = LocalAuthentication();

  Future<bool> authenticate() async {
    try {
      return await auth.authenticate(
        localizedReason: "Authenticate to access dashboard",
      );
    } catch (_) {
      return false; // no lock screen / no biometrics / cancelled
    }
  }

  /// Biometrics enrolled on this phone (used by the Security Center).
  Future<List<BiometricType>> availableTypes() async {
    try {
      return await auth.getAvailableBiometrics();
    } catch (_) {
      return [];
    }
  }
}

final BiometricService biometricService = BiometricService();
