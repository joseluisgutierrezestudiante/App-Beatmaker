import 'package:flutter/foundation.dart';

import 'biometric_service.dart';

enum BiometricStatus {
  idle,
  checking,
  available,
  unavailable,
  authenticating,
  success,
  cancelled,
  error,
}

class BiometricController extends ChangeNotifier {
  BiometricController({required this.service});

  final BiometricService service;

  BiometricStatus _status = BiometricStatus.idle;
  String? _message;

  BiometricStatus get status => _status;
  String? get message => _message;
  bool get isBusy =>
      _status == BiometricStatus.checking ||
      _status == BiometricStatus.authenticating;
  bool get isAuthenticating => _status == BiometricStatus.authenticating;
  bool get canShowButton =>
      _status == BiometricStatus.available ||
      _status == BiometricStatus.authenticating ||
      _status == BiometricStatus.success ||
      _status == BiometricStatus.cancelled ||
      _status == BiometricStatus.error;

  Future<void> checkAvailability() async {
    if (isBusy) return;

    _status = BiometricStatus.checking;
    _message = null;
    notifyListeners();

    final availability = await service.availability();
    switch (availability) {
      case BiometricAvailability.available:
        _status = BiometricStatus.available;
        _message = null;
      case BiometricAvailability.notSupported:
        _status = BiometricStatus.unavailable;
        _message = 'Este dispositivo no admite biometría.';
      case BiometricAvailability.notEnrolled:
        _status = BiometricStatus.unavailable;
        _message = 'No hay huellas o rostros registrados en el dispositivo.';
      case BiometricAvailability.error:
        _status = BiometricStatus.unavailable;
        _message = 'No se pudo comprobar la biometría del dispositivo.';
    }
    notifyListeners();
  }

  Future<bool> authenticate() async {
    if (isBusy || !canShowButton) return false;

    _status = BiometricStatus.authenticating;
    _message = null;
    notifyListeners();

    final result = await service.authenticate();
    switch (result) {
      case BiometricResult.success:
        _status = BiometricStatus.success;
        _message = 'Biometría verificada.';
      case BiometricResult.cancelled:
        _status = BiometricStatus.cancelled;
        _message = 'Verificación cancelada. Puedes entrar con tu contraseña.';
      case BiometricResult.unavailable:
        _status = BiometricStatus.unavailable;
        _message = 'No hay biometría disponible en este dispositivo.';
      case BiometricResult.error:
        _status = BiometricStatus.error;
        _message = 'No se pudo verificar la biometría. Inténtalo de nuevo.';
    }
    notifyListeners();
    return result == BiometricResult.success;
  }
}
