import 'package:flutter/material.dart';
import 'package:translator/translator.dart';

import '../models/app_language.dart';
import '../services/dictionary_service.dart';
import '../theme/glass_style.dart';

/// Bottom sheet that shows the dictionary meaning of a word.
class WordMeaningSheet extends StatefulWidget {
  const WordMeaningSheet({
    super.key,
    required this.initialWord,
    required this.language,
    required this.targetLanguage,
    required this.translator,
  });

  final String initialWord;
  final AppLanguage language;
  final AppLanguage targetLanguage;
  final GoogleTranslator translator;

  @override
  State<WordMeaningSheet> createState() => _WordMeaningSheetState();
}

class _WordMeaningSheetState extends State<WordMeaningSheet> {
  final TextEditingController _controller = TextEditingController();
  bool _loading = false;
  bool _searched = false;
  String? _error;
  DictionaryEntry? _entry;
  String? _translation;
  String _searchedWord = '';
  int _searchId = 0;

  @override
  void initState() {
    super.initState();
    _controller.text = widget.initialWord;
    if (widget.initialWord.isNotEmpty) _search();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _search() async {
    final String word = _controller.text.trim();
    if (word.isEmpty) return;
    final int id = ++_searchId;
    setState(() {
      _loading = true;
      _searched = true;
      _error = null;
      _entry = null;
      _translation = null;
      _searchedWord = word;
    });
    try {
      final entry = await DictionaryService.lookup(word, widget.language.code);
      String? translated;
      try {
        final result = await widget.translator.translate(
          word,
          from: widget.language.code,
          to: widget.targetLanguage.code,
        );
        translated = result.text;
      } catch (_) {
        // The translation of the word is optional.
      }
      if (!mounted || id != _searchId) return;
      setState(() {
        _entry = entry;
        _translation = translated;
        _loading = false;
      });
    } catch (_) {
      if (!mounted || id != _searchId) return;
      setState(() {
        _error = 'Could not load the meaning. Please check your internet.';
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.75,
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Word meaning (${widget.language.name})',
              style: Theme.of(
                context,
              ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _controller,
              textInputAction: TextInputAction.search,
              onSubmitted: (_) => _search(),
              decoration: InputDecoration(
                hintText: 'Type a word',
                suffixIcon: IconButton(
                  tooltip: 'Search',
                  icon: const Icon(Icons.search_rounded),
                  onPressed: _search,
                ),
              ),
            ),
            const SizedBox(height: 12),
            Flexible(child: SingleChildScrollView(child: _result())),
          ],
        ),
      ),
    );
  }

  Widget _result() {
    if (_loading) {
      return const Padding(
        padding: EdgeInsets.all(24),
        child: Center(child: CircularProgressIndicator()),
      );
    }
    if (_error != null) {
      return Text(_error!, style: const TextStyle(color: Color(0xFFB85C50)));
    }
    if (!_searched) {
      return Text(
        'Select a word in the input box, or type one above.',
        style: TextStyle(color: GlassStyle.muted(context)),
      );
    }
    final theme = Theme.of(context);
    final entry = _entry;
    if (entry == null) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            _searchedWord,
            style: theme.textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          if (_translation != null) ...[
            const SizedBox(height: 6),
            Text(
              '${widget.targetLanguage.name}: $_translation',
              style: theme.textTheme.titleMedium?.copyWith(
                color: theme.colorScheme.primary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
          const SizedBox(height: 10),
          Text(
            'No dictionary definition found for this word.',
            style: TextStyle(color: GlassStyle.muted(context)),
          ),
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          entry.word,
          style: theme.textTheme.headlineSmall?.copyWith(
            fontWeight: FontWeight.bold,
          ),
        ),
        if (entry.phonetic != null)
          Text(
            entry.phonetic!,
            style: TextStyle(color: GlassStyle.muted(context)),
          ),
        if (_translation != null) ...[
          const SizedBox(height: 6),
          Text(
            '${widget.targetLanguage.name}: $_translation',
            style: theme.textTheme.titleMedium?.copyWith(
              color: theme.colorScheme.primary,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
        for (final meaning in entry.meanings) ...[
          const SizedBox(height: 14),
          if (meaning.partOfSpeech.isNotEmpty)
            Text(
              meaning.partOfSpeech,
              style: const TextStyle(
                fontStyle: FontStyle.italic,
                fontWeight: FontWeight.w600,
              ),
            ),
          for (final def in meaning.definitions.take(3)) ...[
            const SizedBox(height: 6),
            Text('• ${def.definition}'),
            if (def.example != null)
              Padding(
                padding: const EdgeInsets.only(left: 12, top: 2),
                child: Text(
                  '"${def.example}"',
                  style: TextStyle(
                    fontStyle: FontStyle.italic,
                    color: GlassStyle.muted(context),
                  ),
                ),
              ),
          ],
        ],
        if (entry.source != null) ...[
          const SizedBox(height: 14),
          Text(
            'Source: ${entry.source}',
            style: TextStyle(fontSize: 12, color: GlassStyle.faint(context)),
          ),
        ],
      ],
    );
  }
}