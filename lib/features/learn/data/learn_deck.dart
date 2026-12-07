import 'dart:math' as math;
import '../../../data/gk_places.dart';
import '../../../data/grammar_data.dart';
import '../../../data/national_gk_data.dart';
import '../../../data/state_gk_data.dart';
import '../../../data/vocab_data.dart';
import 'article_questions.dart';
import 'festival_data.dart';

enum LearnTopic {
  arunachal,
  polity,
  history,
  geography,
  economy,
  environment,
  science,
  grammar,
  vocab
}

extension LearnTopicLabel on LearnTopic {
  String get label => switch (this) {
        LearnTopic.arunachal => 'Arunachal',
        LearnTopic.polity => 'Polity',
        LearnTopic.history => 'History',
        LearnTopic.geography => 'Geography',
        LearnTopic.economy => 'Economy',
        LearnTopic.environment => 'Environment',
        LearnTopic.science => 'Science',
        LearnTopic.grammar => 'Grammar',
        LearnTopic.vocab => 'Vocabulary',
      };
}

enum CardKind { fact, quiz, flip }

/// The title of GK chapter [id], or null when there is none.
String? chapterName(String id) {
  for (final ch in [...StateGkData.chapters, ...NationalGkData.chapters]) {
    if (ch.id == id) return ch.title.replaceFirst(RegExp(r'^\d+\.\s*'), '');
  }
  return null;
}

/// One screen of the Learn feed.
class LearnCard {
  final String id;
  final LearnTopic topic;
  final CardKind kind;

  /// Small label above the prompt: chapter name, "Spot the error", etc.
  final String eyebrow;
  final String prompt;

  /// Fact cards: supporting text. Flip cards: the hidden answer.
  final String? body;
  final List<String> options;
  final int answer;
  final String? explain;

  /// Grammar fact cards show a right/wrong pair.
  final String? good, bad;

  /// Set when the card is about a place on the GK map.
  final GkPlace? place;

  const LearnCard({
    required this.id,
    required this.topic,
    required this.kind,
    required this.eyebrow,
    required this.prompt,
    this.body,
    this.options = const [],
    this.answer = 0,
    this.explain,
    this.good,
    this.bad,
    this.place,
  });
}

/// Every card, grouped by topic. Built once from the study data.
Map<LearnTopic, List<LearnCard>>? _deck;
Map<LearnTopic, List<LearnCard>> get learnDeck => _deck ??= _build();

/// Builds the deck again, after the questions were updated.
void rebuildLearnDeck() => _deck = _build();

