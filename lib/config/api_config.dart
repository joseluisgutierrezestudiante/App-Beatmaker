import 'package:flutter/foundation.dart';

class ApiConfig {
  ApiConfig._();

  static const String _baseUrlOverride = String.fromEnvironment('API_BASE_URL');
  static const String _releaseUrlMessage =
      'API_BASE_URL debe ser una URL HTTPS válida en release.';

  static String get baseUrl {
    final value = _resolveBaseUrl();
    if (kReleaseMode && !_isHttps(value)) {
      throw StateError(_releaseUrlMessage);
    }
    return value;
  }

  static String? get releaseConfigurationError {
    if (!kReleaseMode) return null;
    return _isHttps(_resolveBaseUrl()) ? null : _releaseUrlMessage;
  }

  static String _resolveBaseUrl() {
    if (_baseUrlOverride.isNotEmpty) return _baseUrlOverride;

    return switch (defaultTargetPlatform) {
      TargetPlatform.android => 'http://10.0.2.2:8080',
      _ => 'http://localhost:8080',
    };
  }

  static bool _isHttps(String value) {
    final uri = Uri.tryParse(value);
    return uri != null && uri.scheme == 'https' && uri.hasAuthority;
  }

  static const Duration timeout = Duration(seconds: 15);
  static const String healthPath = '/health';
  static const String loginPath = '/login';
}
