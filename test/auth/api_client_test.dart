import 'package:beatmaker/auth/api_client.dart';
import 'package:beatmaker/auth/token_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'fake_secure_storage.dart';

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
}
