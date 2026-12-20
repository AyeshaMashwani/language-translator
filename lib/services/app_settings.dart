import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// App wide settings (theme + speaker speed), saved on the device.
class AppSettings {
  static const List<double> speedOptions = [0.5, 0.75, 1.0, 1.25, 1.5];

  final ValueNotifier<ThemeMode> themeMode = ValueNotifier(ThemeMode.light);
  final ValueNotifier<double> ttsSpeed = ValueNotifier(1.0);

  static String formatSpeed(double speed) {
    return speed == speed.roundToDouble()
        ? speed.toStringAsFixed(0)
        : speed.toString();
  }

  Future<void> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      themeMode.value = prefs.getString('theme_mode') == 'dark'
          ? ThemeMode.dark
          : ThemeMode.light;
      final speed = prefs.getDouble('tts_speed') ?? 1.0;
      ttsSpeed.value = speed.clamp(0.5, 1.5).toDouble();
    } catch (_) {
      // Keep defaults if storage is not available.
    }
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    themeMode.value = mode;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        'theme_mode',
        mode == ThemeMode.dark ? 'dark' : 'light',
      );
    } catch (_) {}
  }

  Future<void> setTtsSpeed(double speed) async {
    ttsSpeed.value = speed;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setDouble('tts_speed', speed);
    } catch (_) {}
  }
}

final AppSettings appSettings = AppSettings();
