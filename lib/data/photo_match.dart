import 'chapter_photos.dart';

/// Words too common to tie a photo to a paragraph ("river", "festival").
const _stop = {
  'the',
  'a',
  'an',
  'of',
  'in',
  'at',
  'on',
  'and',
  'or',
  'to',
  'for',
  'from',
  'with',
  'by',
  'its',
  'his',
  'her',
  'their',
  'near',
  'after',
  'during',
  'photo',
  'map',
  'india',
  'indian',
  'arunachal',
  'pradesh',
  'state',
  'national',
  'park',
  'river',
  'lake',
  'festival',
  'first',
  'chief',
  'minister',
  'governor',
  'president',
  'sir',
  'old',
  'new',
  'traditional',
  'sanctuary',
  'wildlife',
  'valley',
  'district',
  'pass',
  'falls',
  'reserve',
  'ruins',
  'forest',
  'town',
  'village',
  'member',
  'west',
  'east',
  'north',
  'south',
  'upper',
  'lower',
  'woman',
  'women',
  'man',
  'men',
  'girl',
  'girls',
  'people',
  'dress',
  'attire',
  'house',
  'building',
  'view',
  'seen',
  'region',
  'area',
  'basin',
  'course',
  'two',
  'one',
  'part',
  'page',
  'original',
  'early',
  'large',
  'largest',
  'famous',
  'portrait',
  'historical',
  'photograph',
  'human',
  'cell',
  'cells',
  'system',
  'light',
  'dance',
  'folk',
  'tribe',
  'tribes',
  'tribal',
  'faith',
  'temple',
  'monastery',
  'statue',
  'memorial',
  'priest',
  'elder',
  'couple',
  'symbol',
  'source',
  'troupe',
  'cultural',
  'war',
  'lok',
  'sabha',
  'snow',
  'capped',
  'mountains',
  'site',
  'road',
  'gateway',
  'entrance',
  'canopy',
};

final _word = RegExp(r"[A-Za-z][A-Za-z\-']+|\d{4}");

/// Distinctive words of a caption: names of people, places, tribes,
/// festivals, years. Lower-cased.
Set<String> photoKeywords(ChapterPhoto p) => {
      for (final m in _word.allMatches(p.caption))
        if (m[0]!.length >= 3 && !_stop.contains(m[0]!.toLowerCase()))
          m[0]!.toLowerCase()
    };

/// How strongly [text] is about [p]: the number of its keywords that appear
/// as whole words (or simple plurals).
int photoScore(ChapterPhoto p, String text) {
  final words = {for (final m in _word.allMatches(text)) m[0]!.toLowerCase()};
  var n = 0;
  for (final k in photoKeywords(p)) {
    if (words.contains(k) || words.contains('${k}s')) n++;
  }
  return n;
}

/// Where each photo of a chapter goes in its article: paragraph index ->
/// photos shown after that paragraph. A photo goes after the paragraph that
/// mentions it most (the earliest on a tie); photos no paragraph mentions are
/// spread evenly through the remaining gaps. With no paragraphs, everything
/// goes under index -1 (before the tables).
Map<int, List<ChapterPhoto>> placeInArticle(
    List<String> paragraphs, List<ChapterPhoto> photos) {
  final out = <int, List<ChapterPhoto>>{};
  if (paragraphs.isEmpty) {
    if (photos.isNotEmpty) out[-1] = [...photos];
    return out;
  }
  final loose = <ChapterPhoto>[];
  for (final p in photos) {
    var best = -1, bestScore = 0;
    for (var i = 0; i < paragraphs.length; i++) {
      final s = photoScore(p, paragraphs[i]);
      if (s > bestScore) {
        best = i;
        bestScore = s;
      }
    }
    if (best < 0) {
      loose.add(p);
    } else {
      (out[best] ??= []).add(p);
    }
  }
  if (loose.isNotEmpty) {
    final free = [
      for (var i = 0; i < paragraphs.length; i++)
        if (!out.containsKey(i)) i
    ];
    final slots =
        free.isEmpty ? [for (var i = 0; i < paragraphs.length; i++) i] : free;
    for (var k = 0; k < loose.length; k++) {
      // Evenly spaced, never before the first paragraph.
      final at = slots[((k + 1) * slots.length ~/ (loose.length + 1))
          .clamp(0, slots.length - 1)];
      (out[at] ??= []).add(loose[k]);
    }
  }
  return out;
}

