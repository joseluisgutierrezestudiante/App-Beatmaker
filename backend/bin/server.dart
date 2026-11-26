import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';

const String _secret = 'monolito-beats-dev-secret';
const Duration _tokenTtl = Duration(hours: 12);
const String _version = '1.0.0';

Future<void> main() async {
  final port = int.tryParse(Platform.environment['PORT'] ?? '') ?? 8080;
  final server = await HttpServer.bind(InternetAddress.anyIPv4, port);

  stdout.writeln('MONOLITO BEATS API v$_version');
  stdout.writeln('Escuchando en http://localhost:$port');
  stdout.writeln(
    'Login de desarrollo: acepta cualquier correo válido y contraseña no vacía.',
  );

  await for (final request in server) {
    await _handle(request);
  }
}

Future<void> _handle(HttpRequest request) async {
  final response = request.response;
  final route = '${request.method} ${request.uri.path}';
  _applyCors(response);
  stdout.writeln('$route');

  if (request.method == 'OPTIONS') {
    response.statusCode = HttpStatus.noContent;
    await response.close();
    return;
  }

  try {
    switch (route) {
      case 'GET /':
      case 'GET /health':
        await _json(response, HttpStatus.ok, {
          'status': 'ok',
          'version': _version,
          'service': 'monolito-beats-api',
          'timestamp': DateTime.now().toUtc().toIso8601String(),
        });
      case 'POST /login':
        await _login(request, response);
      default:
        await _json(response, HttpStatus.notFound, {
          'message': 'Ruta no encontrada: $route',
        });
    }
  } catch (error, stackTrace) {
    stderr.writeln('Error atendiendo $route: $error');
    stderr.writeln(stackTrace);
    try {
      await _json(response, HttpStatus.internalServerError, {
        'message': 'Error interno del servidor.',
      });
    } catch (_) {}
  }
}

Future<void> _login(HttpRequest request, HttpResponse response) async {
  final raw = await utf8.decoder.bind(request).join();

  Map<String, dynamic>? payload;
  try {
    final decoded = jsonDecode(raw);
    if (decoded is Map<String, dynamic>) payload = decoded;
  } on FormatException {
    payload = null;
  }

  if (payload == null) {
    await _json(response, HttpStatus.badRequest, {
      'message': 'El cuerpo debe ser un JSON válido.',
    });
    return;
  }

  final email = (payload['email'] ?? '').toString().trim();
  final password = (payload['password'] ?? '').toString();

  if (email.isEmpty || password.isEmpty) {
    await _json(response, HttpStatus.badRequest, {
      'message': 'Correo y contraseña son obligatorios.',
    });
    return;
  }

  if (!email.contains('@')) {
    await _json(response, HttpStatus.badRequest, {
      'message': 'El correo no es válido.',
    });
    return;
  }

  final now = DateTime.now().toUtc();
  final token = _signJwt({
    'sub': email,
    'email': email,
    'name': email.split('@').first,
    'role': 'producer',
    'roles': ['producer'],
    'permissions': ['studio.play', 'studio.export', 'studio.record'],
    'iss': 'monolito-beats-dev',
    'iat': now.millisecondsSinceEpoch ~/ 1000,
    'exp': now.add(_tokenTtl).millisecondsSinceEpoch ~/ 1000,
  });

  await _json(response, HttpStatus.ok, {
    'token': token,
    'token_type': 'Bearer',
    'expires_in': _tokenTtl.inSeconds,
    'user': {'email': email, 'role': 'producer'},
  });
}

String _signJwt(Map<String, dynamic> claims) {
  final header = _encode({'alg': 'HS256', 'typ': 'JWT'});
  final payload = _encode(claims);
  final signature = Hmac(sha256, utf8.encode(_secret)).convert(
    utf8.encode('$header.$payload'),
  );
  return '$header.$payload.${_encodeBytes(signature.bytes)}';
}

String _encode(Object? value) => _encodeBytes(utf8.encode(jsonEncode(value)));

String _encodeBytes(List<int> bytes) =>
    base64Url.encode(bytes).replaceAll('=', '');

void _applyCors(HttpResponse response) {
  response.headers.set('Access-Control-Allow-Origin', '*');
  response.headers.set(
    'Access-Control-Allow-Methods',
    'GET, POST, PUT, PATCH, DELETE, OPTIONS',
  );
  response.headers.set(
    'Access-Control-Allow-Headers',
    'Content-Type, Authorization',
  );
}

Future<void> _json(
  HttpResponse response,
  int status,
  Map<String, dynamic> body,
) async {
  response.statusCode = status;
  response.headers.contentType = ContentType.json;
  response.write(jsonEncode(body));
  await response.close();
}
