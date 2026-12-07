import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../config/api_config.dart';
import '../services/http_support.dart';
import 'token_storage.dart';

class ApiException implements Exception {
  const ApiException(this.message, {this.statusCode});

  final String message;
  final int? statusCode;

  @override
  String toString() => message;
}

class UnauthorizedException extends ApiException {
  const UnauthorizedException()
    : super('Tu sesión ha expirado. Vuelve a entrar.');
}

class ApiClient {
  ApiClient({
    required String baseUrl,
    required this.client,
    required this.tokenStorage,
    required this.onUnauthorized,
    this.timeout = ApiConfig.timeout,
  }) : baseUrl = normalizeBaseUrl(baseUrl);

  final String baseUrl;
  final http.Client client;
  final TokenStorage tokenStorage;
  final void Function() onUnauthorized;
  final Duration timeout;

  Future<http.Response> get(String path, {bool authenticated = true}) =>
      _send('GET', path, authenticated: authenticated);

  Future<http.Response> post(
    String path, {
    Object? body,
    bool authenticated = true,
  }) => _send('POST', path, body: body, authenticated: authenticated);

  static Map<String, dynamic> decodeBody(http.Response response) {
    try {
      final decoded = jsonDecode(response.body);
      if (decoded is Map<String, dynamic>) return decoded;
    } on FormatException {
      throw const ApiException('El servidor devolvió un JSON no válido.');
    }
    throw const ApiException('El servidor devolvió una respuesta inesperada.');
  }

  Future<http.Response> _send(
    String method,
    String path, {
    Object? body,
    required bool authenticated,
  }) async {
    final token = authenticated ? await tokenStorage.readToken() : null;
    final normalizedPath = normalizeHttpPath(path);
    final uri = Uri.parse('$baseUrl$normalizedPath');
    final headers = <String, String>{
      'Accept': 'application/json',
      if (body != null) 'Content-Type': 'application/json',
      if (token != null && token.isNotEmpty) 'Authorization': 'Bearer $token',
    };

    final http.Response response;
    try {
      final pending = switch (method) {
        'GET' => client.get(uri, headers: headers),
        'POST' => client.post(
          uri,
          headers: headers,
          body: body == null ? null : jsonEncode(body),
        ),
        _ => throw const ApiException('Método HTTP no soportado.'),
      };
      response = await pending.timeout(timeout);
    } on TimeoutException catch (error) {
      _logNetworkFailure(method, uri, error);
      throw const ApiException(
        'La conexión tardó demasiado. Inténtalo de nuevo.',
      );
    } on ApiException {
      rethrow;
    } catch (error) {
      _logNetworkFailure(method, uri, error);
      throw const ApiException('No se pudo conectar con el servidor.');
    }

    if (response.statusCode < 200 || response.statusCode >= 300) {
      _logHttpFailure(method, uri, response);
    }

    if (response.statusCode == 401) {
      if (authenticated) {
        onUnauthorized();
        throw const UnauthorizedException();
      }
      throw ApiException(
        _messageFrom(response.body) ?? 'Correo o contraseña incorrectos.',
        statusCode: 401,
      );
    }
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw ApiException(
        'El servidor respondió con el código ${response.statusCode}.',
        statusCode: response.statusCode,
      );
    }
    return response;
  }

  static String? _messageFrom(String body) => httpErrorMessage(body);

  void _logNetworkFailure(String method, Uri uri, Object error) {
    if (!kDebugMode) return;
    final webHint = kIsWeb && error is http.ClientException
        ? ' Comprueba CORS si la app se ejecuta en navegador.'
        : '';
    debugPrint(
      '[HTTP] $method ${_diagnosticUri(uri)} falló: '
      '${error.runtimeType}: $error.$webHint',
    );
  }

  void _logHttpFailure(String method, Uri uri, http.Response response) {
    if (!kDebugMode) return;
    final message = _messageFrom(response.body);
    debugPrint(
      '[HTTP] $method ${_diagnosticUri(uri)} respondió '
      '${response.statusCode}${message == null ? '' : ': $message'}',
    );
  }

  /// Quita la query del diagnóstico porque puede contener datos sensibles.
  static Uri _diagnosticUri(Uri uri) => Uri(
    scheme: uri.scheme,
    host: uri.host,
    port: uri.port,
    path: uri.path,
  );
}
