import 'package:bravetalk/main.dart';
import 'package:bravetalk/mission.dart';
import 'package:bravetalk/store.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('readiness needs all three rounds and fillers are counted', () {
    final m = Mission(id: '1', goal: 'g', person: 'p', fear: '', when: 'Monday', language: 'en-US');
    m.scores['Kind'] = 9;
    expect(m.readiness, 30);
    m.scores.addAll({'Busy': 9, 'Strict': 6});
    expect(m.readiness, 80);
    expect(countFillers('Um, I like, you know, unlikely'), 3);
    expect(Mission.fromJson(m.toJson()).readiness, 80);
  });

  testWidgets('a user can create a conversation plan', (tester) async {
    tester.view.physicalSize = const Size(360, 740);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(BraveTalkApp(store: Store(await SharedPreferences.getInstance())));
    await tester.tap(find.text('Prepare my real conversation'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).at(0), 'Ask for more time');
    await tester.enterText(find.byType(TextField).at(1), 'Sir');
    await tester.drag(find.byType(ListView), const Offset(0, -400));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Create my plan'));
    await tester.pumpAndSettle();
    expect(find.text('0% ready'), findsOneWidget);
    expect(find.text('Kind Sir'), findsOneWidget);
  });
}
