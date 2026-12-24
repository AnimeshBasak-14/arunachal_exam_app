import 'package:arunachal_exam_app/core/theme/app_theme.dart';
import 'package:arunachal_exam_app/core/theme/aura.dart';
import 'package:arunachal_exam_app/core/widgets/aura/aura_widgets.dart';
import 'package:arunachal_exam_app/features/papers/data/paper.dart';
import 'package:arunachal_exam_app/features/papers/view/paper_widgets.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Future<void> pump(WidgetTester tester, Widget child, {bool dark = false}) =>
    tester.pumpWidget(MaterialApp(
      theme: dark ? AppTheme.darkTheme : AppTheme.lightTheme,
      home: Scaffold(body: child),
    ));

BoxDecoration cardBox(WidgetTester tester) => tester
    .widget<DecoratedBox>(find
        .descendant(
            of: find.byType(GlassCard), matching: find.byType(DecoratedBox))
        .first)
    .decoration as BoxDecoration;

Color edge(BoxDecoration d) =>
    (d.border as Border?)?.top.color ?? Colors.transparent;

void main() {
  testWidgets('a light card is a plain fill, without a line or shadow',
      (tester) async {
    await pump(tester, const GlassCard(child: Text('x')));
    final d = cardBox(tester);
    expect(d.color, Aura.light.surface);
    expect(edge(d).a, 0);
    expect(d.boxShadow ?? const [], isEmpty);
  });

  testWidgets('a dark card keeps a visible edge', (tester) async {
    await pump(tester, const GlassCard(child: Text('x')), dark: true);
    expect(edge(cardBox(tester)), Aura.dark.hairline);
    expect(Aura.dark.hairline.a, greaterThan(0));
  });

  testWidgets('a card can still ask for its own edge', (tester) async {
    await pump(tester,
        GlassCard(borderColor: Aura.light.danger, child: const Text('x')));
    expect(edge(cardBox(tester)), Aura.light.danger);
  });

  testWidgets('an elevated card keeps its shadow in light mode',
      (tester) async {
    await pump(tester, const GlassCard(elevated: true, child: Text('x')));
    expect(cardBox(tester).boxShadow, Aura.light.elevatedShadow);
  });

  testWidgets('a list is open unless it asks for a box', (tester) async {
    const rows = [Text('a'), Text('b')];
    await pump(tester, const GlassList(children: rows));
    expect(find.byType(GlassCard), findsNothing);
    expect(find.byType(Divider), findsNothing);

    await pump(tester, const GlassList(boxed: true, children: rows));
    expect(find.byType(GlassCard), findsOneWidget);
    expect(find.byType(Divider), findsOneWidget);
  });

  testWidgets('an open row has a round icon, a 48 px target and works',
      (tester) async {
    int taps = 0;
    await pump(
        tester,
        GlassList(children: [
          GlassListRow(
              icon: CupertinoIcons.book, title: 'Library', onTap: () => taps++),
        ]));
    final circle = find.ancestor(
        of: find.byIcon(CupertinoIcons.book),
        matching: find.byWidgetPredicate((w) =>
            w is Container &&
            (w.decoration as BoxDecoration?)?.shape == BoxShape.circle));
    expect(tester.getSize(circle), const Size(40, 40));
    expect(
        (tester.widget<Container>(circle).decoration! as BoxDecoration).color,
        Aura.light.surface);
    expect(tester.getSize(find.byType(GlassListRow)).height,
        greaterThanOrEqualTo(48));
    await tester.tap(find.text('Library'));
    expect(taps, 1);
  });

  testWidgets('a loading row is announced once', (tester) async {
    final semantics = tester.ensureSemantics();
    await pump(tester, const SkeletonRow());
    expect(find.byType(SkeletonBox), findsAtLeast(2));
    expect(find.bySemanticsLabel('Loading'), findsOneWidget);
    semantics.dispose();
  });

  testWidgets('a paper is an open row that still opens its sheet',
      (tester) async {
    final paper = Paper.fromJson({
      'id': 'p1',
      'kind': 'pyq',
      'title': 'APSSB CGL 2024 Solved Paper',
      'exam_code': 'APSSB-CGLE-2024',
      'year': 2024,
      'question_count': 100,
      'total_questions': 100,
    });
    await pump(tester, PaperRow(paper: paper));
    expect(find.byType(GlassCard), findsNothing);
    await tester.tap(find.byType(PaperRow));
    await tester.pumpAndSettle();
    expect(find.byType(BottomSheet), findsOneWidget);
  });
}
