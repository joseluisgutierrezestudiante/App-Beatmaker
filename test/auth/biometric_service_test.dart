import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:local_auth/local_auth.dart' show BiometricType;

import 'package:beatmaker/auth/biometric_controller.dart';
import 'package:beatmaker/auth/biometric_service.dart';

class FakeBiometricPlatform implements BiometricPlatform {
  bool supported = true;
  bool canCheck = true;
  List<BiometricType> enrolled = [BiometricType.values.first];
  PlatformException? exception;
  bool result = true;
  int authenticateCalls = 0;

  @override
  Future<bool> isDeviceSupported() async => supported;

  @override
  Future<bool> canCheckBiometrics() async => canCheck;

  @override
  Future<List<BiometricType>> getAvailableBiometrics() async => enrolled;

  @override
  Future<bool> authenticate({
    required String localizedReason,
    required bool biometricOnly,
    required bool stickyAuth,
  }) async {
    authenticateCalls++;
    if (exception != null) throw exception!;
    return result;
  }
}

void main() {
  late FakeBiometricPlatform platform;
  late BiometricService service;

  setUp(() {
    platform = FakeBiometricPlatform();
    service = BiometricService(platform: platform);
  });

  test('isSupported exige dispositivo, chequeo y biometría inscrita', () async {
    expect(await service.isSupported(), isTrue);

    platform.enrolled = const [];
    expect(await service.isSupported(), isFalse);

    platform.enrolled = [BiometricType.values.first];
    platform.supported = false;
    expect(await service.isSupported(), isFalse);

    platform.supported = true;
    platform.canCheck = false;
    expect(await service.isSupported(), isFalse);
  });

  test('authenticate distingue éxito, cancelación y error', () async {
    expect(await service.authenticate(), BiometricResult.success);
    expect(platform.authenticateCalls, 1);

    platform.exception = PlatformException(code: 'UserCancel');
    expect(await service.authenticate(), BiometricResult.cancelled);

    platform.exception = PlatformException(code: 'Unknown');
    expect(await service.authenticate(), BiometricResult.error);
  });

  test('BiometricController expone estados y mensajes en español', () async {
    final controller = BiometricController(service: service);
    addTearDown(controller.dispose);

    await controller.checkAvailability();
    expect(controller.status, BiometricStatus.available);
    expect(controller.canShowButton, isTrue);

    expect(await controller.authenticate(), isTrue);
    expect(controller.status, BiometricStatus.success);

    platform.exception = PlatformException(code: 'UserCancel');
    expect(await controller.authenticate(), isFalse);
    expect(controller.status, BiometricStatus.cancelled);
    expect(controller.message, contains('cancelada'));
  });
}
