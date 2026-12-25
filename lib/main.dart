import 'package:flutter/material.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:speech_to_text/speech_to_text.dart';

import 'agent.dart';

const scenarios = [
  'Ask my teacher for a deadline extension',
  'Answer a job interview question with confidence',
  'Politely say no to a friend who wants to copy my assignment',
  'Tell a teammate they are not doing their share of the work',
  'Negotiate my internship stipend',
];

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(BraveTalkApp(prefs: await SharedPreferences.getInstance()));
}

class BraveTalkApp extends StatelessWidget {
  const BraveTalkApp({super.key, required this.prefs});
  final SharedPreferences prefs;

  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'BraveTalk',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(colorSchemeSeed: const Color(0xFF5B3DF5), useMaterial3: true),
        home: HomeScreen(prefs: prefs),
      );
}

void showError(BuildContext context, Object error) =>
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $error')));

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, required this.prefs});
  final SharedPreferences prefs;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  late final _key = TextEditingController(text: widget.prefs.getString('key'));
  late final _person = TextEditingController(text: widget.prefs.getString('person'));
  final _goal = TextEditingController();
  String _language = 'en-US';
  bool _busy = false;

  Future<void> _start() async {
    final key = _key.text.trim(), goal = _goal.text.trim(), person = _person.text.trim();
    if (key.isEmpty || goal.isEmpty) return showError(context, 'Enter your API key and a goal.');
    setState(() => _busy = true);
    try {
      await widget.prefs.setString('key', key);
      await widget.prefs.setString('person', person);
      final agent = Agent(apiKey: key, language: _language, memory: widget.prefs.getStringList('memory'));
      final opening = await agent.plan(goal, person);
      if (!mounted) return;
      await Navigator.push(context, MaterialPageRoute(builder: (_) => ChatScreen(agent: agent, opening: opening, prefs: widget.prefs)));
    } catch (e) {
      if (mounted) showError(context, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final progress = (widget.prefs.getStringList('progress') ?? []).reversed;
    final memory = widget.prefs.getStringList('memory') ?? [];
    final title = Theme.of(context).textTheme.titleMedium;
    return Scaffold(
      appBar: AppBar(title: const Text('BraveTalk')),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        const Text('Practise difficult conversations with an AI coach'),
        const SizedBox(height: 12),
        TextField(controller: _key, obscureText: true, decoration: const InputDecoration(labelText: 'Gemini API key', border: OutlineInputBorder())),
        const SizedBox(height: 12),
        SegmentedButton<String>(
          segments: const [ButtonSegment(value: 'en-US', label: Text('English')), ButtonSegment(value: 'ur-PK', label: Text('اردو'))],
          selected: {_language},
          onSelectionChanged: (s) => setState(() => _language = s.first),
        ),
        const SizedBox(height: 12),
        TextField(controller: _person, decoration: const InputDecoration(labelText: 'Who are you talking to? (optional)', border: OutlineInputBorder())),
        const SizedBox(height: 12),
        Wrap(spacing: 8, children: [for (final s in scenarios) ActionChip(label: Text(s), onPressed: () => _goal.text = s)]),
        const SizedBox(height: 8),
        TextField(controller: _goal, maxLines: 3, decoration: const InputDecoration(labelText: 'What do you want to practise?', border: OutlineInputBorder())),
        const SizedBox(height: 12),
        FilledButton(onPressed: _busy ? null : _start, child: Text(_busy ? 'Coach is planning...' : 'Start practice')),
        const SizedBox(height: 24),
        Text('My progress', style: title),
        if (progress.isEmpty) const Text('No practice yet'),
        for (final p in progress) Text(p),
        const SizedBox(height: 16),
        Text('Coach memory', style: title),
        if (memory.isEmpty) const Text('Nothing yet'),
        for (final m in memory) Text('• $m'),
        TextButton(
          onPressed: () async {
            await widget.prefs.remove('memory');
            await widget.prefs.remove('progress');
            setState(() {});
          },
          child: const Text('Clear memory'),
        ),
      ]),
    );
  }
}

class ChatScreen extends StatefulWidget {
  const ChatScreen({super.key, required this.agent, required this.opening, required this.prefs});
  final Agent agent;
  final String opening;
  final SharedPreferences prefs;

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final _speech = SpeechToText();
  final _tts = FlutterTts();
  final _input = TextEditingController();
  final List<(String, String)> _messages = [];
  bool _busy = false;
  bool _listening = false;
  String _score = '-';

