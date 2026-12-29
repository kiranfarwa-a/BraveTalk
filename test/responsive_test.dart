import 'package:bravetalk/data/viva_repository.dart';
import 'package:bravetalk/logic/store.dart';
import 'package:bravetalk/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fakes.dart';

// A layout overflow makes these tests fail automatically.
void main() {
  const screens = {
    'small phone 320x568': Size(320, 568),
    'phone 360x740': Size(360, 740),
    'large phone 412x915': Size(412, 915),
    'landscape 740x360': Size(740, 360),
    'tablet 800x1280': Size(800, 1280),
  };

  for (final screen in screens.entries) {
    for (final scale in [1.0, 1.5]) {
      testWidgets('${screen.key}, text size ${scale}x', (tester) async {
        tester.view.physicalSize = screen.value;
        tester.view.devicePixelRatio = 1;
        tester.platformDispatcher.textScaleFactorTestValue = scale;
        addTearDown(tester.view.reset);
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        SharedPreferences.setMockInitialValues({});
        final store = Store(await SharedPreferences.getInstance(), MemoryVivaRepository(), ai: ScriptedGateway());
        await store.loadDemoData();
        await tester.pumpWidget(BraveTalkApp(store: store));

        Future<void> scrollDown() async {
          for (var i = 0; i < 8; i++) {
            await tester.drag(find.byType(Scrollable).first, const Offset(0, -300));
            await tester.pumpAndSettle();
          }
        }

        for (final tab in ['Progress', 'Tips', 'Settings', 'My vivas']) {
          await tester.tap(find.widgetWithText(NavigationDestination, tab));
          await tester.pumpAndSettle();
          await scrollDown();
        }

        // Open a viva with the most content.
        await tester.tap(find.widgetWithText(NavigationDestination, 'Progress'));
        await tester.pumpAndSettle();
        await tester.tap(find.widgetWithText(NavigationDestination, 'My vivas'));
        await tester.pumpAndSettle();
        final card = find.text('Library Management System (sample)');
        await tester.scrollUntilVisible(card, 150, scrollable: find.byType(Scrollable).first);
        await tester.ensureVisible(card);
        await tester.pumpAndSettle();
        await tester.tap(card);
        await tester.pumpAndSettle();
        await scrollDown();
      });
    }
  }
}
