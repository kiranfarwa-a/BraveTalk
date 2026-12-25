import 'package:flutter/material.dart';

import '../agent.dart';

class ReportScreen extends StatelessWidget {
  const ReportScreen({super.key, required this.report, required this.goal, this.habits = ''});
  final String habits;
  final Report report;
  final String goal;

  @override
  Widget build(BuildContext context) {
    Widget item(IconData icon, String title, String body) => Card(child: ListTile(leading: Icon(icon), title: Text(title), subtitle: Text(body)));
    return Scaffold(
      appBar: AppBar(title: const Text('Coach report')),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        Center(
          child: SizedBox(
            width: 140,
            height: 140,
            child: Stack(fit: StackFit.expand, children: [
              CircularProgressIndicator(value: report.score / 10, strokeWidth: 12, backgroundColor: Colors.black12),
              Center(child: Text('${report.score}/10', style: Theme.of(context).textTheme.headlineMedium)),
            ]),
          ),
        ),
        const SizedBox(height: 12),
        Text(goal, textAlign: TextAlign.center),
        const SizedBox(height: 12),
        if (habits.isNotEmpty) item(Icons.graphic_eq, 'Speaking habits', habits),
        item(Icons.thumb_up_outlined, 'Strength', report.strength),
        item(Icons.flag_outlined, 'Improve', report.weakness),
        item(Icons.format_quote, 'Better sentence', report.betterSentence),
        item(Icons.next_plan_outlined, 'Next practice', report.nextPractice),
        const SizedBox(height: 12),
        FilledButton(onPressed: () => Navigator.pop(context), child: const Text('Done')),
      ]),
    );
  }
}
