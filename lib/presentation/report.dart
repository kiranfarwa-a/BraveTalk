import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';

import '../logic/agent.dart';

class ReportScreen extends StatelessWidget {
  const ReportScreen({super.key, required this.answers, required this.readiness, required this.fillers});
  final List<Answer> answers;
  final int readiness, fillers;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final words = answers.fold(0, (s, a) => s + a.text.split(RegExp(r'\s+')).length);
    return Scaffold(
      appBar: AppBar(title: const Text('Viva report')),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        Center(child: Text('$readiness%', style: text.displayMedium)),
        const Center(child: Text('viva readiness')),
        Card(
          child: ListTile(
            leading: const Icon(Icons.graphic_eq),
            title: const Text('Speaking habits'),
            subtitle: Text('Filler words: $fillers. Average answer: ${answers.isEmpty ? 0 : (words / answers.length).round()} words.'),
          ),
        ),
        for (final a in answers)
          Card(
            child: ExpansionTile(
              leading: CircleAvatar(backgroundColor: a.score < 6 ? Colors.orange.shade200 : Colors.green.shade200, child: Text('${a.score}')),
              title: Text(a.question),
              subtitle: Text(a.topic),
              childrenPadding: const EdgeInsets.all(12),
              expandedCrossAxisAlignment: CrossAxisAlignment.start,
              children: [Text('You said: ${a.text}\n\nFeedback: ${a.feedback}\n\nBetter answer: ${a.modelAnswer}')],
            ),
          ),
        const SizedBox(height: 12),
        OutlinedButton.icon(
          icon: const Icon(Icons.share),
          label: const Text('Share score card'),
          onPressed: () => SharePlus.instance.share(ShareParams(
              text: 'BraveTalk score card\nReadiness: $readiness%\nQuestions answered: ${answers.length}')),
        ),
        FilledButton(onPressed: () => Navigator.pop(context), child: const Text('Done')),
      ]),
    );
  }
}
