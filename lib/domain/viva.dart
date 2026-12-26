import 'models.dart';

/// One project or subject the student is preparing for.
class Viva {
  Viva({required this.id, required this.title, required this.details, required this.language,
      List<int>? attempts, List<String>? weak, List<String>? card, this.document = '', this.documentName = '',
      this.examDate = '', List<String>? plan, List<int>? done, Map<String, int>? topics})
      : attempts = attempts ?? [],
        weak = weak ?? [],
        card = card ?? [],
        plan = plan ?? [],
        done = done ?? [],
        topics = topics ?? {};

  final String id, title, details, language;
  final List<int> attempts;
  List<String> weak, card;

  /// Summary of the uploaded report or slides, and the file's name.
  String document, documentName;

  /// Viva date as yyyy-mm-dd, the study plan and the finished plan items.
  String examDate;
  List<String> plan;
  List<int> done;

  /// Latest average score (0-10) for every topic asked.
  final Map<String, int> topics;

  String get brief => '$title. $details${document.isEmpty ? '' : '\nFrom the uploaded file: $document'}';

  int? daysLeft(DateTime now) {
    final date = DateTime.tryParse(examDate);
    if (date == null) return null;
    return DateTime.utc(date.year, date.month, date.day).difference(DateTime.utc(now.year, now.month, now.day)).inDays;
  }
  int get readiness => attempts.isEmpty ? 0 : attempts.last;
  int get best => attempts.fold(0, (b, a) => a > b ? a : b);

  /// Readiness is computed by the app: average answer score as a percentage.
  void finish(List<Answer> answers) {
    if (answers.isEmpty) return;
    attempts.add((answers.fold(0, (s, a) => s + a.score) * 10 / answers.length).round());
    final weakNow = {for (final a in answers) if (a.score < 6) a.topic};
    final fixed = {for (final a in answers) if (a.score >= 6) a.topic};
    weak = {...weak.where((t) => !fixed.contains(t)), ...weakNow}.toList();
    for (final topic in {for (final a in answers) a.topic}) {
      final scores = [for (final a in answers) if (a.topic == topic) a.score];
      topics[topic] = (scores.fold(0, (s, x) => s + x) / scores.length).round();
    }
  }

  Map<String, dynamic> toJson() => {
        'id': id, 'title': title, 'details': details, 'language': language, 'attempts': attempts, 'weak': weak, 'card': card,
        'document': document, 'documentName': documentName, 'examDate': examDate, 'plan': plan, 'done': done, 'topics': topics,
      };

  /// Fields added later are optional, so vivas saved by older versions still load.
  factory Viva.fromJson(Map<String, dynamic> j) => Viva(
      id: j['id'], title: j['title'], details: j['details'], language: j['language'],
      attempts: List<int>.from(j['attempts']), weak: List<String>.from(j['weak']), card: List<String>.from(j['card']),
      document: j['document'] ?? '', documentName: j['documentName'] ?? '', examDate: j['examDate'] ?? '',
      plan: List<String>.from(j['plan'] ?? []), done: List<int>.from(j['done'] ?? []),
      topics: Map<String, int>.from(j['topics'] ?? {}));
}

final _filler = RegExp(r'(?<!\p{L})(um+|uh+|hmm+|like|actually|basically|you know|i mean|matlab|مطلب)(?!\p{L})', caseSensitive: false, unicode: true);

int countFillers(String text) => _filler.allMatches(text).length;
