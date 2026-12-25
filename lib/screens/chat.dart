import 'package:flutter/material.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:speech_to_text/speech_to_text.dart';

import '../agent.dart';
import '../store.dart';
import 'report.dart';

void showError(BuildContext context, Object error) =>
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $error')));

class ChatScreen extends StatefulWidget {
  const ChatScreen({super.key, required this.agent, required this.opening, required this.store});
  final Agent agent;
  final String opening;
  final Store store;

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final _speech = SpeechToText();
  final _tts = FlutterTts();
  final _input = TextEditingController();
  final List<(String, String)> _messages = [];
  bool _busy = false;
  bool _listening = false;
  String _score = '-';

  Agent get agent => widget.agent;

  @override
  void initState() {
    super.initState();
    _messages.add(('them', widget.opening));
    _say(widget.opening);
  }

  @override
  void dispose() {
    _speech.cancel();
    _tts.stop();
    _input.dispose();
    super.dispose();
  }

  Future<void> _say(String text) async {
    await _tts.setLanguage(agent.language);
    await _tts.speak(text);
  }

  Future<void> _listen() async {
    if (_listening) {
      await _speech.stop();
      return;
    }
    await _tts.stop();
    final ready = await _speech.initialize(
      onStatus: (s) {
        if (mounted) setState(() => _listening = s == 'listening');
      },
      onError: (e) {
        if (mounted) showError(context, e.errorMsg);
      },
    );
    if (!mounted) return;
    if (!ready) return showError(context, 'Voice input is not available. Check the microphone permission.');
    await _speech.listen(
      localeId: agent.language.replaceAll('-', '_'),
      onResult: (r) => _input.text = r.recognizedWords,
    );
  }

  Future<void> _run(Future<void> Function() work) async {
    setState(() => _busy = true);
    try {
      await work();
    } catch (e) {
      if (mounted) showError(context, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _send() async {
    final text = _input.text.trim();
    if (text.isEmpty) return;
    await _run(() async {
      final t = await agent.turn(text);
      if (!mounted) return;
      _input.clear();
      setState(() {
        _score = '${t.score}';
        _messages
          ..add(('you', text))
          ..add(('them', t.reply))
          ..add(('coach', 'Agent decision: ${t.action}. ${t.observation}${t.tip.isEmpty ? '' : '\nTip: ${t.tip}'}'));
      });
      await _say(t.reply);
      if (t.action == 'end') await _finish();
    });
  }

  Future<void> _finish() async {
    final r = await agent.reflect();
    await widget.store.addSession(agent.goal, r.score, agent.memory);
    if (!mounted) return;
    await Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => ReportScreen(report: r, goal: agent.goal)));
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: Text(agent.role), actions: [TextButton(onPressed: _busy ? null : () => _run(_finish), child: const Text('Finish'))]),
      body: SafeArea(
        child: Column(children: [
          Padding(padding: const EdgeInsets.all(8), child: Text('${agent.scene}\nDifficulty ${agent.difficulty}/5   Last score $_score/10', textAlign: TextAlign.center)),
          if (_busy) const LinearProgressIndicator(),
          Expanded(
            child: ListView(reverse: true, padding: const EdgeInsets.all(12), children: [
              for (final (who, text) in _messages.reversed)
                Align(
                  alignment: who == 'you' ? Alignment.centerRight : Alignment.centerLeft,
                  child: Card(
                    color: who == 'you' ? colors.primaryContainer : (who == 'coach' ? const Color(0xFFFFF3C4) : null),
                    child: Padding(padding: const EdgeInsets.all(12), child: Text(text)),
                  ),
                ),
            ]),
          ),
          TextButton(
            onPressed: _busy
                ? null
                : () => _run(() async {
                      final hint = await agent.hint();
                      if (mounted) setState(() => _messages.add(('coach', 'You could say: $hint')));
                    }),
            child: const Text('Help me reply'),
          ),
          Padding(
            padding: const EdgeInsets.all(8),
            child: Row(children: [
              IconButton.filledTonal(onPressed: _busy ? null : _listen, icon: Icon(_listening ? Icons.stop : Icons.mic)),
              const SizedBox(width: 8),
              Expanded(child: TextField(controller: _input, minLines: 1, maxLines: 3, decoration: const InputDecoration(hintText: 'Type or speak', border: OutlineInputBorder()))),
              const SizedBox(width: 8),
              IconButton.filled(onPressed: _busy ? null : _send, icon: const Icon(Icons.send)),
            ]),
          ),
        ]),
      ),
    );
  }
}
