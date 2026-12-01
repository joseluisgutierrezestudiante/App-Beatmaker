import 'package:shared_preferences/shared_preferences.dart';

class BiometricPreferenceStore {
  static const String _key = 'beatmaker.biometric.enabled.v1';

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
      // Sin almacenamiento la preferencia solo dura la sesión actual.
    }
  }

  Future<void> clear() => setEnabled(false);
}
