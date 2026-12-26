import 'dart:convert';
import 'dart:typed_data';

import 'package:bravetalk/data/ai_gateway.dart';
import 'package:bravetalk/data/cloud_backup.dart';
import 'package:bravetalk/data/report_pdf.dart';
import 'package:bravetalk/data/viva_repository.dart';
import 'package:bravetalk/domain/examiner_strategy.dart';
import 'package:bravetalk/logic/agent.dart';
import 'package:bravetalk/main.dart';
import 'package:bravetalk/logic/store.dart';
import 'package:bravetalk/domain/viva.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Answers every request with the same JSON and remembers what was asked.
class FakeGateway implements AiGateway {
  FakeGateway(this.reply);
  final Map<String, dynamic> reply;
  final tasks = <String>[];
  Uint8List? pdf;

  @override
  Future<Map<String, dynamic>> ask(String task, {Uint8List? pdf}) async {
    tasks.add(task);
    this.pdf = pdf;
    return reply;
  }
}

class FakeCloud implements CloudBackup {
  List<Map<String, dynamic>> saved = [];
  @override
  String? email;
  @override
  Future<void> signIn(String email, String password) async => this.email = email;
  @override
  Future<void> signUp(String email, String password) async => this.email = email;
  @override
  Future<void> resetPassword(String email) async {}
  @override
  Future<void> signOut() async => email = null;
  @override
  Future<void> upload(List<Map<String, dynamic>> vivas) async => saved = vivas;
  @override
  Future<List<Map<String, dynamic>>> download() async => saved;
  @override
  Future<void> deleteAccount() async => email = null;
}

void main() {
  test('the three panel members take turns', () async {
    final ai = FakeGateway({'question': 'q', 'topic': 'Design', 'score': 7, 'feedback': 'f', 'model_answer': 'm', 'action': 'next_topic', 'next_question': 'n'});
    final agent = Agent(ai);
    await agent.start('BraveTalk', 'Normal', withPanel: true);
    expect(agent.total, 6);
    final asked = [for (var i = 0; i < 4; i++) (await agent.answer('a')).examiner];
    expect(asked, ['Supervisor', 'External examiner', 'HOD', 'Supervisor']);
    expect(ai.tasks[1], contains('asked by the External examiner'));
  });

  test('reads a document, plans the days left and stores topic scores', () async {
    final ai = FakeGateway({'summary': 'Uses SQLite', 'tasks': ['Revise testing']});
    final agent = Agent(ai);
    final viva = Viva(id: '1', title: 't', details: '', language: 'en-US', examDate: '2027-01-05');
    viva.document = await agent.readDocument(Uint8List.fromList([1, 2]));
    expect(ai.pdf, isNotNull);
    expect(viva.brief, contains('Uses SQLite'));
    expect(viva.daysLeft(DateTime(2026, 12, 31, 23)), 5);
    expect(await agent.studyPlan(viva.brief, [], 5), ['Revise testing']);
    viva.finish([Answer('q', 'a', 'Testing', 4, 'f', 'm', 'easier'), Answer('q', 'a', 'Testing', 8, 'f', 'm', 'harder')]);
    expect(Viva.fromJson(viva.toJson()).topics, {'Testing': 6});
  });

  test('loads a viva saved by the old version', () {
    final viva = Viva.fromJson({'id': '1', 'title': 't', 'details': '', 'language': 'en-US', 'attempts': [50], 'weak': [], 'card': []});
    expect(viva.readiness, 50);
    expect(viva.plan, isEmpty);
    expect(viva.topics, isEmpty);
  });

  test('backs up to the cloud and restores', () async {
    SharedPreferences.setMockInitialValues({});
    final cloud = FakeCloud();
    final store = Store(await SharedPreferences.getInstance(), MemoryVivaRepository(), cloud: cloud);
    await store.saveViva(Viva(id: '1', title: 'Kept', details: '', language: 'en-US'));
    await store.backUp();
    await store.deleteViva('1');
    expect(await store.restore(), 1);
    expect(store.vivas.single.title, 'Kept');
  });

  test('makes a PDF report', () async {
    final bytes = await buildReportPdf(
        title: 'BraveTalk', readiness: 70, fillers: 1, answers: [Answer('Why?', 'Because', 'Design', 7, 'Good', 'x', 'harder', examiner: 'HOD')]);
    expect(String.fromCharCodes(bytes.take(4)), '%PDF');
  });

  test('examiner strategies limit the difficulty and the repository stores data', () async {
    expect(const Friendly().next(3, 'harder'), 3);
    expect(const Strict().next(2, 'easier'), 2);
    expect(const Normal().next(2, 'harder'), 3);
    final repository = MemoryVivaRepository();
    await repository.save(Viva(id: '1', title: 't', details: '', language: 'en-US'));
    expect((await repository.all()).single.title, 't');
    await repository.delete('1');
    expect(await repository.all(), isEmpty);
  });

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
    final agent = Agent(GeminiGateway('fake', client: client, wait: Duration.zero));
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

  test('reviews a presentation and then questions the student', () async {
    final client = MockClient((request) async {
      final body = request.method == 'GET'
          ? {'models': [{'name': 'models/gemini-2.5-flash', 'supportedGenerationMethods': ['generateContent']}]}
          : {'candidates': [{'content': {'parts': [{'text': jsonEncode({'score': 7, 'covered': ['Problem'], 'missing': ['Testing'], 'advice': 'Add testing', 'first_question': 'How did you test it?'})}]}}]};
      return http.Response(jsonEncode(body), 200);
    });
    final agent = Agent(GeminiGateway('fake', client: client, wait: Duration.zero));
    final review = await agent.review('BraveTalk', 'My app helps students', 60, 5, 'Strict');
    expect(review.missing, ['Testing']);
    expect(agent.question, 'How did you test it?');
    expect(agent.difficulty, 3);
  });

  testWidgets('a student can add a viva and open every tab', (tester) async {
    tester.view.physicalSize = const Size(360, 740);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(BraveTalkApp(store: Store(await SharedPreferences.getInstance(), MemoryVivaRepository())));
    await tester.tap(find.text('New practice'));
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