Map<LearnTopic, List<LearnCard>> _build() {
  final deck = {for (final t in LearnTopic.values) t: <LearnCard>[]};
  void add(LearnCard c) => deck[c.topic]!.add(c);

  // ── GK chapters: highlights become facts, key-fact tables become quizzes.
  for (final ch in [...StateGkData.chapters, ...NationalGkData.chapters]) {
    final topic = _topicFor(ch);
    final name = ch.title.replaceFirst(RegExp(r'^\d+\.\s*'), '');
    for (int i = 0; i < ch.highlights.length; i++) {
      add(LearnCard(
        id: '${ch.id}.h$i',
        topic: topic,
        kind: CardKind.fact,
        eyebrow: name,
        prompt: ch.highlights[i],
      ));
    }
    _tableQuizzes(ch, topic, name).forEach(add);
    _splitCards(ch, topic, name).forEach(add);
    _articleCards(ch, topic, name).forEach(add);
    if (ch.id == 'ch9') _festivalCards(topic, name).forEach(add);
  }

  // ── Places: where is it?
  final districts = gkPlaces
      .map((p) => p.district)
      .where((d) =>
          !d.contains('·') && !d.contains('Assam') && !d.contains('Capital'))
      .toSet()
      .toList();
  for (final p in gkPlaces) {
    add(LearnCard(
      id: 'place.${p.wiki}.f',
      topic: LearnTopic.arunachal,
      kind: CardKind.fact,
      eyebrow: '${p.kind.label} · ${p.district}',
      prompt: p.name,
      body: p.facts.join('\n'),
      place: p,
    ));
    if (p.kind != PlaceKind.district && districts.contains(p.district)) {
      final opts = _pickOptions(p.district, districts, 'place.${p.wiki}');
      add(LearnCard(
        id: 'place.${p.wiki}.q',
        topic: LearnTopic.arunachal,
        kind: CardKind.quiz,
        eyebrow: 'Which district?',
        prompt: p.name,
        options: opts,
        answer: opts.indexOf(p.district),
        explain: p.facts.first,
        place: p,
      ));
    }
  }

  // ── Grammar rules: learn the rule, then pick the correct sentence.
  for (final t in GrammarData.topics) {
    for (int i = 0; i < t.rules.length; i++) {
      final r = t.rules[i];
      final good = _sentence(r.exampleCorrect),
          bad = _sentence(r.exampleIncorrect);
      add(LearnCard(
        id: 'gr.${t.id}.$i.f',
        topic: LearnTopic.grammar,
        kind: CardKind.fact,
        eyebrow: t.title,
        prompt: r.ruleTitle.replaceFirst(RegExp(r'^(Rule )?\d+[:.]\s*'), ''),
        body: r.explanation,
        good: good,
        bad: bad,
        explain: r.tip,
      ));
      if (good != bad) {
        final flip = '${t.id}$i'.hashCode.isEven;
        add(LearnCard(
          id: 'gr.${t.id}.$i.q',
          topic: LearnTopic.grammar,
          kind: CardKind.quiz,
          eyebrow: 'Which sentence is correct?',
          prompt: t.title,
          options: flip ? [bad, good] : [good, bad],
          answer: flip ? 1 : 0,
          explain: r.explanation,
        ));
      }
    }
  }
  for (final q in GrammarData.quizQuestions) {
    add(LearnCard(
      id: 'gq.${q.id}',
      topic: LearnTopic.grammar,
      kind: CardKind.quiz,
      eyebrow: q.category,
      prompt: q.questionText,
      options: [
        for (final o in q.options) o.replaceFirst(RegExp(r'^\([a-d]\)\s*'), '')
      ],
      answer: 'abcd'.indexOf(q.correctAnswer),
      explain: q.explanation,
    ));
  }

  // ── Vocabulary.
  void pairs(String set, String label, List<(String, String)> list) {
    final meanings = [for (final p in list) p.$2];
    for (final (term, meaning) in list) {
      final id = 'v.$set.$term';
      add(LearnCard(
        id: '$id.flip',
        topic: LearnTopic.vocab,
        kind: CardKind.flip,
        eyebrow: label,
        prompt: term,
        body: meaning,
      ));
      final opts = _pickOptions(meaning, meanings, id);
      add(LearnCard(
        id: '$id.q',
        topic: LearnTopic.vocab,
        kind: CardKind.quiz,
        eyebrow: '$label · meaning?',
        prompt: term,
        options: opts,
        answer: opts.indexOf(meaning),
      ));
    }
  }

  pairs('idiom', 'Idiom', VocabData.idioms);
  pairs('one', 'One-word substitution',
      [for (final (w, m) in VocabData.oneWord) (m, w)]);
  for (final s in VocabData.spellings) {
    final opts = [...s]..shuffle(math.Random(s.first.hashCode));
    add(LearnCard(
      id: 'v.spell.${s.first}',
      topic: LearnTopic.vocab,
      kind: CardKind.quiz,
      eyebrow: 'Spelling',
      prompt: 'Choose the correct spelling',
      options: opts,
      answer: opts.indexOf(s.first),
    ));
  }
  return deck;
}

