import 'package:arunachal_exam_app/core/services/service_providers.dart';
import 'package:arunachal_exam_app/core/theme/app_theme.dart';
import 'package:arunachal_exam_app/features/exam/data/exam_draft.dart';
import 'package:arunachal_exam_app/features/exam/view/exam_screen.dart';
import 'package:arunachal_exam_app/features/exam/view/resume_test_card.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../helpers/test_app.dart';
import 'exam_screen_test.dart' show questions;

/// Home shows the resume card and a way to start a test, like the dashboard.
Future<void> _pumpApp(WidgetTester tester, SharedPreferences prefs) async {
  final router = GoRouter(routes: [
    GoRoute(
      path: '/',
      builder: (context, __) => Scaffold(
        body: ListView(children: [
          const ResumeTestCard(),
          TextButton(
              onPressed: () => context.push('/start'),
              child: const Text('Start test')),
        ]),
      ),
    ),
    GoRoute(
      path: '/start',
      builder: (_, __) => ExamScreen(
        examCode: 'X',
        testType: 'full',
        title: 'Test paper',
        durationMinutes: 10,
        initialQuestions: questions,
      ),
    ),
    GoRoute(
      path: '/mock-test/:a/:b',
      builder: (_, s) =>
          ExamScreen(examCode: '', testType: '', draft: s.extra as ExamDraft),
    ),
    GoRoute(
        path: '/mock-test-result',
        builder: (_, __) => const Scaffold(body: Text('RESULT'))),
  ]);
  await tester.pumpWidget(ProviderScope(
    key: UniqueKey(),
    overrides: testOverrides(prefs),
    child: MaterialApp.router(theme: AppTheme.lightTheme, routerConfig: router),
  ));
  await settle(tester, 6);
}

Future<SharedPreferences> _answerOneThenCloseApp(WidgetTester tester) async {
  phoneViewport(tester);
  final prefs = await testPrefs();
  await _pumpApp(tester, prefs);
  expect(find.text('Continue'), findsNothing);
  await tester.tap(find.text('Start test'));
  await settle(tester, 8);
  await tester.tap(find.text('Itanagar'));
  await tester.pump();
  for (var i = 0; i < 70; i++) {
    await tester.pump(const Duration(seconds: 1));
  }
  await tester.tap(find.text('Next'));
  await settle(tester, 5);
  // The app is killed: no dispose hooks, only what is already on disk.
  await _pumpApp(tester, prefs);
  return prefs;
}

void main() {
  testWidgets('a closed app keeps the answers, the place and the clock',
      (tester) async {
    await _answerOneThenCloseApp(tester);
    expect(find.text('Test paper'), findsOneWidget);
    expect(find.textContaining('1 of 3 answered'), findsOneWidget);

    await tester.tap(find.text('Continue'));
    await settle(tester, 8);
    expect(find.text('Oldest town of Arunachal Pradesh?'), findsOneWidget);
    expect(find.text('10:00'), findsNothing);
    expect(find.textContaining('08:'), findsOneWidget);

    await tester.tap(find.byIcon(CupertinoIcons.square_grid_2x2));
    await settle(tester, 5);
    expect(find.text('1 of 3 answered'), findsOneWidget);
    await tester.tap(find.text('Submit test'));
    await settle(tester, 5);
    await tester.tap(find.widgetWithText(FilledButton, 'Submit'));
    await settle(tester, 8);
    expect(find.text('RESULT'), findsOneWidget);
    final ref = ProviderScope.containerOf(tester.element(find.text('RESULT')));
    expect(ref.read(examDraftProvider), isNull);
    expect(
        ref
            .read(sharedPreferencesProvider)
            .getKeys()
            .where((k) => k.startsWith('exam_draft')),
        isEmpty);
  });

  testWidgets('starting the same paper offers to continue it', (tester) async {
    await _answerOneThenCloseApp(tester);
    await tester.tap(find.text('Start test'));
    await settle(tester, 8);
    expect(find.text('Continue where you stopped?'), findsOneWidget);
    await tester.pump(const Duration(seconds: 5));
    expect(find.text('10:00'), findsOneWidget,
        reason: 'the clock waits for the answer');
    await tester.tap(find.widgetWithText(FilledButton, 'Continue'));
    await settle(tester, 8);
    expect(find.text('Oldest town of Arunachal Pradesh?'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('starting again drops the old answers', (tester) async {
    final prefs = await _answerOneThenCloseApp(tester);
    await tester.tap(find.text('Start test'));
    await settle(tester, 8);
    await tester.tap(find.text('Start again'));
    await settle(tester, 6);
    expect(find.text('Capital of Arunachal Pradesh?'), findsOneWidget);
    expect(prefs.getKeys().where((k) => k.startsWith('exam_draft')), isEmpty);
  });

  testWidgets('discard asks first', (tester) async {
    await _answerOneThenCloseApp(tester);
    await tester.tap(find.byTooltip('Discard this test'));
    await settle(tester, 4);
    await tester.tap(find.text('Keep it'));
    await settle(tester, 4);
    expect(find.text('Test paper'), findsOneWidget);
    await tester.tap(find.byTooltip('Discard this test'));
    await settle(tester, 4);
    await tester.tap(find.text('Discard'));
    await settle(tester, 4);
    expect(find.text('Test paper'), findsNothing);
  });

  testWidgets('leaving without an answer asks nothing', (tester) async {
    phoneViewport(tester);
    await _pumpApp(tester, await testPrefs());
    await tester.tap(find.text('Start test'));
    await settle(tester, 8);
    await tester.binding.handlePopRoute();
    await settle(tester, 8);
    expect(find.text('Start test'), findsOneWidget);
  });

  test('an unreadable draft is ignored', () async {
    final prefs = await testPrefs({
      'exam_draft_state_v1_': '{broken',
      'exam_draft_paper_v1_': '[]',
    });
    final c = createContainer(overrides: testOverrides(prefs));
    expect(c.read(examDraftProvider), isNull);
  });
}
