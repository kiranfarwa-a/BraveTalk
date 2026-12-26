import 'package:flutter/material.dart';

import '../domain/examiner_strategy.dart';
import '../logic/agent.dart';
import '../logic/store.dart';
import '../domain/viva.dart';
import 'exam.dart';
import 'presentation.dart';

void showMessage(BuildContext context, String text) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));

class NewVivaScreen extends StatefulWidget {
  const NewVivaScreen({super.key, required this.store});
  final Store store;

  @override
  State<NewVivaScreen> createState() => _NewVivaScreenState();
}

class _NewVivaScreenState extends State<NewVivaScreen> {
  final _title = TextEditingController();
  final _details = TextEditingController();
  String _language = 'en-US';

  @override
  void dispose() {
    _title.dispose();
    _details.dispose();
    super.dispose();
  }

  Future<void> _create() async {
    if (_title.text.trim().isEmpty) return showMessage(context, 'Write your project or subject.');
    final viva = Viva(id: '${DateTime.now().microsecondsSinceEpoch}', title: _title.text.trim(), details: _details.text.trim(), language: _language);
    await widget.store.saveViva(viva);
    if (!mounted) return;
    await Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => VivaScreen(store: widget.store, id: viva.id)));
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('New viva practice')),
        body: ListView(padding: const EdgeInsets.all(16), children: [
          TextField(controller: _title, decoration: const InputDecoration(labelText: 'Project or subject')),
          const SizedBox(height: 12),
          TextField(controller: _details, maxLines: 6, decoration: const InputDecoration(labelText: 'Paste details or topics (optional)', alignLabelWithHint: true)),
          const SizedBox(height: 12),
          SegmentedButton<String>(
            segments: const [ButtonSegment(value: 'en-US', label: Text('English')), ButtonSegment(value: 'ur-PK', label: Text('اردو'))],
            selected: {_language},
            onSelectionChanged: (s) => setState(() => _language = s.first),
          ),
          const SizedBox(height: 16),
          FilledButton(onPressed: _create, child: const Text('Save')),
        ]),
      );
}

class VivaScreen extends StatefulWidget {
  const VivaScreen({super.key, required this.store, required this.id});
  final Store store;
  final String id;

  @override
  State<VivaScreen> createState() => _VivaScreenState();
}

class _VivaScreenState extends State<VivaScreen> {
  String _style = 'Normal';
  bool _busy = false;

  Future<void> _run(Future<void> Function() work) async {
    if (!widget.store.aiReady) return showMessage(context, 'Add your API key in Settings first.');
    setState(() => _busy = true);
    try {
      await work();
    } catch (e) {
      if (mounted) showMessage(context, 'Error: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Agent _agent(Viva v) => widget.store.agent(v.language);

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: widget.store,
        builder: (context, _) {
          final found = widget.store.vivas.where((v) => v.id == widget.id);
          if (found.isEmpty) return const Scaffold();
          final v = found.first;
          final text = Theme.of(context).textTheme;
          return Scaffold(
            appBar: AppBar(title: Text(v.title), actions: [
              IconButton(
                tooltip: 'Delete',
                icon: const Icon(Icons.delete_outline),
                onPressed: () async {
                  Navigator.pop(context);
                  await widget.store.deleteViva(v.id);
                },
              ),
            ]),
            body: ListView(padding: const EdgeInsets.all(16), children: [
              LinearProgressIndicator(value: v.readiness / 100, minHeight: 12),
              Text('${v.readiness}% ready (best ${v.best}%)', style: text.titleMedium),
              const SizedBox(height: 16),
              Text('Choose your examiner', style: text.titleMedium),
              const SizedBox(height: 8),
              SegmentedButton<String>(
                segments: [for (final s in ExaminerStrategy.all) ButtonSegment(value: s.name, label: Text(s.name))],
                selected: {_style},
                onSelectionChanged: (s) => setState(() => _style = s.first),
              ),
              const SizedBox(height: 12),
              FilledButton.icon(
                icon: const Icon(Icons.mic),
                label: const Text('Start viva (5 questions)'),
                onPressed: _busy
                    ? null
                    : () => _run(() async {
                          final agent = _agent(v);
                          await agent.start(v.brief, _style, weakTopics: v.weak);
                          if (!context.mounted) return;
                          await Navigator.push(context, MaterialPageRoute(builder: (_) => ExamScreen(agent: agent, viva: v, store: widget.store)));
                        }),
              ),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                icon: const Icon(Icons.co_present),
                label: const Text('Practise my presentation'),
                onPressed: _busy
                    ? null
                    : () {
                        if (!widget.store.aiReady) return showMessage(context, 'Add your API key in Settings first.');
                        Navigator.push(context,
                            MaterialPageRoute(builder: (_) => PresentationScreen(agent: _agent(v), viva: v, store: widget.store, style: _style)));
                      },
              ),
              if (_busy) const Padding(padding: EdgeInsets.all(8), child: Center(child: CircularProgressIndicator())),
              const SizedBox(height: 16),
              Text('Weak topics', style: text.titleMedium),
              if (v.weak.isEmpty) const Text('None found yet'),
              Wrap(spacing: 8, children: [for (final t in v.weak) Chip(label: Text(t))]),
              const SizedBox(height: 16),
              Text('Revision card', style: text.titleMedium),
              for (final line in v.card) Card(child: ListTile(leading: const Icon(Icons.bookmark_outline), title: Text(line))),
              OutlinedButton(
                onPressed: _busy
                    ? null
                    : () => _run(() async {
                          v.card = await _agent(v).revisionCard(v.brief, v.weak);
                          await widget.store.saveViva(v);
                        }),
                child: const Text('Make revision card'),
              ),
            ]),
          );
        },
      );
}
