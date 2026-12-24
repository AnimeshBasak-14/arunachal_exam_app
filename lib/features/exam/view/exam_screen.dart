import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;
import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, kIsWeb, TargetPlatform;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/services/exam_repository.dart';
import '../../../core/services/firebase_service.dart';
import '../../../core/services/question_repository.dart';
import '../../../core/services/remote_config_service.dart';
import '../../../core/services/service_providers.dart';
import '../../../core/services/streak_service.dart';
import '../../../core/theme/aura.dart';
import '../../../core/utils/rank_utils.dart';
import '../../../core/widgets/ai_explain_sheet.dart';
import '../../../core/widgets/aura/aura_widgets.dart';
import '../../auth/viewmodel/auth_viewmodel.dart';
import '../data/attempt.dart';
import '../data/exam_draft.dart';
import 'question_view.dart';
import '../../streak/data/time_tracker.dart';
import '../../streak/data/coins.dart';
import '../../streak/data/questions_today.dart';
import '../../../core/theme/motion.dart';

/// Full-screen exam engine: one question per page, persistent timer, and a
/// question palette drawer. Study mode drops the timer and reveals the key
/// after each answer.
class ExamScreen extends ConsumerStatefulWidget {
  final String examCode;
  final String testType; // 'full', or a question count such as '10'
  final String? testId;
  final String? title;
  final String? subject;
  final String? difficulty;
  final String? paperType; // 'PYQ', 'MOCK' or 'BOTH'
  final int? year;
  final int? durationMinutes;
  final bool isStudyMode;
  final List<Question>? initialQuestions;

  /// Continue this unfinished test instead of loading a new one.
  final ExamDraft? draft;

  const ExamScreen({
    super.key,
    required this.examCode,
    required this.testType,
    this.testId,
    this.title,
    this.subject,
    this.difficulty,
    this.paperType,
    this.year,
    this.durationMinutes,
    this.isStudyMode = false,
    this.initialQuestions,
    this.draft,
  });

  @override
  ConsumerState<ExamScreen> createState() => _ExamScreenState();
}

class _ExamScreenState extends ConsumerState<ExamScreen> {
  final _scaffold = GlobalKey<ScaffoldState>();
  late final _page = PageController(initialPage: widget.draft?.index ?? 0);
  final _remaining = ValueNotifier<int>(0);

  List<Question> _qs = const [];
  bool _loading = true;
  final Map<String, String> _answers = {};
  final Set<String> _marked = {};
  final Set<String> _visited = {};
  int _index = 0;
  int _totalSeconds = 0;
  Timer? _timer;
  bool _submitted = false;
  late final AppLifecycleListener _lifecycle;
  late final ExamDraftNotifier _drafts;
  ({DateTime at, int remaining})? _away;

  bool get _study => widget.draft?.study ?? widget.isStudyMode;
  String get _examCode => widget.draft?.examCode ?? widget.examCode;
  String? get _testId => widget.draft?.testId ?? widget.testId;
  String? get _paperType => widget.draft?.paperType ?? widget.paperType;
  bool get _isMobile =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  String get _title {
    if (widget.draft != null) return widget.draft!.title;
    if (widget.title?.trim().isNotEmpty ?? false) return widget.title!.trim();
    if (_qs.isNotEmpty && _qs.first.testTitle.isNotEmpty) {
      return _qs.first.testTitle;
    }
    if (widget.subject?.isNotEmpty ?? false) {
      return '${widget.subject} practice';
    }
    return '${widget.examCode} mock test';
  }

  @override
  void initState() {
    super.initState();
    _drafts = ref.read(examDraftProvider.notifier);
    _lifecycle = AppLifecycleListener(onHide: _onAway, onShow: _onBack);
    final draft = widget.draft;
    final initial = widget.initialQuestions;
    if (draft != null) {
      _qs = draft.questions;
      _loading = false;
      _answers.addAll(draft.answers);
      _marked.addAll(draft.marked);
      _visited.addAll(draft.visited);
      _index = draft.index;
      _totalSeconds = draft.totalSeconds;
      _remaining.value = draft.remainingSeconds;
      if (!_study) _startTimer();
    } else if (initial != null && initial.isNotEmpty) {
      _ready(List.of(initial),
          widget.durationMinutes ?? _bucketMinutes(initial.length));
    } else {
      _load();
    }
  }