LearnTopic _topicFor(StateGkChapter ch) {
  if (ch.category == 'Science') return LearnTopic.science;
  return switch (ch.category) {
    'Polity' when ch.id.startsWith('pol') => LearnTopic.polity,
    'History' when ch.id.startsWith('his') => LearnTopic.history,
    'Geography' when ch.id.startsWith('geo') => LearnTopic.geography,
    'Economy' => LearnTopic.economy,
    'Environment' when ch.id.startsWith('env') => LearnTopic.environment,
    _ => LearnTopic.arunachal,
  };
}

/// Two-column tables become "match the pair" quizzes, with wrong options
/// drawn from the same column. Tables whose answers repeat or run long are
/// shown as flip cards instead. Tables of 1-to-1 facts also get the question
/// the other way round (district from headquarters, Article from subject).
List<LearnCard> _tableQuizzes(
    StateGkChapter ch, LearnTopic topic, String name) {
  // Festivals have their own three kinds of question (see _festivalCards).
  if (ch.id == 'ch9' || _splits.containsKey(ch.id)) return const [];
  // A chapter can hold more than one table (SI units, then chemical
  // formulae); each is a group of rows with the same two column names.
  final groups = <String, List<Map<String, String>>>{};
  for (final r in ch.keyFacts) {
    if (r.length != 2) continue;
    (groups[r.keys.join('|')] ??= []).add(r);
  }
  final out = <LearnCard>[];
  var n = 0, m = 0;
  for (final rows in groups.values) {
    if (rows.length < 4) continue;
    final keys = rows.first.keys.toList();
    final answers = [for (final r in rows) r[keys[1]]!];
    final quizzable = !_mixedTables.contains(ch.id) &&
        answers.toSet().length >= 4 &&
        answers.every((a) => a.length <= 70);
    for (int i = 0; i < rows.length; i++) {
      final prompt = _ask(ch.id, i, keys[0], keys[1], rows[i][keys[0]]!);
      if (quizzable) {
        final opts = _pickOptions(answers[i], answers, '${ch.id}.t$n');
        out.add(LearnCard(
          id: '${ch.id}.t${n++}',
          topic: topic,
          kind: CardKind.quiz,
          eyebrow: '$name · ${keys[1]}',
          prompt: prompt,
          options: opts,
          answer: opts.indexOf(answers[i]),
        ));
      } else {
        out.add(LearnCard(
          id: '${ch.id}.t${n++}',
          topic: topic,
          kind: CardKind.flip,
          eyebrow: '$name · ${keys[1]}',
          prompt: prompt,
          body: answers[i],
        ));
      }
    }
    // The other way round.
    final back = _reverse[ch.id];
    final firsts = [for (final r in rows) _unnumber(r[keys[0]]!)];
    if (back != null &&
        firsts.toSet().length == firsts.length &&
        answers.every((a) => a.length <= 70) &&
        answers.toSet().length == answers.length) {
      final strip = _stripFirst.contains(ch.id);
      final pool = [for (final f in firsts) strip ? _noNote(f) : f];
      for (int i = 0; i < rows.length; i++) {
        final right = pool[i];
        final opts = _pickOptions(right, pool, '${ch.id}.r$m');
        out.add(LearnCard(
          id: '${ch.id}.r${m++}',
          topic: topic,
          kind: CardKind.quiz,
          eyebrow: '$name · ${keys[0]}',
          prompt: back(answers[i], keys[1]),
          options: opts,
          answer: opts.indexOf(right),
        ));
      }
    }
  }
  return out;
}

/// Tables whose rows are different kinds of fact (a peak, a pass, a bridge),
/// or whose answers repeat, so wrong options would give the answer away.
const _mixedTables = {'ch4', 'ch6', 'ch8', 'ch10'};

