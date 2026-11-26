import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

class CacheKeys {
  static const String serverStatus = 'server-status';
}

class CacheStore {
  CacheStore({this.prefix = 'beatmaker.cache.'});

  static const Duration defaultTtl = Duration(minutes: 10);

  final String prefix;

  Future<Map<String, dynamic>?> read(String key) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString('$prefix$key');
      if (raw == null) return null;

      final envelope = jsonDecode(raw);
      if (envelope is! Map<String, dynamic>) return null;

      final expiresAt = envelope['expiresAt'];
      if (expiresAt is! int ||
          DateTime.now().millisecondsSinceEpoch >= expiresAt) {
        await prefs.remove('$prefix$key');
        return null;
      }

      final value = envelope['value'];
      return value is Map<String, dynamic> ? value : null;
    } catch (_) {
      return null;
    }
  }

  Future<void> write(
    String key,
    Map<String, dynamic> value, {
    Duration ttl = defaultTtl,
  }) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final expiresAt = DateTime.now().add(ttl).millisecondsSinceEpoch;
      await prefs.setString(
        '$prefix$key',
        jsonEncode({'expiresAt': expiresAt, 'value': value}),
      );
    } catch (_) {
      return;
    }
  }

  Future<void> clear(String key) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove('$prefix$key');
    } catch (_) {
      return;
    }
  }
}
