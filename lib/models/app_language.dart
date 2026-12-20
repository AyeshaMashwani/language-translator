/// The two languages supported by the app.
class AppLanguage {
  const AppLanguage({
    required this.name,
    required this.code,
    required this.sttLocale,
    required this.ttsLocale,
  });

  final String name;
  final String code;

  /// Locale used by speech recognition (e.g. en_US).
  final String sttLocale;

  /// Locale used by text-to-speech (e.g. en-US).
  final String ttsLocale;

  static const AppLanguage english = AppLanguage(
    name: 'English',
    code: 'en',
    sttLocale: 'en_US',
    ttsLocale: 'en-US',
  );

  static const AppLanguage italian = AppLanguage(
    name: 'Italian',
    code: 'it',
    sttLocale: 'it_IT',
    ttsLocale: 'it-IT',
  );

  static const List<AppLanguage> all = [english, italian];

  static AppLanguage? fromCode(String? code) {
    if (code == null) return null;
    for (final language in all) {
      if (language.code == code.toLowerCase()) return language;
    }
    return null;
  }

  /// The opposite language of the pair.
  AppLanguage get other => code == english.code ? italian : english;

  /// Two letter badge, e.g. EN / IT.
  String get badge => name.substring(0, 2).toUpperCase();
}
