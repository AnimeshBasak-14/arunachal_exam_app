import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:arunachal_exam_app/core/theme/app_theme.dart';
import 'package:arunachal_exam_app/core/widgets/aura/aura_widgets.dart';
import 'package:arunachal_exam_app/features/analytics/view/analytics_screen.dart';
import 'package:arunachal_exam_app/features/exam/data/attempt.dart';
import 'package:arunachal_exam_app/features/papers/data/paper.dart';
import 'package:arunachal_exam_app/features/papers/view/paper_widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/test_app.dart';

/// Rows without a box must still react to a finger. Ink is painted on the
/// nearest Material, so that has to sit in front of the page's background.
void main() {
  final page = GlobalKey();

  Future<Uint8List> pixels(WidgetTester tester) async {
    final boundary =
        page.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    return (await tester.runAsync(() async {
      final image = await boundary.toImage();
      final data = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
      image.dispose();
      return data!.buffer.asUint8List();
    }))!;
  }

  final rows = <String, Widget Function()>{
    'a paper': () => PaperRow(
          paper: Paper.fromJson(const {
            'id': 'p1',
            'kind': 'pyq',
            'title': 'APSSB CGL 2024 Solved Paper',
            'exam_code': 'APSSB-CGLE-2024',
            'year': 2024,
            'question_count': 100,
            'total_questions': 100,
          }),
        ),
    'a recent test': () => const AttemptRow(
          attempt: Attempt(
            title: 'APSSB CGL 2024 Solved Paper',
            examCode: 'APSSB-CGLE',
            mode: 'exam',
            score: 60,
            maxScore: 100,
            correct: 30,
            wrong: 10,
            left: 10,
            ungraded: 0,
            timeTaken: 600,
            date: '2026-12-20T10:00:00.000',
            ratingChange: 4,
            speedBonus: 0,
            newRating: 10,
            selected: {},
            questions: [],
            raw: {},
          ),
        ),
  };

  for (final MapEntry(key: name, value: row) in rows.entries) {
    for (final dark in [false, true]) {
      testWidgets('$name reacts when pressed (${dark ? 'dark' : 'light'})',
          (tester) async {
        phoneViewport(tester);
        await tester.pumpWidget(MaterialApp(
          theme: dark ? AppTheme.darkTheme : AppTheme.lightTheme,
          home: RepaintBoundary(
            key: page,
            child: Scaffold(
                body: AuraBackground(
                    child:
                        Align(alignment: Alignment.topCenter, child: row()))),
          ),
        ));
        final before = await pixels(tester);
        final finger =
            await tester.startGesture(tester.getCenter(find.byType(InkWell)));
        await tester.pump(const Duration(milliseconds: 150));
        await tester.pump(const Duration(milliseconds: 200));
        final pressed = await pixels(tester);
        await finger.cancel();
        await tester.pump(const Duration(seconds: 1));

        var changed = 0;
        for (var i = 0; i < before.length; i += 4) {
          if (before[i] != pressed[i]) changed++;
        }
        expect(changed, greaterThan(1000));
      });
    }
  }
}
