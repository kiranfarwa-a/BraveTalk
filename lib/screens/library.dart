import 'package:flutter/material.dart';

import '../data.dart';
import '../store.dart';
import 'setup.dart';

class LibraryScreen extends StatelessWidget {
  const LibraryScreen({super.key, required this.store});
  final Store store;

  @override
  Widget build(BuildContext context) {
    void open([Scenario? s]) => Navigator.push(context, MaterialPageRoute(builder: (_) => SetupScreen(store: store, scenario: s)));
    final text = Theme.of(context).textTheme;
    return ListView(padding: const EdgeInsets.all(16), children: [
      Text('Scenario library', style: text.headlineSmall),
      const SizedBox(height: 8),
      FilledButton.icon(onPressed: open, icon: const Icon(Icons.add), label: const Text('My own scenario')),
      for (final c in categories) ...[
        const SizedBox(height: 16),
        Text(c.name, style: text.titleMedium),
        for (final s in c.scenarios)
          Card(
            child: ListTile(
              leading: CircleAvatar(backgroundColor: c.color, foregroundColor: Colors.white, child: Icon(c.icon)),
              title: Text(s.title),
              subtitle: Text('${s.person} · ${s.level}'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => open(s),
            ),
          ),
      ],
    ]);
  }
}
