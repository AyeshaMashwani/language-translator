import 'dart:async';

import 'package:flutter/material.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;
import 'package:translator/translator.dart';

import '../models/app_language.dart';
import '../services/text_fixes.dart';
import '../services/tts_helper.dart';
import '../theme/glass_style.dart';
import '../widgets/app_background.dart';
import '../widgets/glass_app_bar.dart';
import '../widgets/glass_card.dart';

class _Message {
  const _Message({
    required this.from,
    required this.to,
    required this.original,
    required this.translated,
  });

  final AppLanguage from;
  final AppLanguage to;
  final String original;
  final String translated;
}

/// Two people talk, each in their own language. The app translates every
/// message to the other language (and can read it out loud).
class ConversationPage extends StatefulWidget {
  const ConversationPage({super.key});

  @override
  State<ConversationPage> createState() => _ConversationPageState();
}

class _ConversationPageState extends State<ConversationPage> {
  final GoogleTranslator _translator = GoogleTranslator();
  final stt.SpeechToText _speech = stt.SpeechToText();
  final TtsHelper _tts = TtsHelper();
  final TextEditingController _controller = TextEditingController();
  final ScrollController _scroll = ScrollController();
  final List<_Message> _messages = [];

  AppLanguage _side = AppLanguage.english; // who is speaking now
  bool _speakReply = true;
  bool _speechReady = false;
  bool _finalHandled = false;
  bool _busy = false;

  @override
  void dispose() {
    _speech.cancel().catchError((_) {});
    _tts.stop();
    _controller.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _toast(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  void _scrollToEnd() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scroll.hasClients) return;
      _scroll.animateTo(
        _scroll.position.maxScrollExtent,
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOut,
      );
    });
  }

  Future<void> _setSide(AppLanguage language) async {
    if (language == _side) return;
    if (_speech.isListening) await _speech.stop();
    if (!mounted) return;
    setState(() => _side = language);
  }

  Future<void> _send() async {
    final String text = _controller.text.trim();
    if (text.isEmpty || _busy) return;
    final AppLanguage from = _side;
    final AppLanguage to = from.other;
    if (_speech.isListening) await _speech.stop();
    if (!mounted) return;
    setState(() => _busy = true);
    try {
      final translation = await _translator.translate(
        text,
        from: from.code,
        to: to.code,
      );
      if (!mounted) return;
      final String output = fixSentenceSpacing(translation.text);
      _controller.clear();
      setState(() {
        _messages.add(
          _Message(from: from, to: to, original: text, translated: output),
        );
        _busy = false;
      });
      _scrollToEnd();
      if (_speakReply) unawaited(_tts.speak(output, to));
    } catch (_) {
      if (!mounted) return;
      setState(() => _busy = false);
      _toast('Translation failed. Please check your internet connection.');
    }
  }

  Future<void> _toggleMic() async {
    if (_speech.isListening) {
      await _speech.stop();
      if (mounted) setState(() {});
      return;
    }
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
      _toast('Speech recognition not available. You can type instead.');
      return;
    }
    _finalHandled = false;
    try {
      // Reset first: the browser throws if an old session is still open.
      await _speech.cancel();
      await _speech.listen(
        localeId: _side.sttLocale,
        onResult: (res) {
          if (!mounted || _finalHandled) return;
          final String words = res.recognizedWords;
          _controller.value = TextEditingValue(
            text: words,
            selection: TextSelection.collapsed(offset: words.length),
          );
          if (res.finalResult) {
            _finalHandled = true;
            _send();
          }
        },
      );
    } catch (_) {
      _toast('Could not start the microphone. Please try again.');
    }
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    return AppBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: const GlassAppBar(title: 'Conversation'),
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 800),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    Expanded(
                      child: _messages.isEmpty
                          ? _emptyState()
                          : ListView.builder(
                              controller: _scroll,
                              itemCount: _messages.length,
                              itemBuilder: (context, index) =>
                                  _bubble(_messages[index]),
                            ),
                    ),
                    const SizedBox(height: 12),
                    _composer(),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _emptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.forum_rounded,
              size: 64,
              color: GlassStyle.faint(context),
            ),
            const SizedBox(height: 12),
            Text(
              'Choose who is speaking, then type or tap the mic.\n'
              'Every message is translated for the other person.',
              textAlign: TextAlign.center,
              style: TextStyle(color: GlassStyle.muted(context)),
            ),
          ],
        ),
      ),
    );
  }

  Widget _bubble(_Message m) {
    final scheme = Theme.of(context).colorScheme;
    final bool mine = m.from == AppLanguage.english;
    final Color bg = mine
        ? scheme.primaryContainer
        : scheme.surfaceContainerHighest;
    final Color fg = mine ? scheme.onPrimaryContainer : scheme.onSurface;
    return Align(
      alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 520),
        child: Container(
          margin: const EdgeInsets.symmetric(vertical: 6),
          padding: const EdgeInsets.fromLTRB(14, 10, 6, 10),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(18),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${m.from.badge} → ${m.to.badge}',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: fg.withValues(alpha: 0.6),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      m.original,
                      style: TextStyle(
                        fontSize: 14,
                        color: fg.withValues(alpha: 0.75),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      m.translated,
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w600,
                        color: fg,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                visualDensity: VisualDensity.compact,
                tooltip: 'Speak',
                icon: Icon(Icons.volume_up_rounded, color: fg),
                onPressed: () => _tts.speak(m.translated, m.to),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _composer() {
    final bool listening = _speech.isListening;
    return GlassCard(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Wrap(
              spacing: 8,
              runSpacing: 4,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                for (final language in AppLanguage.all)
                  ChoiceChip(
                    label: Text(language.name),
                    selected: _side == language,
                    onSelected: (_) => _setSide(language),
                  ),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Switch(
                      value: _speakReply,
                      onChanged: (v) => setState(() => _speakReply = v),
                    ),
                    const Text('Speak reply'),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _controller,
                    minLines: 1,
                    maxLines: 4,
                    textInputAction: TextInputAction.send,
                    onSubmitted: (_) => _send(),
                    decoration: InputDecoration(
                      hintText: 'Say or type in ${_side.name}...',
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: listening
                          ? [const Color(0xFFEF4444), const Color(0xFFDC2626)]
                          : [const Color(0xFF7FB069), const Color(0xFF9DC88D)],
                    ),
                    shape: BoxShape.circle,
                  ),
                  child: IconButton(
                    onPressed: _toggleMic,
                    icon: Icon(
                      listening ? Icons.mic_off_rounded : Icons.mic_rounded,
                      color: Colors.white,
                    ),
                    tooltip: listening ? 'Stop listening' : 'Speak',
                  ),
                ),
                const SizedBox(width: 4),
                IconButton.filled(
                  onPressed: _busy ? null : _send,
                  icon: _busy
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2.5),
                        )
                      : const Icon(Icons.send_rounded),
                  tooltip: 'Send',
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}