  /// Phones stop timers in the background. Remember when the app went away
  /// and take that time off the clock on return, as a real exam would.
  void _onAway() {
    _saveDraft();
    if (!_study && (_timer?.isActive ?? false)) {
      _away = (at: DateTime.now(), remaining: _remaining.value);
    }
  }

  void _onBack() {
    final away = _away;
    _away = null;
    if (away == null || _submitted) return;
    final left = away.remaining - DateTime.now().difference(away.at).inSeconds;
    _remaining.value = math.max(0, math.min(_remaining.value, left));
  }

  void _saveDraft() {
    if (_submitted || _qs.isEmpty || _answers.isEmpty) return;
    unawaited(_drafts.save(ExamDraft(
      examCode: _examCode,
      testType: widget.testType,
      testId: _testId,
      paperType: _paperType,
      title: _title,
      study: _study,
      totalSeconds: _totalSeconds,
      remainingSeconds: _remaining.value,
      index: _index,
      answers: Map.of(_answers),
      marked: Set.of(_marked),
      visited: Set.of(_visited),
      questions: _qs,
    )));
  }

  /// Called once a fresh paper is ready. An unfinished test would be replaced
  /// by the first answer, so ask before that happens.
  Future<void> _offerDraft() async {
    final draft = ref.read(examDraftProvider);
    if (draft == null || draft.answered == 0 || widget.draft != null) return;
    final same = draft.key ==
        ExamDraft.keyFor(
            testId: _testId, examCode: _examCode, title: _title, study: _study);
    final resume = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        title: Text(same
            ? 'Continue where you stopped?'
            : 'You have an unfinished test'),
        content: Text(same
            ? '${draftSummary(draft)}. Starting again deletes those answers.'
            : '${draft.title}: ${draftSummary(draft)}. Starting this one replaces it.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(same ? 'Start again' : 'Start this one'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: FilledButton.styleFrom(minimumSize: const Size(110, 48)),
            child: const Text('Continue'),
          ),
        ],
      ),
    );
    if (!mounted) return;
    if (resume == true) {
      context.pushReplacement('/mock-test/resume/draft', extra: draft);
    } else {
      await _drafts.clear();
    }
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    _timer?.cancel();
    _page.dispose();
    _remaining.dispose();
    super.dispose();
  }

  static int _bucketMinutes(int n) => n <= 10 ? 15 : (n <= 20 ? 30 : 60);

  void _ready(List<Question> qs, int minutes, {int? seconds}) {
    _totalSeconds = seconds ?? minutes * 60;
    _remaining.value = _totalSeconds;
    setState(() {
      _qs = qs;
      _loading = false;
      if (qs.isNotEmpty) _visited.add(qs.first.id);
    });
    if (qs.isEmpty) return;
    // The clock starts after the question about an unfinished test, if any.
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      await _offerDraft();
      if (mounted && !_study && !_submitted) _startTimer();
    });
  }

  /// Same selection rules as before the redesign: a specific paper by
  /// test id, otherwise a pool filtered by exam, type, subject and difficulty.
  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final testId = widget.testId;
      if (testId != null && testId.isNotEmpty) {
        final qs = await ExamRepository.instance.fetchQuestionsForTest(testId);
        if (qs.isNotEmpty && mounted) {
          _ready(qs, widget.durationMinutes ?? _bucketMinutes(qs.length));
          return;
        }
      }

      final type = widget.paperType?.toUpperCase() ?? 'MOCK';
      final examQs = await QuestionRepository.fetchLiveQuestions(
          examCode: widget.examCode, paperType: type, year: widget.year);
      var pool =
          examQs.where((q) => q.paperType.toUpperCase() == type).toList();

      if (type == 'MOCK' && pool.isEmpty) {
        final general = await QuestionRepository.fetchLiveQuestions(
            examCode: 'APSSB-MOCK', paperType: 'MOCK');
        pool =
            general.where((q) => q.paperType.toUpperCase() == 'MOCK').toList();
      }
      if (widget.examCode.toUpperCase() == 'ALL') {
        final broad = await QuestionRepository.fetchLiveQuestions(
            examCode: '', paperType: type);
        pool = broad.where((q) => q.paperType.toUpperCase() == type).toList();
      }
      if (pool.isEmpty) {
        pool = await QuestionRepository.fetchLiveQuestions(
            examCode: widget.examCode);
      }

      final subject = widget.subject;
      if (subject != null && subject.isNotEmpty && subject != 'All') {
        final s = subject.toLowerCase();
        final english = s.contains('english') || s.contains('comprehension');
        final filtered = pool.where((q) {
          final qs = q.subject.toLowerCase();
          if (english) {
            return qs.contains('english') ||
                qs.contains('comprehension') ||
                qs.contains('grammar') ||
                qs.contains('reading');
          }
          return qs.contains(s) || s.contains(qs);
        }).toList();
        if (filtered.isNotEmpty) pool = filtered;
      }

      final diff = widget.difficulty;
      if (diff != null && diff.isNotEmpty && diff != 'All Levels') {
        final filtered = pool
            .where((q) => q.difficulty.toLowerCase() == diff.toLowerCase())
            .toList();
        if (filtered.isNotEmpty) pool = filtered;
      }

      if (!mounted) return;
      if (pool.isEmpty) {
        setState(() => _loading = false);
        return;
      }

      final full = widget.testType.toLowerCase() == 'full';
      final count = int.tryParse(widget.testType) ??
          (full
              ? pool.length
              : RemoteConfigService.instance.dailyTestQuestionCount);
      final picked = full
          ? List<Question>.from(pool)
          : (List<Question>.from(pool)..shuffle(math.Random()))
              .take(count)
              .toList();

      final int seconds;
      if ((widget.durationMinutes ?? 0) > 0) {
        seconds = widget.durationMinutes! * 60;
      } else if (full && picked.first.timeLimitMins > 0) {
        seconds = picked.first.timeLimitMins * 60;
      } else {
        seconds = math.max(300, picked.length * 60);
      }
      _ready(picked, 0, seconds: seconds);
    } catch (e) {
      debugPrint('[Exam] load error: $e');
      if (mounted) setState(() => _loading = false);
    }
  }

  void _startTimer() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (_remaining.value <= 0) {
        t.cancel();
        if (_isMobile) HapticFeedback.heavyImpact();
        _submit();
        return;
      }
      _remaining.value--;
      if (_remaining.value % 15 == 0) _saveDraft();
      if (_isMobile && _remaining.value <= 5 && _remaining.value > 0) {
        HapticFeedback.lightImpact();
      }
    });
  }

  void _goTo(int i) {
    if (i < 0 || i >= _qs.length) return;
    glideToPage(context, _page, i);
  }

  void _select(Question q, String letter) {
    if (_study && _answers.containsKey(q.id)) return; // first answer is final
    setState(() => _answers[q.id] = letter);
    _saveDraft();
  }

  ({int answered, int marked, int notAnswered}) get _counts {
    final answered = _qs.where((q) => _answers.containsKey(q.id)).length;
    return (
      answered: answered,
      marked: _qs.where((q) => _marked.contains(q.id)).length,
      notAnswered: _qs.length - answered,
    );
  }

  Future<void> _confirmSubmit() async {
    final c = _counts;
    final a = context.aura;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(_study ? 'Finish session?' : 'Submit test?'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _SummaryLine('Answered', c.answered, a.accent),
            _SummaryLine('Marked for review', c.marked, a.review),
            _SummaryLine('Not answered', c.notAnswered, a.inkFaint),
            if (!_study) ...[
              const SizedBox(height: 14),
              Text('You cannot change answers after submitting.',
                  style: AuraType.sans(13.5, a.inkMuted)),
            ],
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text('Keep going',
                style: AuraType.sans(14, a.inkMuted, weight: FontWeight.w600)),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: FilledButton.styleFrom(minimumSize: const Size(110, 46)),
            child: Text(_study ? 'Finish' : 'Submit'),
          ),
        ],
      ),
    );
    if (ok == true) {
      HapticFeedback.lightImpact();
      _submit();
    }
  }

  Future<bool> _confirmLeave() async {
    if (_answers.isEmpty) return true; // nothing to lose
    final a = context.aura;
    final leave = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Leave this test?'),
        content: Text(_study
            ? 'Your answers are saved. Continue from the dashboard when you like.'
            : 'Your answers are saved and the clock stops until you come back. Continue from the dashboard, or stay and submit to get your score.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text('Save and leave',
                style: AuraType.sans(14, a.inkMuted, weight: FontWeight.w600)),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, false),
            style: FilledButton.styleFrom(minimumSize: const Size(110, 46)),
            child: const Text('Stay'),
          ),
        ],
      ),
    );
    if (leave == true) _saveDraft();
    return leave ?? false;
  }

  void _submit() {
    if (_submitted || _qs.isEmpty) return;
    _submitted = true;
    _timer?.cancel();
    unawaited(_drafts.clear());

    int correct = 0, wrong = 0, left = 0, ungraded = 0;
    double score = 0, maxScore = 0;
    for (final q in _qs) {
      if (!q.hasAnswerKey) {
        ungraded++; // no verified key: neither reward nor penalise
        continue;
      }
      maxScore += q.marksPerCorrect;
      final ans = _answers[q.id];
      if (ans == null) {
        left++;
      } else if (ans == q.correctAnswer) {
        correct++;
        score += q.marksPerCorrect;
      } else {
        wrong++;
        score -= q.negativeMarks;
      }
    }

    final timeTaken = _study ? 0 : _totalSeconds - _remaining.value;
    final gradable = maxScore > 0;
    final user = ref.read(authViewModelProvider).user;
    final currentRating = user?.rating ?? 1200;

    // Rating: ELO against a 1200 test, plus a speed bonus at >= 40% accuracy.
    int ratingChange = 0, speedBonus = 0, totalChange = 0;
    if (gradable && !_study) {
      final actual = (math.max(0, score) / maxScore).toDouble();
      final expected = 1 / (1 + math.pow(10, (1200 - currentRating) / 400));
      ratingChange = (32 * (actual - expected)).round();
      if (actual >= 0.40 && timeTaken < _totalSeconds && _totalSeconds > 0) {
        speedBonus = (_remaining.value / _totalSeconds * 10).round();
      }
      totalChange = ((ratingChange + speedBonus) *
              RemoteConfigService.instance.trophiesMultiplier)
          .round();
      if (user != null) {
        ref.read(authViewModelProvider.notifier).updateRating(totalChange);
      }
    }

    final now = DateTime.now();
    String two(int v) => v.toString().padLeft(2, '0');
    final date =
        '${now.year}-${two(now.month)}-${two(now.day)} ${two(now.hour)}:${two(now.minute)}';

    final record = <String, dynamic>{
      'examCode': _examCode,
      'testTitle': _title,
      'testId': _testId,
      'mode': _study ? 'study' : 'exam',
      'score': score,
      'maxScore': maxScore,
      'ratingChange': ratingChange,
      'speedBonus': speedBonus,
      'newRating': math.max(0, currentRating + totalChange),
      'correct': correct,
      'wrong': wrong,
      'left': left,
      'ungraded': ungraded,
      'timeTaken': timeTaken,
      'date': date,
      'completedAt': date,
      'selectedAnswers': Map<String, String>.from(_answers),
      'questions': _qs.map(Attempt.questionToMap).toList(),
    };
    _persist(record, currentRating);
    context.pushReplacement('/mock-test-result', extra: record);
  }

  Future<void> _persist(Map<String, dynamic> record, int currentRating) async {
    // Read providers before the first await: this screen is replaced by the
    // result screen and disposed while saving continues.
    final storage = ref.read(storageServiceProvider);
    final user = ref.read(authViewModelProvider).user;
    final firebase = ref.read(firebaseServiceProvider);
    // Every answered question counts toward today's question target.
    ref.read(questionsTodayProvider.notifier).add(
        ((record['correct'] as int?) ?? 0) + ((record['wrong'] as int?) ?? 0));
    // A finished paper counts as studying today.
    StreakService(ref.read(sharedPreferencesProvider)).checkAndUpdateStreak();
    ref.read(coinsProvider.notifier).award(
        'paper:${record['date']}:${_testId ?? _examCode}',
        CoinReward.finishedPaper,
        'Finished a ${_paperType == 'PYQ' ? 'paper' : 'mock'}');

    final history = List<String>.from(storage.getQuizHistory())
      ..insert(0, jsonEncode(record));
    await storage.saveQuizHistory(history);

    try {
      await firebase.logQuizCompleted(
        examCode: _examCode,
        score: record['score'] as double,
        maxScore: record['maxScore'] as double,
        trophiesChange:
            (record['ratingChange'] as int) + (record['speedBonus'] as int),
        timeTakenSeconds: record['timeTaken'] as int,
        rankTier: RankUtils.getTierName(currentRating),
      );
      if (user != null && user.email.isNotEmpty) {
        await firebase.saveQuizResultToFirestore(user.email, {
          'examCode': _examCode,
          'testTitle': record['testTitle'],
          'mode': record['mode'],
          'score': record['score'],
          'maxScore': record['maxScore'],
          'ratingChange': record['ratingChange'],
          'speedBonus': record['speedBonus'],
          'correct': record['correct'],
          'wrong': record['wrong'],
          'left': record['left'],
          'timeTakenSeconds': record['timeTaken'],
          'date': record['date'],
        });
      }
    } catch (_) {}
  }

  /// "Q 11–15" for questions that share a passage.
  String? _passageRange(int i) {
    final q = _qs[i];
    final text = q.passageOrDirection?.trim() ?? '';
    if (text.isEmpty) return null;
    String key(Question x) =>
        x.passageId ?? x.groupId ?? x.passageOrDirection?.trim() ?? '';
    final k = key(q);
    var s = i, e = i;
    while (s > 0 && key(_qs[s - 1]) == k) {
      s--;
    }
    while (e < _qs.length - 1 && key(_qs[e + 1]) == k) {
      e++;
    }
    return s == e ? 'Q ${s + 1}' : 'Q ${s + 1}–${e + 1}';
  }

  @override
  Widget build(BuildContext context) => TimeTracked(
        section: _paperType == 'PYQ' ? 'pyq' : 'mock',
        sub: 'paper',
        child: _buildContent(context),
      );

  Widget _buildContent(BuildContext context) {
    final a = context.aura;
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        final navigator = Navigator.of(context);
        if (_scaffold.currentState?.isEndDrawerOpen ?? false) {
          navigator.pop();
          return;
        }
        if (_loading || _qs.isEmpty || _submitted || await _confirmLeave()) {
          navigator.pop();
        }
      },
      child: Scaffold(
        key: _scaffold,
        backgroundColor: a.bg,
        endDrawer: _qs.isEmpty
            ? null
            : _PaletteDrawer(
                questions: _qs,
                index: _index,
                answers: _answers,
                marked: _marked,
                visited: _visited,
                study: _study,
                onJump: (i) {
                  Navigator.of(context).pop();
                  _page.jumpToPage(i);
                },
                onSubmit: () {
                  Navigator.of(context).pop();
                  _confirmSubmit();
                },
              ),
        body: SafeArea(
          child: Column(
            children: [
              _TopBar(
                title: _title,
                study: _study,
                remaining: _remaining,
                answered: _counts.answered,
                total: _qs.length,
                onClose: () => Navigator.maybePop(context),
                onPalette: _qs.isEmpty
                    ? null
                    : () => _scaffold.currentState?.openEndDrawer(),
              ),
              TweenAnimationBuilder<double>(
                tween: Tween(end: _qs.isEmpty ? 0 : (_index + 1) / _qs.length),
                duration: AuraMotion.slow,
                curve: AuraMotion.curve,
                builder: (_, v, __) => LinearProgressIndicator(
                  value: v,
                  minHeight: 1.5,
                  backgroundColor: a.hairline,
                ),
              ),
              Expanded(child: _body(a)),
              if (_qs.isNotEmpty) _bottomBar(a),
            ],
          ),
        ),
      ),
    );
  }

  Widget _body(Aura a) {
    if (_loading) {
      return const _LoadingPaper();
    }
    if (_qs.isEmpty) {
      return Center(
        child: AuraEmpty(
          icon: CupertinoIcons.wifi_slash,
          title: 'No questions found',
          message: 'Check your internet connection and try again.',
          actionLabel: 'Retry',
          onAction: _load,
        ),
      );
    }
    final bookmarks = ref.watch(bookmarkedQuestionsProvider);
    return PageView.builder(
      controller: _page,
      itemCount: _qs.length,
      onPageChanged: (i) {
        setState(() {
          _index = i;
          _visited.add(_qs[i].id);
        });
        _saveDraft();
      },
      itemBuilder: (_, i) {
        final q = _qs[i];
        return QuestionView(
          key: ValueKey(q.id),
          question: q,
          number: i + 1,
          total: _qs.length,
          selected: _answers[q.id],
          reveal: _study && _answers.containsKey(q.id),
          bookmarked: bookmarks.contains(q.id),
          passageRange: _passageRange(i),
          onSelect: (letter) => _select(q, letter),
          onBookmark: () {
            HapticFeedback.selectionClick();
            ref.read(bookmarkedQuestionsProvider.notifier).toggleBookmark(q.id);
          },
          onExplain: () => showAiExplainSheet(
            context,
            highlightedText: '${q.questionText}\n\n${q.options.join('\n')}',
          ),
        );
      },
    );
  }

  Widget _bottomBar(Aura a) {
    final q = _qs[_index];
    final isLast = _index == _qs.length - 1;
    final marked = _marked.contains(q.id);
    final answered = _answers.containsKey(q.id);
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 10, 16, 12),
      decoration: BoxDecoration(
        color: a.bg,
        border: Border(top: BorderSide(color: a.hairline, width: 0.8)),
      ),
      child: LayoutBuilder(builder: (context, c) {
        // Narrow phones or large text: icon-only secondary actions.
        final compact =
            c.maxWidth < 300 + 60 * MediaQuery.textScalerOf(context).scale(1);
        void toggleMark() {
          HapticFeedback.selectionClick();
          setState(() => marked ? _marked.remove(q.id) : _marked.add(q.id));
          _saveDraft();
        }

        void clear() {
          HapticFeedback.selectionClick();
          setState(() => _answers.remove(q.id));
          _answers.isEmpty ? unawaited(_drafts.clear()) : _saveDraft();
        }

        final flag = Icon(
            marked ? CupertinoIcons.flag_fill : CupertinoIcons.flag,
            size: 18);
        return Row(
          children: [
            if (!_study)
              compact
                  ? IconButton(
                      tooltip: marked ? 'Unmark review' : 'Mark for review',
                      onPressed: toggleMark,
                      color: marked ? a.review : a.inkMuted,
                      icon: flag,
                    )
                  : TextButton.icon(
                      onPressed: toggleMark,
                      style: TextButton.styleFrom(
                          foregroundColor: marked ? a.review : a.inkMuted),
                      icon: flag,
                      label: Text(marked ? 'Marked' : 'Review'),
                    ),
            if (!_study && answered)
              compact
                  ? IconButton(
                      tooltip: 'Clear answer',
                      onPressed: clear,
                      color: a.inkMuted,
                      icon: const Icon(CupertinoIcons.arrow_counterclockwise,
                          size: 18),
                    )
                  : TextButton(
                      onPressed: clear,
                      style: TextButton.styleFrom(foregroundColor: a.inkMuted),
                      child: const Text('Clear'),
                    ),
            const Spacer(),
            IconButton.outlined(
              tooltip: 'Previous question',
              onPressed: _index == 0 ? null : () => _goTo(_index - 1),
              style: IconButton.styleFrom(
                side: BorderSide(color: a.hairline),
                fixedSize: const Size(48, 48),
              ),
              icon: const Icon(CupertinoIcons.chevron_left, size: 18),
            ),
            const SizedBox(width: 10),
            FilledButton(
              onPressed: isLast ? _confirmSubmit : () => _goTo(_index + 1),
              style: FilledButton.styleFrom(
                minimumSize: const Size(108, 48),
                padding: const EdgeInsets.symmetric(horizontal: 20),
              ),
              child: Text(isLast ? (_study ? 'Finish' : 'Submit') : 'Next'),
            ),
          ],
        );
      }),
    );
  }
}

