import 'package:bravetalk/data/demo_data.dart';
import 'package:bravetalk/data/report_pdf.dart';
import 'package:bravetalk/data/viva_repository.dart';
import 'package:bravetalk/domain/models.dart';
import 'package:bravetalk/domain/viva.dart';
import 'package:bravetalk/logic/store.dart';
import 'package:bravetalk/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../test/fakes.dart';

/// System test on an Android device: real screens and real SQLite; only the AI is scripted.
void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  final results = <String, Object>{};

  testWidgets('ST01 complete user journey', (tester) async {
    final repository = SqliteVivaRepository();
    final store = Store(await SharedPreferences.getInstance(), repository, ai: ScriptedGateway());
    await store.load();
    final clock = Stopwatch()..start();
    await tester.pumpWidget(BraveTalkApp(store: store));
    await tester.pumpAndSettle();
    results['first_screen_ms'] = clock.elapsedMilliseconds;
    await binding.convertFlutterSurfaceToImage();

    Future<void> shot(String name) async {
      await tester.pumpAndSettle();
      await binding.takeScreenshot(name);
    }

    Future<void> tap(Finder finder) async {
      await tester.ensureVisible(finder);
      await tester.pumpAndSettle();
      await tester.tap(finder);
      await tester.pumpAndSettle();
    }

    Future<void> tab(String name) => tap(find.widgetWithText(NavigationDestination, name));
    Future<void> scrollTo(Finder finder) async {
      await tester.scrollUntilVisible(finder, 200, scrollable: find.byType(Scrollable).first);
      await tester.ensureVisible(finder);
      await tester.pumpAndSettle();
    }

    await shot('01_home_empty');
    await tab('Settings');
    await scrollTo(find.text('Load demo data'));
    await tap(find.text('Load demo data'));
    await shot('02_settings');

    await tab('My vivas');
    await shot('03_home');
    await tap(find.text('New practice'));
    await tester.enterText(find.byType(TextField).first, 'BraveTalk');
    await tester.enterText(find.byType(TextField).at(1), 'A viva practice app made with Flutter.');
    FocusManager.instance.primaryFocus?.unfocus();
    await shot('04_new_viva');
    await tap(find.text('Save'));
    await shot('05_viva');
    await scrollTo(find.text('Upload PDF'));
    await shot('06_upload_and_plan');
    await tester.pageBack();
    await tester.pumpAndSettle();

    await tap(find.text('BraveTalk').last);
    await tap(find.text('Panel viva'));
    await tap(find.text('Start viva (6 questions)'));
    await shot('07_panel_question');
    await tester.enterText(find.byType(TextField), 'It helps students practise before their viva.');
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pumpAndSettle();
    clock.reset();
    await tap(find.text('Submit answer'));
    results['answer_screen_update_ms'] = clock.elapsedMilliseconds;
    await shot('08_after_answer');
    await tap(find.text('Finish'));
    await shot('09_report');
    await scrollTo(find.text('Done'));
    await shot('10_report_buttons');
    await tap(find.text('Done'));
    await tester.pageBack();
    await tester.pumpAndSettle();

    await tab('Progress');
    await shot('11_progress');
    await tab('Tips');
    await shot('12_tips');

    // Integration: the screens saved into SQLite, and a new repository reads it back.
    final saved = await SqliteVivaRepository().all();
    final mine = saved.singleWhere((v) => v.title == 'BraveTalk');
    expect(mine.attempts, [70]);
    expect(mine.topics, {'Project overview': 7});
    final samples = demoVivas(DateTime.now()).length;
    expect(saved.length, samples + 1);

    // Performance.
    clock.reset();
    for (var i = 0; i < 100; i++) {
      await repository.save(mine..document = 'run $i');
    }
    results['sqlite_100_saves_ms'] = clock.elapsedMilliseconds;
    clock.reset();
    for (var i = 0; i < 100; i++) {
      await repository.all();
    }
    results['sqlite_100_reads_ms'] = clock.elapsedMilliseconds;
    clock.reset();
    await buildReportPdf(
        title: 'BraveTalk',
        readiness: 70,
        fillers: 0,
        answers: [for (var i = 0; i < 20; i++) Answer('Question $i', 'Answer ' * 40, 'Topic', 7, 'Feedback', 'Better answer', 'harder')]);
    results['pdf_20_answers_ms'] = clock.elapsedMilliseconds;
    // Keep the screenshots already stored in reportData.
    binding.reportData = {...?binding.reportData, ...results};

    // Delete needs a confirmation.
    await tab('My vivas');
    await tap(find.text('BraveTalk').last);
    await tap(find.byTooltip('Delete'));
    await shot('13_delete_confirm');
    await tap(find.text('Delete'));
    expect((await repository.all()).length, samples);
  });

  /// Starts the app on an empty database, or on the database left by the last start.
  Future<Store> open(WidgetTester tester, {bool clear = true, String? title}) async {
    final repository = SqliteVivaRepository();
    if (clear) {
      for (final viva in await repository.all()) {
        await repository.delete(viva.id);
      }
    }
    final store = Store(await SharedPreferences.getInstance(), repository, ai: ScriptedGateway());
    await store.load();
    if (title != null) await store.saveViva(Viva(id: '1', title: title, details: 'Details', language: 'en-US'));
    await tester.pumpWidget(BraveTalkApp(store: store));
    await tester.pumpAndSettle();
    return store;
  }

  Future<void> press(WidgetTester tester, Finder finder) async {
    if (finder.evaluate().isEmpty) await tester.scrollUntilVisible(finder, 200, scrollable: find.byType(Scrollable).first);
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  Future<void> answerOnce(WidgetTester tester) async {
    await tester.enterText(find.byType(TextField), 'It helps students practise.');
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pumpAndSettle();
    await press(tester, find.text('Submit answer'));
  }

  testWidgets('ST02 an empty project name is rejected', (tester) async {
    final store = await open(tester);
    await press(tester, find.text('New practice'));
    await press(tester, find.text('Save'));
    expect(find.text('Write your project or subject.'), findsOneWidget);
    expect(store.vivas, isEmpty);
  });

  testWidgets('ST03 an Urdu practice is saved as Urdu', (tester) async {
    final store = await open(tester);
    await press(tester, find.text('New practice'));
    await tester.enterText(find.byType(TextField).first, 'Urdu project');
    FocusManager.instance.primaryFocus?.unfocus();
    await press(tester, find.text('اردو'));
    await press(tester, find.text('Save'));
    expect(store.vivas.single.language, 'ur-PK');
  });

  testWidgets('ST04 the Strict examiner starts at difficulty 3', (tester) async {
    await open(tester, title: 'Strict test');
    await press(tester, find.text('Strict test'));
    await press(tester, find.text('Strict'));
    await press(tester, find.text('Start viva (5 questions)'));
    expect(find.textContaining('Difficulty 3/5'), findsOneWidget);
  });

  testWidgets('ST05 a hint is shown when asked', (tester) async {
    await open(tester, title: 'Hint test');
    await press(tester, find.text('Hint test'));
    await press(tester, find.text('Start viva (5 questions)'));
    await press(tester, find.text('Hint'));
    expect(find.text('Hint: Think about who uses it.'), findsOneWidget);
  });

  testWidgets('ST06 finishing early saves the readiness score', (tester) async {
    final store = await open(tester, title: 'Early finish');
    await press(tester, find.text('Early finish'));
    await press(tester, find.text('Start viva (5 questions)'));
    await answerOnce(tester);
    await press(tester, find.text('Finish'));
    expect(find.text('Viva report'), findsOneWidget);
    expect(store.vivas.single.attempts, [70]);
  });

  testWidgets('ST07 a revision card is made and saved', (tester) async {
    final store = await open(tester, title: 'Card test');
    await press(tester, find.text('Card test'));
    await press(tester, find.text('Make revision card'));
    expect(store.vivas.single.card.length, 5);
  });

  testWidgets('ST08 viva date, study plan and a ticked task are saved', (tester) async {
    final store = await open(tester, title: 'Plan test');
    await press(tester, find.text('Plan test'));
    await press(tester, find.text('Set your viva date'));
    await press(tester, find.text('OK'));
    expect(find.text('Your viva is today'), findsOneWidget);
    await press(tester, find.text('Make my study plan'));
    await press(tester, find.text('Revise testing'));
    expect(store.vivas.single.plan.length, 2);
    expect(store.vivas.single.done, [0]);
  });

  testWidgets('ST09 cancelling delete keeps the viva', (tester) async {
    final store = await open(tester, title: 'Keep me');
    await press(tester, find.text('Keep me'));
    await press(tester, find.byTooltip('Delete'));
    await press(tester, find.text('Cancel'));
    expect(store.vivas.length, 1);
  });

  testWidgets('ST10 data is still there after the app starts again', (tester) async {
    await open(tester, title: 'Stays saved');
    await tester.pumpWidget(const SizedBox());
    await open(tester, clear: false);
    expect(find.text('Stays saved'), findsOneWidget);
  });
}
