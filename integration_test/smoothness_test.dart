import 'dart:convert';
import 'dart:io';
import 'dart:ui' show FrameTiming;

import 'package:arunachal_exam_app/core/services/question_repository.dart';
import 'package:arunachal_exam_app/core/theme/app_theme.dart';
import 'package:arunachal_exam_app/features/exam/view/exam_screen.dart';
import 'package:arunachal_exam_app/features/home/view/state_gk_screen.dart';
import 'package:arunachal_exam_app/features/plan/data/study_plan.dart';
import 'package:arunachal_exam_app/features/shell/view/app_shell.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:integration_test/integration_test.dart';
import '../test/helpers/test_app.dart';

// Frame timings for the movements students make most. Sample data, no network.
//   flutter drive --profile -d <device> \
//     --driver=test_driver/perf_driver.dart \
//     --target=integration_test/smoothness_test.dart
// Compare runs from the same device only. On macOS keep the window uncovered:
// a hidden window stops drawing and the run waits until it is shown again.

final _papers = jsonEncode([
  for (int i = 0; i < 120; i++)
    {
      'id': 'p$i',
      'kind': 'pyq',
      'title': 'APSSB Combined Graduate Level Solved Paper $i',
      'exam_code': 'APSSB-CGLE-${2015 + i % 10}',
      'year': 2015 + i % 10,
      'question_count': 100,
      'total_questions': 100,
      'duration_minutes': 120,
    }
]);

final _questions = [
  for (int i = 0; i < 40; i++)
    Question(
      id: 'q$i',
      examCode: 'APSSB-CGLE',
      year: 2024,
      subject: 'General Studies',
      questionText:
          'Question number $i: which of these towns in Arunachal Pradesh is described in the passage above?',
      options: const ['(a) Itanagar', '(b) Tawang', '(c) Pasighat', '(d) Ziro'],
      correctAnswer: 'a',
      officialAnswer: '(a)',
      solution: '',
    ),
];

/// Refuses every connection, so runs don't depend on the network.
class _Offline extends HttpOverrides {
  @override
  HttpClient createHttpClient(SecurityContext? context) =>
      throw const SocketException('offline timing run');
}

/// Records the frames drawn during [action] under [key]. Unlike
/// watchPerformance this needs no VM service connection, which the macOS app
/// sandbox blocks.
Future<void> _measure(IntegrationTestWidgetsFlutterBinding binding, String key,
    Future<void> Function() action) async {
  final frames = <FrameTiming>[];
  void add(List<FrameTiming> t) => frames.addAll(t);
  // Timings arrive in batches up to a second late.
  await Future<void>.delayed(const Duration(milliseconds: 1200));
  binding.addTimingsCallback(add);
  await action();
  await Future<void>.delayed(const Duration(milliseconds: 1200));
  binding.removeTimingsCallback(add);
  binding.reportData ??= {};
  binding.reportData![key] = FrameTimingSummarizer(frames).summary;
}

Future<void> _open(WidgetTester tester, Widget screen) async {
  final prefs = await testPrefs({
    'cached_papers_pyq_v3': _papers,
    'exam_goal_id': 'apssb-cgl',
    'study_plan_v1': jsonEncode(StudyPlan(
      examDate: DateTime.now().add(const Duration(days: 90)),
      dailyQuestions: 10,
      completed: true,
    ).toJson()),
  });
  await tester.pumpWidget(ProviderScope(
    key: UniqueKey(),
    overrides: testOverrides(prefs),
    child: MaterialApp.router(
      theme: AppTheme.lightTheme,
      routerConfig:
          GoRouter(routes: [GoRoute(path: '/', builder: (_, __) => screen)]),
    ),
  ));
  await _run(tester, 1500);
}

/// Lets real frames run for [ms] milliseconds.
Future<void> _run(WidgetTester tester, int ms) async {
  final end = DateTime.now().add(Duration(milliseconds: ms));
  while (DateTime.now().isBefore(end)) {
    await tester.pump();
  }
}

Future<void> _flings(WidgetTester tester, Finder list) async {
  for (final dy in [-500.0, -500.0, -500.0, 500.0, 500.0, 500.0]) {
    await tester.fling(list, Offset(0, dy), 2500);
    await _run(tester, 700);
  }
}

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  binding.framePolicy = LiveTestWidgetsFlutterBindingFramePolicy.fullyLive;
  HttpOverrides.global = _Offline();

  testWidgets('tabs', (tester) async {
    await _open(tester, const AppShell());
    const icons = [
      CupertinoIcons.book,
      CupertinoIcons.stopwatch,
      CupertinoIcons.chart_bar,
      CupertinoIcons.house,
    ];
    await _measure(binding, 'tabs', () async {
      for (int round = 0; round < 3; round++) {
        for (final icon in icons) {
          await tester.tap(find.byIcon(icon).last);
          await _run(tester, 450);
        }
      }
    });
  });

  testWidgets('library scroll', (tester) async {
    await _open(tester, const AppShell(initialTab: 1));
    await _measure(binding, 'library_scroll',
        () => _flings(tester, find.byType(CustomScrollView).first));
  });

  testWidgets('gk scroll', (tester) async {
    await _open(tester, const StateGkScreen());
    await _measure(binding, 'gk_scroll',
        () => _flings(tester, find.byType(CustomScrollView).first));
  });

  testWidgets('exam paging', (tester) async {
    await _open(
        tester,
        ExamScreen(
          examCode: 'APSSB-CGLE',
          testType: 'full',
          title: 'Timing paper',
          durationMinutes: 60,
          initialQuestions: _questions,
        ));
    await _measure(binding, 'exam_paging', () async {
      for (int i = 0; i < 12; i++) {
        await tester.tap(find.text('Tawang').first, warnIfMissed: false);
        await tester.tap(find.text('Next'));
        await _run(tester, 500);
      }
    });
  });
}
