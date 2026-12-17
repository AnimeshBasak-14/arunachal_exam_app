@Tags(['screenshots'])
library;

import 'dart:convert';
import 'package:arunachal_exam_app/core/services/auth_gateway.dart';
import 'package:arunachal_exam_app/core/services/question_repository.dart';
import 'package:arunachal_exam_app/core/theme/app_theme.dart';
import 'package:arunachal_exam_app/features/exam/data/attempt.dart';
import 'package:arunachal_exam_app/features/exam/view/exam_screen.dart';
import 'package:arunachal_exam_app/features/streak/data/day_key.dart';
import 'package:arunachal_exam_app/features/learn/data/learn_deck.dart';
import 'package:arunachal_exam_app/features/learn/view/learn_feed_screen.dart';
import 'package:arunachal_exam_app/features/plan/data/study_plan.dart';
import 'package:arunachal_exam_app/features/shell/view/app_shell.dart';
import 'package:arunachal_exam_app/features/syllabus/view/syllabus_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import '../helpers/test_app.dart';

// Real app screens at 3x for the Play Store images. See store/README.md.

class _SignedIn implements AuthGateway {
  @override
  Future<String?> restoredEmail() async => 'student@example.org';
  @override
  bool get hasPassword => true;
  @override
  dynamic noSuchMethod(Invocation i) => throw UnimplementedError();
}

const _size = Size(360, 720);

void main() {
  setUpAll(() async {
    GoogleFonts.config.allowRuntimeFetching = false;
    for (final family in [
      'CupertinoIcons',
      'packages/cupertino_icons/CupertinoIcons'
    ]) {
      await (FontLoader(family)
            ..addFont(rootBundle
                .load('packages/cupertino_icons/assets/CupertinoIcons.ttf')))
          .load();
    }
  });

  Future<void> shoot(WidgetTester tester, String name, Widget screen,
      {bool dark = false,
      Map<String, Object> extra = const {},
      Future<void> Function(WidgetTester)? then}) async {
    phoneViewport(tester, size: _size * 3);
    debugDisableShadows = false;
    final prefs = await testPrefs({
      'is_logged_in': true,
      'user_email': 'student@example.org',
      'user_name': 'Student',
      'exam_goal_id': 'apssb-cgl',
      'study_plan_v1': jsonEncode(StudyPlan(
        examDate: DateTime.now().add(const Duration(days: 75)),
        dailyQuestions: 10,
        completed: true,
      ).toJson()),
      ...extra,
    });
    const key = Key('store');
    await tester.pumpWidget(ProviderScope(
      overrides: [
        ...testOverrides(prefs),
        authGatewayProvider.overrideWithValue(_SignedIn()),
      ],
      child: RepaintBoundary(
        key: key,
        child: FittedBox(
          child: SizedBox.fromSize(
            size: _size,
            child: MediaQuery(
              data: const MediaQueryData(size: _size),
              child: MaterialApp(
                debugShowCheckedModeBanner: false,
                theme: dark ? AppTheme.darkTheme : AppTheme.lightTheme,
                home: Builder(
                  builder: (context) => MediaQuery(
                    data: MediaQuery.of(context).copyWith(
                        size: _size,
                        devicePixelRatio: 3,
                        padding: const EdgeInsets.only(top: 12)),
                    child: screen,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    ));
    await settle(tester, 20);
    // Decode the bundled photos that are on screen.
    for (final e in find.byType(Image).evaluate().toList()) {
      await tester.runAsync(() =>
          precacheImage((e.widget as Image).image, e, onError: (_, __) {}));
    }
    await tester.runAsync(() => GoogleFonts.pendingFonts());
    await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 400)));
    await settle(tester, 8);
    if (then != null) {
      await then(tester);
      await settle(tester, 12);
    }
    await expectLater(
        find.byKey(key), matchesGoldenFile('goldens/store_$name.png'));
    debugDisableShadows = true;
  }

  final paper = [
    for (final (i, (text, options)) in const [
      (
        'In which year did Arunachal Pradesh become a full state of India?',
        ['(a) 1972', '(b) 1987', '(c) 1975', '(d) 1991']
      ),
      (
        'Which pass connects Tawang with the rest of Arunachal Pradesh?',
        ['(a) Sela', '(b) Nathu La', '(c) Bomdi La', '(d) Zoji La']
      ),
    ].indexed)
      Question(
        id: 's$i',
        examCode: 'Sample paper',
        year: 2024,
        subject: 'State GK',
        questionText: text,
        options: options,
        correctAnswer: 'b',
        officialAnswer: 'b',
        solution:
            'Arunachal Pradesh became the 24th state on 20 February 1987. It had been a union territory since 1972.',
      )
  ];
  Widget exam(bool study) => ExamScreen(
      examCode: 'X',
      testType: 'full',
      title: 'Practice paper',
      durationMinutes: 120,
      isStudyMode: study,
      initialQuestions: paper);

  testWidgets(
      'home',
      (t) => shoot(t, 'home', const AppShell(), extra: {
            'daily_q_${dayKey(DateTime.now())}':
                jsonEncode(Attempt.questionToMap(paper.first)),
            'questions_today_count': 6,
            'questions_today_day': dayKey(DateTime.now()),
          }));
  testWidgets(
      'test',
      (t) =>
          shoot(t, 'test', exam(false), then: (t) => t.tap(find.text('1987'))));
  testWidgets(
      'study',
      (t) =>
          shoot(t, 'study', exam(true), then: (t) => t.tap(find.text('1987'))));
  testWidgets(
      'learn',
      (t) => shoot(
          t, 'learn', const LearnFeedScreen(topics: {LearnTopic.history}),
          dark: true));
  testWidgets('syllabus', (t) => shoot(t, 'syllabus', const SyllabusScreen()));
}
