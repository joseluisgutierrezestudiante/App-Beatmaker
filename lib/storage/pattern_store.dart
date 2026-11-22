import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

class PatternStore {
  static const String _key = 'beatmaker.pattern.v1';

  Future<Map<String, dynamic>?> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_key);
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