/// Tables that also get a question from the answer back to the row name.
final _reverse = <String, String Function(String, String)>{
  'ch1': (a, _) => "${_noNote(a)} is Arunachal's state...?",
  'ch2': (a, _) => 'Which event took place in ${_noNote(a)}?',
  'ch3': (a, _) => 'Which district has its headquarters at $a?',
  'ch4': (a, _) => 'When did $a serve?',
  'ch5': (a, _) => 'Which office is or was held by ${_noNote(a)}?',
  'ch12': (a, _) => 'Which cell organelle does this: $a?',
  'ch13': (a, _) => 'A lack of which vitamin causes $a?',
  'ch14': (a, c) => c == 'SI Unit'
      ? 'Which quantity has the SI unit $a?'
      : 'Which chemical has the formula $a?',
  'his1': (a, _) => 'Which event took place in $a?',
  'his2': (a, _) => 'Which event took place in $a?',
  'eco1': (a, _) => 'Which term means: $a?',
  'env1': (a, _) => 'Which law or treaty dates from $a?',
  'pol1': (a, _) => 'Which feature was borrowed from $a?',
  'pol2': (a, _) => 'Which Article deals with: $a?',
  'pol3': (a, _) => 'Which Amendment did this: $a?',
};

/// Reverse tables whose row names carry a note ("Anjaw (Easternmost)").
const _stripFirst = {'ch1', 'ch3', 'ch4'};

/// Rows like "East Siang (1978)" hold two facts. Each is asked on its own,
/// and the second is asked backwards when no two rows share it.
class _Split {
  final String Function(String row) first, second;
  final String Function(String second) backSecond;
  const _Split(this.first, this.second, this.backSecond);
}

final _splits = <String, _Split>{
  'ch7': _Split(
      (v) => 'In which district is $v?',
      (v) => 'In which year was $v set up?',
      (y) => 'Which sanctuary was set up in $y?'),
  'ch8': _Split(
      (v) => 'Which kind of GI tag is $v?',
      (v) => 'In which year did $v get its GI tag?',
      (y) => 'Which GI tag was granted in $y?'),
};

List<LearnCard> _splitCards(StateGkChapter ch, LearnTopic topic, String name) {
  final spec = _splits[ch.id];
  if (spec == null) return const [];
  final rows = [
    for (final r in ch.keyFacts)
      if (r.length == 2) r
  ];
  final keys = rows.first.keys.toList();
  final names = [for (final r in rows) _unnumber(r[keys[0]]!)];
  final firsts = [for (final r in rows) _noNote(r[keys[1]]!)];
  final seconds = [
    for (final r in rows)
      RegExp(r'\(([^)]*)\)$').firstMatch(r[keys[1]]!)?.group(1) ?? ''
  ];
  final out = <LearnCard>[];
  void quiz(String id, String eyebrow, String prompt, String right,
      Iterable<String> pool) {
    final opts = _pickOptions(right, pool.toSet().toList(), id);
    out.add(LearnCard(
      id: id,
      topic: topic,
      kind: CardKind.quiz,
      eyebrow: eyebrow,
      prompt: prompt,
      options: opts,
      answer: opts.indexOf(right),
    ));
  }

  for (var i = 0; i < rows.length; i++) {
    if (firsts[i].isNotEmpty) {
      quiz('${ch.id}.s${i}a', '$name · ${keys[1]}', spec.first(names[i]),
          firsts[i], firsts);
    }
    if (seconds[i].isNotEmpty) {
      quiz('${ch.id}.s${i}b', '$name · ${keys[1]}', spec.second(names[i]),
          seconds[i], seconds.where((x) => x.isNotEmpty));
      if (seconds.where((x) => x == seconds[i]).length == 1) {
        quiz('${ch.id}.s${i}c', '$name · ${keys[0]}',
            spec.backSecond(seconds[i]), names[i], names);
      }
    }
  }
  return out;
}

