import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';

final String _secret =
    Platform.environment['JWT_SECRET'] ?? 'monolito-beats-dev-secret';
final Duration _tokenTtl = Duration(
  hours: _positiveIntEnvironment('JWT_TTL_HOURS', 12),
);
const String _version = '1.1.0';

Future<void> main() async {
  final port = _validPort();
  final server = await HttpServer.bind(InternetAddress.anyIPv4, port);
  final usersFile = _resolveUsersFile();

  stdout.writeln('MONOLITO BEATS API v$_version');
  stdout.writeln('Escuchando en http://localhost:$port');
  stdout.writeln('Usuarios: ${usersFile.path}');
  if (!Platform.environment.containsKey('JWT_SECRET')) {
    stdout.writeln(
      'Aviso: usando JWT_SECRET de desarrollo. Define JWT_SECRET en producción.',
    );
  }

  await for (final request in server) {
    await _handle(request, usersFile);
  }
}

int _positiveIntEnvironment(String name, int fallback) {
  final value = int.tryParse(Platform.environment[name] ?? '');
  return value != null && value > 0 ? value : fallback;
}

int _validPort() {
  final value = int.tryParse(Platform.environment['PORT'] ?? '');
  return value != null && value >= 1 && value <= 65535 ? value : 8080;
}

File _resolveUsersFile() {
  final env = Platform.environment['USERS_FILE'];
  if (env != null && env.isNotEmpty) return File(env);
  return File.fromUri(Platform.script.resolve('../data/users.json'));
}

Future<void> _handle(HttpRequest request, File usersFile) async {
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
        await _login(request, response, usersFile);
      case 'GET /me':
        await _me(request, response);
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

Future<void> _login(
  HttpRequest request,
  HttpResponse response,
  File usersFile,
) async {
  final payload = await _readJsonBody(request, response);
  if (payload == null) return;

  final email = (payload['email'] ?? '').toString().trim().toLowerCase();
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

  final user = await _findUser(usersFile, email);
  if (user == null || !_verifyPassword(password, user)) {
    await _json(response, HttpStatus.unauthorized, {
      'message': 'Correo o contraseña incorrectos.',
    });
    return;
  }

  final now = DateTime.now().toUtc();
  final claims = <String, dynamic>{
    'sub': user['email'],
    'email': user['email'],
    'name': user['name'],
    'role': user['role'],
    'roles': user['roles'] ?? [user['role']],
    'permissions': user['permissions'] ?? <String>[],
    'iss': 'monolito-beats-dev',
    'iat': now.millisecondsSinceEpoch ~/ 1000,
    'exp': now.add(_tokenTtl).millisecondsSinceEpoch ~/ 1000,
  };
  final token = _signJwt(claims);

  await _json(response, HttpStatus.ok, {
    'token': token,
    'token_type': 'Bearer',
    'expires_in': _tokenTtl.inSeconds,
    'user': {
      'email': user['email'],
      'name': user['name'],
      'role': user['role'],
      'roles': claims['roles'],
      'permissions': claims['permissions'],
    },
  });
}

Future<void> _me(HttpRequest request, HttpResponse response) async {
  final claims = _authenticate(request);
  if (claims == null) {
    await _json(response, HttpStatus.unauthorized, {
      'message': 'Token ausente, inválido o expirado.',
    });
    return;
  }

  final permissions = _stringList(claims['permissions']);
  if (!permissions.contains('studio.play')) {
    await _json(response, HttpStatus.forbidden, {
      'message': 'No tienes permiso para acceder a este recurso.',
    });
    return;
  }

  await _json(response, HttpStatus.ok, {
    'email': claims['email'],
    'name': claims['name'],
    'role': claims['role'],
    'roles': _stringList(claims['roles']),
    'permissions': permissions,
  });
}

Map<String, dynamic>? _authenticate(HttpRequest request) {
  final auth = request.headers.value(HttpHeaders.authorizationHeader);
  if (auth == null || !auth.startsWith('Bearer ')) return null;
  final token = auth.substring(7).trim();
  return _verifyJwt(token);
}

Map<String, dynamic>? _verifyJwt(String token) {
  final parts = token.split('.');
  if (parts.length != 3) return null;
  final unsigned = '${parts[0]}.${parts[1]}';
  final expected = _encodeBytes(
    Hmac(sha256, utf8.encode(_secret)).convert(utf8.encode(unsigned)).bytes,
  );
  if (!_constantTimeEquals(expected, parts[2])) return null;

  try {
    final payload = jsonDecode(
      utf8.decode(base64Url.decode(base64Url.normalize(parts[1]))),
    );
    if (payload is! Map<String, dynamic>) return null;
    final exp = payload['exp'];
    if (exp is! int) return null;
    final now = DateTime.now().toUtc().millisecondsSinceEpoch ~/ 1000;
    if (now >= exp) return null;
    return payload;
  } catch (_) {
    return null;
  }
}

bool _constantTimeEquals(String a, String b) {
  if (a.length != b.length) return false;
  var result = 0;
  for (var i = 0; i < a.length; i++) {
    result |= a.codeUnitAt(i) ^ b.codeUnitAt(i);
  }
  return result == 0;
}

Future<Map<String, dynamic>?> _readJsonBody(
  HttpRequest request,
  HttpResponse response,
) async {
  final raw = await utf8.decoder.bind(request).join();
  try {
    final decoded = jsonDecode(raw.isEmpty ? '{}' : raw);
    if (decoded is Map<String, dynamic>) return decoded;
  } on FormatException {
    await _json(response, HttpStatus.badRequest, {
      'message': 'El cuerpo debe ser un JSON válido.',
    });
    return null;
  }
  await _json(response, HttpStatus.badRequest, {
    'message': 'El cuerpo debe ser un objeto JSON.',
  });
  return null;
}

Future<Map<String, dynamic>?> _findUser(File usersFile, String email) async {
  if (!await usersFile.exists()) return null;
  try {
    final decoded = jsonDecode(await usersFile.readAsString());
    if (decoded is! Map<String, dynamic>) return null;
    final users = decoded['users'];
    if (users is! List) return null;
    for (final user in users) {
      if (user is Map<String, dynamic>) {
        final userEmail = (user['email'] ?? '').toString().trim().toLowerCase();
        if (userEmail == email) return user;
      }
    }
  } catch (_) {}
  return null;
}

bool _verifyPassword(String password, Map<String, dynamic> user) {
  final salt = (user['salt'] ?? '').toString();
  final expected = (user['passwordHash'] ?? '').toString();
  if (salt.isEmpty || expected.isEmpty) return false;
  final actual = sha256.convert(utf8.encode('$salt:$password')).toString();
  return _constantTimeEquals(actual, expected);
}

List<String> _stringList(Object? value) {
  if (value is! List) return const <String>[];
  return [
    for (final item in value)
      if (item is String) item,
  ];
}

String _signJwt(Map<String, dynamic> claims) {
  final header = _encode({'alg': 'HS256', 'typ': 'JWT'});
  final payload = _encode(claims);
  final signature = Hmac(
    sha256,
    utf8.encode(_secret),
  ).convert(utf8.encode('$header.$payload'));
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
