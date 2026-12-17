import 'dart:math' as math;
import 'package:arunachal_exam_app/core/services/current_affairs_service.dart';
import 'package:arunachal_exam_app/core/services/question_repository.dart';
import 'package:arunachal_exam_app/core/theme/app_theme.dart';
import 'package:arunachal_exam_app/core/theme/aura.dart';
import 'package:arunachal_exam_app/data/state_gk_data.dart';
import 'package:arunachal_exam_app/features/account/view/account_screen.dart';
import 'package:arunachal_exam_app/features/auth/view/forgot_password_screen.dart';
import 'package:arunachal_exam_app/features/auth/view/login_screen.dart';
import 'package:arunachal_exam_app/features/auth/view/register_screen.dart';
import 'package:arunachal_exam_app/features/auth/view/welcome_screen.dart';
import 'package:arunachal_exam_app/features/chatbot/view/chatbot_screen.dart';
import 'package:arunachal_exam_app/features/exam/view/exam_screen.dart';
import 'package:arunachal_exam_app/features/home/view/bookmarks_screen.dart';
import 'package:arunachal_exam_app/features/home/view/current_affairs_gk_screen.dart';
import 'package:arunachal_exam_app/features/home/view/notifications_screen.dart';
import 'package:arunachal_exam_app/features/home/view/state_gk_screen.dart';
import 'package:arunachal_exam_app/features/learn/view/learn_feed_screen.dart';
import 'package:arunachal_exam_app/features/legal/view/legal_screen.dart';
import 'package:arunachal_exam_app/features/onboarding/view/onboarding_screen.dart';
import 'package:arunachal_exam_app/features/plan/view/study_plan_sheet.dart';
import 'package:arunachal_exam_app/features/profile/view/change_password_screen.dart';
import 'package:arunachal_exam_app/features/profile/view/edit_profile_screen.dart';
import 'package:arunachal_exam_app/features/profile/view/quiz_history_screen.dart';
import 'package:arunachal_exam_app/features/shell/view/app_shell.dart';
import 'package:arunachal_exam_app/features/streak/view/streak_screen.dart';
import 'package:arunachal_exam_app/features/study/view/grammar_hub_screen.dart';
import 'package:arunachal_exam_app/features/study/view/grammar_quiz_screen.dart';
import 'package:arunachal_exam_app/features/syllabus/view/syllabus_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import '../helpers/test_app.dart';

/// Every screen must pass Flutter's own accessibility checks in light and dark
/// mode: tap targets of at least 48 dp and a name on everything tappable.
///
/// Contrast is checked on the colour tokens. Flutter's own contrast check
/// samples pixels and reads the soft edges of small text as the text colour,
/// so it fails text that measures 5:1.
final _questions = [
  for (var i = 0; i < 3; i++)
    Question(
      id: 'q$i',
      examCode: 'APSSB-CGLE',
      year: 2024,
      subject: 'General Studies',
      questionText: 'Sample question number ${i + 1}?',
      options: const ['(a) Itanagar', '(b) Tawang', '(c) Pasighat', '(d) Ziro'],
      correctAnswer: 'a',
      officialAnswer: '(a)',
      solution: 'Explanation.',
    ),
];

class _Opener extends StatefulWidget {
  final void Function(BuildContext) open;
  const _Opener(this.open);
  @override
  State<_Opener> createState() => _OpenerState();
}

class _OpenerState extends State<_Opener> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => widget.open(context));
  }

  @override
  Widget build(BuildContext context) => const Scaffold();
}

