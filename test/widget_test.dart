// This is a basic Flutter widget test.
//
// To perform an interaction with a widget in your test, use the WidgetTester
// utility in the flutter_test package. For example, you can send tap and scroll
// gestures. You can also use WidgetTester to find child widgets in the widget
// tree, read text, and verify that the values of widget properties are correct.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:fishtrack/pages/app_shell_page.dart';
import 'package:fishtrack/services/app_state.dart';
import 'package:fishtrack/ui/app_style_mode.dart';
import 'package:fishtrack/ui/app_theme.dart';

Future<void> _pumpUntilFound(
  WidgetTester tester,
  Finder finder, {
  Duration step = const Duration(milliseconds: 100),
  int maxTicks = 120,
}) async {
  for (var i = 0; i < maxTicks; i++) {
    await tester.pump(step);
    if (finder.evaluate().isNotEmpty) return;
  }
  fail('Widget not found after waiting: $finder');
}

void main() {
  testWidgets('App shell navigation works', (WidgetTester tester) async {
    await tester.pumpWidget(
      AppStateScope(
        state: AppState(),
        child: MaterialApp(
          theme: buildAppTheme(styleMode: AppStyleMode.forecastNavy),
          home: const AppShellPage(),
        ),
      ),
    );

    await _pumpUntilFound(tester, find.text('Dodaj'));
    await tester.tap(find.text('Dodaj').last);
    await _pumpUntilFound(tester, find.text('Dodaj rybę'));

    expect(find.text('Dodaj rybę'), findsWidgets);

    await tester.tap(find.text('Historia').last);
    await _pumpUntilFound(tester, find.text('Historia'));
    expect(find.text('Historia'), findsWidgets);

    await tester.pump(const Duration(seconds: 1));
  });
}
