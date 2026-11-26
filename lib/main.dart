import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

import 'auth/api_client.dart';
import 'auth/auth_controller.dart';
import 'auth/auth_gate.dart';
import 'auth/auth_service.dart';
import 'auth/biometric_controller.dart';
import 'auth/biometric_service.dart';
import 'auth/local_mode_store.dart';
import 'auth/token_storage.dart';
import 'config/api_config.dart';
import 'controllers/connectivity_controller.dart';
import 'controllers/offline_sync_controller.dart';
import 'services/api_service.dart';
import 'services/cache_store.dart';
import 'services/connectivity_service.dart';
import 'storage/offline_queue.dart';
import 'ui/beatmaker_screen.dart';
import 'ui/studio_theme.dart';

void main() {
  final storage = TokenStorage();
  final client = http.Client();
  late final AuthController auth;

  final api = ApiClient(
    baseUrl: ApiConfig.baseUrl,
    client: client,
    tokenStorage: storage,
    onUnauthorized: () => auth.expireSession(),
  );

  final restApi = ApiService(
    baseUrl: ApiConfig.baseUrl,
    client: client,
    timeout: ApiConfig.timeout,
    tokenReader: storage.readToken,
    onUnauthorized: () => auth.expireSession(),
  );

  final cache = CacheStore();
  final connectivity = ConnectivityController(
    monitor: ConnectivityPlusMonitor(),
  );
  final offlineQueue = SqfliteOfflineQueue();
  final sync = OfflineSyncController(
    api: restApi,
    connectivity: connectivity,
    queue: offlineQueue,
    cache: cache,
  );
  final biometric = BiometricController(service: BiometricService());

  auth = AuthController(
    authService: AuthService(api: api, storage: storage),
    localModeStore: LocalModeStore(),
  );

  runApp(
    MaterialApp(
      title: 'MONOLITO BEATS',
      debugShowCheckedModeBanner: false,
      theme: StudioTheme.data,
      home: AuthGate(
        auth: auth,
        biometricController: biometric,
        studioBuilder: (_) => BeatmakerScreen(
          apiService: restApi,
          cache: cache,
          connectivityController: connectivity,
          syncController: sync,
          onLogout: auth.logout,
        ),
      ),
    ),
  );
}
