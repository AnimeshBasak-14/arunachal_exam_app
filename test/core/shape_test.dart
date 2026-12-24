import 'dart:io';

import 'package:arunachal_exam_app/core/theme/app_theme.dart';
import 'package:arunachal_exam_app/core/theme/aura.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/test_app.dart';

void main() {
  test('corner sizes match the design', () {
    expect(AuraSpace.radiusXS, 12);
    expect(AuraSpace.radiusS, 20);
    expect(AuraSpace.radius, 28);
    expect(AuraSpace.radiusL, 32);
    expect(AuraSpace.pill, 99);
  });

  for (final (name, theme) in [
    ('light', () => AppTheme.lightTheme),
    ('dark', () => AppTheme.darkTheme),
  ]) {
    testWidgets('$name theme uses the rounder shapes', (tester) async {
      final t = theme();
      for (final style in [
        t.filledButtonTheme.style!,
        t.elevatedButtonTheme.style!,
        t.outlinedButtonTheme.style!,
      ]) {
        expect(style.shape!.resolve({}), isA<StadiumBorder>());
      }

      final input = t.inputDecorationTheme;
      for (final border in [
        input.border,
        input.enabledBorder,
        input.focusedBorder,
        input.disabledBorder,
        input.errorBorder,
        input.focusedErrorBorder,
      ]) {
        expect((border! as OutlineInputBorder).borderRadius,
            BorderRadius.circular(AuraSpace.radius));
      }

      BorderRadiusGeometry corners(ShapeBorder? s) =>
          (s! as RoundedRectangleBorder).borderRadius;
      const large = Radius.circular(AuraSpace.radiusL);
      expect(corners(t.bottomSheetTheme.shape),
          const BorderRadius.vertical(top: large));
      expect(corners(t.dialogTheme.shape), const BorderRadius.all(large));
      expect(corners(t.drawerTheme.shape),
          const BorderRadius.horizontal(left: large));
      expect(corners(t.snackBarTheme.shape),
          BorderRadius.circular(AuraSpace.radiusS));
    });
  }

  testWidgets('a long button label fits a small phone at 130% text',
      (tester) async {
    phoneViewport(tester);
    const label = 'Read full story on The Arunachal Times';
    await tester.pumpWidget(MaterialApp(
      theme: AppTheme.lightTheme,
      builder: (_, child) => scaled(child!),
      home: Scaffold(
        body: Center(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: AuraSpace.gutter),
            child: FilledButton(onPressed: () {}, child: const Text(label)),
          ),
        ),
      ),
    ));
    expect(tester.takeException(), isNull);
    final button = tester.getRect(find.byType(FilledButton));
    final text = tester.getRect(find.text(label));
    expect(button.height, greaterThanOrEqualTo(48));
    expect(button.width, lessThanOrEqualTo(360 - 2 * AuraSpace.gutter));
    expect(text.top, greaterThanOrEqualTo(button.top));
    expect(text.bottom, lessThanOrEqualTo(button.bottom));
  });

  test('screens take their corners from AuraSpace', () {
    final stray = <String>[];
    for (final f in Directory('lib').listSync(recursive: true)) {
      if (f is! File || !f.path.endsWith('.dart')) continue;
      if (f.path.startsWith('lib/features/admin/') ||
          f.path == 'lib/core/theme/aura.dart') {
        continue;
      }
      // The tab bar's corners follow its own height.
      final left = [
        if (f.path == 'lib/features/shell/view/app_shell.dart') ...['33', '26'],
      ];
      for (final m in RegExp(r'Radius\.circular\([^)]*?\b(\d+(?:\.\d+)?)\b')
          .allMatches(f.readAsStringSync())) {
        if (!left.remove(m[1])) stray.add('${f.path}: ${m[1]}');
      }
    }
    expect(stray, isEmpty);
  });
}
