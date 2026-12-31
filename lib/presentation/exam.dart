import 'package:flutter/material.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:speech_to_text/speech_to_text.dart';

import '../logic/agent.dart';
import '../logic/store.dart';
import '../domain/viva.dart';
import 'report.dart';
import 'viva_screens.dart';

class ExamScreen extends StatefulWidget {
  const ExamScreen({super.key, required this.agent, required this.viva, required this.store});
  final Agent agent;
  final Viva viva;
  final Store store;

  @override
  State<ExamScreen> createState() => _ExamScreenState();
}

class _ExamScreenState extends State<ExamScreen> {
  final _speech = SpeechToText();
  final _tts = FlutterTts();
  final _input = TextEditingController();
  bool _busy = false;
  bool _listening = false;
  bool _handsFree = false;
  String _hint = '';
  int _fillers = 0;

  Agent get agent => widget.agent;

  @override
  void initState() {
    super.initState();
    _ask();
  }

  @override
  void dispose() {
    _speech.cancel();
    _tts.stop();
    _input.dispose();
    super.dispose();
  }

  Future<void> _ask() async {
    await _tts.awaitSpeakCompletion(true);
    await _tts.setLanguage(agent.language);
    await _tts.setPitch(agent.member?.pitch ?? 1.0);
    await _tts.speak(agent.question);
    if (mounted && _handsFree && !_listening) await _listen();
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
        if (mounted) showMessage(context, e.errorMsg);
      },
    );
    if (!mounted) return;
    if (!ready) return showMessage(context, 'Voice input is not available. Check the microphone permission.');
    await _speech.listen(
      localeId: agent.language.replaceAll('-', '_'),
      onResult: (r) {
        _input.text = r.recognizedWords;
        if (_handsFree && r.finalResult && !_busy) _send();
      },
    );
  }

  Future<void> _finish() async {
    final viva = widget.viva;
    viva.finish(agent.answers);
    await widget.store.saveViva(viva);
    if (!mounted) return;
    await Navigator.pushReplacement(
        context, MaterialPageRoute(builder: (_) => ReportScreen(viva: viva, answers: agent.answers, readiness: viva.readiness, fillers: _fillers)));
  }

  Future<void> _send() async {
    final text = _input.text.trim();
    if (text.isEmpty || _busy) return;
    setState(() => _busy = true);
    try {
      await agent.answer(text);
      _fillers += countFillers(text);
      _input.clear();
      _hint = '';
      if (agent.finished) return await _finish();
      if (mounted) setState(() => _busy = false);
      await _ask();
    } catch (e) {
      if (mounted) showMessage(context, 'Error: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _getHint() async {
    setState(() => _busy = true);
    try {
      final hint = await agent.hint();
      if (mounted) setState(() => _hint = hint);
    } catch (e) {
      if (mounted) showMessage(context, 'Error: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final last = agent.answers.isEmpty ? null : agent.answers.last;
    return Scaffold(
      appBar: AppBar(title: Text(agent.isPanel ? 'Panel viva' : '${agent.style} examiner'), actions: [
        IconButton(
          tooltip: 'Hands-free',
          icon: Icon(_handsFree ? Icons.headset_mic : Icons.headset_off),
          onPressed: () {
            setState(() => _handsFree = !_handsFree);
            if (_handsFree && !_busy) _listen();
          },
        ),
        if (agent.answers.isNotEmpty) TextButton(onPressed: _busy ? null : _finish, child: const Text('Finish')),
      ]),
      body: SafeArea(
        child: ListView(padding: const EdgeInsets.all(16), children: [
          LinearProgressIndicator(value: agent.answers.length / agent.total, minHeight: 8),
          const SizedBox(height: 8),
          Text('Question ${agent.answers.length + 1} of ${agent.total} · Difficulty ${agent.difficulty}/5'),
          if (agent.member != null)
            ListTile(contentPadding: EdgeInsets.zero, leading: CircleAvatar(child: Text(agent.member!.name[0])), title: Text('${agent.member!.name} asks')),
          Card(child: Padding(padding: const EdgeInsets.all(16), child: Text(agent.question, style: text.titleMedium))),
          if (_hint.isNotEmpty) Card(color: const Color(0xFFFFF3C4), child: Padding(padding: const EdgeInsets.all(12), child: Text('Hint: $_hint'))),
          const SizedBox(height: 8),
          TextField(controller: _input, minLines: 3, maxLines: 8, decoration: const InputDecoration(hintText: 'Speak or type your answer')),
          const SizedBox(height: 8),
          Row(children: [
            IconButton.filledTonal(onPressed: _busy ? null : _listen, icon: Icon(_listening ? Icons.stop : Icons.mic)),
            TextButton(onPressed: _busy ? null : _getHint, child: const Text('Hint')),
            const Spacer(),
            FilledButton(onPressed: _busy ? null : _send, child: const Text('Submit answer')),
          ]),
          if (_busy) const LinearProgressIndicator(),
          if (last != null)
            Card(
              child: ListTile(
                title: Text('Last answer: ${last.score}/10 · next move: ${last.action}'),
                subtitle: Text('${last.feedback}\n\nBetter answer: ${last.modelAnswer}'),
              ),
            ),
        ]),
      ),
    );
  }
}