class _TopBar extends StatelessWidget {
  final String title;
  final bool study;
  final ValueNotifier<int> remaining;
  final int answered;
  final int total;
  final VoidCallback onClose;
  final VoidCallback? onPalette;

  const _TopBar({
    required this.title,
    required this.study,
    required this.remaining,
    required this.answered,
    required this.total,
    required this.onClose,
    required this.onPalette,
  });

  static String _clock(int s) {
    final h = s ~/ 3600, m = (s % 3600) ~/ 60, sec = s % 60;
    String two(int v) => v.toString().padLeft(2, '0');
    return h > 0 ? '$h:${two(m)}:${two(sec)}' : '${two(m)}:${two(sec)}';
  }

  @override
  Widget build(BuildContext context) {
    final a = context.aura;
    return Padding(
      padding: const EdgeInsets.fromLTRB(6, 6, 12, 8),
      child: Row(
        children: [
          IconButton(
            tooltip: 'Leave test',
            onPressed: onClose,
            icon: Icon(CupertinoIcons.xmark, size: 20, color: a.ink),
          ),
          Expanded(
            child: Column(
              children: [
                if (study)
                  Text('Study mode',
                      style:
                          AuraType.sans(16, a.accent, weight: FontWeight.w600))
                else
                  ValueListenableBuilder<int>(
                    valueListenable: remaining,
                    builder: (_, s, __) => AnimatedDefaultTextStyle(
                      duration: AuraMotion.slow,
                      style: AuraType.digits(20, s <= 300 ? a.danger : a.ink,
                          weight: FontWeight.w500),
                      child: Text(_clock(s),
                          semanticsLabel: 'Time left ${_clock(s)}'),
                    ),
                  ),
                const SizedBox(height: 1),
                Text(title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AuraType.sans(11.5, a.inkFaint)),
              ],
            ),
          ),
          Material(
            type: MaterialType.transparency,
            child: InkWell(
              borderRadius: BorderRadius.circular(AuraSpace.pill),
              onTap: onPalette,
              child: Container(
                constraints: const BoxConstraints(minHeight: 48),
                padding: const EdgeInsets.symmetric(horizontal: 14),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(AuraSpace.pill),
                  border: Border.all(color: a.hairline),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(CupertinoIcons.square_grid_2x2,
                        size: 16, color: a.ink),
                    const SizedBox(width: 7),
                    Text('$answered/$total', style: AuraType.digits(13, a.ink)),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PaletteDrawer extends StatelessWidget {
  final List<Question> questions;
  final int index;
  final Map<String, String> answers;
  final Set<String> marked;
  final Set<String> visited;
  final bool study;
  final ValueChanged<int> onJump;
  final VoidCallback onSubmit;

  const _PaletteDrawer({
    required this.questions,
    required this.index,
    required this.answers,
    required this.marked,
    required this.visited,
    required this.study,
    required this.onJump,
    required this.onSubmit,
  });

  @override
  Widget build(BuildContext context) {
    final a = context.aura;
    final width = math.min(360.0, MediaQuery.sizeOf(context).width * 0.88);
    final answered = questions.where((q) => answers.containsKey(q.id)).length;
    return Drawer(
      width: width,
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(22, 22, 22, 18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Question palette', style: AuraType.serif(23, a.ink)),
              const SizedBox(height: 4),
              Text('$answered of ${questions.length} answered',
                  style: AuraType.sans(13, a.inkMuted)),
              const SizedBox(height: 18),
              Wrap(
                spacing: 14,
                runSpacing: 8,
                children: [
                  _Legend(fill: a.accent, label: 'Answered'),
                  if (!study) _Legend(fill: a.review, label: 'Marked'),
                  _Legend(border: a.danger, label: 'Not answered'),
                  _Legend(border: a.hairline, label: 'Not visited'),
                ],
              ),
              const SizedBox(height: 18),
              Divider(color: a.hairline),
              const SizedBox(height: 14),
              Expanded(
                child: GridView.builder(
                  gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                    maxCrossAxisExtent: 54,
                    mainAxisSpacing: 10,
                    crossAxisSpacing: 10,
                  ),
                  itemCount: questions.length,
                  itemBuilder: (_, i) {
                    final id = questions[i].id;
                    return _Cell(
                      number: i + 1,
                      current: i == index,
                      answered: answers.containsKey(id),
                      marked: marked.contains(id),
                      visited: visited.contains(id),
                      onTap: () => onJump(i),
                    );
                  },
                ),
              ),
              const SizedBox(height: 12),
              FilledButton(
                onPressed: onSubmit,
                style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(52)),
                child: Text(study ? 'Finish session' : 'Submit test'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Cell extends StatelessWidget {
  final int number;
  final bool current, answered, marked, visited;
  final VoidCallback onTap;

  const _Cell({
    required this.number,
    required this.current,
    required this.answered,
    required this.marked,
    required this.visited,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final a = context.aura;
    Color fill = Colors.transparent;
    Color border = a.hairline;
    Color text = a.inkFaint;
    if (marked) {
      fill = a.review;
      border = a.review;
      text = a.onAccent;
    } else if (answered) {
      fill = a.accent;
      border = a.accent;
      text = a.onAccent;
    } else if (visited) {
      border = a.danger.withValues(alpha: 0.7);
      text = a.danger;
    }
    return Semantics(
      button: true,
      selected: current,
      label: [
        'Question $number',
        if (answered) 'answered' else if (visited) 'not answered',
        if (marked) 'marked for review',
      ].join(', '),
      excludeSemantics: true,
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: AnimatedContainer(
          duration: AuraMotion.quick,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: fill,
            border: Border.all(
                color: current ? a.ink : border, width: current ? 2 : 1),
          ),
          child: Stack(
            alignment: Alignment.center,
            clipBehavior: Clip.none,
            children: [
              MediaQuery.withClampedTextScaling(
                maxScaleFactor: 1.15,
                child: Text('$number',
                    style: AuraType.digits(13, text, weight: FontWeight.w600)),
              ),
              if (marked && answered)
                Positioned(
                  right: -6,
                  top: -6,
                  child: Container(
                    width: 9,
                    height: 9,
                    decoration: BoxDecoration(
                      color: a.accent,
                      shape: BoxShape.circle,
                      border: Border.all(color: a.surfaceSolid, width: 1.5),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Legend extends StatelessWidget {
  final Color? fill;
  final Color? border;
  final String label;
  const _Legend({this.fill, this.border, required this.label});

  @override
  Widget build(BuildContext context) {
    final a = context.aura;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 11,
          height: 11,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: fill ?? Colors.transparent,
            border: Border.all(color: fill ?? border ?? a.hairline, width: 1.2),
          ),
        ),
        const SizedBox(width: 6),
        Text(label, style: AuraType.sans(12, a.inkMuted)),
      ],
    );
  }
}

class _SummaryLine extends StatelessWidget {
  final String label;
  final int value;
  final Color color;
  const _SummaryLine(this.label, this.value, this.color);

  @override
  Widget build(BuildContext context) {
    final a = context.aura;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
          const SizedBox(width: 10),
          Expanded(child: Text(label, style: AuraType.sans(14.5, a.ink))),
          Text('$value', style: AuraType.digits(15, a.ink)),
        ],
      ),
    );
  }
}

/// The shape of a question, laid out like [QuestionView], so the page doesn't
/// jump when the paper arrives.
class _LoadingPaper extends StatelessWidget {
  const _LoadingPaper();

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      physics: const NeverScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(24, 20, 24, 32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            constraints: const BoxConstraints(minHeight: 48),
            alignment: Alignment.centerLeft,
            child: Text('Preparing your paper…',
                style: AuraType.sans(13, context.aura.inkMuted,
                    weight: FontWeight.w600)),
          ),
          const SizedBox(height: 22),
          ExcludeSemantics(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SkeletonBox(height: 18),
                const SizedBox(height: 12),
                const SkeletonBox(height: 18, width: 210),
                const SizedBox(height: 32),
                for (int i = 0; i < 4; i++) ...[
                  const SkeletonBox(height: 58, radius: AuraSpace.radius),
                  const SizedBox(height: 12),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
