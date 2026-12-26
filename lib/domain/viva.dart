import 'models.dart';

/// One project or subject the student is preparing for.
class Viva {
  Viva({required this.id, required this.title, required this.details, required this.language,
      List<int>? attempts, List<String>? weak, List<String>? card})
      : attempts = attempts ?? [],
        weak = weak ?? [],
        card = card ?? [];

  final String id, title, details, language;
  final List<int> attempts;
  List<String> weak, card;

  String get brief => '$title. $details';
  int get readiness => attempts.isEmpty ? 0 : attempts.last;
  int get best => attempts.fold(0, (b, a) => a > b ? a : b);

  /// Readiness is computed by the app: average answer score as a percentage.
  void finish(List<Answer> answers) {
    if (answers.isEmpty) return;
    attempts.add((answers.fold(0, (s, a) => s + a.score) * 10 / answers.length).round());
    final weakNow = {for (final a in answers) if (a.score < 6) a.topic};
    final fixed = {for (final a in answers) if (a.score >= 6) a.topic};
    weak = {...weak.where((t) => !fixed.contains(t)), ...weakNow}.toList();
  }

  Map<String, dynamic> toJson() =>
      {'id': id, 'title': title, 'details': details, 'language': language, 'attempts': attempts, 'weak': weak, 'card': card};

  factory Viva.fromJson(Map<String, dynamic> j) => Viva(
      id: j['id'], title: j['title'], details: j['details'], language: j['language'],
      attempts: List<int>.from(j['attempts']), weak: List<String>.from(j['weak']), card: List<String>.from(j['card']));
}

final _filler = RegExp(r'(?<!\p{L})(um+|uh+|hmm+|like|actually|basically|you know|i mean|matlab|مطلب)(?!\p{L})', caseSensitive: false, unicode: true);

int countFillers(String text) => _filler.allMatches(text).length;
