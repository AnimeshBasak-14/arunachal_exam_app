import 'dart:convert';
import 'package:arunachal_exam_app/features/learn/data/article_questions.dart';
import 'package:arunachal_exam_app/features/learn/data/festival_data.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('questions and festivals survive a trip through JSON', () {
    final q =
        jsonDecode(jsonEncode([for (final q in articleQuestions) q.toJson()]))
            as List;
    final back = [
      for (final j in q) ArticleQuestion.fromJson(j as Map<String, dynamic>)
    ];
    expect(back.length, articleQuestions.length);
    expect(back.first.question, articleQuestions.first.question);
    expect(back.first.wrong, articleQuestions.first.wrong);
    final f =
        jsonDecode(jsonEncode([for (final f in festivals) f.toJson()])) as List;
    final fb = [
      for (final j in f) Festival.fromJson(j as Map<String, dynamic>)
    ];
    expect(fb.map((x) => x.name), festivals.map((x) => x.name));
    expect(fb[4].exactDate, isTrue);
    expect(fb[2].when, isNull);
  });

  test('every question has distinct options that do not repeat the answer', () {
    for (final q in articleQuestions) {
      final all = [q.right, ...q.wrong];
      expect(all.toSet().length, all.length, reason: q.question);
    }
  });
}
