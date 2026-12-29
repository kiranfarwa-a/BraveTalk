import 'dart:typed_data';

import 'package:bravetalk/data/ai_gateway.dart';

/// Answers like the examiner without using the internet.
class ScriptedGateway implements AiGateway {
  @override
  Future<Map<String, dynamic>> ask(String task, {Uint8List? pdf}) async => {
        'question': 'What problem does your project solve?',
        'topic': 'Project overview',
        'score': 7,
        'feedback': 'Clear answer. Add one example.',
        'model_answer': 'It helps students practise before a viva.',
        'action': 'harder',
        'next_question': 'Why did you choose SQLite?',
        'hint': 'Think about who uses it.',
        'points': ['One', 'Two', 'Three', 'Four', 'Five'],
        'tasks': ['Revise testing', 'Full mock viva'],
        'summary': 'A viva practice app.',
      };
}
