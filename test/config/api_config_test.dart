import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:beatmaker/config/api_config.dart';

void main() {
  tearDown(() {
    debugDefaultTargetPlatformOverride = null;
  });

  test('usa localhost por defecto en escritorio', () {
    debugDefaultTargetPlatformOverride = TargetPlatform.windows;

    expect(ApiConfig.baseUrl, 'http://localhost:8080');
  });

  test('usa la dirección del emulador Android', () {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;

    expect(ApiConfig.baseUrl, 'http://10.0.2.2:8080');
  });
}
