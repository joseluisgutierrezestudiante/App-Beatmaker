import 'package:connectivity_plus/connectivity_plus.dart';

abstract class NetworkMonitor {
  Stream<List<ConnectivityResult>> get changes;

  Future<List<ConnectivityResult>> current();
}

class ConnectivityPlusMonitor implements NetworkMonitor {
  ConnectivityPlusMonitor({Connectivity? connectivity})
    : _connectivity = connectivity ?? Connectivity();

  final Connectivity _connectivity;

  @override
  Stream<List<ConnectivityResult>> get changes =>
      _connectivity.onConnectivityChanged;

  @override
  Future<List<ConnectivityResult>> current() =>
      _connectivity.checkConnectivity();
}
