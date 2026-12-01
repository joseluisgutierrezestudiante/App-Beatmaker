import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import 'session_namespace.dart';

class PatternStore {
  PatternStore({String? namespace})
    : _namespace = safeSessionNamespace(namespace);

  static const String _legacyKey = 'beatmaker.pattern.v1';

  final String? _namespace;

  String get _key =>
      _namespace == null ? _legacyKey : '$_legacyKey.$_namespace';

  Future<Map<String, dynamic>?> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      var raw = prefs.getString(_key);

      if (raw == null && _namespace != null) {
        raw = prefs.getString(_legacyKey);
        if (raw != null) {
          await prefs.setString(_key, raw);
          await prefs.remove(_legacyKey);
        }
      }

      if (raw == null) return null;

      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) return decoded;
    } catch (_) {
      return null;
    }

    return null;
  }

  Future<void> save(Map<String, dynamic> payload) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_key, jsonEncode(payload));
    } catch (_) {
      // Si el almacenamiento no está disponible solo se pierde la sesión.
    }
  }

  Future<void> clear() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_key);
    } catch (_) {
      // Sin almacenamiento no hay nada que borrar.
    }
  }
}
