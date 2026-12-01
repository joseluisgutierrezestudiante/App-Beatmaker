import '../config/api_config.dart';
import 'api_client.dart';
import 'jwt_helper.dart';
import 'models/auth_user.dart';
import 'token_storage.dart';

class AuthService {
  AuthService({required this.api, required this.storage});

  final ApiClient api;
  final TokenStorage storage;

  Future<AuthUser> login({
    required String email,
    required String password,
  }) async {
    final response = await api.post(
      ApiConfig.loginPath,
      body: <String, dynamic>{'email': email, 'password': password},
      authenticated: false,
    );
    final payload = ApiClient.decodeBody(response);
    final token =
        payload['token'] ?? payload['access_token'] ?? payload['accessToken'];

    if (token is! String || token.isEmpty) {
      throw const ApiException('El servidor no devolvió un token JWT.');
    }

    final user = JwtHelper.userFrom(token);
    if (user == null) {
      await storage.clearToken();
      throw const ApiException('El token recibido no es válido o ya expiró.');
    }

    await storage.saveToken(token);
    return _mergeUserPayload(token, user, payload['user']);
  }

  Future<AuthUser?> restoreSession() async {
    final token = await storage.readToken();
    if (token == null || token.isEmpty) return null;

    final user = JwtHelper.userFrom(token);
    if (user == null) {
      await storage.clearToken();
      return null;
    }
    return user;
  }

  Future<bool> hasStoredToken() async {
    final token = await storage.readToken();
    return token != null && token.isNotEmpty;
  }

  Future<void> logout() => storage.clearToken();

  AuthUser _mergeUserPayload(
    String token,
    AuthUser user,
    Object? rawUser,
  ) {
    if (rawUser is! Map) return user;

    try {
      return AuthUser.fromClaims(
        {...JwtHelper.decode(token), ...Map<String, dynamic>.from(rawUser)},
        user.expiresAt,
      );
    } catch (_) {
      return user;
    }
  }
}
