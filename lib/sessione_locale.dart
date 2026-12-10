import 'package:shared_preferences/shared_preferences.dart';

/// Utente con cui si è entrati, ricordato su questo dispositivo.
class SessioneLocale {
  static const chiave = 'utente_id';

  static Future<String?> leggi() async {
    final prefs = await SharedPreferences.getInstance();
    final id = prefs.getString(chiave);
    if (id == null || id.isEmpty) return null;
    return id;
  }

  static Future<void> ricordi(String id) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(chiave, id);
  }

  static Future<void> dimentica() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(chiave);
  }
}
