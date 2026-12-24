import 'package:arunachal_exam_app/core/services/question_repository.dart';
import 'package:arunachal_exam_app/core/theme/app_theme.dart';
import 'package:arunachal_exam_app/core/widgets/net_photo.dart';
import 'package:arunachal_exam_app/features/exam/view/question_view.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_cache_manager/flutter_cache_manager.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/test_app.dart';

/// A cache with no network behind it: every download fails.
class _OfflineCache extends Fake implements CacheManager {
  final requests = <String>[];

  @override
  Stream<FileResponse> getFileStream(String url,
      {String? key, Map<String, String>? headers, bool withProgress = false}) {
    requests.add(url);
    return Stream.error(Exception('offline'));
  }

  @override
  Future<void> removeFile(String key) async {}
}

const _url = 'https://example.org/figure.png';

void main() {
  late _OfflineCache cache;
  setUp(() {
    cache = _OfflineCache();
    netPhotoUsesCache = true;
  });
  tearDown(() => netPhotoUsesCache = false);

  Future<void> pump(WidgetTester tester, Widget child) async {
    phoneViewport(tester);
    await tester.pumpWidget(MaterialApp(
      theme: AppTheme.lightTheme,
      home: Scaffold(body: SizedBox(width: 300, height: 200, child: child)),
    ));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
  }

  /// Lets the waiting retry timer go before the test ends.
  Future<void> close(WidgetTester tester) =>
      tester.pumpWidget(const SizedBox());

  testWidgets('a failed photo shows the usual icon', (tester) async {
    await pump(tester, NetPhoto(_url, cache: cache));
    expect(find.byIcon(CupertinoIcons.photo), findsOneWidget);
    await close(tester);
  });

  testWidgets('failed replaces the icon, and a tap tries again',
      (tester) async {
    await pump(
        tester, NetPhoto(_url, cache: cache, failed: const Text('No picture')));
    expect(find.text('No picture'), findsOneWidget);
    expect(find.byIcon(CupertinoIcons.photo), findsNothing);
    expect(cache.requests, hasLength(1));

    await tester.tap(find.text('No picture'));
    await tester.pump();
    // The message stays put while the retry runs, so the page doesn't jump.
    expect(find.text('No picture'), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 400));
    expect(cache.requests, hasLength(2));
    await close(tester);
  });

  testWidgets('a photo keeps retrying by itself', (tester) async {
    await pump(tester, NetPhoto(_url, cache: cache));
    await tester.pump(const Duration(seconds: 3));
    await tester.pump(const Duration(milliseconds: 400));
    expect(cache.requests, hasLength(2));
    await close(tester);
  });

  group('question pictures', () {
    Question question({String? image, List<String> optionImages = const []}) =>
        Question(
          id: 'q1',
          examCode: 'APSSB-CGLE',
          year: 2024,
          subject: 'Maths',
          questionText: 'What is the angle in the figure?',
          options: const ['(a) 30', '(b) 45', '(c) 60', '(d) 90'],
          correctAnswer: 'a',
          officialAnswer: '(a)',
          solution: '',
          questionImage: image,
          optionImages: optionImages,
        );

    Future<List<String>> show(WidgetTester tester, Question q) async {
      final picked = <String>[];
      netPhotoUsesCache = false; // uses the app's own cache, so no plugins
      phoneViewport(tester);
      await tester.pumpWidget(MaterialApp(
        theme: AppTheme.lightTheme,
        home: scaled(Scaffold(
          body: QuestionView(
              question: q, number: 1, total: 1, onSelect: picked.add),
        )),
      ));
      await settle(tester, 6);
      return picked;
    }

    testWidgets('say so when they cannot load', (tester) async {
      await show(tester, question(image: _url));
      expect(find.text('Image unavailable offline'), findsOneWidget);
      await tester.tap(find.text('Image unavailable offline'));
      await settle(tester, 6);
      expect(find.text('Image unavailable offline'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('tapping a broken picture in an option picks that option',
        (tester) async {
      final picked =
          await show(tester, question(optionImages: const ['', _url, '', '']));
      await tester.tap(find.text('Image unavailable offline'),
          warnIfMissed: false);
      await tester.pump();
      expect(picked, ['b']);
    });
  });
}
