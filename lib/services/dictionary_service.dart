import 'dart:convert';

import 'package:http/http.dart' as http;

class DictionaryDefinition {
  const DictionaryDefinition({required this.definition, this.example});

  final String definition;
  final String? example;
}

class DictionaryMeaning {
  const DictionaryMeaning({
    required this.partOfSpeech,
    required this.definitions,
  });

  final String partOfSpeech;
  final List<DictionaryDefinition> definitions;
}

class DictionaryEntry {
  const DictionaryEntry({
    required this.word,
    required this.meanings,
    this.phonetic,
    this.source,
  });

  final String word;
  final String? phonetic;
  final List<DictionaryMeaning> meanings;

  /// Where the meaning came from (shown at the bottom of the sheet).
  final String? source;
}

/// Free dictionary lookup, no API key needed.
/// 1. api.dictionaryapi.dev  (good for common English words)
/// 2. Wiktionary             (many languages, also word forms like "vuoi")
class DictionaryService {
  /// Returns null when the word is not found anywhere.
  /// Throws only when every source failed (e.g. no internet).
  static Future<DictionaryEntry?> lookup(String word, String langCode) async {
    bool anySourceWorked = false;
    Object? lastError;

    try {
      final entry = await _dictionaryApi(word, langCode);
      anySourceWorked = true;
      if (entry != null) return entry;
    } catch (e) {
      lastError = e;
    }

    try {
      final entry = await _wiktionary(word, langCode);
      anySourceWorked = true;
      if (entry != null) return entry;
    } catch (e) {
      lastError = e;
    }

    if (!anySourceWorked && lastError != null) throw lastError;
    return null;
  }

  // ------------------------------------------------------ dictionaryapi.dev

  static Future<DictionaryEntry?> _dictionaryApi(
    String word,
    String langCode,
  ) async {
    final uri = Uri.parse(
      'https://api.dictionaryapi.dev/api/v2/entries/$langCode/'
      '${Uri.encodeComponent(word)}',
    );
    final response = await http.get(uri).timeout(const Duration(seconds: 10));
    if (response.statusCode == 404) return null;
    if (response.statusCode != 200) {
      throw Exception('Dictionary error ${response.statusCode}');
    }

    final data = jsonDecode(utf8.decode(response.bodyBytes));
    if (data is! List || data.isEmpty || data.first is! Map) return null;
    final first = data.first as Map;

    String? phonetic = first['phonetic']?.toString();
    if (phonetic == null || phonetic.isEmpty) {
      final phonetics = first['phonetics'];
      if (phonetics is List) {
        for (final p in phonetics) {
          if (p is Map && (p['text']?.toString().isNotEmpty ?? false)) {
            phonetic = p['text'].toString();
            break;
          }
        }
      }
    }

    final meanings = <DictionaryMeaning>[];
    final rawMeanings = first['meanings'];
    if (rawMeanings is List) {
      for (final m in rawMeanings) {
        if (m is! Map) continue;
        final definitions = <DictionaryDefinition>[];
        final rawDefs = m['definitions'];
        if (rawDefs is List) {
          for (final d in rawDefs) {
            if (d is! Map) continue;
            final text = d['definition']?.toString() ?? '';
            if (text.isEmpty) continue;
            final example = d['example']?.toString();
            definitions.add(
              DictionaryDefinition(
                definition: text,
                example: (example == null || example.isEmpty) ? null : example,
              ),
            );
          }
        }
        if (definitions.isNotEmpty) {
          meanings.add(
            DictionaryMeaning(
              partOfSpeech: m['partOfSpeech']?.toString() ?? '',
              definitions: definitions,
            ),
          );
        }
      }
    }
    if (meanings.isEmpty) return null;

    return DictionaryEntry(
      word: first['word']?.toString() ?? word,
      phonetic: (phonetic == null || phonetic.isEmpty) ? null : phonetic,
      meanings: meanings,
      source: 'dictionaryapi.dev',
    );
  }

  // -------------------------------------------------------------- Wiktionary

  static Future<DictionaryEntry?> _wiktionary(
    String word,
    String langCode,
  ) async {
    // Wiktionary titles are case sensitive, so try the typed word and lowercase.
    final candidates = <String>{word, word.toLowerCase()};
    for (final candidate in candidates) {
      final uri = Uri.parse(
        'https://en.wiktionary.org/api/rest_v1/page/definition/'
        '${Uri.encodeComponent(candidate)}',
      );
      final response = await http
          .get(
            uri,
            headers: const {
              'Api-User-Agent': 'LanguageTranslatorApp/1.0 (student project)',
            },
          )
          .timeout(const Duration(seconds: 10));
      if (response.statusCode == 404) continue;
      if (response.statusCode != 200) {
        throw Exception('Wiktionary error ${response.statusCode}');
      }

      final data = jsonDecode(utf8.decode(response.bodyBytes));
      if (data is! Map) continue;
      final sections = data[langCode];
      if (sections is! List) continue;

      final meanings = <DictionaryMeaning>[];
      for (final section in sections) {
        if (section is! Map) continue;
        final definitions = <DictionaryDefinition>[];
        final rawDefs = section['definitions'];
        if (rawDefs is List) {
          for (final d in rawDefs) {
            if (d is! Map) continue;
            final text = _stripHtml(d['definition']?.toString() ?? '');
            if (text.isEmpty) continue;
            definitions.add(
              DictionaryDefinition(
                definition: text,
                example: _firstExample(d),
              ),
            );
          }
        }
        if (definitions.isNotEmpty) {
          meanings.add(
            DictionaryMeaning(
              partOfSpeech: section['partOfSpeech']?.toString() ?? '',
              definitions: definitions,
            ),
          );
        }
      }
      if (meanings.isNotEmpty) {
        return DictionaryEntry(
          word: candidate,
          meanings: meanings,
          source: 'Wiktionary',
        );
      }
    }
    return null;
  }

  static String? _firstExample(Map definition) {
    final parsed = definition['parsedExamples'];
    if (parsed is List && parsed.isNotEmpty && parsed.first is Map) {
      final text = _stripHtml((parsed.first as Map)['example']?.toString() ?? '');
      if (text.isNotEmpty) return text;
    }
    final examples = definition['examples'];
    if (examples is List && examples.isNotEmpty) {
      final text = _stripHtml(examples.first.toString());
      if (text.isNotEmpty) return text;
    }
    return null;
  }

  static String _stripHtml(String html) {
    return html
        .replaceAll(RegExp(r'<[^>]*>'), '')
        .replaceAll('&nbsp;', ' ')
        .replaceAll('&lt;', '<')
        .replaceAll('&gt;', '>')
        .replaceAll('&quot;', '"')
        .replaceAll('&#39;', "'")
        .replaceAll('&amp;', '&')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
  }
}