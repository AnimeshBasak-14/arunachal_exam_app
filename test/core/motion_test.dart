import 'dart:io';

import 'package:arunachal_exam_app/core/theme/motion.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('speeds match the design', () {
    expect(AuraMotion.quick, const Duration(milliseconds: 160));
    expect(AuraMotion.normal, const Duration(milliseconds: 240));
    expect(AuraMotion.slow, const Duration(milliseconds: 360));
    expect(AuraMotion.curve, Curves.easeOutCubic);
  });

  group('glideToPage', () {
    Future<(BuildContext, PageController)> pages(
        WidgetTester tester, bool reduced) async {
      final c = PageController();
      addTearDown(c.dispose);
      late BuildContext context;
      await tester.pumpWidget(MediaQuery(
        data: MediaQueryData(disableAnimations: reduced),
        child: Directionality(
          textDirection: TextDirection.ltr,
          child: Builder(builder: (ctx) {
            context = ctx;
            return PageView(
                controller: c,
                children: const [Text('0'), Text('1'), Text('2')]);
          }),
        ),
      ));
      return (context, c);
    }

    testWidgets('jumps when motion is reduced', (tester) async {
      final (context, c) = await pages(tester, true);
      glideToPage(context, c, 2);
      await tester.pump();
      expect(c.page, 2);
      expect(tester.takeException(), isNull);
    });

    testWidgets('glides otherwise', (tester) async {
      final (context, c) = await pages(tester, false);
      glideToPage(context, c, 2);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      expect(c.page, allOf(greaterThan(0), lessThan(2)));
      await tester.pump(const Duration(milliseconds: 300));
      expect(c.page, 2);
    });
  });

  group('glideTo', () {
    Future<(BuildContext, ScrollController)> list(
        WidgetTester tester, bool reduced) async {
      final c = ScrollController();
      addTearDown(c.dispose);
      late BuildContext context;
      await tester.pumpWidget(MediaQuery(
        data: MediaQueryData(disableAnimations: reduced),
        child: Directionality(
          textDirection: TextDirection.ltr,
          child: Builder(builder: (ctx) {
            context = ctx;
            return ListView(
                controller: c, children: const [SizedBox(height: 3000)]);
          }),
        ),
      ));
      return (context, c);
    }

    testWidgets('jumps when motion is reduced', (tester) async {
      final (context, c) = await list(tester, true);
      glideTo(context, c, 500);
      await tester.pump();
      expect(c.offset, 500);
      expect(tester.takeException(), isNull);
    });

    testWidgets('a jump stops at the end of the list', (tester) async {
      final (context, c) = await list(tester, true);
      glideTo(context, c, 99999);
      await tester.pump();
      expect(c.offset, c.position.maxScrollExtent);
    });

    testWidgets('glides otherwise', (tester) async {
      final (context, c) = await list(tester, false);
      glideTo(context, c, 500);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      expect(c.offset, allOf(greaterThan(0), lessThan(500)));
      await tester.pump(const Duration(milliseconds: 300));
      expect(c.offset, 500);
    });
  });

  test('screens take their speeds from AuraMotion', () {
    // Waits and one-off effects, not screen motion.
    const allowed = {
      'lib/core/widgets/net_photo.dart': ['ms'],
      'lib/features/learn/view/learn_feed_screen.dart': [
        '700',
        '1800',
        '320',
        '650',
      ],
      'lib/features/mocks/view/live_mock_card.dart': ['1400'],
      'lib/features/streak/view/coin_widgets.dart': ['1600'],
    };
    final stray = <String>[];
    for (final f in Directory('lib').listSync(recursive: true)) {
      if (f is! File || !f.path.endsWith('.dart')) continue;
      if (f.path.startsWith('lib/features/admin/') ||
          f.path == 'lib/core/theme/motion.dart') {
        continue;
      }
      final left = [...?allowed[f.path]];
      for (final m in RegExp(r'Duration\(\s*milliseconds:\s*(\w+)')
          .allMatches(f.readAsStringSync())) {
        if (!left.remove(m[1])) stray.add('${f.path}: ${m[1]}');
      }
    }
    expect(stray, isEmpty);
  });
}
