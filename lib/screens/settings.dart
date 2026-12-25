import 'package:flutter/material.dart';

import '../store.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key, required this.store});
  final Store store;

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  late final _key = TextEditingController(text: widget.store.apiKey);
  late final _person = TextEditingController(text: widget.store.person);
  late String _language = widget.store.language;

  @override
  void dispose() {
    _key.dispose();
    _person.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    await widget.store.save('key', _key.text.trim());
    await widget.store.save('person', _person.text.trim());
    await widget.store.save('language', _language);
    if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Saved')));
  }

  @override
  Widget build(BuildContext context) => ListView(padding: const EdgeInsets.all(16), children: [
        Text('Settings', style: Theme.of(context).textTheme.headlineSmall),
        const SizedBox(height: 12),
        TextField(controller: _key, obscureText: true, decoration: const InputDecoration(labelText: 'Gemini API key')),
        const SizedBox(height: 12),
        TextField(controller: _person, decoration: const InputDecoration(labelText: 'Default person for my own scenarios')),
        const SizedBox(height: 12),
        SegmentedButton<String>(
          segments: const [ButtonSegment(value: 'en-US', label: Text('English')), ButtonSegment(value: 'ur-PK', label: Text('اردو'))],
          selected: {_language},
          onSelectionChanged: (s) => setState(() => _language = s.first),
        ),
        const SizedBox(height: 16),
        FilledButton(onPressed: _save, child: const Text('Save')),
        TextButton(onPressed: widget.store.clearHistory, child: const Text('Clear history and coach memory')),
        const Divider(),
        const Text('Your key is saved only on this phone. Your practice text is sent to Google Gemini. BraveTalk is for practice, not professional advice.'),
      ]);
}
