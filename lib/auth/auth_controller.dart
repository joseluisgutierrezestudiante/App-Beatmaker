import 'dart:async';

import 'package:flutter/foundation.dart';

import 'api_client.dart';
import 'auth_service.dart';
import 'biometric_preference_store.dart';
import 'local_mode_store.dart';
import 'models/auth_user.dart';

enum AuthStatus { unknown, authenticated, unauthenticated }

/// Estado de sesión de la app.
///
/// Flujo: bootstrap() restaura token/modo local; login() crea sesión;
/// lock() bloquea sin borrar token; logout()/forgetSession() limpia todo;
/// expireSession() se llama cuando la API responde 401.
class AuthController extends ChangeNotifier {
  AuthController({
    required this.authService,
    this.localModeStore,
    this.biometricStore,
  });

  static const String _localSubject = 'local-demo';

  final AuthService authService;
  final LocalModeStore? localModeStore;
  final BiometricPreferenceStore? biometricStore;

  AuthStatus _status = AuthStatus.unknown;
  AuthUser? _user;
  bool _busy = false;
  bool _localMode = false;
  bool _biometricEnabled = false;
  bool _hasStoredSession = false;
  String? _error;
  // Invalida operaciones async viejas cuando la sesión cambia.
  int _generation = 0;

  AuthStatus get status => _status;
  AuthUser? get user => _user;
  bool get busy => _busy;
  bool get isLocalMode => _localMode;
  bool get biometricEnabled => _biometricEnabled;
  bool get hasStoredSession => _hasStoredSession;
  bool get canLock => _biometricEnabled && _hasStoredSession && !_localMode;
  String? get error => _error;
  bool get isAuthenticated =>
      _status == AuthStatus.authenticated && _user != null;
  String? get sessionKey => _user?.subject;

  Future<void> bootstrap() async {
    final generation = _generation;
    await _loadBiometricPreference();
    if (generation != _generation) return;

    AuthUser? restored;
    try {
      restored = await authService.restoreSession();
    } catch (error) {
      debugPrint('No se pudo restaurar la sesión: $error');
    }
    if (generation != _generation) return;

    if (restored != null) {
      _hasStoredSession = true;
      await _disableLocalMode();

      // Con biometría activa no abrimos directo: pedimos desbloqueo.
      if (_biometricEnabled) {
        _setUnauthenticated();
        return;
      }

      _setAuthenticated(restored, localMode: false);
      return;
    }

    _hasStoredSession = false;
    if (await _canRestoreLocalMode()) {
      if (generation != _generation) return;
      _setAuthenticated(_localUser(), localMode: true);
      return;
    }

    _setUnauthenticated();
  }

  Future<bool> login({
    required String email,
    required String password,
    bool enableBiometrics = false,
  }) async {
    if (_busy) return false;
    final generation = _generation;
    _busy = true;
    _error = null;
    notifyListeners();

    try {
      final user = await authService.login(email: email, password: password);
      if (generation != _generation) return false;

      _hasStoredSession = true;
      await _applyBiometricPreference(enableBiometrics);
      await _disableLocalMode();
      _setAuthenticated(user, localMode: false);
      return true;
    } on ApiException catch (error) {
      _error = error.message;
      return false;
    } catch (_) {
      _error = 'No se pudo iniciar sesión. Inténtalo de nuevo.';
      return false;
    } finally {
      _busy = false;
      notifyListeners();
    }
  }

  Future<bool> unlockWithStoredToken() async {
    if (_busy) return false;
    if (biometricStore != null && !_biometricEnabled) {
      _error = 'La biometría no está habilitada.';
      notifyListeners();
      return false;
    }

    final generation = _generation;
    _busy = true;
    _error = null;
    notifyListeners();

    try {
      final hadToken = await authService.hasStoredToken();
      final user = await authService.restoreSession();
      if (generation != _generation) return false;
      if (user == null) {
        _hasStoredSession = false;
        _error = hadToken
            ? 'Tu sesión expiró. Entra con tu correo y contraseña.'
            : 'No hay una sesión guardada. Entra con tu correo.';
        return false;
      }

      _hasStoredSession = true;
      await _disableLocalMode();
      _setAuthenticated(user, localMode: false);
      return true;
    } catch (_) {
      _error = 'No se pudo desbloquear la sesión.';
      return false;
    } finally {
      _busy = false;
      notifyListeners();
    }
  }

