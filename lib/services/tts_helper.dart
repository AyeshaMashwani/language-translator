import 'package:flutter/foundation.dart';
import 'package:flutter_tts/flutter_tts.dart';

import '../models/app_language.dart';
import 'app_settings.dart';

/// Text-to-speech with the language and speed chosen in the app.
class TtsHelper {
  final FlutterTts _tts = FlutterTts();

  /// Maps our speed (0.5x - 1.5x) to the engine rate.
  /// On Android / iOS the "normal" rate is 0.5, on web it is 1.0.
  static double rateFor(double speed) {
    if (kIsWeb) return speed;
    return (0.5 * speed).clamp(0.1, 1.0).toDouble();
  }

  Future<bool> speak(String text, AppLanguage language) async {
    if (text.trim().isEmpty) return false;
    try {
      await _tts.setLanguage(language.ttsLocale);
      await _tts.setSpeechRate(rateFor(appSettings.ttsSpeed.value));
      await _tts.speak(text);
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<void> stop() async {
    try {
      await _tts.stop();
    } catch (_) {}
  }
}
