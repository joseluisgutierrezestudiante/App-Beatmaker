import 'package:beatmaker/auth/api_client.dart';
import 'package:beatmaker/auth/token_storage.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'fake_secure_storage.dart';

ApiClient buildClient(
  http.Client httpClient, {
  void Function()? onUnauthorized,
}) {
  return ApiClient(
    baseUrl: 'http://localhost:8080/',
    client: httpClient,
    tokenStorage: TokenStorage(storage: FakeSecureStorage()),
    onUnauthorized: onUnauthorized ?? () {},
    timeout: const Duration(milliseconds: 50),
  );
}

void main() {
  const tokenKey = 'beatmaker.auth.token.v1';
  const validToken = 'abc.def.ghi';
  const wrongToken = 'wrong.token.value';

  group('ApiClient', () {
    late FakeSecureStorage storage;
    late TokenStorage tokenStorage;
    late ApiClient client;
    Map<String, String>? lastHeaders;
    final unauthCalls = <int>[];

    setUp(() {
      storage = FakeSecureStorage();
      tokenStorage = TokenStorage(storage: storage);
      lastHeaders = null;
      unauthCalls.clear();
      client = ApiClient(
        baseUrl: 'http://localhost:8080',
        client: MockClient((request) async {
          lastHeaders = request.headers;
          if (request.url.path == '/login') {
            return http.Response('{"token":"$validToken"}', 200);
          }
          if (request.url.path == '/protected') {
            if (request.headers['authorization'] == 'Bearer $validToken') {
              return http.Response('{"ok":true}', 200);
            }
            return http.Response('{}', 401);
          }
          return http.Response('{}', 200);
        }),
        tokenStorage: tokenStorage,
        onUnauthorized: () {
          unauthCalls.add(1);
          tokenStorage.clearToken();
        },
      );
    });

    test('POST /login no envía Authorization', () async {
      await client.post(
        '/login',
        body: {'email': 'a@b.com', 'password': 'x'},
        authenticated: false,
      );
      expect(lastHeaders?['authorization'], isNull);
    });

    test('GET protegido envía Bearer y devuelve 200', () async {
      await storage.write(key: tokenKey, value: validToken);
      final response = await client.get('/protected', authenticated: true);
      expect(response.statusCode, 200);
      expect(lastHeaders?['authorization'], 'Bearer $validToken');
    });

    test('401 dispara onUnauthorized, lanza UnauthorizedException y borra el token', () async {
      await storage.write(key: tokenKey, value: wrongToken);
      try {
        await client.get('/protected', authenticated: true);
        fail('Debería haber lanzado UnauthorizedException');
      } on UnauthorizedException {
        expect(unauthCalls, hasLength(1));
      }
      expect(unauthCalls, hasLength(1));
      expect(await storage.read(key: tokenKey), isNull);
    });
  });

  group('ApiClient diagnóstico HTTP', () {
    late List<String> logs;
    late DebugPrintCallback previousDebugPrint;

    setUp(() {
      logs = <String>[];
      previousDebugPrint = debugPrint;
      debugPrint = (String? message, {int? wrapWidth}) {
        if (message != null) logs.add(message);
      };
    });

    tearDown(() {
      debugPrint = previousDebugPrint;
    });

    test('una respuesta correcta no deja rastro', () async {
      final client = buildClient(
        MockClient((_) async => http.Response('{"ok":true}', 200)),
      );

      await client.get('/protected');

      expect(logs, isEmpty);
    });

    test('un error del servidor registra código y mensaje', () async {
      final client = buildClient(
        MockClient(
          (_) async => http.Response('{"message":"Datos inválidos"}', 400),
        ),
      );

      await expectLater(
        client.post('/login', body: {'email': 'a@b.com'}, authenticated: false),
        throwsA(isA<ApiException>()),
      );

      expect(logs, [
        '[HTTP] POST http://localhost:8080/login respondió 400: '
            'Datos inválidos',
      ]);
    });

    test('un 401 se registra antes de cerrar la sesión', () async {
      var notified = false;
      final client = buildClient(
        MockClient(
          (_) async => http.Response('{"message":"Token caducado"}', 401),
        ),
        onUnauthorized: () => notified = true,
      );

      await expectLater(
        client.get('/protected'),
        throwsA(isA<UnauthorizedException>()),
      );

      expect(notified, isTrue);
      expect(logs, [
        '[HTTP] GET http://localhost:8080/protected respondió 401: '
            'Token caducado',
      ]);
    });

    test('un fallo de red registra el tipo de error', () async {
      final client = buildClient(
        MockClient((_) async {
          throw http.ClientException(
            'Fallo de conexión',
            Uri.parse('http://localhost:8080/login'),
          );
        }),
      );

      await expectLater(
        client.post(
          '/login',
          body: {'password': 'secreto'},
          authenticated: false,
        ),
        throwsA(isA<ApiException>()),
      );

      expect(logs, hasLength(1));
      expect(
        logs.single,
        startsWith('[HTTP] POST http://localhost:8080/login falló: '),
      );
      expect(logs.single, contains('ClientException: Fallo de conexión'));
      expect(logs.single, isNot(contains('CORS')));
      expect(logs.single, isNot(contains('secreto')));
    });

    test('un timeout registra el tipo de error', () async {
      final client = buildClient(
        MockClient((_) async {
          await Future<void>.delayed(const Duration(milliseconds: 200));
          return http.Response('{"ok":true}', 200);
        }),
      );

      await expectLater(
        client.get('/health', authenticated: false),
        throwsA(isA<ApiException>()),
      );

      expect(
        logs.single,
        startsWith(
          '[HTTP] GET http://localhost:8080/health falló: TimeoutException: ',
        ),
      );
    });

    test('oculta la query en el diagnóstico', () async {
      final client = buildClient(
        MockClient((_) async => http.Response('{}', 404)),
      );

      await expectLater(
        client.get('/items?page=2', authenticated: false),
        throwsA(isA<ApiException>()),
      );

      expect(logs, ['[HTTP] GET http://localhost:8080/items respondió 404']);
    });
  });
}
