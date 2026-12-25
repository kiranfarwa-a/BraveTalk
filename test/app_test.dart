import 'dart:convert';

import 'package:bravetalk/agent.dart';
import 'package:bravetalk/main.dart';
import 'package:bravetalk/store.dart';
import 'package:bravetalk/viva.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('examiner adapts, survives a busy model and finds weak topics', () async {
    var busy = 3;
    final replies = <Map<String, Object>>[
      {'question': 'What is your project?'},
      {'topic': 'Overview', 'score': 8, 'feedback': 'Good', 'model_answer': 'x', 'action': 'harder', 'next_question': 'Why Flutter?'},
      {'topic': 'Flutter', 'score': 4, 'feedback': 'Vague', 'model_answer': 'y', 'action': 'easier', 'next_question': 'What is a widget?'},
    ];
    final client = MockClient((request) async {
      if (request.method == 'GET') {
        return http.Response(jsonEncode({'models': [for (final n in ['models/gemini-2.0-flash', 'models/gemini-2.5-flash']) {'name': n, 'supportedGenerationMethods': ['generateContent']}]}), 200);
      }
      if (busy > 0) {
        busy--;
        return http.Response(jsonEncode({'error': {'message': 'high demand'}}), 503);
      }
      return http.Response(jsonEncode({'candidates': [{'content': {'parts': [{'text': jsonEncode(replies.removeAt(0))}]}}]}), 200);
    });
    final agent = Agent(apiKey: 'fake', client: client, wait: Duration.zero);
    expect(await agent.start('BraveTalk', 'Normal', questions: 2), 'What is your project?');
    await agent.answer('A viva app');
    expect(agent.difficulty, 3);
    await agent.answer('Because');
    expect(agent.difficulty, 2);
    expect(agent.finished, true);

    final viva = Viva(id: '1', title: 't', details: '', language: 'en-US')..finish(agent.answers);
    expect(viva.readiness, 60);
    expect(viva.weak, ['Flutter']);
    expect(Viva.fromJson(viva.toJson()).weak, ['Flutter']);
    expect(countFillers('Um, I like, you know, unlikely'), 3);
  });

  testWidgets('a student can add a viva and open every tab', (tester) async {
    tester.view.physicalSize = const Size(360, 740);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(BraveTalkApp(store: Store(await SharedPreferences.getInstance())));
    await tester.tap(find.text('New viva practice'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, 'Database Systems');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(find.text('Start viva (5 questions)'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    for (final tab in ['Progress', 'Tips', 'Settings', 'My vivas']) {
      await tester.tap(find.widgetWithText(NavigationDestination, tab));
      await tester.pumpAndSettle();
    }
    expect(find.text('Database Systems'), findsOneWidget);
  });
}