/// The question for table row [row]. A bare number or year ("55th (1986)",
/// "2008-2013") means nothing alone, and a name alone ("Anjaw") does not say
/// what is asked, so every table has its own wording.
String _ask(
    String chapterId, int row, String column, String column2, String value) {
  final v = _unnumber(value);
  return switch (chapterId) {
    'ch1' => "What is Arunachal's $v?",
    'ch2' || 'his1' || 'his2' => 'When did this happen: $v?',
    'ch3' => 'What is the headquarters of ${_noNote(v)} district?',
    'ch4' =>
      'Who was ${row < 5 ? 'Governor' : 'Chief Minister'} in ${_noNote(v)}?',
    'ch5' => '$v: who holds or held this office?',
    'ch6' => 'What should you know about $v?',
    'ch7' => 'Where is $v, and when was it set up?',
    'ch8' => 'What kind of GI tag is $v, and when was it granted?',
    'ch10' => "What is Arunachal's $v?",
    'ch11' => 'Name a notable work by $v.',
    'ch12' => 'What does $v do?',
    'ch13' => 'Which disease does a lack of $v cause?',
    'ch14' when column2 == 'SI Unit' => 'What is the SI unit of $v?',
    'ch14' => 'What is the formula of $v?',
    'geo1' => 'Which is the ${_lower(v)}?',
    'eco1' => 'What does $v mean?',
    'env1' => 'In which year was this passed or signed: $v?',
    'pol1' => 'From which country was this borrowed: $v?',
    'pol2' => 'What does $v deal with?',
    'pol3' => 'What did the $v Amendment do?',
    _ => '$v: what is the ${column2.toLowerCase()}?',
  };
}

String _unnumber(String s) => s.replaceFirst(RegExp(r'^\d+\.\s*'), '');

/// "Anjaw (Easternmost)" becomes "Anjaw".
String _noNote(String s) => s.replaceFirst(RegExp(r'\s*\([^)]*\)$'), '');

/// Lower-cases the first letter, unless the word is an acronym.
String _lower(String s) =>
    s.length > 1 && s[1] == s[1].toUpperCase() && s[1] != s[1].toLowerCase()
        ? s
        : s[0].toLowerCase() + s.substring(1);

/// Hand-written questions for article [ch] (see article_questions.dart).
List<LearnCard> _articleCards(
    StateGkChapter ch, LearnTopic topic, String name) {
  final out = <LearnCard>[];
  var n = 0;
  for (final q in articleQuestions) {
    if (q.chapter != ch.id) continue;
    final id = '${ch.id}.a${n++}';
    final opts = [q.right, ...q.wrong]..shuffle(math.Random(id.hashCode));
    out.add(LearnCard(
      id: id,
      topic: topic,
      kind: CardKind.quiz,
      eyebrow: name,
      prompt: q.question,
      options: opts,
      answer: opts.indexOf(q.right),
      explain: q.why,
    ));
  }
  return out;
}

/// Festival questions in three directions: festival to tribe, tribe to
/// festival, and festival to date (and date to festival when the date is
/// unique).
List<LearnCard> _festivalCards(LearnTopic topic, String name) {
  final out = <LearnCard>[];
  final tribes = {for (final f in festivals) f.tribe}.toList();
  void quiz(
      String id, String eyebrow, String prompt, String right, List<String> pool,
      {String? explain}) {
    final opts = _pickOptions(right, pool, id);
    out.add(LearnCard(
      id: id,
      topic: topic,
      kind: CardKind.quiz,
      eyebrow: eyebrow,
      prompt: prompt,
      options: opts,
      answer: opts.indexOf(right),
      explain: explain,
    ));
  }

  for (var i = 0; i < festivals.length; i++) {
    final f = festivals[i];
    final others = [
      for (final o in festivals)
        if (o.tribe != f.tribe) o.name
    ];
    quiz('ch9.f$i.tribe', '$name · tribe', 'Which tribe celebrates ${f.name}?',
        f.tribe, tribes,
        explain: f.when == null ? null : '${f.name}: ${f.when}.');
    quiz(
        'ch9.f$i.fest',
        '$name · festival',
        'Which of these festivals does the ${f.tribe} tribe celebrate?',
        f.name,
        others,
        explain: '${f.name} is celebrated by the ${f.tribe}.');
    final when = f.when;
    if (when != null) {
      final dates = [
        for (final o in festivals)
          if (o.when != null && o.when != when) o.when!
      ];
      quiz('ch9.f$i.when', '$name · when', 'When is ${f.name} celebrated?',
          when, dates.toSet().toList(),
          explain: 'It is the festival of the ${f.tribe}.');
      if (f.exactDate) {
        quiz(
            'ch9.f$i.date',
            '$name · which festival',
            'Which festival is celebrated on $when?',
            f.name,
            [
              for (final o in festivals)
                if (o != f) o.name
            ],
            explain: 'Celebrated by the ${f.tribe}.');
      }
    }
  }
  return out;
}

