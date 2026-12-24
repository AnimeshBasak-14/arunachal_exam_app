import 'dart:io';
import 'dart:math' as math;

import 'package:arunachal_exam_app/core/services/question_repository.dart';
import 'package:arunachal_exam_app/core/theme/app_theme.dart';
import 'package:arunachal_exam_app/core/theme/aura.dart';
import 'package:arunachal_exam_app/core/widgets/aura/aura_widgets.dart';
import 'package:arunachal_exam_app/features/exam/view/question_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/test_app.dart';

double _contrast(Color a, Color b) {
  final x = a.computeLuminance(), y = b.computeLuminance();
  return (math.max(x, y) + 0.05) / (math.min(x, y) + 0.05);
}

void main() {
  for (final (name, theme, aura) in [
    ('light', () => AppTheme.lightTheme, Aura.light),
    ('dark', () => AppTheme.darkTheme, Aura.dark),
  ]) {
    testWidgets('$name placeholders are quiet but visible', (tester) async {
      await tester.pumpWidget(MaterialApp(
          theme: theme(),
          home: const Scaffold(body: SkeletonBox(height: 20, width: 100))));
      final box = tester.widget<Container>(find.descendant(
          of: find.byType(SkeletonBox), matching: find.byType(Container)));
      final color = (box.decoration! as BoxDecoration).color!;
      final contrast = _contrast(Color.alphaBlend(color, aura.bg), aura.bg);
      // Loud placeholders flash before the content appears.
      expect(contrast, inInclusiveRange(1.1, 1.8));
    });

    testWidgets('$name offline picture message is readable', (tester) async {
      phoneViewport(tester);
      await tester.pumpWidget(MaterialApp(
        theme: theme(),
        home: Scaffold(
          body: QuestionView(
            question: Question(
              id: 'q1',
              examCode: 'APSSB-CGLE',
              year: 2024,
              subject: 'Maths',
              questionText: 'What is the angle in the figure?',
              options: const ['(a) 30', '(b) 45', '(c) 60', '(d) 90'],
              correctAnswer: 'a',
              officialAnswer: '(a)',
              solution: '',
              questionImage: 'https://example.org/figure.png',
            ),
            number: 1,
            total: 1,
            onSelect: (_) {},
          ),
        ),
      ));
      await settle(tester, 6);
      final message = find.text('Image unavailable offline');
      final text = tester.widget<Text>(message).style!.color!;
      final box = tester.widget<Container>(
          find.ancestor(of: message, matching: find.byType(Container)).first);
      final fill = box.color ?? (box.decoration! as BoxDecoration).color!;
      expect(_contrast(text, Color.alphaBlend(fill, aura.bg)),
          greaterThanOrEqualTo(4.5));
    });
  }

  test('the hairline colour is never given a new opacity', () {
    // It is already see-through. withValues replaces its opacity, which turns
    // it bright grey in dark mode. Use Aura.skeleton for quiet fills.
    final offenders = [
      for (final f in Directory('lib').listSync(recursive: true))
        if (f is File &&
            f.path.endsWith('.dart') &&
            f.readAsStringSync().contains('hairline.withValues('))
          f.path
    ];
    expect(offenders, isEmpty);
  });
}
