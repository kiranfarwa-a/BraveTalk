/// Strategy pattern: each examiner adapts the difficulty in its own way.
abstract class ExaminerStrategy {
  const ExaminerStrategy();
  String get name;
  String get behaviour;
  int get start => 2;
  int get lowest => 1;
  int get highest => 5;

  int next(int level, String action) => (level + (action == 'harder' ? 1 : (action == 'easier' ? -1 : 0))).clamp(lowest, highest);

  static const all = <ExaminerStrategy>[Friendly(), Normal(), Strict()];
  static ExaminerStrategy named(String name) => all.firstWhere((s) => s.name == name, orElse: () => const Normal());
}

class Friendly extends ExaminerStrategy {
  const Friendly();
  @override
  String get name => 'Friendly';
  @override
  String get behaviour => 'encouraging and patient';
  @override
  int get highest => 3;
}

class Normal extends ExaminerStrategy {
  const Normal();
  @override
  String get name => 'Normal';
  @override
  String get behaviour => 'neutral and professional';
}

class Strict extends ExaminerStrategy {
  const Strict();
  @override
  String get name => 'Strict';
  @override
  String get behaviour => 'demanding: asks why and how, challenges vague answers, stays respectful';
  @override
  int get start => 3;
  @override
  int get lowest => 2;
}