/// The photo that best illustrates a GK card, or null. Photos from the
/// card's own chapter win; another chapter's photo is used only when it
/// names something in the text (a person, place, tribe or festival).
ChapterPhoto? photoForText(String text, {String? chapterId}) {
  ChapterPhoto? best;
  var bestScore = 0;
  void consider(Iterable<ChapterPhoto> list, int bonus) {
    for (final p in list) {
      // Group photos name too many people and places to fit one card.
      if (p.asset != null && p.asset!.contains('council_1972')) continue;
      final s = photoScore(p, text);
      if (s > 0 && s + bonus > bestScore) {
        best = p;
        bestScore = s + bonus;
      }
    }
  }

  if (chapterId != null) consider(chapterPhotos[chapterId] ?? const [], 1);
  consider(placePhotos.values, 0);
  for (final e in chapterPhotos.entries) {
    if (e.key != chapterId) consider(e.value, 0);
  }
  return best;
}

/// Other photos of the same person as [p] (same chapter, same first two
/// words of the caption), including [p] itself.
List<ChapterPhoto> samePerson(ChapterPhoto p) {
  String key(ChapterPhoto x) =>
      x.caption.split(RegExp(r'[ ,]+')).take(2).join(' ').toLowerCase();
  final k = key(p);
  for (final list in chapterPhotos.values) {
    if (list.contains(p)) {
      return [
        for (final x in list)
          if (x == p || (x.asset != null && p.asset != null && key(x) == k)) x
      ];
    }
  }
  return [p];
}

/// Where a chapter's photos go: after paragraphs ([inline]) or beside rows of
/// the key-facts table ([rows]). Keys are indexes.
class ChapterLayout {
  final Map<int, List<ChapterPhoto>> inline;
  final Map<int, List<ChapterPhoto>> rows;
  const ChapterLayout(this.inline, this.rows);
}

/// Puts each photo where it belongs:
/// 1. where its own `near` says (a piece of a paragraph, or `row:Name`);
/// 2. else after the paragraph that names it most, or beside the table row
///    that names it more than any paragraph does;
/// 3. else spread through the article.
ChapterLayout layoutPhotos(List<String> paragraphs,
    List<Map<String, String>> keyFacts, List<ChapterPhoto> photos) {
  final inline = <int, List<ChapterPhoto>>{};
  final rows = <int, List<ChapterPhoto>>{};
  final rest = <ChapterPhoto>[];
  final rowText = [for (final r in keyFacts) r.values.join(' ').toLowerCase()];

  for (final p in photos) {
    final near = p.near?.toLowerCase();
    if (near != null) {
      if (near.startsWith('row:')) {
        final i = rowText.indexWhere((t) => t.contains(near.substring(4)));
        if (i >= 0) {
          (rows[i] ??= []).add(p);
          continue;
        }
      } else {
        final i = paragraphs.indexWhere((t) => t.toLowerCase().contains(near));
        if (i >= 0) {
          (inline[i] ??= []).add(p);
          continue;
        }
      }
    }
    var pi = -1, ps = 0;
    for (var i = 0; i < paragraphs.length; i++) {
      final sc = photoScore(p, paragraphs[i]);
      if (sc > ps) {
        ps = sc;
        pi = i;
      }
    }
    var ri = -1, rs = 0;
    for (var i = 0; i < rowText.length; i++) {
      final sc = photoScore(p, rowText[i]);
      if (sc > rs) {
        rs = sc;
        ri = i;
      }
    }
    if (rs > ps) {
      (rows[ri] ??= []).add(p);
    } else if (ps > 0) {
      (inline[pi] ??= []).add(p);
    } else {
      rest.add(p);
    }
  }
  placeInArticle(paragraphs, rest).forEach((k, v) {
    (inline[k] ??= []).addAll(v);
  });
  return ChapterLayout(inline, rows);
}
