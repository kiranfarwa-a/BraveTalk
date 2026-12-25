import 'package:flutter/material.dart';

import '../data.dart';

class LearnScreen extends StatelessWidget {
  const LearnScreen({super.key});

  @override
  Widget build(BuildContext context) => ListView(padding: const EdgeInsets.all(16), children: [
        Text('Learn', style: Theme.of(context).textTheme.headlineSmall),
        const Text('Short tips and useful phrases. Works without internet.'),
        const SizedBox(height: 12),
        for (final lesson in lessons.entries)
          Card(
            child: ExpansionTile(
              leading: const Icon(Icons.lightbulb_outline),
              title: Text(lesson.key),
              children: [for (final tip in lesson.value) ListTile(dense: true, leading: const Icon(Icons.check), title: Text(tip))],
            ),
          ),
      ]);
}
