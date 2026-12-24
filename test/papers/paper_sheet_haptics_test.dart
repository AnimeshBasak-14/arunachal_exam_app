import 'package:arunachal_exam_app/core/theme/app_theme.dart';
import 'package:arunachal_exam_app/features/papers/data/paper.dart';
import 'package:arunachal_exam_app/features/papers/view/paper_widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import '../helpers/test_app.dart';

void main() {
  for (final label in ['Begin exam mode', 'Study with answers']) {
    testWidgets('$label starts with one light tap', (tester) async {
      phoneViewport(tester);
      final paper = Paper.fromJson({
        'id': 'p1',
        'kind': 'pyq',
        'title': 'APSSB CGL 2024 Solved Paper',
        'exam_code': 'APSSB-CGLE-2024',
        'year': 2024,
        'question_count': 100,
        'total_questions': 100,
      });
      await tester.pumpWidget(MaterialApp.router(
        theme: AppTheme.lightTheme,
        routerConfig: GoRouter(
          routes: [
            GoRoute(
                path: '/',
                builder: (_, __) => Scaffold(body: PaperRow(paper: paper))),
          ],
          errorBuilder: (_, __) => const Scaffold(body: Text('EXAM')),
        ),
      ));
      final felt = recordHaptics(tester);
      await tester.tap(find.byType(PaperRow));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text(label));
      await tester.tap(find.text(label));
      await tester.pumpAndSettle();
      expect(find.text('EXAM'), findsOneWidget);
      expect(felt, ['lightImpact']);
    });
  }
}
