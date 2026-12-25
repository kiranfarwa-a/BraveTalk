import 'dart:convert';

import 'package:http/http.dart' as http;

/// Agentic examiner: asks, observes the answer, decides the next move and remembers weak topics.
class Agent {
  Agent({required this.apiKey, this.language = 'en-US', http.Client? client, this.wait = const Duration(milliseconds: 1500)})
      : _client = client ?? http.Client();

  static const _api = 'https://generativelanguage.googleapis.com/v1beta/';
  static const _rules = 'You are BraveTalk, a fair university viva examiner and coach. Use simple language. '
      'Stay respectful: never insult or threaten. If the user mentions self-harm or real danger, '
      'stop the viva and kindly urge them to contact a trusted person or emergency services now. '
      'Reply with JSON only.';
  static const _urdu = ' Write every text value in simple Urdu script, but keep JSON keys, the action value and technical terms in English.';

  final String apiKey;
  final String language;
  final Duration wait;
  final http.Client _client;
  List<String> _models = [];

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

  static const styles = {
    'Friendly': 'encouraging and patient',
    'Normal': 'neutral and professional',
    'Strict': 'demanding: asks why and how, challenges vague answers, stays respectful',
  };

  String project = '';
  String style = 'Normal';
  String question = '';
  int difficulty = 2;
  int total = 5;
  final List<Answer> answers = [];

  bool get finished => answers.length >= total;

  Future<String> start(String projectText, String examiner, {List<String> weakTopics = const [], int questions = 5}) async {
    project = projectText;
    style = examiner;
    total = questions;
    answers.clear();
    difficulty = examiner == 'Strict' ? 3 : 2;
    final q = await _think('Start a viva. Examiner style: ${styles[style]}. Difficulty $difficulty/5.\n'
        'Student project or topic: ${jsonEncode(project)}\n'
        'Weak topics from earlier attempts, test these first: ${jsonEncode(weakTopics)}\n'
        'Ask ONE short question. JSON: {"question": string}');
    return question = '${q['question']}';
  }

  /// Reviews a spoken presentation, then prepares the first question about it.
  Future<Review> review(String projectText, String speech, int seconds, int targetMinutes, String examiner, {int questions = 5}) async {
    final d = await _think('A student practised a presentation. Project: ${jsonEncode(projectText)}\n'
        'Transcript from speech recognition (ignore small recognition mistakes): ${jsonEncode(speech)}\n'
        'Time used: $seconds seconds. Target: $targetMinutes minutes. Examiner style: ${styles[examiner]}.\n'
        'Judge only the content and structure. Then ask one question about what was said or missed.\n'
        'JSON: {"score": 0-10, "covered": [string], "missing": [string], "advice": string, "first_question": string}');
    project = '$projectText\nThe student presented: $speech';
    style = examiner;
    total = questions;
    answers.clear();
    difficulty = examiner == 'Strict' ? 3 : 2;
    question = '${d['first_question']}';
    List<String> list(Object? v) => [for (final x in (v as List? ?? [])) '$x'];
    return Review(_clamp(d['score'], 0, 10), list(d['covered']), list(d['missing']), '${d['advice']}');
  }

  /// Observe the answer, decide what to do next, then ask.
  Future<Answer> answer(String text) async {
    final d = await _think('Viva. Examiner style: ${styles[style]}. Difficulty $difficulty/5.\n'
        'Project: ${jsonEncode(project)}\nAlready asked: ${jsonEncode([for (final a in answers) a.question])}\n'
        'Question: ${jsonEncode(question)}\nStudent answer: ${jsonEncode(text)}\n'
        'Score the answer honestly. Then decide ONE action: harder (strong answer), easier (weak answer), '
        'follow_up (vague or incomplete), or next_topic (topic is covered). Write the next question to match.\n'
        'JSON: {"topic": string, "score": 0-10, "feedback": string, "model_answer": string, "action": string, "next_question": string}');
    final result = Answer(question, text, '${d['topic']}', _clamp(d['score'], 0, 10), '${d['feedback']}', '${d['model_answer']}', '${d['action']}');
    answers.add(result);
    final step = result.action == 'harder' ? 1 : (result.action == 'easier' ? -1 : 0);
    difficulty = _clamp(difficulty + step, 1, 5);
    question = '${d['next_question']}';
    return result;
  }

  Future<String> hint() async {
    final h = await _think('Give a short hint, not the full answer. Project: ${jsonEncode(project)}. Question: ${jsonEncode(question)}\n'
        'JSON: {"hint": string}');
    return '${h['hint']}';
  }

  Future<List<String>> revisionCard(String projectText, List<String> weakTopics) async {
    final c = await _think('Make a revision card to read just before a viva. Project: ${jsonEncode(projectText)}. '
        'Weak topics: ${jsonEncode(weakTopics)}\nJSON: {"points": [5 short strings]}');
    return [for (final p in c['points'] as List) '$p'];
  }
}

class Answer {
  Answer(this.question, this.text, this.topic, this.score, this.feedback, this.modelAnswer, this.action);
  final String question, text, topic, feedback, modelAnswer, action;
  final int score;
}

class Review {
  Review(this.score, this.covered, this.missing, this.advice);
  final int score;
  final List<String> covered, missing;
  final String advice;
}

class AgentError implements Exception {
  AgentError(this.message);
  final String message;
  @override
  String toString() => message;
}
