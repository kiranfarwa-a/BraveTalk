import 'dart:async';

import 'package:flutter/material.dart';
import 'package:speech_to_text/speech_to_text.dart';

import '../logic/agent.dart';
import '../logic/store.dart';
import '../domain/viva.dart';
import 'exam.dart';
import 'viva_screens.dart';

class PresentationScreen extends StatefulWidget {
  const PresentationScreen({super.key, required this.agent, required this.viva, required this.store, required this.style, this.panel = false});
  final Agent agent;
  final Viva viva;
  final Store store;
  final String style;
  final bool panel;

  @override
  State<PresentationScreen> createState() => _PresentationScreenState();
}

class _PresentationScreenState extends State<PresentationScreen> {
  final _speech = SpeechToText();
  final _text = TextEditingController();
  Timer? _timer;
  int _seconds = 0;
  int _minutes = 5;
  bool _recording = false;
  bool _busy = false;
  String _base = '';
  Review? _review;

  @override
  void dispose() {
    _recording = false;
    _timer?.cancel();
    _speech.cancel();
    _text.dispose();
    super.dispose();
  }

  /// Android stops listening after a pause, so listening is restarted until the user taps Stop.
  Future<void> _listen() async {
    if (!mounted || !_recording) return;
    _base = _text.text;
    await _speech.listen(
      localeId: widget.agent.language.replaceAll('-', '_'),
      onResult: (r) => _text.text = '$_base ${r.recognizedWords}'.trim(),
    );
  }

  Future<void> _toggle() async {
    if (_recording) {
      setState(() => _recording = false);
      _timer?.cancel();
      await _speech.stop();
      return;
    }
    final ready = await _speech.initialize(
      onStatus: (s) {
        if (s == 'done' && _recording) Future.delayed(const Duration(milliseconds: 300), _listen);
      },
    );
    if (!mounted) return;
    if (!ready) return showMessage(context, 'Voice input is not available. You can type instead.');
    setState(() => _recording = true);
    _timer = Timer.periodic(const Duration(seconds: 1), (_) => setState(() => _seconds++));
    await _listen();
  }

  Future<void> _check() async {
    if (_text.text.trim().isEmpty) return showMessage(context, 'Speak or type your presentation first.');
    if (_recording) await _toggle();
    setState(() => _busy = true);
    try {
      final review = await widget.agent.review(widget.viva.brief, _text.text.trim(), _seconds, _minutes, widget.style,
          withPanel: widget.panel, topics: widget.viva.topics.keys.toList());
      if (mounted) setState(() => _review = review);
    } catch (e) {
      if (mounted) showMessage(context, 'Error: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final review = _review;
    final words = _text.text.trim().isEmpty ? 0 : _text.text.trim().split(RegExp(r'\s+')).length;
    final time = '${_seconds ~/ 60}:${(_seconds % 60).toString().padLeft(2, '0')}';
    return Scaffold(
      appBar: AppBar(title: const Text('Presentation Defence')),
      body: SafeArea(
        child: ListView(padding: const EdgeInsets.all(16), children: [
          if (review == null) ...[
            Text('Time limit', style: text.titleMedium),
            SegmentedButton<int>(
              segments: [for (final m in [3, 5, 10]) ButtonSegment(value: m, label: Text('$m min'))],
              selected: {_minutes},
              onSelectionChanged: (s) => setState(() => _minutes = s.first),
            ),
            const SizedBox(height: 12),
            Center(child: Text(time, style: text.displayMedium?.copyWith(color: _seconds > _minutes * 60 ? Colors.red : null))),
            FilledButton.icon(
              onPressed: _busy ? null : _toggle,
              icon: Icon(_recording ? Icons.stop : Icons.mic),
              label: Text(_recording ? 'Stop' : 'Start presenting'),
            ),
            const SizedBox(height: 12),
            TextField(controller: _text, minLines: 5, maxLines: 12, decoration: const InputDecoration(hintText: 'Your words appear here. You can also type.')),
            const SizedBox(height: 12),
            OutlinedButton(onPressed: _busy ? null : _check, child: const Text('Get feedback')),
            if (_busy) const LinearProgressIndicator(),
          ] else ...[
            Center(child: Text('${review.score}/10', style: text.displayMedium)),
            const Center(child: Text('content and structure')),
            Card(
              child: ListTile(
                leading: const Icon(Icons.timer_outlined),
                title: Text('Time $time of $_minutes:00'),
                subtitle: Text('$words words. Filler words: ${countFillers(_text.text)}.'),
              ),
            ),
            for (final c in review.covered) ListTile(leading: const Icon(Icons.check_circle, color: Colors.green), title: Text(c)),
            for (final m in review.missing) ListTile(leading: const Icon(Icons.error_outline, color: Colors.orange), title: Text('Missing: $m')),
            Card(child: Padding(padding: const EdgeInsets.all(12), child: Text(review.advice))),
            const SizedBox(height: 12),
            FilledButton(
              onPressed: () => Navigator.pushReplacement(
                  context, MaterialPageRoute(builder: (_) => ExamScreen(agent: widget.agent, viva: widget.viva, store: widget.store))),
              child: const Text('Answer questions about it'),
            ),
          ],
        ]),
      ),
    );
  }
}