  Future<void> setBiometricEnabled(bool enabled) async {
    if (_biometricEnabled == enabled) return;
    await _applyBiometricPreference(enabled);
    notifyListeners();
  }

  /// Bloquea la UI pero conserva token guardado para desbloqueo biométrico.
  void lock() {
    if (!canLock) return;
    _user = null;
    _localMode = false;
    _status = AuthStatus.unauthenticated;
    _error = null;
    _busy = false;
    notifyListeners();
  }

  void enterLocalMode() {
    if (!kDebugMode) return;
    _generation++;
    _hasStoredSession = false;
    _busy = false;
    _error = null;
    unawaited(_saveLocalMode(true));
    _setAuthenticated(_localUser(), localMode: true);
  }

  /// Cierra sesión: si puede bloquear, solo bloquea; si no, borra token.
  Future<void> logout() async {
    if (canLock) {
      lock();
      return;
    }
    await forgetSession();
  }

  /// Cierra sesión y borra token/preferencias locales.
  Future<void> forgetSession() async {
    await _clearSessionData(clearBiometricPreference: true);
  }

  /// Llamado por el cliente HTTP ante 401: token inválido/expirado.
  void expireSession() {
    if (_status == AuthStatus.unauthenticated && _user == null) return;
    unawaited(_clearSessionData(clearBiometricPreference: false));
  }

  Future<void> _clearSessionData({
    required bool clearBiometricPreference,
  }) async {
    _generation++;
    _hasStoredSession = false;
    await _disableLocalMode();

    // Limpiar token aunque falle la red: el 401/local logout no debe dejar sesión colgada.
    try {
      await authService.logout();
    } catch (error) {
      debugPrint('No se pudo limpiar el token: $error');
    }

    if (clearBiometricPreference) {
      await _applyBiometricPreference(false);
    }
    _clearSession();
  }

  void _setAuthenticated(AuthUser user, {required bool localMode}) {
    _user = user;
    _localMode = localMode;
    _status = AuthStatus.authenticated;
    _error = null;
    _busy = false;
    notifyListeners();
  }

  void _setUnauthenticated() {
    _user = null;
    _localMode = false;
    _status = AuthStatus.unauthenticated;
    _error = null;
    _busy = false;
    notifyListeners();
  }

  Future<bool> _canRestoreLocalMode() async {
    final store = localModeStore;
    if (!kDebugMode || store == null) return false;
    try {
      return await store.isEnabled();
    } catch (_) {
      return false;
    }
  }

  Future<void> _disableLocalMode() => _saveLocalMode(false);

  Future<void> _saveLocalMode(bool enabled) async {
    final store = localModeStore;
    if (store == null) return;
    try {
      await store.setEnabled(enabled);
    } catch (error) {
      debugPrint('No se pudo guardar el modo local: $error');
    }
  }

  Future<void> _loadBiometricPreference() async {
    final store = biometricStore;
    if (store == null) return;
    try {
      _biometricEnabled = await store.isEnabled();
    } catch (_) {
      _biometricEnabled = false;
    }
  }

  Future<void> _applyBiometricPreference(bool enabled) async {
    _biometricEnabled = enabled;
    final store = biometricStore;
    if (store == null) return;
    try {
      await store.setEnabled(enabled);
    } catch (error) {
      debugPrint('No se pudo guardar la preferencia de biometría: $error');
    }
  }

  AuthUser _localUser() {
    return AuthUser(
      subject: _localSubject,
      email: 'modo-local@monolito.local',
      role: 'producer',
      roles: const ['producer'],
      permissions: const ['studio.play', 'studio.export', 'studio.record'],
      expiresAt: DateTime.now().toUtc().add(const Duration(days: 3650)),
    );
  }

  void _clearSession() {
    _user = null;
    _localMode = false;
    _status = AuthStatus.unauthenticated;
    _error = null;
    _busy = false;
    notifyListeners();
  }
}
