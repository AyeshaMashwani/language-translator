import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

/// Saves and loads the translation history on the device.
class HistoryStore {
  static const String _key = 'history';

  static Future<List<Map<String, dynamic>>> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_key);
      if (raw == null) return [];
      final decoded = jsonDecode(raw);
      if (decoded is! List) return [];
      return decoded
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e))
          .toList();
    } catch (_) {
      // Ignore if plugin not ready (e.g., web/hot restart).
      return [];
    }
  }

  static Future<void> save(List<Map<String, dynamic>> items) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_key, jsonEncode(items));
    } catch (_) {
      // Saving history is best effort.
    }
  }
}
