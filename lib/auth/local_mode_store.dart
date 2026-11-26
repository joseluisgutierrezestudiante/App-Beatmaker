import 'package:shared_preferences/shared_preferences.dart';

class LocalModeStore {
  static const String _key = 'beatmaker.local-mode.v1';

  Future<bool> isEnabled() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getBool(_key) ?? false;
    } catch (_) {
      return false;
    }
  }

  Future<void> setEnabled(bool value) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (value) {
        await prefs.setBool(_key, true);
      } else {
        await prefs.remove(_key);
      }
    } catch (_) {
      // Si el almacenamiento no está disponible, el modo local dura la sesión.
    }
  }
}
