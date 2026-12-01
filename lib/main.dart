import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

import 'auth/api_client.dart';
import 'auth/auth_controller.dart';
import 'auth/auth_gate.dart';
import 'auth/auth_service.dart';
import 'auth/biometric_controller.dart';
import 'auth/biometric_preference_store.dart';
import 'auth/biometric_service.dart';
import 'auth/local_mode_store.dart';
import 'auth/token_storage.dart';
import 'config/api_config.dart';
import 'controllers/connectivity_controller.dart';
import 'services/api_service.dart';
import 'services/connectivity_service.dart';
import 'ui/beatmaker_screen.dart';
import 'ui/studio_theme.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();

  final configError = ApiConfig.releaseConfigurationError;
  if (configError != null) {
    runApp(_buildApp(home: _ConfigErrorApp(message: configError)));
    return;
  }

  runApp(_buildApp(home: const _StudioApp()));
}

// Configuración única de MaterialApp: la usan la app y la pantalla de error.
MaterialApp _buildApp({required Widget home}) {
  return MaterialApp(
    title: 'MONOLITO BEATS',
    debugShowCheckedModeBanner: false,
    theme: StudioTheme.data,
    home: home,
  );
}

/// Puente para el 401: los clientes HTTP se crean antes que AuthController.
class _AuthReference {
  AuthController? _auth;

  void set(AuthController value) => _auth = value;

  void expireSession() => _auth?.expireSession();
}

/// Crea dependencias con ciclo de vida y las libera en dispose().
class _StudioApp extends StatefulWidget {
  const _StudioApp();

  @override
  State<_StudioApp> createState() => _StudioAppState();
}

class _StudioAppState extends State<_StudioApp> {
  late final http.Client _client;
  late final TokenStorage _storage;
  late final ApiClient _api;
  late final ApiService _restApi;
  late final ConnectivityController _connectivity;
  late final BiometricController _biometric;
  late final AuthController _auth;
  final _authReference = _AuthReference();

  @override
  void initState() {
    super.initState();

    _client = http.Client();
    _storage = TokenStorage();

    _api = ApiClient(
      baseUrl: ApiConfig.baseUrl,
      client: _client,
      tokenStorage: _storage,
      onUnauthorized: _authReference.expireSession,
    );
    _restApi = ApiService(
      baseUrl: ApiConfig.baseUrl,
      client: _client,
      timeout: ApiConfig.timeout,
      tokenReader: _storage.readToken,
      onUnauthorized: _authReference.expireSession,
    );

    _connectivity = ConnectivityController(
      monitor: ConnectivityPlusMonitor(),
    );
    _biometric = BiometricController(service: BiometricService());
    _auth = AuthController(
      authService: AuthService(api: _api, storage: _storage),
      localModeStore: LocalModeStore(),
      biometricStore: BiometricPreferenceStore(),
    );
    _authReference.set(_auth);
  }

  @override
  void dispose() {
    _connectivity.dispose();
    _biometric.dispose();
    _auth.dispose();
    _client.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AuthGate(
      auth: _auth,
      biometricController: _biometric,
      studioBuilder: (_) => BeatmakerScreen(
        sessionKey: _auth.sessionKey,
        apiService: _restApi,
        connectivityController: _connectivity,
        canLock: _auth.canLock,
        onLock: _auth.lock,
        onLogout: _auth.forgetSession,
      ),
    );
  }
}

class _ConfigErrorApp extends StatelessWidget {
  const _ConfigErrorApp({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.settings_suggest_outlined, size: 52),
              const SizedBox(height: 16),
              const Text(
                'Configuración de la API inválida',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 10),
              Text(message, textAlign: TextAlign.center),
              const SizedBox(height: 10),
              const Text(
                'Compila con --dart-define=API_BASE_URL=https://tu-servidor',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 12),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
