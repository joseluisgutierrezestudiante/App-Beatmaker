import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/foundation.dart';

import '../services/connectivity_service.dart';

enum ConnectionStatus { unknown, online, offline }

class ConnectivityController extends ChangeNotifier {
  ConnectivityController({required this.monitor}) {
    _subscription = monitor.changes.listen(_onChanged);
    unawaited(refresh());
  }

  final NetworkMonitor monitor;

  StreamSubscription<List<ConnectivityResult>>? _subscription;
  ConnectionStatus _status = ConnectionStatus.unknown;
  List<ConnectivityResult> _results = const [];

  ConnectionStatus get status => _status;
  List<ConnectivityResult> get results => List.unmodifiable(_results);
  bool get isOnline => _status == ConnectionStatus.online;

  Future<void> refresh() async {
    try {
      _apply(await monitor.current());
    } catch (_) {
      _status = ConnectionStatus.offline;
      notifyListeners();
    }
  }

  void _onChanged(List<ConnectivityResult> results) => _apply(results);

  void _apply(List<ConnectivityResult> results) {
    _results = results;
    _status = results.any((result) => result != ConnectivityResult.none)
        ? ConnectionStatus.online
        : ConnectionStatus.offline;
    notifyListeners();
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }
}
