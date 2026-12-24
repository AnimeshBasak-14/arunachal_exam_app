import 'package:arunachal_exam_app/core/theme/app_theme.dart';
import 'package:arunachal_exam_app/features/shell/view/app_shell.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/test_app.dart';

const _icons = {
  'Dashboard': CupertinoIcons.house,
  'PYQ Library': CupertinoIcons.book,
  'Mock Tests': CupertinoIcons.stopwatch,
  'Performance': CupertinoIcons.chart_bar,
};

Finder tab(String label) => find.ancestor(
    of: find.byIcon(_icons[label]!),
    matching: find.byWidgetPredicate((w) =>
        w is Semantics &&
        w.properties.label == label &&
        w.properties.button == true));

Future<void> pumpShell(WidgetTester tester) async {
  phoneViewport(tester);
  final prefs = await testPrefs({
    'exam_goal_id': 'apssb-cgl',
    'study_plan_v1': '{"completed":true,"dailyQuestions":10}',
  });
  await tester.pumpWidget(ProviderScope(
    overrides: testOverrides(prefs),
    child:
        MaterialApp(theme: AppTheme.lightTheme, home: scaled(const AppShell())),
  ));
  await settle(tester);
}

void main() {
  testWidgets('the selected tab glides open instead of jumping',
      (tester) async {
    await pumpShell(tester);
    final start = tester.getRect(tab('Mock Tests'));
    await tester.tap(tab('Mock Tests'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 80));
    final middle = tester.getRect(tab('Mock Tests'));
    await settle(tester, 5);
    final end = tester.getRect(tab('Mock Tests'));

    expect(end.width, greaterThan(start.width * 2));
    expect(middle.width, greaterThan(start.width));
    expect(middle.width, lessThan(end.width));
    expect(middle.left, lessThan(start.left));
    expect(middle.left, greaterThan(end.left));
  });

  testWidgets('quick taps settle on the last tab and never overflow',
      (tester) async {
    await pumpShell(tester);
    double total() => _icons.keys
        .map((l) => tester.getSize(tab(l)).width)
        .reduce((x, y) => x + y);
    final full = total();
    for (final label in ['PYQ Library', 'Mock Tests', 'Performance']) {
      await tester.tap(tab(label));
      await tester.pump(const Duration(milliseconds: 50));
      expect(total(), moreOrLessEquals(full, epsilon: 0.01));
      expect(tester.takeException(), isNull);
    }
    await settle(tester, 5);
    expect(tester.widget<IndexedStack>(find.byType(IndexedStack)).index, 3);
    expect(tester.getSize(tab('Performance')).width,
        moreOrLessEquals(full * 7 / 16, epsilon: 0.01));
    expect(tester.takeException(), isNull);
  });

  testWidgets('the new tab fades in', (tester) async {
    await pumpShell(tester);
    double opacity() => tester
        .widget<FadeTransition>(find
            .ancestor(
                of: find.byType(IndexedStack),
                matching: find.byType(FadeTransition))
            .first)
        .opacity
        .value;
    expect(opacity(), 1);
    await tester.tap(tab('PYQ Library'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 60));
    expect(opacity(), allOf(greaterThan(0), lessThan(1)));
    await settle(tester, 4);
    expect(opacity(), 1);
  });

  testWidgets('a tab keeps its scroll position', (tester) async {
    await pumpShell(tester);
    final list = find.byType(CustomScrollView).first;
    await tester.drag(list, const Offset(0, -400));
    await settle(tester, 4);
    double offset() => tester
        .state<ScrollableState>(
            find.descendant(of: list, matching: find.byType(Scrollable)).first)
        .position
        .pixels;
    final before = offset();
    expect(before, greaterThan(100));
    await tester.tap(tab('Performance'));
    await settle(tester, 5);
    await tester.tap(tab('Dashboard'));
    await settle(tester, 5);
    expect(offset(), before);
  });

  testWidgets('changing tab gives one light tick; the current tab gives none',
      (tester) async {
    await pumpShell(tester);
    final ticks = <Object?>[];
    tester.binding.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'HapticFeedback.vibrate') ticks.add(call.arguments);
      return null;
    });
    addTearDown(() => tester.binding.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, null));

    await tester.tap(tab('Dashboard'));
    await settle(tester, 3);
    expect(ticks, isEmpty);
    await tester.tap(tab('Mock Tests'));
    await settle(tester, 3);
    expect(ticks, ['HapticFeedbackType.selectionClick']);
  });
}
