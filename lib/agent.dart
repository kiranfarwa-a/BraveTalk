import 'dart:convert';

import 'package:http/http.dart' as http;

/// Agentic core: plan, then observe-decide-act on every turn, then reflect and remember.
class Agent {
  Agent({required this.apiKey, this.language = 'en-US', List<String>? memory, http.Client? client, this.wait = const Duration(milliseconds: 1500)})
      : memory = memory ?? [],
        _client = client ?? http.Client();

  static const _api = 'https://generativelanguage.googleapis.com/v1beta/';
  static const _rules = 'You are BraveTalk, a supportive conversation-practice coach. Use simple language. '
      'Stay respectful: never insult or threaten. If the user mentions self-harm or real danger, '
      'stop the role play, set action to end, and kindly urge them to contact a trusted person or emergency services now. '
      'Reply with JSON only.';
  static const _urdu = ' Write every text value in simple Urdu script, but keep JSON keys and the action value in English.';

  final String apiKey;
  final String language;
  final List<String> memory;
  final Duration wait;
  final http.Client _client;
  List<String> _models = [];

  String goal = '';
  String role = '';
  String scene = '';
  String success = '';
  int difficulty = 2;
  final List<Map<String, String>> history = [];

  Map<String, String> get _headers => {'Content-Type': 'application/json', 'x-goog-api-key': apiKey};

  Future<void> _findModels() async {
    final res = await _client.get(Uri.parse('${_api}models?pageSize=200'), headers: _headers);
    final data = jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;
    if (res.statusCode != 200) throw AgentError(data['error']?['message'] ?? 'Request failed');
    final flash = RegExp(r'gemini-[\d.]+-flash');
    final skip = RegExp('image|tts|audio|live|preview|exp');
    final names = [
      for (final m in (data['models'] as List? ?? []))
        if ((m['supportedGenerationMethods'] as List? ?? []).contains('generateContent') &&
            flash.hasMatch(m['name']) &&
            !skip.hasMatch(m['name']))
          m['name'] as String
    ];
    if (names.isEmpty) throw AgentError('No Gemini Flash model is available for this key');
    double version(String n) => double.tryParse(RegExp(r'gemini-(\d+(\.\d+)?)').firstMatch(n)?.group(1) ?? '') ?? 0;
    int lite(String n) => n.contains('lite') ? 1 : 0;
    names.sort((a, b) => lite(a) != lite(b) ? lite(b) - lite(a) : version(b).compareTo(version(a)));
    _models = names.take(4).toList();
  }

  /// A busy model is retried once, then the next model is tried.
  Future<Map<String, dynamic>> _think(String task) async {
    if (_models.isEmpty) await _findModels();
    final body = jsonEncode({
      'systemInstruction': {'parts': [{'text': language == 'ur-PK' ? _rules + _urdu : _rules}]},
      'contents': [{'role': 'user', 'parts': [{'text': task}]}],
      'generationConfig': {'responseMimeType': 'application/json'},
    });
    var error = 'Request failed';
    for (final model in List<String>.of(_models)) {
      for (var attempt = 1; attempt <= 2; attempt++) {
        final res = await _client.post(Uri.parse('$_api$model:generateContent'), headers: _headers, body: body);
        final data = jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;
        if (res.statusCode == 200) {
          final parts = data['candidates'][0]['content']['parts'] as List;
          return jsonDecode(parts.map((p) => p['text'] ?? '').join()) as Map<String, dynamic>;
        }
        error = data['error']?['message'] ?? error;
        if (![404, 429, 500, 503].contains(res.statusCode)) throw AgentError(error);
        if (res.statusCode == 404 || res.statusCode == 429) break;
        await Future<void>.delayed(wait * attempt);
      }
    }
    throw AgentError(error);
  }

  static int _clamp(Object? value, int low, int high) => (num.tryParse('$value')?.round() ?? low).clamp(low, high);

  Future<String> plan(String userGoal, String person) async {
    final p = await _think('Plan a practice conversation. User goal: $userGoal\n'
        '${person.isEmpty ? '' : 'You must play this person and use exactly this name as the role: ${jsonEncode(person)}\n'}'
        'Weak points from earlier sessions: ${jsonEncode(memory)}\n'
        'Choose who you will play and a starting difficulty that trains those weak points.\n'
        'JSON: {"role": string, "scene": string, "difficulty": 1-5, "opening": string, "success": string}');
    goal = userGoal;
    role = '${p['role']}';
    scene = '${p['scene']}';
    success = '${p['success']}';
    difficulty = _clamp(p['difficulty'], 1, 5);
    history
      ..clear()
      ..add({'who': 'them', 'text': '${p['opening']}'});
    return '${p['opening']}';
  }

  Future<Turn> turn(String message) async {
    final next = [...history, {'who': 'user', 'text': message}];
    final d = await _think('You play: $role. Scene: $scene. User goal: $goal. Success means: $success. '
        'Current difficulty: $difficulty/5.\nConversation: ${jsonEncode(next)}\n'
        "Observe the user's last reply, then decide ONE action: continue, push_back (they are doing well), "
        'ease_off (they are struggling), coach (give a tip), or end (goal reached or clearly over).\n'
        'JSON: {"observation": string, "score": 1-10, "action": string, "reply": string, "tip": string}');
    final step = d['action'] == 'push_back' ? 1 : (d['action'] == 'ease_off' ? -1 : 0);
    difficulty = _clamp(difficulty + step, 1, 5);
    history
      ..clear()
      ..addAll(next)
      ..add({'who': 'them', 'text': '${d['reply']}'});
    return Turn('${d['reply']}', '${d['action']}', '${d['observation']}', '${d['tip'] ?? ''}', _clamp(d['score'], 1, 10));
  }

  Future<String> hint() async {
    final h = await _think('Suggest one short, confident reply the user could say next. Goal: $goal. '
        'Conversation: ${jsonEncode(history)}\nJSON: {"suggestion": string}');
    return '${h['suggestion']}';
  }

  Future<Report> reflect() async {
    final r = await _think('Review this practice. Goal: $goal. Conversation: ${jsonEncode(history)}\n'
        'JSON: {"score": 1-10, "strength": string, "weakness": string, "better_sentence": string, "next_practice": string}');
    memory.add('${r['weakness']}');
    if (memory.length > 10) memory.removeAt(0);
    return Report(_clamp(r['score'], 1, 10), '${r['strength']}', '${r['weakness']}', '${r['better_sentence']}', '${r['next_practice']}');
  }
}

class Turn {
  Turn(this.reply, this.action, this.observation, this.tip, this.score);
  final String reply, action, observation, tip;
  final int score;
}

class Report {
  Report(this.score, this.strength, this.weakness, this.betterSentence, this.nextPractice);
  final int score;
  final String strength, weakness, betterSentence, nextPractice;
}

class AgentError implements Exception {
  AgentError(this.message);
  final String message;
  @override
  String toString() => message;
}
