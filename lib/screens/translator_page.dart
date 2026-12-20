import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:share_plus/share_plus.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;
import 'package:translator/translator.dart';

import '../models/app_language.dart';
import '../services/app_settings.dart';
import '../services/history_store.dart';
import '../services/ocr_service.dart';
import '../services/text_fixes.dart';
import '../services/tts_helper.dart';
import '../theme/glass_style.dart';
import '../widgets/app_background.dart';
import '../widgets/glass_app_bar.dart';
import '../widgets/glass_box.dart';
import '../widgets/glass_card.dart';
import '../widgets/history_section.dart';
import '../widgets/soft_icon_button.dart';
import '../widgets/word_meaning_sheet.dart';
import 'conversation_page.dart';

class TranslatorPage extends StatefulWidget {
  const TranslatorPage({super.key});

  @override
  State<TranslatorPage> createState() => _TranslatorPageState();
}

class _TranslatorPageState extends State<TranslatorPage> {
  static const int _maxChars = 5000;

  final TextEditingController _inputController = TextEditingController();
  final GoogleTranslator _translator = GoogleTranslator();
  final TtsHelper _tts = TtsHelper();
  final stt.SpeechToText _speech = stt.SpeechToText();
  Timer? _debounce;
  Timer? _historyTimer;
  bool _autoTranslate = true;
  bool _speechReady = false;
  bool _silent = false; // true while text is set from code (no auto-translate)
  int _reqId = 0; // used to ignore outdated translation responses
  String _lastText = '';

  AppLanguage _src = AppLanguage.english;
  AppLanguage _dst = AppLanguage.italian;
  String _result = '';
  String? _error;
  bool _translating = false;
  bool _scanning = false;
  List<Map<String, dynamic>> _history = [];

  @override
  void initState() {
    super.initState();
    _restoreHistory();
    _inputController.addListener(_onInputChanged);
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _historyTimer?.cancel();
    _inputController.dispose();
    _speech.cancel().catchError((_) {});
    _tts.stop();
    super.dispose();
  }

  // ---------------------------------------------------------------- history

  Future<void> _restoreHistory() async {
    final items = await HistoryStore.load();
    if (!mounted) return;
    setState(() => _history = items);
  }

  Future<void> _saveHistory() => HistoryStore.save(_history);

  // Auto-translate: save to history only after the user stops typing.
  void _scheduleHistory(String input, String output) {
    _historyTimer?.cancel();
    _historyTimer = Timer(
      const Duration(seconds: 2),
      () => _pushToHistory(input, output),
    );
  }

  void _pushToHistory(String input, String output) {
    if (!mounted) return;
    if (_history.isNotEmpty &&
        _history.first['input'] == input &&
        _history.first['output'] == output &&
        _history.first['to'] == _dst.code) {
      return; // same as the latest entry
    }
    final entry = <String, dynamic>{
      'input': input,
      'output': output,
      'from': _src.code,
      'to': _dst.code,
      'favorite': false,
      'ts': DateTime.now().millisecondsSinceEpoch,
    };
    setState(() {
      _history.insert(0, entry);
      if (_history.length > 50) {
        // Drop the oldest entry that is not a favorite.
        final i = _history.lastIndexWhere((e) => e['favorite'] != true);
        _history.removeAt(i <= 0 ? _history.length - 1 : i);
      }
    });
    _saveHistory();
  }

  void _toggleFavorite(Map<String, dynamic> item) {
    setState(() {
      item['favorite'] = item['favorite'] != true;
    });
    _saveHistory();
  }