/// The right answer plus up to three distinct wrong ones, in a stable order.
List<String> _pickOptions(String right, List<String> pool, String seed) {
  final rng = math.Random(seed.hashCode);
  final wrong = pool.where((p) => p != right).toSet().toList()..shuffle(rng);
  return [right, ...wrong.take(3)]..shuffle(rng);
}

/// Drops notes like "(Missing verb)" and keeps the result of "A -> B".
String _sentence(String s) {
  var out = s.contains('->') ? s.split('->').last : s;
  out = out.replaceAll(
      RegExp(r'\s*\((OR|Fragment|Missing|Incomplete)[^)]*\)'), '');
  return out.trim();
}

String _norm(String s) =>
    s.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]+'), ' ').trim();

/// The fact a card is about: its chapter plus its answer. A question and its
/// reverse share it, so they should not turn up close together.
String? _factOf(LearnCard c) {
  final answer = switch (c.kind) {
    CardKind.quiz => c.options.isEmpty ? null : c.options[c.answer],
    CardKind.flip => c.body,
    _ => null,
  };
  if (answer == null) return null;
  return '${c.id.split('.').first}|${_norm(answer)}';
}

/// One card per identical question, preferring the multiple-choice version.
List<LearnCard> _dedupe(List<LearnCard> cards) {
  final best = <String, LearnCard>{};
  for (final c in cards) {
    final k = _norm(c.prompt);
    final old = best[k];
    if (old == null ||
        (old.kind != CardKind.quiz && c.kind == CardKind.quiz)) {
      best[k] = c;
    }
  }
  final keep = best.values.toSet();
  return [for (final c in cards) if (keep.contains(c)) c];
}

/// Reorders so cards about the same fact sit at least [gap] cards apart.
List<LearnCard> _spread(List<LearnCard> cards, {int gap = 12}) {
  final rest = [...cards];
  final out = <LearnCard>[];
  while (rest.isNotEmpty) {
    final recent = {
      for (final c in out.skip(out.length > gap ? out.length - gap : 0))
        if (_factOf(c) != null) _factOf(c)!
    };
    var i = rest.indexWhere((c) {
      final f = _factOf(c);
      return f == null || !recent.contains(f);
    });
    if (i < 0) i = 0;
    out.add(rest.removeAt(i));
  }
  return out;
}

/// A feed that mixes topics so no topic or card type runs on too long, and
/// the same fact is not asked twice in a row.
List<LearnCard> buildFeed(Set<LearnTopic> topics, {required int seed}) {
  final rng = math.Random(seed);
  final unique = _dedupe([for (final t in topics) ...learnDeck[t]!]).toSet();
  final queues = [
    for (final t in topics)
      if (learnDeck[t]!.any(unique.contains))
        [for (final c in learnDeck[t]!) if (unique.contains(c)) c]..shuffle(rng)
  ];
  final out = <LearnCard>[];
  while (queues.any((q) => q.isNotEmpty)) {
    for (final q in queues..shuffle(rng)) {
      if (q.isEmpty) continue;
      // Take a short run from each topic so related cards sit together.
      for (int i = 0; i < 1 + rng.nextInt(2) && q.isNotEmpty; i++) {
        out.add(q.removeLast());
      }
    }
  }
  return _spread(out);
}
