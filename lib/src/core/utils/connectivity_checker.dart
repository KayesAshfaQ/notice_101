import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Reports whether the device is online so the repository can reject requests
/// cleanly when offline.
class ConnectivityChecker {
  const ConnectivityChecker();

  Future<bool> isOnline() async {
    final results = await Connectivity().checkConnectivity();
    return results.any((result) => result != ConnectivityResult.none);
  }
}

final connectivityCheckerProvider = Provider<ConnectivityChecker>(
  (ref) => const ConnectivityChecker(),
);
