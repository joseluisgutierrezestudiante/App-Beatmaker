import 'package:beatmaker/auth/api_client.dart';
import 'package:beatmaker/auth/auth_controller.dart';
import 'package:beatmaker/auth/auth_service.dart';

import 'fake_secure_storage.dart';

import 'package:beatmaker/auth/token_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'test_tokens.dart';

void main() {
  const tokenKey = 'beatmaker.auth.token.v1';

  Future<({AuthController controller, FakeSecureStorage storage})>
  loggedInController() async {
    final token = makeToken(
      payload: {
        'sub': 'u1',
        'email': 'a@b.com',
        'role': 'producer',
        'exp': futureExp().millisecondsSinceEpoch ~/ 1000,
      },
    );
    final storage = FakeSecureStorage();
    final api = ApiClient(
      baseUrl: 'http://localhost',
      client: MockClient((request) async {
        if (request.url.path == '/login') {
          return http.Response('{"token":"$token"}', 200);
        }
        return http.Response('{}', 200);
      }),
      tokenStorage: TokenStorage(storage: storage),
      onUnauthorized: () {},
    );
    final service = AuthService(
      api: api,
      storage: TokenStorage(storage: storage),
    );
    final controller = AuthController(authService: service);
    await controller.login(email: 'a@b.com', password: 'x');
    return (controller: controller, storage: storage);
  }

  group('AuthController', () {
    test('login válido autentica y guarda el token', () async {
      final result = await loggedInController();
      expect(result.controller.isAuthenticated, true);
      expect(result.controller.user?.subject, 'u1');
      expect(await result.storage.read(key: tokenKey), isNotNull);
    });

    test('logout limpia el token, el usuario y el estado de sesión', () async {
      final result = await loggedInController();
      await result.controller.logout();

      expect(result.controller.isAuthenticated, false);
      expect(result.controller.user, null);
      expect(result.controller.status, AuthStatus.unauthenticated);
      expect(await result.storage.read(key: tokenKey), isNull);
    });

    test('expireSession cierra la sesión', () async {
      final result = await loggedInController();
      result.controller.expireSession();
      await Future<void>.delayed(Duration.zero);

      expect(result.controller.isAuthenticated, false);
      expect(await result.storage.read(key: tokenKey), isNull);
    });
  });
}
