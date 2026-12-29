import 'package:bravetalk/data/report_pdf.dart';
import 'package:bravetalk/data/viva_repository.dart';
import 'package:bravetalk/domain/models.dart';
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

  testWidgets('complete user journey', (tester) async {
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
    expect(saved.length, 4);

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
    expect((await repository.all()).length, 3);
  });
}
