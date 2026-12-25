import 'package:flutter/material.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:speech_to_text/speech_to_text.dart';

import '../agent.dart';
import '../mission.dart';
import '../store.dart';
import 'report.dart';

void showError(BuildContext context, Object error) =>
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $error')));

class ChatScreen extends StatefulWidget {
  const ChatScreen({super.key, required this.agent, required this.opening, required this.store, this.mission, this.round});
  final Mission? mission;
  final String? round;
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
  bool _handsFree = false;
  int _fillers = 0;
  int _words = 0;
  int _answers = 0;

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
    await _tts.awaitSpeakCompletion(true);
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
      onResult: (r) {
        _input.text = r.recognizedWords;
        if (_handsFree && r.finalResult && !_busy) _send();
      },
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
      _answers++;
      _words += text.split(RegExp(r'\s+')).length;
      _fillers += countFillers(text);
      setState(() {
        _score = '${t.score}';
        _messages
          ..add(('you', text))
          ..add(('them', t.reply))
          ..add(('coach', 'Agent decision: ${t.action}. ${t.observation}${t.tip.isEmpty ? '' : '\nTip: ${t.tip}'}'));
      });
      if (t.action == 'end') {
        await _say(t.reply);
        await _finish();
      }
    });
    if (!mounted || _messages.isEmpty || _input.text.isNotEmpty) return;
    final last = _messages.lastWhere((m) => m.$1 == 'them').$2;
    await _say(last);
    if (mounted && _handsFree && !_listening) await _listen();
  }

  Future<void> _finish() async {
    final r = await agent.reflect();
    await widget.store.addSession(widget.round == null ? agent.goal : '${widget.round} round: ${agent.goal}', r.score, agent.memory);
    final mission = widget.mission, round = widget.round;
    if (mission != null && round != null) {
      if (r.score > (mission.scores[round] ?? 0)) mission.scores[round] = r.score;
      await widget.store.saveMission(mission);
    }
    if (!mounted) return;
    await Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => ReportScreen(report: r, goal: agent.goal, habits: _answers == 0 ? '' : 'Filler words: $_fillers. Average answer: ${(_words / _answers).round()} words.')));
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: Text(agent.role), actions: [
        IconButton(
          tooltip: 'Hands-free call',
          icon: Icon(_handsFree ? Icons.headset_mic : Icons.headset_off),
          onPressed: () {
            setState(() => _handsFree = !_handsFree);
            if (_handsFree && !_busy) _listen();
          },
        ),
        TextButton(onPressed: _busy ? null : () => _run(_finish), child: const Text('Finish')),
      ]),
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
          if (agent.canRetry)
            TextButton.icon(
              onPressed: _busy
                  ? null
                  : () => setState(() {
                        final i = _messages.lastIndexWhere((m) => m.$1 == 'you');
                        _input.text = _messages[i].$2;
                        _messages.removeRange(i, _messages.length);
                        agent.retry();
                        _score = '-';
                      }),
              icon: const Icon(Icons.replay),
              label: const Text('Try that answer again'),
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
