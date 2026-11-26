import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:local_auth/local_auth.dart'
    show AuthenticationOptions, BiometricType, LocalAuthentication;

abstract class BiometricPlatform {
  Future<bool> isDeviceSupported();

  Future<bool> canCheckBiometrics();

  Future<List<BiometricType>> getAvailableBiometrics();

  Future<bool> authenticate({
    required String localizedReason,
    required bool biometricOnly,
    required bool stickyAuth,
  });
}

class LocalAuthPlatform implements BiometricPlatform {
  final LocalAuthentication _auth = LocalAuthentication();

  @override
  Future<bool> isDeviceSupported() => _auth.isDeviceSupported();

  @override
  Future<bool> canCheckBiometrics() => _auth.canCheckBiometrics;

  @override
  Future<List<BiometricType>> getAvailableBiometrics() =>
      _auth.getAvailableBiometrics();

  @override
  Future<bool> authenticate({
    required String localizedReason,
    required bool biometricOnly,
    required bool stickyAuth,
  }) {
    return _auth.authenticate(
      localizedReason: localizedReason,
      options: AuthenticationOptions(
        biometricOnly: biometricOnly,
        stickyAuth: stickyAuth,
      ),
    );
  }
}

enum BiometricResult { success, cancelled, unavailable, error }

class BiometricService {
  BiometricService({BiometricPlatform? platform})
    : platform = platform ?? LocalAuthPlatform();

  final BiometricPlatform platform;

  Future<bool> isSupported() async {
    try {
      if (!await platform.isDeviceSupported()) return false;
      if (!await platform.canCheckBiometrics()) return false;
      final biometrics = await platform.getAvailableBiometrics();
      return biometrics.isNotEmpty;
    } on PlatformException catch (error) {
      debugPrint('Biometría no disponible: ${error.code}');
      return false;
    } catch (_) {
      return false;
    }
  }

  Future<BiometricResult> authenticate() async {
    try {
      final authenticated = await platform.authenticate(
        localizedReason: 'Usa tu biometría para entrar a MONOLITO BEATS',
        biometricOnly: true,
        stickyAuth: true,
      );
      return authenticated
          ? BiometricResult.success
          : BiometricResult.cancelled;
    } on PlatformException catch (error) {
      debugPrint('Error de biometría: ${error.code}');
      if (const {
        'UserCancel',
        'Aborted',
        'SystemCancel',
        'AuthenticationDismissed',
      }.contains(error.code)) {
        return BiometricResult.cancelled;
      }
      if (const {
        'NotEnrolled',
        'NotAvailable',
        'BiometricNotAvailable',
      }.contains(error.code)) {
        return BiometricResult.unavailable;
      }
      return BiometricResult.error;
    } catch (_) {
      return BiometricResult.error;
    }
  }
}
