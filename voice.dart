import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';
import 'package:speech_to_text/speech_to_text.dart';
import '../app_state.dart';
import '../models.dart';
import '../services.dart';
import '../widgets.dart';

class VoiceScreen extends StatefulWidget {
  const VoiceScreen({super.key});
  @override
  State<VoiceScreen> createState() => _VoiceScreenState();
}

class _VoiceScreenState extends State<VoiceScreen> {
  final _stt = SpeechToText();
  bool _ready = false, _listening = false, _loading = false;
  String _text = '';
  String? _err;
  HistoryItem? _item;

  @override
  void initState() {
    super.initState();
    _init();
  }

  Future<void> _init() async {
    try {
      _ready = await _stt.initialize(
        onStatus: (s) {
          if (mounted && (s == 'done' || s == 'notListening')) {
            setState(() => _listening = false);
          }
        },
        onError: (e) {
          if (mounted) {
            setState(() {
              _listening = false;
              _err = 'Speech error: ${e.errorMsg}';
            });
          }
        },
      );
    } catch (_) {
      _ready = false;
    }
    if (mounted && !_ready) {
      setState(() => _err =
          'Speech recognition is not available. Please allow microphone permission.');
    }
  }

  Future<void> _toggle() async {
    if (!_ready) {
      await _init();
      if (!_ready) return;
    }
    if (_listening) {
      await _stt.stop();
      setState(() => _listening = false);
      return;
    }
    setState(() {
      _text = '';
      _item = null;
      _err = null;
      _listening = true;
    });
    final loc = appState.from.locale;
    await _stt.listen(
      localeId: loc.isEmpty ? null : loc,
      listenFor: const Duration(seconds: 30),
      pauseFor: const Duration(seconds: 3),
      onResult: (r) {
        if (!mounted) return;
        setState(() => _text = r.recognizedWords);
        if (r.finalResult) _translate();
      },
    );
  }

  Future<void> _translate() async {
    if (_text.trim().isEmpty || _loading || _item != null) return;
    setState(() => _loading = true);
    try {
      final item = await translateAndSave(_text.trim());
      if (mounted) setState(() => _item = item);
    } catch (e) {
      if (mounted) snack(context, e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  void dispose() {
    _stt.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Voice Translator')),
      floatingActionButton: PulseRings(
        active: _listening,
        size: 96,
        child: FloatingActionButton.large(
          onPressed: _toggle,
          backgroundColor: _listening ? kPink : cs.primary,
          foregroundColor: Colors.white,
          child: Icon(_listening ? Icons.stop : Icons.mic),
        ),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
      body: ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 140),
          children: [
            const LangBar(),
            const SizedBox(height: 8),
            Text(
              _listening ? 'Listening...' : 'Tap the mic and speak',
              textAlign: TextAlign.center,
            ),
            if (_err != null)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(_err!,
                    textAlign: TextAlign.center,
                    style: TextStyle(color: cs.error)),
              ),
            const SizedBox(height: 16),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('You said',
                          style: TextStyle(
                              color: cs.primary, fontWeight: FontWeight.bold)),
                      const SizedBox(height: 8),
                      Text(_text.isEmpty ? '—' : _text,
                          style: const TextStyle(fontSize: 18)),
                    ]),
              ),
            ),
            const SizedBox(height: 12),
            if (_loading)
              const Padding(
                  padding: EdgeInsets.all(16),
                  child: Center(child: CircularProgressIndicator())),
            if (_item != null) ...[
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Translation (${_item!.to})',
                            style: TextStyle(
                                color: cs.primary,
                                fontWeight: FontWeight.bold)),
                        const SizedBox(height: 8),
                        SelectableText(_item!.translated,
                            style: const TextStyle(fontSize: 20)),
                      ]),
                ),
              ),
              const SizedBox(height: 12),
              Row(children: [
                Expanded(
                  child: OutlinedButton.icon(
                    icon: const Icon(Icons.copy),
                    label: const Text('Copy'),
                    onPressed: () async {
                      await Clipboard.setData(
                          ClipboardData(text: _item!.translated));
                      if (context.mounted) snack(context, 'Copied to clipboard');
                    },
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton.icon(
                    icon: const Icon(Icons.share),
                    label: const Text('Share'),
                    onPressed: () => Share.share(_item!.translated),
                  ),
                ),
              ]),
            ],
            if (!_listening && _text.isNotEmpty && _item == null && !_loading)
              TextButton(onPressed: _translate, child: const Text('Translate')),
          ]),
    );
  }
}
