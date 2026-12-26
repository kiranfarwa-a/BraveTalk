import 'dart:convert';

import '../data/ai_gateway.dart';
import '../domain/examiner_strategy.dart';
import '../domain/models.dart';

export '../domain/models.dart';

/// Agent loop with three roles: Planner, Examiner and Coach.
class Agent {
  Agent(this.ai, {this.language = 'en-US'});
  final AiGateway ai;
  final String language;

  Future<Map<String, dynamic>> _think(String task) => ai.ask(language == 'ur-PK'
      ? '$task\nWrite every text value in simple Urdu script, but keep JSON keys, the action value and technical terms in English.'
      : task);

  static int _clamp(Object? value, int low, int high) => (num.tryParse('$value')?.round() ?? low).clamp(low, high);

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
    difficulty = ExaminerStrategy.named(examiner).start;
    final q = await _think('Role: Planner. Start a viva. Examiner style: ${ExaminerStrategy.named(style).behaviour}. Difficulty $difficulty/5.\n'
        'Student project or topic: ${jsonEncode(project)}\n'
        'Weak topics from earlier attempts, test these first: ${jsonEncode(weakTopics)}\n'
        'Ask ONE short question. JSON: {"question": string}');
    return question = '${q['question']}';
  }

  /// Reviews a spoken presentation, then prepares the first question about it.
  Future<Review> review(String projectText, String speech, int seconds, int targetMinutes, String examiner, {int questions = 5}) async {
    final d = await _think('Role: Coach. A student practised a presentation. Project: ${jsonEncode(projectText)}\n'
        'Transcript from speech recognition (ignore small recognition mistakes): ${jsonEncode(speech)}\n'
        'Time used: $seconds seconds. Target: $targetMinutes minutes. Examiner style: ${ExaminerStrategy.named(examiner).behaviour}.\n'
        'Judge only the content and structure. Then ask one question about what was said or missed.\n'
        'JSON: {"score": 0-10, "covered": [string], "missing": [string], "advice": string, "first_question": string}');
    project = '$projectText\nThe student presented: $speech';
    style = examiner;
    total = questions;
    answers.clear();
    difficulty = ExaminerStrategy.named(examiner).start;
    question = '${d['first_question']}';
    List<String> list(Object? v) => [for (final x in (v as List? ?? [])) '$x'];
    return Review(_clamp(d['score'], 0, 10), list(d['covered']), list(d['missing']), '${d['advice']}');
  }

  /// Observe the answer, decide what to do next, then ask.
  Future<Answer> answer(String text) async {
    final d = await _think('Role: Examiner. Viva. Examiner style: ${ExaminerStrategy.named(style).behaviour}. Difficulty $difficulty/5.\n'
        'Project: ${jsonEncode(project)}\nAlready asked: ${jsonEncode([for (final a in answers) a.question])}\n'
        'Question: ${jsonEncode(question)}\nStudent answer: ${jsonEncode(text)}\n'
        'Score the answer honestly. Then decide ONE action: harder (strong answer), easier (weak answer), '
        'follow_up (vague or incomplete), or next_topic (topic is covered). Write the next question to match.\n'
        'JSON: {"topic": string, "score": 0-10, "feedback": string, "model_answer": string, "action": string, "next_question": string}');
    final result = Answer(question, text, '${d['topic']}', _clamp(d['score'], 0, 10), '${d['feedback']}', '${d['model_answer']}', '${d['action']}');
    answers.add(result);
    difficulty = ExaminerStrategy.named(style).next(difficulty, result.action);
    question = '${d['next_question']}';
    return result;
  }

  Future<String> hint() async {
    final h = await _think('Role: Coach. Give a short hint, not the full answer. Project: ${jsonEncode(project)}. Question: ${jsonEncode(question)}\n'
        'JSON: {"hint": string}');
    return '${h['hint']}';
  }

  Future<List<String>> revisionCard(String projectText, List<String> weakTopics) async {
    final c = await _think('Role: Coach. Make a revision card to read just before a viva. Project: ${jsonEncode(projectText)}. '
        'Weak topics: ${jsonEncode(weakTopics)}\nJSON: {"points": [5 short strings]}');
    return [for (final p in c['points'] as List) '$p'];
  }
}
