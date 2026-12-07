import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import 'api_exceptions.dart';
import 'http_support.dart';

typedef TokenReader = Future<String?> Function();

class ApiService {
  ApiService({
    required String baseUrl,
    required this.client,
    this.timeout = const Duration(seconds: 15),
    this.tokenReader,
    this.onUnauthorized,
  }) : baseUrl = normalizeBaseUrl(baseUrl);

  final String baseUrl;
  final http.Client client;
  final Duration timeout;
  final TokenReader? tokenReader;
  final void Function()? onUnauthorized;

  Future<Object?> get(
    String path, {
    Map<String, String>? query,
    bool authenticated = true,
  }) {
    return request('GET', path, query: query, authenticated: authenticated);
  }

  Future<Object?> post(String path, {Object? body, bool authenticated = true}) {
    return request('POST', path, body: body, authenticated: authenticated);
  }

  Future<Object?> put(String path, {Object? body, bool authenticated = true}) {
    return request('PUT', path, body: body, authenticated: authenticated);
  }

  Future<Object?> patch(
    String path, {
    Object? body,
    bool authenticated = true,
  }) {
    return request('PATCH', path, body: body, authenticated: authenticated);
  }

  Future<Object?> delete(
    String path, {
    Map<String, String>? query,
    Object? body,
    bool authenticated = true,
  }) {
    return request(
      'DELETE',
      path,
      query: query,
      body: body,
      authenticated: authenticated,
    );
  }

  Future<Object?> request(
    String method,
    String path, {
    Map<String, String>? query,
    Object? body,
    bool authenticated = true,
  }) async {
    final headers = <String, String>{
      'Content-Type': 'application/json',
      'Accept': 'application/json',
    };

    if (authenticated) {
      final token = await tokenReader?.call();
      if (token != null && token.isNotEmpty) {
        headers['Authorization'] = 'Bearer $token';
      }
    }

    final normalizedPath = normalizeHttpPath(path);
    final uri = Uri.parse('$baseUrl$normalizedPath')
        .replace(queryParameters: query);
    final encodedBody = body == null ? null : jsonEncode(body);

    late final http.Response response;
    try {
      final pending = switch (method) {
        'GET' => client.get(uri, headers: headers),
        'POST' => client.post(uri, headers: headers, body: encodedBody),
        'PUT' => client.put(uri, headers: headers, body: encodedBody),
        'PATCH' => client.patch(uri, headers: headers, body: encodedBody),
        'DELETE' => client.delete(uri, headers: headers, body: encodedBody),
        _ => throw RestException('Método HTTP no soportado: $method.'),
      };
      response = await pending.timeout(timeout);
    } on TimeoutException catch (error) {
      _logNetworkFailure(method, uri, error);
      throw const NetworkException(
        'La conexión tardó demasiado. Inténtalo de nuevo.',
        isTimeout: true,
      );
    } on RestException {
      rethrow;
    } catch (error) {
      _logNetworkFailure(method, uri, error);
      throw const NetworkException('No se pudo conectar con el servidor.');
    }

    if (response.statusCode < 200 || response.statusCode >= 300) {
      _logHttpFailure(method, uri, response);
    }
    _validateResponse(response);

    if (response.body.isEmpty) {
      return <String, dynamic>{};
    }

    try {
      return jsonDecode(response.body);
    } on FormatException {
      throw const RestException(
        'El servidor devolvió una respuesta no válida.',
      );
    }
  }

  void _validateResponse(http.Response response) {
    final status = response.statusCode;
    if (status == 200 || status == 201) {
      return;
    }

    final message = _messageFrom(response.body, status);
    if (status == 400) {
      throw BadRequestException(message);
    }
    if (status == 401) {
      onUnauthorized?.call();
      throw const UnauthorizedRestException();
    }
    if (status == 404) {
      throw NotFoundException(message);
    }
    if (status >= 500) {
      throw ServerException(message, statusCode: status);
    }
    throw RestException(message, statusCode: status);
  }

  static String _messageFrom(String body, int status) {
    final message = httpErrorMessage(
      body,
      keys: const <String>['message', 'error'],
      allowPlainString: true,
    );
    return message ?? 'El servidor devolvió un error ($status).';
  }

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
    final message = _messageFrom(response.body, response.statusCode);
    debugPrint(
      '[HTTP] $method ${_diagnosticUri(uri)} respondió '
      '${response.statusCode}: $message',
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