final _screens = <String, Widget Function()>{
  'onboarding': () => const OnboardingScreen(),
  'welcome': () => const WelcomeScreen(),
  'login': () => const LoginScreen(),
  'register': () => const RegisterScreen(),
  'forgot password': () => const ForgotPasswordScreen(),
  'dashboard': () => const AppShell(initialTab: 0),
  'library': () => const AppShell(initialTab: 1),
  'mocks': () => const AppShell(initialTab: 2),
  'performance': () => const AppShell(initialTab: 3),
  'account': () => const AccountScreen(),
  'edit profile': () => const EditProfileScreen(),
  'change password': () => const ChangePasswordScreen(),
  'notifications': () => const NotificationsScreen(),
  'bookmarks': () => const BookmarksScreen(),
  'history': () => const QuizHistoryScreen(),
  'tutor': () => const ChatbotScreen(),
  'grammar hub': () => const GrammarHubScreen(),
  'grammar test': () => const GrammarQuizScreen(),
  'gk hub': () => const StateGkScreen(),
  'gk chapter': () => ChapterScreen(chapter: StateGkData.chapters.first),
  'learn feed': () => const LearnFeedScreen(),
  'syllabus': () => const SyllabusScreen(),
  'streak': () => const StreakScreen(),
  'current affairs': () => const CurrentAffairsGkScreen(),
  'plan sheet': () => _Opener((c) => showStudyPlanSheet(c)),
  'privacy': () => const LegalScreen(privacy: true),
  'terms': () => const LegalScreen(privacy: false),
  'exam': () => ExamScreen(
      examCode: 'X',
      testType: 'full',
      title: 'Paper',
      durationMinutes: 10,
      initialQuestions: _questions),
  'exam study mode': () => ExamScreen(
      examCode: 'X',
      testType: 'full',
      title: 'Paper',
      isStudyMode: true,
      initialQuestions: _questions),
};

double _ratio(Color text, Color on) {
  final a = text.computeLuminance(), b = on.computeLuminance();
  return (math.max(a, b) + 0.05) / (math.min(a, b) + 0.05);
}

void main() {
  for (final (name, a) in [('light', Aura.light), ('dark', Aura.dark)]) {
    test('$name text colours reach 4.5:1 on every background', () {
      final texts = {
        'ink': a.ink,
        'inkMuted': a.inkMuted,
        'inkFaint': a.inkFaint,
        'accent': a.accent,
        'danger': a.danger,
        'success': a.success,
        'review': a.review,
        'info': a.info,
      };
      final grounds = {
        'bg': a.bg,
        'bgTint': a.bgTint,
        'surface': a.surface,
        'surfaceSolid': a.surfaceSolid,
      };
      final low = [
        for (final t in texts.entries)
          for (final g in grounds.entries)
            if (_ratio(t.value, g.value) < 4.5)
              '${t.key} on ${g.key}: ${_ratio(t.value, g.value).toStringAsFixed(2)}',
        if (_ratio(a.onAccent, a.accent) < 4.5) 'onAccent',
        if (_ratio(a.onChrome, a.chrome) < 4.5) 'onChrome',
        if (_ratio(a.onTint, a.tint) < 4.5) 'onTint',
      ];
      expect(low, isEmpty);
    });
  }

  for (final dark in [false, true]) {
    for (final e in _screens.entries) {
      testWidgets('${e.key} ${dark ? 'dark' : 'light'}', (tester) async {
        final handle = tester.ensureSemantics();
        phoneViewport(tester, size: const Size(390, 844));
        final prefs = await testPrefs({
          'is_logged_in': true,
          'user_email': 'a@example.org',
          'user_name': 'Tashi Bam',
          'study_plan_v1': '{"completed":true}',
        });
        await tester.pumpWidget(ProviderScope(
          overrides: [
            ...testOverrides(prefs),
            currentAffairsProvider.overrideWith((_) async => FeedResult([
                  CurrentAffairsItem(
                    id: '1',
                    title: 'Exam dates announced',
                    summary: 'Summary of the item.',
                    source: 'Example Times',
                    published: DateTime.now(),
                    link: 'https://example.org',
                    examRelated: true,
                  ),
                ], failed: const [])),
          ],
          child: MaterialApp(
            theme: dark ? AppTheme.darkTheme : AppTheme.lightTheme,
            home: e.value(),
          ),
        ));
        await settle(tester, 12);
        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
        await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
        handle.dispose();
      });
    }
  }
}
