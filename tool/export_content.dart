// Builds the folder that is deployed to Firebase Hosting:
//   firebase_content/public/content/learn.json  practice questions
//   firebase_content/public/img/...             every photo of the app
//
// Run from the project folder:  dart run tool/export_content.dart
// Then deploy:  cd firebase_content && firebase deploy --only hosting
//
// Raise the version every time the questions change; phones only use a
// downloaded copy that is newer than the one they have.
import 'dart:convert';
import 'dart:io';
import 'package:arunachal_exam_app/features/learn/data/article_questions.dart';
import 'package:arunachal_exam_app/features/learn/data/festival_data.dart';

void main() {
  final out = Directory('firebase_content/public');
  Directory('${out.path}/content').createSync(recursive: true);
  final version = DateTime.now().millisecondsSinceEpoch ~/ 1000;
  File('${out.path}/content/learn.json').writeAsStringSync(jsonEncode({
    'version': version,
    'questions': [for (final q in articleQuestions) q.toJson()],
    'festivals': [for (final f in festivals) f.toJson()],
  }));

  var files = 0, bytes = 0;
  for (final dir in ['photos', 'people', 'history', 'places']) {
    final to = Directory('${out.path}/img/$dir')..createSync(recursive: true);
    for (final f in Directory('assets/$dir').listSync().whereType<File>()) {
      final name = f.uri.pathSegments.last;
      f.copySync('${to.path}/$name');
      files++;
      bytes += f.lengthSync();
    }
  }
  stdout.writeln('questions: ${articleQuestions.length}, '
      'festivals: ${festivals.length}, version $version');
  stdout.writeln(
      'images: $files files, ${(bytes / 1048576).toStringAsFixed(1)} MB');
}
