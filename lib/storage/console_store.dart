import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

/// Ajustes de la consola (mezcla, modos y recortes) en SharedPreferences.
/// El proyecto completo se guarda además en SQLite con [ProjectStore].
class ConsoleStore {
  const ConsoleStore({this.namespace});

  static const String key = 'beatmaker.console.v1';

  final String? namespace;

  String get _namespacedKey =>
      namespace == null || namespace!.isEmpty ? key : '$key.$namespace';

  Future<Map<String, dynamic>?> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_namespacedKey);
      if (raw == null) return null;
      final decoded = jsonDecode(raw);
      if (decoded is! Map) return null;
      return Map<String, dynamic>.from(decoded);
    } catch (_) {
      return null;
    }
  }

  Future<void> save(Map<String, dynamic> payload) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_namespacedKey, jsonEncode(payload));
    } catch (_) {
      // Sin almacenamiento la mezcla solo permanece en RAM.
    }
  }
}
