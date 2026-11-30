import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';

/// Week 7 - watches for changes in Wi-Fi/mobile/network availability.
class ConnectivityService {
  final Connectivity _connectivity = Connectivity();
  StreamSubscription<List<ConnectivityResult>>? _subscription;

  bool _hasNetwork(List<ConnectivityResult> results) {
    return results.any((result) => result != ConnectivityResult.none);
  }

  Future<bool> checkNow() async {
    final results = await _connectivity.checkConnectivity();
    return _hasNetwork(results);
  }

  void startMonitoring(void Function(bool isOnline) onChanged) {
    _subscription?.cancel();
    _subscription = _connectivity.onConnectivityChanged.listen(
      (results) => onChanged(_hasNetwork(results)),
      onError: (_) => onChanged(false),
    );
  }

  void dispose() {
    _subscription?.cancel();
    _subscription = null;
  }
}
