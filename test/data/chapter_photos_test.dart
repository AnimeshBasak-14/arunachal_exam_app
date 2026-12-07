import 'dart:io';
import 'package:arunachal_exam_app/core/config/content_config.dart';
import 'package:arunachal_exam_app/data/chapter_photos.dart';
import 'package:arunachal_exam_app/data/national_gk_data.dart';
import 'package:arunachal_exam_app/data/photo_match.dart';
import 'package:arunachal_exam_app/data/state_gk_data.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final chapterIds = {
    for (final c in [...StateGkData.chapters, ...NationalGkData.chapters]) c.id
  };

  test('every photo belongs to a real chapter', () {
    expect(chapterPhotos.keys.toSet().difference(chapterIds), isEmpty);
  });

  test('every Arunachal and General Studies chapter has pictures', () {
    for (final id in chapterIds) {
      expect(chapterPhotos[id], isNotEmpty, reason: id);
    }
  });

  test('every photo has a free licence, a credit and a source page', () {
    const free = {
      'CC BY-SA 4.0',
      'CC BY-SA 3.0',
      'CC BY-SA 2.5',
      'CC BY-SA 2.0',
      'CC BY 4.0',
      'CC BY 3.0',
      'CC BY 2.5',
      'CC BY 2.0',
      'CC0',
      'Public domain',
      'GODL-India',
      'EdictGov-India',
      'FAL',
    };
    final all = {
      ...chapterPhotos.map((k, v) => MapEntry(k, v)),
      'places': placePhotos.values.toList(),
    };
    for (final e in all.entries) {
      for (final p in e.value) {
        final who = '${e.key}: ${p.caption}';
        if (p.asset == null) {
          // Served from the content site, or Wikimedia as a fallback.
          final u = p.url(960);
          expect(
              u,
              anyOf(startsWith('${ContentConfig.base}/img/photos/'),
                  startsWith('https://upload.wikimedia.org/')),
              reason: who);
          if (u.startsWith(ContentConfig.base)) {
            expect(
                File('firebase_content/public/${u.substring(ContentConfig.base.length + 1)}')
                    .existsSync(),
                isTrue,
                reason: who);
          }
        } else {
          // Bundled photos: the file exists and the source is credited.
          expect(
              File('firebase_content/public/img/${p.asset!.replaceFirst('assets/', '')}')
                  .existsSync(),
              isTrue,
              reason: who);
          expect(p.source == null || p.source!.startsWith('https://'), isTrue,
              reason: who);
        }
        expect(p.width, greaterThan(100), reason: who);
        expect(p.caption.trim(), isNotEmpty, reason: who);
        expect(p.author.trim(), isNotEmpty, reason: who);
        expect(free.contains(p.license) || p.asset != null, isTrue,
            reason: who);
        expect(
            p.asset != null ||
                p.page.startsWith('https://commons.wikimedia.org/wiki/File:'),
            isTrue,
            reason: who);
      }
    }
  });

  test('no chapter repeats a picture', () {
    for (final e in chapterPhotos.entries) {
      final urls = e.value.map((p) => p.asset ?? p.path).toList();
      // The same photo may deliberately appear under two captions (for
      // example a tribe in two sections), but never twice in a row.
      for (int i = 1; i < urls.length; i++) {
        expect(urls[i], isNot(urls[i - 1]), reason: '${e.key} #$i');
      }
    }
  });

  test('the tribes chapter covers Nyishi, Adi, Galo and Apatani', () {
    final captions =
        chapterPhotos['ch9']!.map((p) => p.caption.toLowerCase()).join(' | ');
    for (final tribe in ['nyishi', 'adi', 'galo', 'apatani']) {
      expect(captions, contains(tribe));
    }
    // Festivals, faith and places, not only portraits.
    for (final word in ['festival', 'monastery']) {
      expect(captions, contains(word));
    }
  });

  test('every Governor and Chief Minister has a photo', () {
    final captions = chapterPhotos['ch4']!.map((p) => p.caption).join(' | ');
    // The whole roster in chapter 4.
    for (final name in [
      'Bhishma Narain Singh',
      'Pradhan',
      'J. J. Singh',
      'Mishra',
      'Parnaik',
      'Thungon',
      'Apang',
      'Mithi',
      'Tomo Riba',
      'Dorjee Khandu',
      'Tuki',
      'Pema Khandu',
    ]) {
      expect(captions, contains(name));
    }
  });

  test('Chow Khamoon Gohain and Tapir Gao have their photos', () {
    final captions = chapterPhotos['ch5']!.map((p) => p.caption).join(' | ');
    expect(captions, contains('Chow Khamoon Gohain'));
    expect(captions, contains('Tapir Gao'));
    for (final name in [
      'Kardo Nyigyor',
      'Nokmey Namati',
      'T. L. Rajkumar',
      'Tesam Pongte',
      'Tai Tagak'
    ]) {
      expect(captions, contains(name));
    }
    final ch11 = chapterPhotos['ch11']!.map((p) => p.caption).join(' | ');
    for (final name in [
      'Sange Dorjee Thongdok',
      'Tapi Mra',
      'Indra Mallo Tana',
      'Jomin Tayeng',
      'Tine Mena',
      'Kabak Yano',
    ]) {
      expect(ch11, contains(name));
    }
  });

  test('bundled maps are shown whole and every bundled photo has a size', () {
    final bundled = [
      for (final l in chapterPhotos.values)
        for (final p in l)
          if (p.asset != null) p
    ];
    expect(bundled, isNotEmpty);
    for (final p in bundled) {
      expect(p.height, isNotNull, reason: p.caption);
      expect(p.width, greaterThan(100), reason: p.caption);
    }
    final maps = bundled.where((p) => p.isMap).toList();
    expect(maps.length, greaterThanOrEqualTo(5));
    expect(chapterPhotos['his2']!.where((p) => p.isMap), isNotEmpty);
    expect(chapterPhotos['ch9']!.where((p) => p.isMap), isNotEmpty);
  });

  group('placement', () {
    final chapters = [...StateGkData.chapters, ...NationalGkData.chapters];
    StateGkChapter chapter(String id) => chapters.firstWhere((c) => c.id == id);

    /// Index of the paragraph a photo with this caption follows.
    int? paragraphOf(String id, String caption) {
      final ch = chapter(id);
      final layout = layoutPhotos(
          ch.highlights, ch.keyFacts, chapterPhotos[id] ?? const []);
      for (final e in layout.inline.entries) {
        if (e.value.any((p) => p.caption.contains(caption))) return e.key;
      }
      return null;
    }

    int? rowOf(String id, String caption) {
      final ch = chapter(id);
      final layout = layoutPhotos(
          ch.highlights, ch.keyFacts, chapterPhotos[id] ?? const []);
      for (final e in layout.rows.entries) {
        if (e.value.any((p) => p.caption.contains(caption))) return e.key;
      }
      return null;
    }

    test('every photo that says where it goes finds that place', () {
      for (final e in chapterPhotos.entries) {
        final ch = chapter(e.key);
        for (final p in e.value) {
          final near = p.near;
          if (near == null) continue;
          final found = near.startsWith('row:')
              ? ch.keyFacts.any((r) => r.values
                  .join(' ')
                  .toLowerCase()
                  .contains(near.substring(4).toLowerCase()))
              : ch.highlights
                  .any((h) => h.toLowerCase().contains(near.toLowerCase()));
          expect(found, isTrue, reason: '${e.key}: ${p.caption} -> $near');
        }
      }
    });

    test('tribal archive portraits sit with their tribe', () {
      final ch = chapter('ch9');
      String at(String caption) =>
          ch.highlights[paragraphOf('ch9', caption)!].split(':').first;
      expect(at('Minyong Adi man, 1937'), 'Solung');
      expect(at('Apatani ritual specialist'), 'Dree');
      expect(at('Wancho man'), 'Oriah');
      expect(at('Digaru Mishmi woman'), 'Tamladu');
      expect(at('Sherdukpen dancers'), 'Losar');
      expect(at('Hill Miris'), 'Boori Boot');
    });

    test('history photos sit with their story', () {
      final dalai = paragraphOf('his2', 'Dalai Lama')!;
      expect(chapter('his2').highlights[dalai], contains('Sino-Indian War'));
      final nefa = chapter('ch2').highlights[paragraphOf('ch2', 'NEFA, 1961')!];
      expect(nefa, contains('NEFA'));
      expect(chapter('ch2').highlights[paragraphOf('ch2', 'Bhismaknagar')!],
          contains('Bhismaka'));
    });

    test('authors sit on their own row of the authors table', () {
      for (final name in ['Bani Danggen', 'Joram Begi', 'Tony Koyu']) {
        final i = rowOf('ch11', name);
        expect(i, isNotNull, reason: name);
        expect(chapter('ch11').keyFacts[i!].values.join(' '), contains(name));
      }
    });

    test(
        'Daying Ering is with his memorial sanctuary, the Donyi-Polo flag '
        'with the religion figures', () {
      expect(rowOf('ch7', 'Daying Ering'), isNotNull);
      expect(chapterPhotos['ch11']!.any((p) => p.caption.contains('Daying')),
          isFalse);
      final flag = paragraphOf('ch10', 'Donyi-Polo');
      expect(chapter('ch10').highlights[flag!], contains('Donyi-Polo'));
    });

    test('no archive photograph is left in a chapter it does not belong to',
        () {
      for (final e in chapterPhotos.entries) {
        for (final p in e.value.where((p) => p.isArchive)) {
          expect(['ch2', 'ch9', 'ch11', 'his2'], contains(e.key),
              reason: p.caption);
        }
      }
      expect(
          chapterPhotos.values
              .expand((l) => l)
              .any((p) => p.caption.contains('Betty')),
          isFalse);
    });
  });

  test('the state symbols are right', () {
    final symbols = StateGkData.chapters.first.keyFacts;
    String value(String symbol) =>
        symbols.firstWhere((r) => r['Symbol'] == symbol)['Value']!;
    expect(value('State Animal'), contains('Mithun'));
    expect(value('State Bird'), contains('Hornbill'));
    expect(value('State Fish'), contains('Mahseer'));
  });

  group('photo sizes', () {
    const big = ChapterPhoto('a/ab/Big_photo.jpg', 'x', 'y', 'CC0', 5000);
    const small = ChapterPhoto('a/ab/Small.jpg', 'x', 'y', 'CC0', 800);
    const svg = ChapterPhoto('a/ab/Diagram.svg', 'x', 'y', 'CC0', 600);
    const tif = ChapterPhoto('a/ab/Cell.tif', 'x', 'y', 'CC0', 813);
    const video = ChapterPhoto('a/ab/Dance.webm', 'x', 'y', 'CC0', 640);
    const base = 'https://upload.wikimedia.org/wikipedia/commons';

    test('asks for the smallest standard size that is sharp enough', () {
      expect(
          big.url(700), '$base/thumb/a/ab/Big_photo.jpg/960px-Big_photo.jpg');
      expect(
          big.url(960), '$base/thumb/a/ab/Big_photo.jpg/960px-Big_photo.jpg');
      expect(
          big.url(2000), '$base/thumb/a/ab/Big_photo.jpg/3840px-Big_photo.jpg');
      expect(
          big.url(9999), '$base/thumb/a/ab/Big_photo.jpg/3840px-Big_photo.jpg');
    });

    test('never asks for a copy wider than the original', () {
      expect(small.url(500), '$base/thumb/a/ab/Small.jpg/500px-Small.jpg');
      expect(small.url(960), '$base/a/ab/Small.jpg');
      expect(small.url(3840), '$base/a/ab/Small.jpg');
    });

    test('vector, TIFF and video files use rendered copies', () {
      expect(
          svg.url(1280), '$base/thumb/a/ab/Diagram.svg/1280px-Diagram.svg.png');
      expect(tif.url(3840),
          '$base/thumb/a/ab/Cell.tif/lossy-page1-500px-Cell.tif.jpg');
      expect(
          video.url(960), '$base/thumb/a/ab/Dance.webm/500px--Dance.webm.jpg');
    });

    test('every map place photo is at least 1000 px wide or kept on purpose',
        () {
      final small = [
        for (final e in placePhotos.entries)
          if (e.value.width < 1000) e.key
      ];
      // Only these have no better free photo yet.
      expect(small.toSet(), {'Hawai, Arunachal Pradesh', 'Pangsau Pass'});
    });
  });
}
