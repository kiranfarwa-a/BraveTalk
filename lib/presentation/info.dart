import 'package:flutter/material.dart';

import '../data/demo_data.dart';
import '../logic/store.dart';
import 'account.dart';

class ProgressScreen extends StatelessWidget {
  const ProgressScreen({super.key, required this.store});
  final Store store;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final practised = store.vivas.reversed.where((v) => v.attempts.isNotEmpty).toList();
    return ListView(padding: const EdgeInsets.all(16), children: [
      Text('My progress', style: text.headlineSmall),
      if (practised.isEmpty) const Card(child: ListTile(title: Text('No attempts yet'))),
      for (final v in practised) ...[
        const SizedBox(height: 16),
        Text(v.title, style: text.titleLarge),
        if (v.topics.isNotEmpty) Text('Topic mastery (weakest first)', style: text.titleSmall),
        for (final t in v.topics.entries.toList()..sort((a, b) => a.value.compareTo(b.value)))
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('${t.key} · ${t.value}/10 · ${t.value >= 8 ? 'Strong' : t.value >= 6 ? 'Okay' : 'Needs practice'}'),
              LinearProgressIndicator(
                value: t.value / 10,
                minHeight: 10,
                color: t.value >= 8 ? Colors.green : t.value >= 6 ? Colors.orange : Colors.red,
              ),
            ]),
          ),
        const SizedBox(height: 8),
        Text('Attempts', style: text.titleSmall),
        for (final (i, score) in v.attempts.indexed)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Row(children: [
              SizedBox(width: 80, child: Text('Try ${i + 1}')),
              Expanded(child: LinearProgressIndicator(value: score / 100, minHeight: 12)),
              SizedBox(width: 56, child: Text(' $score%')),
            ]),
          ),
      ],
    ]);
  }
}

class TipsScreen extends StatelessWidget {
  const TipsScreen({super.key});

  static const tips = {
    'Before the viva': ['Explain your project in 30 seconds.', 'Know why you chose each tool.', 'Know one limitation and one future improvement.'],
    'During the viva': ['Listen to the full question.', 'Answer first, then give an example.', 'Speak slowly.'],
    'When you do not know': ['Say: "I am not sure, but I think..."', 'Ask politely: "Could you repeat the question?"', 'Never invent an answer.'],
  };

  @override
  Widget build(BuildContext context) => ListView(padding: const EdgeInsets.all(16), children: [
        Text('Viva tips', style: Theme.of(context).textTheme.headlineSmall),
        for (final group in tips.entries)
          Card(
            child: ExpansionTile(title: Text(group.key), children: [for (final t in group.value) ListTile(leading: const Icon(Icons.check), title: Text(t))]),
          ),
      ]);
}

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key, required this.store});
  final Store store;

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  late final _key = TextEditingController(text: widget.store.apiKey);

  @override
  void dispose() {
    _key.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ListView(padding: const EdgeInsets.all(16), children: [
        Text('Settings', style: Theme.of(context).textTheme.headlineSmall),
        const SizedBox(height: 12),
        if (widget.store.firebaseReady) const ListTile(leading: Icon(Icons.cloud_done), title: Text('Connected through Firebase AI Logic')),
        if (!widget.store.firebaseReady) ...[
        TextField(controller: _key, obscureText: true, decoration: const InputDecoration(labelText: 'Gemini API key')),
        const SizedBox(height: 8),
        FilledButton(
          onPressed: () async {
            await widget.store.saveKey(_key.text.trim());
            if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Saved')));
          },
          child: const Text('Save'),
        ),
        ],
        if (widget.store.cloud != null) ...[const Divider(), AccountSection(store: widget.store)],
        const Divider(),
        OutlinedButton.icon(
          icon: const Icon(Icons.dataset_outlined),
          label: const Text('Load demo data'),
          onPressed: () async {
            await widget.store.loadDemoData();
            if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('${demoVivas(DateTime.now()).length} sample vivas added')));
          },
        ),
        const Divider(),
        const ListTile(title: Text('Plans (proposed, not sold yet)'), subtitle: Text('Free: basic practice.\nStudent Pro and University plans: future work.')),
        const Text('Your project text, uploaded PDFs and answers are sent to Google Gemini. A cloud backup is saved in Firebase. AI scores can be wrong.'),
      ]);
}
