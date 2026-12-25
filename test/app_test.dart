import 'package:bravetalk/main.dart';
import 'package:bravetalk/store.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('every module opens on a phone screen', (tester) async {
    tester.view.physicalSize = const Size(360, 740);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(BraveTalkApp(store: Store(await SharedPreferences.getInstance())));

    for (final tab in ['Practise', 'Progress', 'Learn', 'Settings', 'Home', 'Practise']) {
      await tester.tap(find.widgetWithText(NavigationDestination, tab));
      await tester.pumpAndSettle();
    }
    await tester.tap(find.text('Ask for a deadline extension'));
    await tester.pumpAndSettle();
    expect(find.text('Set up your practice'), findsOneWidget);
  });
}
