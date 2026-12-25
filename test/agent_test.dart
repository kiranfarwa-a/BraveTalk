import 'dart:convert';

import 'package:bravetalk/agent.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  test('plans, adapts difficulty, survives a busy model and remembers', () async {
    var busy = 3;
    final replies = <Map<String, Object>>[
      {'role': 'Teacher', 'scene': 'Office', 'difficulty': 2, 'opening': 'Yes?', 'success': 'Ask clearly'},
      {'observation': 'Clear', 'score': 8, 'action': 'push_back', 'reply': 'Why?', 'tip': 'Offer a date'},
      {'score': 8, 'strength': 'Polite', 'weakness': 'No new date', 'better_sentence': 'Monday?', 'next_practice': 'Negotiate'},
    ];
    final client = MockClient((request) async {
      if (request.method == 'GET') {
        return http.Response(
            jsonEncode({
              'models': [
                for (final n in ['models/gemini-2.0-flash', 'models/gemini-2.5-flash'])
                  {'name': n, 'supportedGenerationMethods': ['generateContent']}
              ]
            }),
            200);
      }
      if (busy > 0) {
        busy--;
        return http.Response(jsonEncode({'error': {'message': 'high demand'}}), 503);
      }
      final text = jsonEncode(replies.removeAt(0));
      return http.Response(jsonEncode({'candidates': [{'content': {'parts': [{'text': text}]}}]}), 200);
    });
    final agent = Agent(apiKey: 'fake', client: client, wait: Duration.zero);

    expect(await agent.plan('Ask for more time', 'Sir'), 'Yes?');
    final turn = await agent.turn('Can I have two more days?');
    expect(turn.score, 8);
    expect(agent.difficulty, 3);
    final report = await agent.reflect();
    expect(report.score, 8);
    expect(agent.memory, ['No new date']);
  });
}
