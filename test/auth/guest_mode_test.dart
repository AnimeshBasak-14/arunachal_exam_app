import 'package:arunachal_exam_app/core/theme/app_theme.dart';
import 'package:arunachal_exam_app/features/auth/view/welcome_screen.dart';
import 'package:arunachal_exam_app/features/legal/view/legal_screen.dart';
import 'package:arunachal_exam_app/features/shell/view/app_shell.dart';
import 'package:arunachal_exam_app/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';
import 'package:arunachal_exam_app/core/services/firebase_service.dart';
import 'package:arunachal_exam_app/core/services/service_providers.dart';
import '../helpers/test_app.dart';

class _App extends ConsumerWidget {
  const _App();
  @override
  Widget build(BuildContext context, WidgetRef ref) => MaterialApp.router(
      theme: AppTheme.lightTheme, routerConfig: ref.watch(routerProvider));
}

Future<void> _pump(WidgetTester tester, Map<String, Object> prefs) async {
  phoneViewport(tester, size: const Size(390, 844));
  final firebase = MockFirebaseService();
  when(() => firebase.analytics).thenReturn(null);
  final p = await testPrefs(prefs);
  await tester.pumpWidget(ProviderScope(overrides: [
    sharedPreferencesProvider.overrideWithValue(p),
    firebaseServiceProvider.overrideWithValue(firebase),
  ], child: const _App()));
  await settle(tester, 8);
}

void main() {
  testWidgets('a guest can look around, and tests ask for an account',
      (tester) async {
    await _pump(tester, {'onboarding_completed': true});
    expect(find.byType(WelcomeScreen), findsOneWidget);

    await tester.ensureVisible(find.text('Look around first'));
    await tester.tap(find.text('Look around first'));
    await settle(tester, 10);
    expect(find.byType(AppShell), findsOneWidget);

    GoRouter.of(tester.element(find.byType(AppShell)))
        .push('/mock-test/X/full');
    await settle(tester, 10);
    expect(find.textContaining('a free account'), findsOneWidget);
    await tester.ensureVisible(find.text('Keep looking around'));
    await tester.tap(find.text('Keep looking around'));
    await settle(tester, 10);
    expect(find.byType(AppShell), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('privacy policy opens without an account', (tester) async {
    await _pump(tester, {'onboarding_completed': true});
    await tester.ensureVisible(find.text('Privacy policy'));
    await tester.tap(find.text('Privacy policy'));
    await settle(tester, 10);
    expect(find.byType(LegalScreen), findsOneWidget);
    expect(find.text('In short'), findsOneWidget);
  });
}
