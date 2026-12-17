import 'dart:convert';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/services/question_repository.dart';
import '../../../core/services/service_providers.dart';
import 'attempt.dart';

/// A test that was started and not submitted. It is kept on the phone so a
/// call, a flat battery or a closed app never costs the student their answers.
class ExamDraft {
  final String examCode;
  final String testType;
  final String? testId;
  final String? paperType;
  final String title;
  final bool study;
  final int totalSeconds;
  final int remainingSeconds;
  final int index;
  final Map<String, String> answers;
  final Set<String> marked;
  final Set<String> visited;
  final List<Question> questions;

  const ExamDraft({
    required this.examCode,
    required this.testType,
    required this.title,
    required this.study,
    required this.totalSeconds,
    required this.remainingSeconds,
    required this.index,
    required this.answers,
    required this.marked,
    required this.visited,
    required this.questions,
    this.testId,
    this.paperType,
  });

  int get answered => questions.where((q) => answers.containsKey(q.id)).length;

  /// Two sittings of the same paper in the same mode share a key.
  String get key =>
      keyFor(testId: testId, examCode: examCode, title: title, study: study);

  static String keyFor({
    required String? testId,
    required String examCode,
    required String title,
    required bool study,
  }) =>
      '${(testId?.isNotEmpty ?? false) ? testId : '$examCode/$title'}/$study';

  Map<String, dynamic> _stateJson() => {
        'examCode': examCode,
        'testType': testType,
        'testId': testId,
        'paperType': paperType,
        'title': title,
        'study': study,
        'totalSeconds': totalSeconds,
        'remainingSeconds': remainingSeconds,
        'index': index,
        'answers': answers,
        'marked': marked.toList(),
        'visited': visited.toList(),
      };

  static Map<String, dynamic> _questionJson(Question q) => {
        ...Attempt.questionToMap(q),
        'optionImages': q.optionImages,
        'imageUrl': q.imageUrl,
        'passageId': q.passageId,
        'groupId': q.groupId,
        'testTitle': q.testTitle,
      };

  static Question _questionFrom(Map<String, dynamic> m) =>
      Question.fromMap(m['id']?.toString() ?? '', m).copyWith(
        optionImages: [
          for (final i in (m['optionImages'] as List? ?? const []))
            i?.toString()
        ],
      );

  static ExamDraft? _read(String? state, String? questions) {
    if (state == null || questions == null) return null;
    try {
      final s = jsonDecode(state) as Map<String, dynamic>;
      final qs = [
        for (final m in jsonDecode(questions) as List)
          _questionFrom(Map<String, dynamic>.from(m as Map))
      ];
      if (qs.isEmpty) return null;
      return ExamDraft(
        examCode: s['examCode'] as String? ?? '',
        testType: s['testType'] as String? ?? 'full',
        testId: s['testId'] as String?,
        paperType: s['paperType'] as String?,
        title: s['title'] as String? ?? 'Test',
        study: s['study'] as bool? ?? false,
        totalSeconds: (s['totalSeconds'] as num?)?.toInt() ?? 0,
        remainingSeconds: (s['remainingSeconds'] as num?)?.toInt() ?? 0,
        index: ((s['index'] as num?)?.toInt() ?? 0).clamp(0, qs.length - 1),
        answers: Map<String, String>.from(s['answers'] as Map? ?? const {}),
        marked: {...List<String>.from(s['marked'] as List? ?? const [])},
        visited: {...List<String>.from(s['visited'] as List? ?? const [])},
        questions: qs,
      );
    } catch (_) {
      return null; // unreadable draft: behave as if there were none
    }
  }
}

/// The one unfinished test of the signed-in student, or null.
class ExamDraftNotifier extends Notifier<ExamDraft?> {
  // The paper is large and never changes, so it is written once. The answers
  // are small and are written after every tap.
  static const _stateKey = 'exam_draft_state_v1';
  static const _paperKey = 'exam_draft_paper_v1';
  String? _paperSavedFor;

  String _k(String base) {
    final email =
        ref.read(storageServiceProvider).userEmail.trim().toLowerCase();
    return '${base}_$email';
  }

  @override
  ExamDraft? build() {
    final prefs = ref.read(sharedPreferencesProvider);
    return ExamDraft._read(
        prefs.getString(_k(_stateKey)), prefs.getString(_k(_paperKey)));
  }

  Future<void> save(ExamDraft d) async {
    final prefs = ref.read(sharedPreferencesProvider);
    state = d;
    if (_paperSavedFor != d.key) {
      _paperSavedFor = d.key;
      await prefs.setString(_k(_paperKey),
          jsonEncode(d.questions.map(ExamDraft._questionJson).toList()));
    }
    await prefs.setString(_k(_stateKey), jsonEncode(d._stateJson()));
  }

  Future<void> clear() async {
    final prefs = ref.read(sharedPreferencesProvider);
    _paperSavedFor = null;
    state = null;
    await prefs.remove(_k(_stateKey));
    await prefs.remove(_k(_paperKey));
  }
}

final examDraftProvider =
    NotifierProvider<ExamDraftNotifier, ExamDraft?>(ExamDraftNotifier.new);

/// "34 min left" for a timed test, "12 of 50 answered" for both kinds.
String draftSummary(ExamDraft d) {
  final done = '${d.answered} of ${d.questions.length} answered';
  if (d.study) return done;
  final m = (d.remainingSeconds / 60).ceil();
  return '$done, $m min left';
}
