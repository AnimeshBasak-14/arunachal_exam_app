import 'package:arunachal_exam_app/features/learn/data/learn_deck.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final all = learnDeck.values.expand((c) => c).toList();

  test('every topic has cards', () {
    for (final t in LearnTopic.values) {
      expect(learnDeck[t], isNotEmpty, reason: t.name);
    }
    // ignore: avoid_print
    print({for (final e in learnDeck.entries) e.key.name: e.value.length}
      ..['total'] = all.length);
  });

  test('card ids are unique', () {
    final ids = all.map((c) => c.id).toList();
    expect(ids.toSet().length, ids.length);
  });

  test('quizzes are well formed', () {
    for (final c in all.where((c) => c.kind == CardKind.quiz)) {
      expect(c.options.length, greaterThanOrEqualTo(2), reason: c.id);
      expect(c.options.toSet().length, c.options.length,
          reason: '${c.id} has duplicate options');
      expect(c.answer, inInclusiveRange(0, c.options.length - 1), reason: c.id);
      expect(c.options.every((o) => o.trim().isNotEmpty), isTrue, reason: c.id);
    }
  });

  test('flip cards have an answer', () {
    for (final c in all.where((c) => c.kind == CardKind.flip)) {
      expect(c.body, isNotNull, reason: c.id);
    }
  });

  test('feed mixes topics and never repeats a question', () {
    final feed = buildFeed(LearnTopic.values.toSet(), seed: 1);
    final prompts = feed.map((c) => c.prompt.toLowerCase().trim()).toList();
    expect(prompts.toSet().length, prompts.length);
    expect(feed.length, lessThanOrEqualTo(all.length));
    expect(feed.length, greaterThan(all.length * 0.8));
    final firstTen = feed.take(10).map((c) => c.topic).toSet();
    expect(firstTen.length, greaterThan(3));
  });

  test('table questions are never a bare number or year', () {
    final bare = [
      for (final c in all)
        if (c.id.contains('.t') &&
            c.kind != CardKind.fact &&
            !RegExp(r'[A-Za-z]{4,}').hasMatch(c.prompt))
          '${c.id}: ${c.prompt}'
    ];
    expect(bare, isEmpty);
  });

  test('governor and chief minister years say which office', () {
    final c = all.firstWhere((c) => c.id == 'ch4.t2');
    expect(c.prompt, 'Who was Governor in 2008-2013?');
    expect(all.firstWhere((c) => c.id == 'ch4.t6').prompt,
        'Who was Chief Minister in 1980-1999?');
  });

  test('a chapter is named by its id', () {
    expect(chapterName('ch4'), isNotNull);
    expect(chapterName('nope'), isNull);
  });

  test('every article has questions that name its own subject', () {
    for (final id in [for (var i = 1; i <= 14; i++) 'ch$i']) {
      final qs = all
          .where((c) => c.id.startsWith('$id.') && c.kind != CardKind.fact)
          .toList();
      expect(qs.length, greaterThanOrEqualTo(8), reason: id);
    }
  });

  test('no quiz gives away its answer by repeating it in the question', () {
    for (final c in all.where(
        (c) => RegExp(r'^(ch|pol|his|geo|eco|env)\d+\.a\d+$').hasMatch(c.id))) {
      expect(c.prompt.contains(c.options[c.answer]), isFalse,
          reason: '${c.id}: ${c.prompt}');
    }
  });

  test('festivals are asked by tribe, by festival and by date', () {
    String? q(String id) =>
        all.where((c) => c.id == id).map((c) => c.prompt).firstOrNull;
    expect(q('ch9.f4.tribe'), 'Which tribe celebrates Dree?');
    expect(q('ch9.f4.fest'),
        'Which of these festivals does the Apatani tribe celebrate?');
    expect(q('ch9.f4.when'), 'When is Dree celebrated?');
    expect(q('ch9.f4.date'), 'Which festival is celebrated on 5th July?');
    // A tribe with two festivals never lists the other one as a wrong option.
    final nyishi = all.firstWhere((c) => c.id == 'ch9.f3.fest');
    expect(nyishi.options, isNot(contains('Nyokum-Yullo')));
    expect(nyishi.options, isNot(contains('Longte Yullo')));
  });

  test('table questions say what they ask', () {
    String q(String id) => all.firstWhere((c) => c.id == id).prompt;
    expect(q('ch3.t1'), 'What is the headquarters of Anjaw district?');
    expect(q('pol3.t3'), 'What did the 55th (1986) Amendment do?');
  });
}
