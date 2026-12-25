import 'package:flutter/material.dart';

import '../agent.dart';
import '../mission.dart';
import '../store.dart';
import 'chat.dart';

void _message(BuildContext context, String text) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));

class NewMissionScreen extends StatefulWidget {
  const NewMissionScreen({super.key, required this.store});
  final Store store;

  @override
  State<NewMissionScreen> createState() => _NewMissionScreenState();
}

class _NewMissionScreenState extends State<NewMissionScreen> {
  final _goal = TextEditingController();
  final _person = TextEditingController();
  final _when = TextEditingController();
  final _fear = TextEditingController();
  late String _language = widget.store.language;

  @override
  void dispose() {
    for (final c in [_goal, _person, _when, _fear]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _create() async {
    if (_goal.text.trim().isEmpty || _person.text.trim().isEmpty) return _message(context, 'Write your goal and the person.');
    final mission = Mission(
        id: '${DateTime.now().microsecondsSinceEpoch}',
        goal: _goal.text.trim(),
        person: _person.text.trim(),
        fear: _fear.text.trim(),
        when: _when.text.trim().isEmpty ? 'Soon' : _when.text.trim(),
        language: _language);
    await widget.store.saveMission(mission);
    if (!mounted) return;
    await Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => MissionScreen(store: widget.store, id: mission.id)));
  }

  @override
  Widget build(BuildContext context) {
    Widget field(TextEditingController c, String label) =>
        Padding(padding: const EdgeInsets.only(bottom: 12), child: TextField(controller: c, decoration: InputDecoration(labelText: label)));
    return Scaffold(
      appBar: AppBar(title: const Text('My real conversation')),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        field(_goal, 'What do I need to say or ask?'),
        field(_person, 'Who will I talk to?'),
        field(_when, 'When? (e.g. Monday)'),
        field(_fear, 'What am I afraid of?'),
        SegmentedButton<String>(
          segments: const [ButtonSegment(value: 'en-US', label: Text('English')), ButtonSegment(value: 'ur-PK', label: Text('اردو'))],
          selected: {_language},
          onSelectionChanged: (s) => setState(() => _language = s.first),
        ),
        const SizedBox(height: 16),
        FilledButton(onPressed: _create, child: const Text('Create my plan')),
      ]),
    );
  }
}

class MissionScreen extends StatefulWidget {
  const MissionScreen({super.key, required this.store, required this.id});
  final Store store;
  final String id;

  @override
  State<MissionScreen> createState() => _MissionScreenState();
}

class _MissionScreenState extends State<MissionScreen> {
  bool _busy = false;

  Agent _agent(Mission m) => Agent(apiKey: widget.store.apiKey, language: m.language, memory: widget.store.memory);

  Future<void> _run(Future<void> Function() work) async {
    if (widget.store.apiKey.isEmpty) return _message(context, 'Add your API key in Settings first.');
    setState(() => _busy = true);
    try {
      await work();
    } catch (e) {
      if (mounted) _message(context, 'Error: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _practise(Mission m, String round) => _run(() async {
        final agent = _agent(m);
        final opening = await agent.plan(m.goal, m.person, style: Mission.rounds[round]!, fear: m.fear);
        if (!mounted) return;
        await Navigator.push(context,
            MaterialPageRoute(builder: (_) => ChatScreen(agent: agent, opening: opening, store: widget.store, mission: m, round: round)));
      });

  Future<void> _card(Mission m) => _run(() async {
        m.card = await _agent(m).pocketCard(m.goal, m.person, m.fear);
        await widget.store.saveMission(m);
      });

  Future<void> _reality(Mission m) async {
    var text = '';
    final outcome = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('What really happened?'),
        content: TextField(maxLines: 4, onChanged: (v) => text = v),
        actions: [TextButton(onPressed: () => Navigator.pop(context, text.trim()), child: const Text('Send'))],
      ),
    );
    if (outcome == null || outcome.isEmpty || !mounted) return;
    await _run(() async {
      final agent = _agent(m);
      m.lesson = await agent.realityCheck(m.goal, m.fear, outcome);
      m.outcome = outcome;
      await widget.store.saveMemory(agent.memory);
      await widget.store.saveMission(m);
    });
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: widget.store,
        builder: (context, _) {
          final m = widget.store.missions.firstWhere((m) => m.id == widget.id);
          final text = Theme.of(context).textTheme;
          return Scaffold(
            appBar: AppBar(title: const Text('Conversation plan')),
            body: ListView(padding: const EdgeInsets.all(16), children: [
              Text(m.goal, style: text.titleLarge),
              Text('${m.person} · ${m.when}'),
              const SizedBox(height: 12),
              LinearProgressIndicator(value: m.readiness / 100, minHeight: 12),
              Text('${m.readiness}% ready', style: text.titleMedium),
              if (_busy) const Padding(padding: EdgeInsets.all(8), child: Center(child: CircularProgressIndicator())),
              const SizedBox(height: 12),
              Text('Step 1: Face three versions', style: text.titleMedium),
              for (final round in Mission.rounds.keys)
                Card(
                  child: ListTile(
                    title: Text('$round ${m.person}'),
                    subtitle: Text(m.scores.containsKey(round) ? 'Best score ${m.scores[round]}/10' : 'Not practised yet'),
                    trailing: const Icon(Icons.play_arrow),
                    onTap: _busy ? null : () => _practise(m, round),
                  ),
                ),
              const SizedBox(height: 12),
              Text('Step 2: Pocket card', style: text.titleMedium),
              for (final line in m.card) Card(child: ListTile(leading: const Icon(Icons.bookmark), title: Text(line))),
              OutlinedButton(onPressed: _busy ? null : () => _card(m), child: Text(m.card.isEmpty ? 'Make my card' : 'Update my card')),
              const SizedBox(height: 12),
              Text('Step 3: After the real talk', style: text.titleMedium),
              if (m.lesson.isNotEmpty) Card(child: Padding(padding: const EdgeInsets.all(12), child: Text(m.lesson))),
              OutlinedButton(onPressed: _busy ? null : () => _reality(m), child: const Text('Tell the coach what happened')),
            ]),
          );
        },
      );
}
