import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/foundation.dart';

/// Publishes whether the device currently has a network connection.
/// [simulateOffline] lets the user force offline mode from Settings,
/// which makes the offline behaviour easy to demonstrate and test.
class ConnectivityService extends ChangeNotifier {
  ConnectivityService({Connectivity? connectivity}) : _connectivity = connectivity ?? Connectivity();

  final Connectivity _connectivity;
  StreamSubscription<List<ConnectivityResult>>? _sub;

  bool _hasNetwork = true;
  bool _simulateOffline = false;

  bool get isOnline => _hasNetwork && !_simulateOffline;
  bool get simulateOffline => _simulateOffline;

  Future<void> init() async {
    try {
      _apply(await _connectivity.checkConnectivity());
    } catch (_) {
      _hasNetwork = true; // plugin unavailable (e.g. tests) - assume online
    }
    _sub = _connectivity.onConnectivityChanged.listen(_apply, onError: (_) {});
  }

  void _apply(List<ConnectivityResult> results) {
    final next = results.any((r) => r != ConnectivityResult.none);
    if (next != _hasNetwork) {
      _hasNetwork = next;
      notifyListeners();
    }
  }

  void setSimulateOffline(bool value) {
    if (value == _simulateOffline) return;
    _simulateOffline = value;
    notifyListeners();
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }
}
