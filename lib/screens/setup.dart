import 'package:flutter/material.dart';

import '../agent.dart';
import '../data.dart';
import '../store.dart';
import 'chat.dart';

class SetupScreen extends StatefulWidget {
  const SetupScreen({super.key, required this.store, this.scenario});
  final Store store;
  final Scenario? scenario;

  @override
  State<SetupScreen> createState() => _SetupScreenState();
}

class _SetupScreenState extends State<SetupScreen> {
  late final _goal = TextEditingController(text: widget.scenario?.title);
  late final _person = TextEditingController(text: widget.scenario?.person ?? widget.store.person);
  late String _language = widget.store.language;
  bool _busy = false;

  @override
  void dispose() {
    _goal.dispose();
    _person.dispose();
    super.dispose();
  }

  void _message(String m) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(m)));

  Future<void> _start() async {
    final goal = _goal.text.trim();
    if (widget.store.apiKey.isEmpty) return _message('Add your API key in Settings first.');
    if (goal.isEmpty) return _message('Write what you want to practise.');
    setState(() => _busy = true);
    try {
      final agent = Agent(apiKey: widget.store.apiKey, language: _language, memory: widget.store.memory);
      final opening = await agent.plan(goal, _person.text.trim());
      if (!mounted) return;
      await Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => ChatScreen(agent: agent, opening: opening, store: widget.store)));
    } catch (e) {
      if (mounted) _message('Error: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Set up your practice')),
        body: ListView(padding: const EdgeInsets.all(16), children: [
          TextField(controller: _goal, maxLines: 3, decoration: const InputDecoration(labelText: 'My goal')),
          const SizedBox(height: 12),
          TextField(controller: _person, decoration: const InputDecoration(labelText: 'Who am I talking to?')),
          const SizedBox(height: 12),
          SegmentedButton<String>(
            segments: const [ButtonSegment(value: 'en-US', label: Text('English')), ButtonSegment(value: 'ur-PK', label: Text('اردو'))],
            selected: {_language},
            onSelectionChanged: (s) => setState(() => _language = s.first),
          ),
          const SizedBox(height: 20),
          FilledButton.icon(onPressed: _busy ? null : _start, icon: const Icon(Icons.play_arrow), label: Text(_busy ? 'Coach is planning...' : 'Start practice')),
          if (_busy) const Padding(padding: EdgeInsets.only(top: 12), child: LinearProgressIndicator()),
        ]),
      );
}
