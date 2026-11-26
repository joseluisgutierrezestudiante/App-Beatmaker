import 'dart:async';

import 'package:flutter/foundation.dart';

import 'api_client.dart';
import 'auth_service.dart';
import 'local_mode_store.dart';
import 'models/auth_user.dart';

enum AuthStatus { unknown, authenticated, unauthenticated }

class AuthController extends ChangeNotifier {
  AuthController({required this.authService, this.localModeStore});

  static const String _localSubject = 'local-demo';

  final AuthService authService;
  final LocalModeStore? localModeStore;

  AuthStatus _status = AuthStatus.unknown;
  AuthUser? _user;
  bool _busy = false;
  bool _localMode = false;
  String? _error;
  int _generation = 0;

  AuthStatus get status => _status;
  AuthUser? get user => _user;
  bool get busy => _busy;
  bool get isLocalMode => _localMode;
  String? get error => _error;
  bool get isAuthenticated =>
      _status == AuthStatus.authenticated && _user != null;
  String? get sessionKey => _user?.subject;

  Future<void> bootstrap() async {
    final generation = _generation;
    AuthUser? restored;

    try {
      restored = await authService.restoreSession();
    } catch (error) {
      debugPrint('No se pudo restaurar la sesión: $error');
    }

    if (generation != _generation) return;

    if (restored == null) {
      final store = localModeStore;
      if (store != null && await store.isEnabled()) {
        if (generation != _generation) return;
        _localMode = true;
        _user = _localUser();
        _status = AuthStatus.authenticated;
        notifyListeners();
        return;
      }
    } else {
      final store = localModeStore;
      if (store != null) unawaited(store.setEnabled(false));
    }

    _localMode = false;
    _user = restored;
    _status = restored == null
        ? AuthStatus.unauthenticated
        : AuthStatus.authenticated;
    notifyListeners();
  }

  Future<bool> login({required String email, required String password}) async {
    if (_busy) return false;
    final generation = _generation;
    _busy = true;
    _error = null;
    notifyListeners();

    try {
      final user = await authService.login(email: email, password: password);
      if (generation != _generation) return false;

      _user = user;
      _localMode = false;
      _status = AuthStatus.authenticated;
      final store = localModeStore;
      if (store != null) unawaited(store.setEnabled(false));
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
    final generation = _generation;
    _busy = true;
    _error = null;
    notifyListeners();

    try {
      final user = await authService.restoreSession();
      if (generation != _generation) return false;
      if (user == null) {
        _error = 'No hay una sesión guardada. Entra con tu correo.';
        return false;
      }

      _user = user;
      _localMode = false;
      _status = AuthStatus.authenticated;
      final store = localModeStore;
      if (store != null) unawaited(store.setEnabled(false));
      return true;
    } catch (_) {
      _error = 'No se pudo desbloquear la sesión.';
      return false;
    } finally {
      _busy = false;
      notifyListeners();
    }
  }

  void enterLocalMode() {
    _generation++;
    _localMode = true;
    _user = _localUser();
    _status = AuthStatus.authenticated;
    _error = null;
    _busy = false;
    final store = localModeStore;
    if (store != null) unawaited(store.setEnabled(true));
    notifyListeners();
  }

  Future<void> logout() async {
    _generation++;
    _localMode = false;
    final store = localModeStore;
    if (store != null) {
      try {
        await store.setEnabled(false);
      } catch (error) {
        debugPrint('No se pudo borrar el modo local: $error');
      }
    }
    try {
      await authService.logout();
    } catch (error) {
      debugPrint('No se pudo limpiar el token: $error');
    }
    _clearSession();
  }

  void expireSession() {
    if (_status == AuthStatus.unauthenticated && _user == null) return;
    unawaited(logout());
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
