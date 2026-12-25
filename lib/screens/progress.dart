import 'package:flutter/material.dart';

import '../store.dart';

class ProgressScreen extends StatelessWidget {
  const ProgressScreen({super.key, required this.store});
  final Store store;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final sessions = store.sessions;
    return ListView(padding: const EdgeInsets.all(16), children: [
      Text('My progress', style: text.headlineSmall),
      const SizedBox(height: 12),
      if (sessions.isEmpty) const Card(child: ListTile(title: Text('No practice yet'), subtitle: Text('Your scores will appear here.'))),
      for (final s in sessions.reversed)
        Card(
          child: ListTile(
            title: Text(s.goal),
            subtitle: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(s.date),
              const SizedBox(height: 6),
              LinearProgressIndicator(value: s.score / 10, minHeight: 8),
            ]),
            trailing: Text('${s.score}/10', style: text.titleMedium),
          ),
        ),
      const SizedBox(height: 16),
      Text('Coach memory: what to improve', style: text.titleMedium),
      if (store.memory.isEmpty) const Text('Nothing yet'),
      for (final m in store.memory) ListTile(leading: const Icon(Icons.flag_outlined), title: Text(m)),
    ]);
  }
}
