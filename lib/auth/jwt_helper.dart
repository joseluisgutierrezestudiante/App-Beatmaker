import 'package:jwt_decode/jwt_decode.dart';

import 'models/auth_user.dart';

class JwtHelper {
  JwtHelper._();

  static const Duration _clockSkew = Duration(seconds: 15);

  static Map<String, dynamic> decode(String token) => Jwt.parseJwt(token);

  static DateTime? expiration(String token) {
    try {
      final raw = decode(token)['exp'];
      final seconds = raw is num ? raw.toInt() : int.tryParse('$raw');
      if (seconds == null) return null;
      return DateTime.fromMillisecondsSinceEpoch(seconds * 1000, isUtc: true);
    } catch (_) {
      return null;
    }
  }

  static bool isExpired(String token) {
    final expiresAt = expiration(token);
    if (expiresAt == null) return true;
    return !DateTime.now().toUtc().isBefore(expiresAt.add(_clockSkew));
  }

  static AuthUser? userFrom(String token) {
    final expiresAt = expiration(token);
    if (expiresAt == null || isExpired(token)) return null;

    try {
      return AuthUser.fromClaims(decode(token), expiresAt);
    } catch (_) {
      return null;
    }
  }
}
