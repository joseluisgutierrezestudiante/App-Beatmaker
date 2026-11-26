import 'dart:convert';

import 'package:http/http.dart' as http;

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
  }) : baseUrl = baseUrl.replaceAll(RegExp(r'/+$'), '');

  final String baseUrl;
  final http.Client client;
  final TokenStorage tokenStorage;
  final void Function() onUnauthorized;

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
    final normalizedPath = path.startsWith('/') ? path : '/$path';
    final uri = Uri.parse('$baseUrl$normalizedPath');
    final headers = <String, String>{
      'Accept': 'application/json',
      if (body != null) 'Content-Type': 'application/json',
      if (token != null && token.isNotEmpty) 'Authorization': 'Bearer $token',
    };

    final http.Response response;
    try {
      response = switch (method) {
        'GET' => await client.get(uri, headers: headers),
        'POST' => await client.post(
          uri,
          headers: headers,
          body: body == null ? null : jsonEncode(body),
        ),
        _ => throw const ApiException('Método HTTP no soportado.'),
      };
    } on ApiException {
      rethrow;
    } catch (_) {
      throw const ApiException('No se pudo conectar con el servidor.');
    }

    if (response.statusCode == 401) {
      onUnauthorized();
      throw const UnauthorizedException();
    }
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw ApiException(
        'El servidor respondió con el código ${response.statusCode}.',
        statusCode: response.statusCode,
      );
    }
    return response;
  }
}