  void _deleteHistory(Map<String, dynamic> entry) {
    final int index = _history.indexOf(entry);
    if (index < 0) return;
    setState(() => _history.removeAt(index));
    _saveHistory();
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: const Text('Deleted from history'),
          action: SnackBarAction(
            label: 'Undo',
            onPressed: () {
              if (!mounted) return;
              setState(() {
                _history.insert(
                  index > _history.length ? _history.length : index,
                  entry,
                );
              });
              _saveHistory();
            },
          ),
        ),
      );
  }

  Future<void> _confirmClearHistory() async {
    final bool hasFavorites = _history.any((e) => e['favorite'] == true);
    final bool? ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Clear history?'),
        content: Text(
          hasFavorites
              ? 'All translations will be deleted except your favorites.'
              : 'All saved translations will be deleted.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Clear'),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    setState(() => _history.removeWhere((e) => e['favorite'] != true));
    _saveHistory();
  }

  void _reuseHistory(Map<String, dynamic> item) {
    _debounce?.cancel();
    _historyTimer?.cancel();
    _reqId++;
    final from = AppLanguage.fromCode(item['from']?.toString());
    final to = AppLanguage.fromCode(item['to']?.toString());
    _setInput((item['input'] ?? '').toString(), silent: true);
    setState(() {
      if (from != null && to != null && from != to) {
        _src = from;
        _dst = to;
      }
      _result = (item['output'] ?? '').toString();
      _error = null;
      _translating = false;
    });
  }

  // ------------------------------------------------------------- translate

  Future<void> _translate({bool save = false}) async {
    if (!mounted) return;
    final String text = _inputController.text.trim();
    final int id = ++_reqId; // a newer request invalidates older ones
    if (text.isEmpty) {
      setState(() {
        _result = '';
        _error = null;
        _translating = false;
      });
      return;
    }
    final AppLanguage from = _src;
    final AppLanguage to = _dst;
    setState(() {
      _translating = true;
      _error = null;
    });
    try {
      final translation = await _translator.translate(
        text,
        from: from.code,
        to: to.code,
      );
      if (!mounted || id != _reqId) return; // outdated response, ignore
      final String output = fixSentenceSpacing(translation.text);
      setState(() {
        _result = output;
        _translating = false;
      });
      if (save) {
        _historyTimer?.cancel();
        _pushToHistory(text, output);
      } else {
        _scheduleHistory(text, output);
      }
    } catch (_) {
      if (!mounted || id != _reqId) return;
      setState(() {
        _result = '';
        _error = 'Translation failed. Please check your internet connection.';
        _translating = false;
      });
    }
  }

  void _onInputChanged() {
    final text = _inputController.text;
    if (text == _lastText) return; // only the cursor/selection moved
    _lastText = text;
    if (_silent) return;
    setState(() {}); // update char count
    if (!_autoTranslate) return;
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 500), () => _translate());
  }

  void _setInput(String text, {bool silent = false}) {
    _silent = silent;
    _inputController.text = text;
    _silent = false;
  }

  void _clearAll() {
    _debounce?.cancel();
    _historyTimer?.cancel();
    _reqId++;
    _setInput('', silent: true);
    setState(() {
      _result = '';
      _error = null;
      _translating = false;
    });
  }

  void _swapLanguages() {
    _debounce?.cancel();
    _historyTimer?.cancel();
    _reqId++;
    if (_speech.isListening) _speech.stop();
    final String oldInput = _inputController.text.trim();
    final String oldResult = _result;
    setState(() {
      final AppLanguage tmp = _src;
      _src = _dst;
      _dst = tmp;
      _error = null;
      _translating = false;
    });
    if (oldResult.isNotEmpty) {
      // The translation becomes the new input, the old input the new result.
      _setInput(oldResult, silent: true);
      setState(() => _result = oldInput);
    } else {
      setState(() => _result = '');
      if (oldInput.isNotEmpty && _autoTranslate) _translate();
    }
  }

  // ------------------------------------------------------------ clipboard

  Future<void> _pasteFromClipboard() async {
    try {
      final data = await Clipboard.getData('text/plain');
      final text = data?.text;
      if (text == null || text.isEmpty) return;
      _setInput(text.length > _maxChars ? text.substring(0, _maxChars) : text);
    } catch (_) {
      // Browsers can block clipboard reading until the user allows it.
      _toast(
        'Could not read the clipboard. Allow clipboard access, '
        'or press Ctrl+V in the input box.',
      );
    }
  }

  Future<void> _copyToClipboard(
    String text, {
    String message = 'Copied to clipboard',
  }) async {
    if (text.isEmpty) return;
    await Clipboard.setData(ClipboardData(text: text));
    _toast(message);
  }

  void _toast(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  // ---------------------------------------------------------------- share

  Future<void> _shareResult() async {
    if (_result.isEmpty) return;
    final bool canShare =
        !kIsWeb &&
        (defaultTargetPlatform == TargetPlatform.android ||
            defaultTargetPlatform == TargetPlatform.iOS ||
            defaultTargetPlatform == TargetPlatform.macOS);
    if (!canShare) {
      await _copyToClipboard(
        _result,
        message: 'Copied. The share sheet works in the Android / iOS app.',
      );
      return;
    }
    final box = context.findRenderObject() as RenderBox?;
    try {
      await Share.share(
        _result,
        sharePositionOrigin: box == null
            ? null
            : box.localToGlobal(Offset.zero) & box.size,
      );
    } catch (_) {
      await _copyToClipboard(_result, message: 'Could not share. Copied instead.');
    }
  }

  // ------------------------------------------------------------ word meaning

  String _wordForLookup() {
    final String text = _inputController.text;
    final TextSelection sel = _inputController.selection;
    String selected = '';
    if (sel.isValid && !sel.isCollapsed && sel.end <= text.length) {
      selected = text.substring(sel.start, sel.end);
    }
    final RegExp wordPattern = RegExp(r"[\p{L}][\p{L}'’-]*", unicode: true);
    final matches = wordPattern
        .allMatches(selected.isNotEmpty ? selected : text)
        .toList();
    if (matches.isEmpty) return '';
    // A selected word wins, otherwise use the last word that was typed.
    return (selected.isNotEmpty ? matches.first : matches.last).group(0)!;
  }

  void _openMeaning() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) => Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
        child: WordMeaningSheet(
          initialWord: _wordForLookup(),
          language: _src,
          targetLanguage: _dst,
          translator: _translator,
        ),
      ),
    );
  }

  // ------------------------------------------------------------------ OCR

  Future<void> _scanText() async {
    if (!OcrService.isSupported) {
      _toast('Reading text from a photo works in the Android / iOS app.');
      return;
    }
    final ImageSource? source = await showModalBottomSheet<ImageSource>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.photo_camera_rounded),
              title: const Text('Take a photo'),
              onTap: () => Navigator.pop(ctx, ImageSource.camera),
            ),
            ListTile(
              leading: const Icon(Icons.photo_library_rounded),
              title: const Text('Choose from gallery'),
              onTap: () => Navigator.pop(ctx, ImageSource.gallery),
            ),
          ],
        ),
      ),
    );
    if (source == null || !mounted) return;

    setState(() => _scanning = true);
    try {
      final XFile? image = await ImagePicker().pickImage(
        source: source,
        imageQuality: 90,
      );
      if (image == null) return;
      final String text = await OcrService.readText(image.path);
      if (!mounted) return;
      if (text.isEmpty) {
        _toast('No text found in the image.');
        return;
      }
      _setInput(
        text.length > _maxChars ? text.substring(0, _maxChars) : text,
        silent: true,
      );
      setState(() {});
      _translate(save: true);
    } catch (_) {
      _toast('Could not read text from the image.');
    } finally {
      if (mounted) setState(() => _scanning = false);
    }
  }

  // ---------------------------------------------------------------- voice

  Future<void> _speak() async {
    if (_result.isEmpty) return;
    final bool ok = await _tts.speak(_result, _dst);
    if (!ok) _toast('Text-to-speech not available');
  }

  Future<void> _startSpeech() async {
    if (!_speechReady) {
      try {
        _speechReady = await _speech.initialize(
          onStatus: (_) {
            if (mounted) setState(() {});
          },
          onError: (_) {
            if (mounted) setState(() {});
          },
        );
      } catch (_) {
        _speechReady = false;
      }
    }
    if (!_speechReady) {
      _toast('Speech recognition not available');
      return;
    }
    try {
      // Reset first: the browser throws if an old session is still open.
      await _speech.cancel();
      await _speech.listen(
        localeId: _src.sttLocale,
        onResult: (res) {
          if (!mounted) return;
          // The input listener handles (debounced) auto-translate.
          _setInput(res.recognizedWords);
        },
      );
    } catch (_) {
      _toast('Could not start the microphone. Please try again.');
    }
    if (mounted) setState(() {});
  }

  Future<void> _stopSpeech() async {
    await _speech.stop();
    if (mounted) setState(() {});
  }

  void _openConversation() {
    if (_speech.isListening) _speech.stop();
    Navigator.of(
      context,
    ).push(MaterialPageRoute<void>(builder: (_) => const ConversationPage()));
  }

  // ---------------------------------------------------------------- build

  @override
  Widget build(BuildContext context) {
    return AppBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: GlassAppBar(
          title: 'Language Translator',
          actions: [
            IconButton(
              tooltip: 'Conversation mode',
              icon: const Icon(Icons.forum_rounded),
              onPressed: _openConversation,
            ),
            ValueListenableBuilder<ThemeMode>(
              valueListenable: appSettings.themeMode,
              builder: (context, mode, _) {
                final bool dark = mode == ThemeMode.dark;
                return IconButton(
                  tooltip: dark ? 'Light mode' : 'Dark mode',
                  icon: Icon(
                    dark ? Icons.light_mode_rounded : Icons.dark_mode_rounded,
                  ),
                  onPressed: () => appSettings.setThemeMode(
                    dark ? ThemeMode.light : ThemeMode.dark,
                  ),
                );
              },
            ),
            const SizedBox(width: 4),
          ],
        ),
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1200),
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    GlassCard(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text(
                                  _src.name,
                                  style: const TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                  ),
                                  child: IconButton.filledTonal(
                                    onPressed: _swapLanguages,
                                    icon: const Icon(Icons.swap_horiz_rounded),
                                    tooltip: 'Swap languages',
                                  ),
                                ),
                                Text(
                                  _dst.name,
                                  style: const TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Row(
                              children: [
                                Switch(
                                  value: _autoTranslate,
                                  onChanged: (v) =>
                                      setState(() => _autoTranslate = v),
                                ),
                                const SizedBox(width: 8),
                                const Text('Auto-translate'),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    LayoutBuilder(
                      builder: (context, c) {
                        final bool isWide = c.maxWidth >= 700;
                        if (isWide) {
                          return IntrinsicHeight(
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Expanded(child: _buildInputCard()),
                                const SizedBox(width: 12),
                                Expanded(child: _buildOutputCard()),
                              ],
                            ),
                          );
                        }
                        return Column(
                          children: [
                            _buildInputCard(),
                            const SizedBox(height: 12),
                            _buildOutputCard(),
                          ],
                        );
                      },
                    ),
                    const SizedBox(height: 12),
                    HistorySection(
                      history: _history,
                      onReuse: _reuseHistory,
                      onToggleFavorite: _toggleFavorite,
                      onDelete: _deleteHistory,
                      onClearAll: _confirmClearHistory,
                      onCopy: _copyToClipboard,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _cardTitle(IconData icon, String label) {
    return Row(
      children: [
        Icon(icon, size: 20, color: GlassStyle.muted(context)),
        const SizedBox(width: 8),
        Text(
          label,
          style: Theme.of(
            context,
          ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
        ),
      ],
    );
  }

  Widget _buildInputCard() {
    return GlassCard(
      child: SizedBox(
        width: double.infinity,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _cardTitle(Icons.edit_outlined, 'Input'),
              const SizedBox(height: 8),
              GlassBox(
                child: TextField(
                  controller: _inputController,
                  maxLines: null,
                  expands: true,
                  textAlignVertical: TextAlignVertical.top,
                  style: Theme.of(
                    context,
                  ).textTheme.titleMedium?.copyWith(fontSize: 18, height: 1.5),
                  decoration: const InputDecoration(
                    hintText: 'Enter text to translate...',
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                    filled: false,
                    contentPadding: EdgeInsets.zero,
                  ),
                  textInputAction: TextInputAction.done,
                  keyboardType: TextInputType.multiline,
                  inputFormatters: [LengthLimitingTextInputFormatter(_maxChars)],
                  onSubmitted: (_) => _translate(save: true),
                ),
              ),
              const SizedBox(height: 8),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        SoftIconButton(
                          onPressed: _pasteFromClipboard,
                          icon: const Icon(Icons.content_paste_rounded),
                          tooltip: 'Paste',
                        ),
                        SoftIconButton(
                          onPressed: () =>
                              _copyToClipboard(_inputController.text),
                          icon: const Icon(Icons.content_copy_rounded),
                          tooltip: 'Copy',
                          tone: SoftTone.medium,
                        ),
                        SoftIconButton(
                          onPressed: _openMeaning,
                          icon: const Icon(Icons.menu_book_rounded),
                          tooltip: 'Word meaning',
                        ),
                        SoftIconButton(
                          onPressed: _scanning ? null : _scanText,
                          icon: _scanning
                              ? const SizedBox(
                                  width: 20,
                                  height: 20,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2.5,
                                  ),
                                )
                              : const Icon(Icons.document_scanner_rounded),
                          tooltip: 'Scan text from a photo',
                          tone: SoftTone.medium,
                        ),
                        SoftIconButton(
                          onPressed: _clearAll,
                          icon: const Icon(Icons.close_rounded),
                          tooltip: 'Clear',
                          tone: SoftTone.danger,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Padding(
                    padding: const EdgeInsets.only(top: 14),
                    child: Text(
                      '${_inputController.text.length}/$_maxChars',
                      style: Theme.of(context).textTheme.labelSmall,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  _micButton(),
                  const Spacer(),
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 300),
                    height: 48,
                    child: FilledButton.icon(
                      onPressed: _translating ? null : () => _translate(save: true),
                      style: FilledButton.styleFrom(
                        backgroundColor: GlassStyle.accent,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 24,
                          vertical: 12,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        elevation: 4,
                      ),
                      icon: _translating
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2.5,
                                valueColor: AlwaysStoppedAnimation<Color>(
                                  Colors.white,
                                ),
                              ),
                            )
                          : const Icon(Icons.translate_rounded, size: 22),
                      label: Text(
                        _translating ? 'Translating...' : 'Translate',
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _micButton() {
    final bool listening = _speech.isListening;
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: listening
              ? [const Color(0xFFEF4444), const Color(0xFFDC2626)]
              : [const Color(0xFF7FB069), const Color(0xFF9DC88D)],
        ),
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(
            color: (listening ? Colors.red : GlassStyle.accent).withValues(
              alpha: 0.4,
            ),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: IconButton(
        onPressed: listening ? _stopSpeech : _startSpeech,
        icon: Icon(
          listening ? Icons.mic_off_rounded : Icons.mic_rounded,
          color: Colors.white,
        ),
        tooltip: listening ? 'Stop listening' : 'Voice input',
      ),
    );
  }

  Widget _speedButton() {
    return ValueListenableBuilder<double>(
      valueListenable: appSettings.ttsSpeed,
      builder: (context, speed, _) {
        final (bg, fg) = SoftIconButton.colorsFor(context, SoftTone.light);
        final String label = '${AppSettings.formatSpeed(speed)}x';
        return PopupMenuButton<double>(
          tooltip: 'Speaker speed',
          initialValue: speed,
          onSelected: appSettings.setTtsSpeed,
          itemBuilder: (context) => [
            for (final s in AppSettings.speedOptions)
              CheckedPopupMenuItem<double>(
                value: s,
                checked: s == speed,
                child: Text('${AppSettings.formatSpeed(s)}x'),
              ),
          ],
          child: Container(
            height: 40,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            decoration: BoxDecoration(
              color: bg,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.speed_rounded, size: 18, color: fg),
                const SizedBox(width: 6),
                Text(
                  label,
                  style: TextStyle(color: fg, fontWeight: FontWeight.w600),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildOutputCard() {
    return GlassCard(
      child: SizedBox(
        width: double.infinity,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _cardTitle(Icons.translate_outlined, 'Output'),
              const SizedBox(height: 8),
              GlassBox(
                child: SingleChildScrollView(
                  child: SelectableText(
                    _error ??
                        (_result.isEmpty
                            ? 'Translation will appear here...'
                            : _result),
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontSize: 18,
                      height: 1.5,
                      color: _error != null ? const Color(0xFFB85C50) : null,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  SoftIconButton(
                    onPressed: _result.isEmpty
                        ? null
                        : () => _copyToClipboard(_result),
                    icon: const Icon(Icons.content_copy_rounded),
                    tooltip: 'Copy result',
                  ),
                  SoftIconButton(
                    onPressed: _result.isEmpty ? null : _speak,
                    icon: const Icon(Icons.volume_up_rounded),
                    tooltip: 'Speak',
                    tone: SoftTone.medium,
                  ),
                  SoftIconButton(
                    onPressed: _result.isEmpty ? null : _shareResult,
                    icon: const Icon(Icons.share_rounded),
                    tooltip: 'Share',
                  ),
                  _speedButton(),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}