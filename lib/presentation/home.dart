import 'package:flutter/material.dart';

import '../logic/store.dart';
import 'viva_screens.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key, required this.store});
  final Store store;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    void open(Widget page) => Navigator.push(context, MaterialPageRoute(builder: (_) => page));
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
          const Text('Viva or presentation coming? Practise with an AI examiner today.', style: TextStyle(color: Colors.white)),
          const SizedBox(height: 16),
          FilledButton.tonal(onPressed: () => open(NewVivaScreen(store: store)), child: const Text('New practice')),
        ]),
      ),
      if (!store.aiReady) const Card(child: ListTile(leading: Icon(Icons.key), title: Text('Add your API key in Settings to begin'))),
      const SizedBox(height: 12),
      Text('My vivas', style: text.titleMedium),
      if (store.vivas.isEmpty)
        const Card(child: ListTile(title: Text('Nothing yet'), subtitle: Text('Add your project or subject to start.'))),
      for (final v in store.vivas.reversed)
        Card(
          child: ListTile(
            leading: CircleAvatar(child: Text('${v.readiness}')),
            title: Text(v.title),
            subtitle: Text('${v.readiness}% ready · ${v.attempts.length} attempts'
                '${(v.daysLeft(DateTime.now()) ?? -1) >= 0 ? ' · ${v.daysLeft(DateTime.now())} days left' : ''}'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => open(VivaScreen(store: store, id: v.id)),
          ),
        ),
    ]);
  }
}
