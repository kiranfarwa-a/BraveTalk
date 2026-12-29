import 'package:file_selector/file_selector.dart';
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
  bool _panel = false;

  Future<void> _upload(Viva v) async {
    const type = XTypeGroup(label: 'PDF', extensions: ['pdf'], mimeTypes: ['application/pdf']);
    final file = await openFile(acceptedTypeGroups: [type]);
    if (file == null || !mounted) return;
    await _run(() async {
      if (await file.length() > 10 * 1024 * 1024) throw 'Choose a PDF smaller than 10 MB.';
      v.document = await _agent(v).readDocument(await file.readAsBytes());
      v.documentName = file.name;
      await widget.store.saveViva(v);
    });
  }

  Future<void> _pickDate(Viva v) async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final saved = DateTime.tryParse(v.examDate);
    final date = await showDatePicker(
        context: context,
        initialDate: saved != null && !saved.isBefore(today) ? saved : today,
        firstDate: today,
        lastDate: today.add(const Duration(days: 365)));
    if (date == null) return;
    v.examDate = date.toIso8601String().substring(0, 10);
    await widget.store.saveViva(v);
  }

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
          final days = v.daysLeft(DateTime.now());
          return Scaffold(
            appBar: AppBar(title: Text(v.title), actions: [
              IconButton(
                tooltip: 'Delete',
                icon: const Icon(Icons.delete_outline),
                onPressed: () async {
                  final yes = await showDialog<bool>(
                    context: context,
                    builder: (context) => AlertDialog(content: const Text('Delete this viva and its progress?'), actions: [
                      TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
                      FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Delete')),
                    ]),
                  );
                  if (yes != true || !context.mounted) return;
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
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Panel viva'),
                subtitle: const Text('Supervisor, External and HOD'),
                value: _panel,
                onChanged: (on) => setState(() => _panel = on),
              ),
              FilledButton.icon(
                icon: const Icon(Icons.mic),
                label: Text('Start viva (${_panel ? 6 : 5} questions)'),
                onPressed: _busy
                    ? null
                    : () => _run(() async {
                          final agent = _agent(v);
                          await agent.start(v.brief, _style, weakTopics: v.weak, withPanel: _panel, topics: v.topics.keys.toList());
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
                            MaterialPageRoute(builder: (_) => PresentationScreen(agent: _agent(v), viva: v, store: widget.store, style: _style, panel: _panel)));
                      },
              ),
              if (_busy) const Padding(padding: EdgeInsets.all(8), child: Center(child: CircularProgressIndicator())),
              const SizedBox(height: 16),
              Text('Report or slides', style: text.titleMedium),
              if (v.documentName.isEmpty)
                const Text('Upload a PDF so questions come from your real project.')
              else
                Card(
                  child: ExpansionTile(
                    leading: const Icon(Icons.picture_as_pdf),
                    title: Text(v.documentName),
                    subtitle: const Text('What the examiner knows'),
                    childrenPadding: const EdgeInsets.all(12),
                    children: [Text(v.document)],
                  ),
                ),
              OutlinedButton.icon(
                icon: const Icon(Icons.upload_file),
                label: Text(v.documentName.isEmpty ? 'Upload PDF' : 'Upload another PDF'),
                onPressed: _busy ? null : () => _upload(v),
              ),
              const SizedBox(height: 16),
              Text('Study plan', style: text.titleMedium),
              Card(
                child: ListTile(
                  leading: const Icon(Icons.event),
                  title: Text(days == null
                      ? 'Set your viva date'
                      : days < 0
                          ? 'Viva date has passed'
                          : days == 0
                              ? 'Your viva is today'
                              : '$days ${days == 1 ? 'day' : 'days'} to your viva'),
                  subtitle: v.examDate.isEmpty ? null : Text(v.examDate),
                  trailing: const Icon(Icons.edit_calendar),
                  onTap: () => _pickDate(v),
                ),
              ),
              for (final (i, task) in v.plan.indexed)
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  controlAffinity: ListTileControlAffinity.leading,
                  title: Text(task),
                  value: v.done.contains(i),
                  onChanged: (on) async {
                    if (on == true) {
                      v.done.add(i);
                    } else {
                      v.done.remove(i);
                    }
                    await widget.store.saveViva(v);
                  },
                ),
              if (days != null && days >= 0)
                OutlinedButton(
                  onPressed: _busy
                      ? null
                      : () => _run(() async {
                            v.plan = await _agent(v).studyPlan(v.brief, v.weak, days);
                            v.done = [];
                            await widget.store.saveViva(v);
                          }),
                  child: Text(v.plan.isEmpty ? 'Make my study plan' : 'Make a new plan'),
                ),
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
