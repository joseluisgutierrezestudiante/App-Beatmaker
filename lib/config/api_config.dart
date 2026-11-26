import 'package:flutter/foundation.dart';

class ApiConfig {
  ApiConfig._();

  static const String _baseUrlOverride = String.fromEnvironment('API_BASE_URL');

  static String get baseUrl {
    if (_baseUrlOverride.isNotEmpty) return _baseUrlOverride;

    return switch (defaultTargetPlatform) {
      TargetPlatform.android => 'http://10.0.2.2:8080',
      _ => 'http://localhost:8080',
    };
  }

  static const Duration timeout = Duration(seconds: 15);
  static const String healthPath = '/health';
}
