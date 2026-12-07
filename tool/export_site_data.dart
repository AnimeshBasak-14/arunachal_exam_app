// Writes the study data the student website reads:
//   sites/student/data/chapters.json  articles, key facts and photos
//   sites/student/data/deck.json      every Learn card (with its photo)
//   sites/student/data/places.json    the GK map places
//
// Run from the project folder:  dart run tool/export_site_data.dart
import 'dart:convert';
import 'dart:io';
import 'package:arunachal_exam_app/data/chapter_photos.dart';
import 'package:arunachal_exam_app/data/gk_places.dart';
import 'package:arunachal_exam_app/data/national_gk_data.dart';
import 'package:arunachal_exam_app/data/state_gk_data.dart';
import 'package:arunachal_exam_app/features/learn/data/card_photos.dart';
import 'package:arunachal_exam_app/features/learn/data/learn_deck.dart';

Map<String, dynamic> photo(ChapterPhoto p) => {
      'url': p.url(960),
      'caption': p.caption,
      'credit': p.credit,
      if (p.page.isNotEmpty) 'page': p.page,
      if (p.height != null) 'w': p.width,
      if (p.height != null) 'h': p.height,
    };

void main() {
  final out = Directory('sites/student/data')..createSync(recursive: true);
  void write(String name, Object data) =>
      File('${out.path}/$name').writeAsStringSync(jsonEncode(data));

  final topicOf = {
    for (final e in learnDeck.entries)
      for (final c in e.value) c.id.split('.').first: e.key.name
  };
  write('chapters.json', [
    for (final ch in [...StateGkData.chapters, ...NationalGkData.chapters])
      {
        'id': ch.id,
        'title': ch.title.replaceFirst(RegExp(r'^\d+\.\s*'), ''),
        'subtitle': ch.subtitle,
        'category': ch.category,
        'topic': topicOf[ch.id] ?? 'arunachal',
        'highlights': ch.highlights,
        'keyFacts': ch.keyFacts,
        'photos': [for (final p in chapterPhotos[ch.id] ?? const []) photo(p)],
      }
  ]);

  var withPhoto = 0;
  write('deck.json', [
    for (final e in learnDeck.entries)
      for (final c in e.value)
        {
          'id': c.id,
          't': e.key.name,
          'k': c.kind.name,
          'e': c.eyebrow,
          'p': c.prompt,
          if (c.body != null) 'b': c.body,
          if (c.options.isNotEmpty) 'o': c.options,
          if (c.options.isNotEmpty) 'a': c.answer,
          if (c.explain != null) 'x': c.explain,
          if (c.good != null) 'g': c.good,
          if (c.bad != null) 'w': c.bad,
          if (photoForCard(c) != null)
            'img': () {
              withPhoto++;
              return photo(photoForCard(c)!);
            }(),
        }
  ]);

  write('places.json', [
    for (final p in gkPlaces)
      {
        'name': p.name,
        'wiki': p.wiki,
        'lat': p.lat,
        'lng': p.lng,
        'kind': p.kind.name,
        'kindLabel': p.kind.label,
        'district': p.district,
        'facts': p.facts,
        if (placePhotos[p.wiki] != null) 'img': photo(placePhotos[p.wiki]!),
      }
  ]);
  stdout.writeln('cards with a photo: $withPhoto');
}
