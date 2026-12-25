import 'package:flutter/material.dart';

import '../store.dart';
import 'mission.dart';
import 'setup.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key, required this.store, required this.goTo});
  final Store store;
  final void Function(int) goTo;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    Widget stat(String label, String value) => Expanded(
          child: Card(child: Padding(padding: const EdgeInsets.all(12), child: Column(children: [Text(value, style: text.headlineSmall), Text(label)]))),
        );
    Widget step(IconData icon, String title, String body) =>
        Card(child: ListTile(leading: CircleAvatar(child: Icon(icon)), title: Text(title), subtitle: Text(body)));
    return ListView(padding: const EdgeInsets.all(16), children: [
      Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          gradient: const LinearGradient(colors: [Color(0xFF5B3DF5), Color(0xFF9B5CF6)]),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('BraveTalk', style: text.headlineMedium?.copyWith(color: Colors.white, fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          const Text('Have a real conversation coming? Prepare for it in Urdu or English.', style: TextStyle(color: Colors.white)),
          const SizedBox(height: 16),
          FilledButton.tonal(
            onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => NewMissionScreen(store: store))),
            child: const Text('Prepare my real conversation'),
          ),
        ]),
      ),
      if (store.apiKey.isEmpty)
        Card(
          child: ListTile(leading: const Icon(Icons.key), title: const Text('Add your API key to begin'), trailing: const Icon(Icons.chevron_right), onTap: () => goTo(4)),
        ),
      for (final m in store.missions.reversed)
        Card(
          child: ListTile(
            leading: CircleAvatar(child: Text('${m.readiness}')),
            title: Text(m.goal),
            subtitle: Text('${m.person} · ${m.when} · ${m.readiness}% ready'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => MissionScreen(store: store, id: m.id))),
          ),
        ),
      const SizedBox(height: 8),
      Row(children: [stat('Sessions', '${store.sessions.length}'), stat('Average', store.average.toStringAsFixed(1)), stat('Best', '${store.best}')]),
      const SizedBox(height: 12),
      Text('How the AI coach works', style: text.titleMedium),
      step(Icons.map_outlined, '1. Plans', 'Builds a scene and difficulty from your goal and weak points.'),
      step(Icons.psychology_outlined, '2. Decides', 'After every reply it pushes back, eases off, coaches or ends.'),
      step(Icons.bookmark_outline, '3. Remembers', 'Saves what to improve for your next practice.'),
      const SizedBox(height: 8),
      OutlinedButton.icon(
        onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => SetupScreen(store: store))),
        icon: const Icon(Icons.edit),
        label: const Text('Create my own scenario'),
      ),
    ]);
  }
}
