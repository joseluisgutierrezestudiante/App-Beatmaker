import 'package:beatmaker/auth/api_client.dart';
import 'package:beatmaker/auth/auth_service.dart';

import 'fake_secure_storage.dart';

import 'package:beatmaker/auth/token_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'test_tokens.dart';

void main() {
  const tokenKey = 'beatmaker.auth.token.v1';

  Future<AuthService> serviceWithLogin({
    required FakeSecureStorage storage,
    required String token,
    required bool loginReturns200,
  }) async {
    final api = ApiClient(
      baseUrl: 'http://localhost',
      client: MockClient((request) async {
        if (request.url.path == '/login') {
          if (loginReturns200) {
            return http.Response('{"token":"$token"}', 200);
          }
          return http.Response('{"error":"invalid credentials"}', 401);
        }
        return http.Response('{}', 200);
      }),
      tokenStorage: TokenStorage(storage: storage),
      onUnauthorized: () {},
    );
    return AuthService(
      api: api,
      storage: TokenStorage(storage: storage),
    );
  }

  group('AuthService', () {
    test(
      'login 200 con token válido guarda el token y devuelve el usuario',
      () async {
        final token = makeToken(
          payload: {
            'sub': 'u1',
            'email': 'a@b.com',
            'role': 'producer',
            'permissions': ['beat:export'],
            'exp': futureExp().millisecondsSinceEpoch ~/ 1000,
          },
        );
        final storage = FakeSecureStorage();
        final service = await serviceWithLogin(
          storage: storage,
          token: token,
          loginReturns200: true,
        );
        final user = await service.login(email: 'a@b.com', password: 'x');

        expect(user.subject, 'u1');
        expect(user.email, 'a@b.com');
        expect(user.hasRole('producer'), true);
        expect(user.hasPermission('beat:export'), true);
        expect(await storage.read(key: tokenKey), token);
      },
    );

    test(
      'token ya expirado al hacer login borra el token y lanza ApiException',
      () async {
        final token = makeToken(
          payload: {
            'sub': 'u1',
            'email': 'a@b.com',
            'exp': pastExp().millisecondsSinceEpoch ~/ 1000,
          },
        );
        final storage = FakeSecureStorage();
        final service = await serviceWithLogin(
          storage: storage,
          token: token,
          loginReturns200: true,
        );

        await expectLater(
          service.login(email: 'a@b.com', password: 'x'),
          throwsA(isA<ApiException>()),
        );
        expect(await storage.read(key: tokenKey), isNull);
      },
    );

    test('restoreSession devuelve el usuario si el token es válido', () async {
      final token = makeToken(
        payload: {
          'sub': 'u2',
          'email': 'b@b.com',
          'role': 'listener',
          'exp': futureExp().millisecondsSinceEpoch ~/ 1000,
        },
      );
      final storage = FakeSecureStorage();
      await storage.write(key: tokenKey, value: token);
      final api = ApiClient(
        baseUrl: 'http://localhost',
        client: MockClient((_) async => http.Response('{}', 200)),
        tokenStorage: TokenStorage(storage: storage),
        onUnauthorized: () {},
      );
      final service = AuthService(
        api: api,
        storage: TokenStorage(storage: storage),
      );

      final user = await service.restoreSession();
      expect(user, isNotNull);
      expect(user?.email, 'b@b.com');
    });

    test(
      'restoreSession borra y devuelve null si el token es inválido o expirado',
      () async {
        final token = makeToken(
          payload: {
            'sub': 'u3',
            'exp': pastExp().millisecondsSinceEpoch ~/ 1000,
          },
        );
        final storage = FakeSecureStorage();
        await storage.write(key: tokenKey, value: token);
        final api = ApiClient(
          baseUrl: 'http://localhost',
          client: MockClient((_) async => http.Response('{}', 200)),
          tokenStorage: TokenStorage(storage: storage),
          onUnauthorized: () {},
        );
        final service = AuthService(
          api: api,
          storage: TokenStorage(storage: storage),
        );

        expect(await service.restoreSession(), isNull);
        expect(await storage.read(key: tokenKey), isNull);
      },
    );
  });
}
