/// A real conversation the user has coming up.
class Mission {
  Mission({required this.id, required this.goal, required this.person, required this.fear, required this.when, required this.language,
      Map<String, int>? scores, List<String>? card, this.outcome = '', this.lesson = ''})
      : scores = scores ?? {},
        card = card ?? [];

  final String id, goal, person, fear, when, language;
  final Map<String, int> scores;
  List<String> card;
  String outcome, lesson;

  static const rounds = {
    'Kind': 'friendly, patient and willing to listen',
    'Busy': 'in a hurry, distracted, interrupts and wants you to be brief',
    'Strict': 'doubtful, firm, asks hard questions and first says no (but stays respectful)',
  };

  /// 0-100, computed by the app from the best score of all three rounds.
  int get readiness => (rounds.keys.fold(0, (sum, r) => sum + (scores[r] ?? 0)) * 100 / (rounds.length * 10)).round();

  Map<String, dynamic> toJson() =>
      {'id': id, 'goal': goal, 'person': person, 'fear': fear, 'when': when, 'language': language, 'scores': scores, 'card': card, 'outcome': outcome, 'lesson': lesson};

  factory Mission.fromJson(Map<String, dynamic> j) => Mission(
      id: j['id'], goal: j['goal'], person: j['person'], fear: j['fear'], when: j['when'], language: j['language'],
      scores: Map<String, int>.from(j['scores']), card: List<String>.from(j['card']), outcome: j['outcome'], lesson: j['lesson']);
}

final _filler = RegExp(r'(?<!\p{L})(um+|uh+|hmm+|like|actually|basically|you know|i mean|matlab|مطلب)(?!\p{L})', caseSensitive: false, unicode: true);

/// Counts common filler words on the phone, without AI.
int countFillers(String text) => _filler.allMatches(text).length;