  Agent get agent => widget.agent;

  @override
  void initState() {
    super.initState();
    _messages.add(('them', widget.opening));
    _say(widget.opening);
  }

  @override
  void dispose() {
    _speech.cancel();
    _tts.stop();
    _input.dispose();
    super.dispose();
  }

  Future<void> _say(String text) async {
    await _tts.setLanguage(agent.language);
    await _tts.speak(text);
  }

  Future<void> _listen() async {
    if (_listening) {
      await _speech.stop();
      return;
    }
    await _tts.stop();
    final ready = await _speech.initialize(
      onStatus: (s) {
        if (mounted) setState(() => _listening = s == 'listening');
      },
      onError: (e) {
        if (mounted) showError(context, e.errorMsg);
      },
    );
    if (!mounted) return;
    if (!ready) return showError(context, 'Voice input is not available. Check the microphone permission.');
    await _speech.listen(
      localeId: agent.language.replaceAll('-', '_'),
      onResult: (r) => _input.text = r.recognizedWords,
    );
  }

  Future<void> _run(Future<void> Function() work) async {
    setState(() => _busy = true);
    try {
      await work();
    } catch (e) {
      if (mounted) showError(context, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _send() async {
    final text = _input.text.trim();
    if (text.isEmpty) return;
    await _run(() async {
      final t = await agent.turn(text);
      if (!mounted) return;
      _input.clear();
      setState(() {
        _score = '${t.score}';
        _messages
          ..add(('you', text))
          ..add(('them', t.reply))
          ..add(('coach', 'Agent decision: ${t.action}. ${t.observation}${t.tip.isEmpty ? '' : '\nTip: ${t.tip}'}'));
      });
      await _say(t.reply);
      if (t.action == 'end') await _finish();
    });
  }

  Future<void> _finish() async {
    final r = await agent.reflect();
    await widget.prefs.setStringList('memory', agent.memory);
    final progress = [...?widget.prefs.getStringList('progress'), '${r.score}/10 - ${agent.goal}'];
    await widget.prefs.setStringList('progress', progress.length > 10 ? progress.sublist(progress.length - 10) : progress);
    if (!mounted) return;
    await showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Coach report'),
        content: SingleChildScrollView(
          child: Text('Score: ${r.score}/10\n\nStrength: ${r.strength}\n\nImprove: ${r.weakness}\n\n'
              'Better sentence: ${r.betterSentence}\n\nNext practice: ${r.nextPractice}'),
        ),
        actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text('Done'))],
      ),
    );
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: Text(agent.role), actions: [TextButton(onPressed: _busy ? null : () => _run(_finish), child: const Text('Finish'))]),
      body: SafeArea(
        child: Column(children: [
          Padding(padding: const EdgeInsets.all(8), child: Text('${agent.scene}\nDifficulty ${agent.difficulty}/5   Last score $_score/10', textAlign: TextAlign.center)),
          if (_busy) const LinearProgressIndicator(),
          Expanded(
            child: ListView(reverse: true, padding: const EdgeInsets.all(12), children: [
              for (final (who, text) in _messages.reversed)
                Align(
                  alignment: who == 'you' ? Alignment.centerRight : Alignment.centerLeft,
                  child: Card(
                    color: who == 'you' ? colors.primaryContainer : (who == 'coach' ? const Color(0xFFFFF3C4) : null),
                    child: Padding(padding: const EdgeInsets.all(12), child: Text(text)),
                  ),
                ),
            ]),
          ),
          TextButton(
            onPressed: _busy
                ? null
                : () => _run(() async {
                      final hint = await agent.hint();
                      if (mounted) setState(() => _messages.add(('coach', 'You could say: $hint')));
                    }),
            child: const Text('Help me reply'),
          ),
          Padding(
            padding: const EdgeInsets.all(8),
            child: Row(children: [
              IconButton.filledTonal(onPressed: _busy ? null : _listen, icon: Icon(_listening ? Icons.stop : Icons.mic)),
              const SizedBox(width: 8),
              Expanded(child: TextField(controller: _input, minLines: 1, maxLines: 3, decoration: const InputDecoration(hintText: 'Type or speak', border: OutlineInputBorder()))),
              const SizedBox(width: 8),
              IconButton.filled(onPressed: _busy ? null : _send, icon: const Icon(Icons.send)),
            ]),
          ),
        ]),
      ),
    );
  }
}
