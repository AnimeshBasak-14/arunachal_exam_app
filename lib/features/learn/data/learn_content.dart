import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../../../core/config/content_config.dart';
import 'article_questions.dart';
import 'festival_data.dart';
import 'learn_deck.dart';

const _key = 'learn_content_v1';

/// The practice questions can be updated without a new app release. The
/// copy bundled in the app is always the fallback: the phone uses the last
/// copy it downloaded, then fetches a newer one in the background when
/// [ContentConfig.base] is set.
Future<void> loadLearnContent({http.Client? client}) async {
  try {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString(_key);
    if (saved != null) _apply(saved);
    if (!ContentConfig.online) return;
    unawaited(_refresh(prefs, client ?? http.Client()));
  } catch (e) {
    debugPrint('[Content] kept the bundled questions: $e');
  }
}

Future<void> _refresh(SharedPreferences prefs, http.Client client) async {
  try {
    final r = await client
        .get(Uri.parse('${ContentConfig.base}/content/learn.json'))
        .timeout(const Duration(seconds: 10));
    if (r.statusCode != 200) return;
    final body = utf8.decode(r.bodyBytes);
    if (_apply(body)) await prefs.setString(_key, body);
  } catch (e) {
    debugPrint('[Content] no update: $e');
  }
}

int _version = 0;

/// Uses [json] when it is well formed and newer than what is loaded.
/// Returns whether it was used.
bool _apply(String json) {
  final m = jsonDecode(json) as Map<String, dynamic>;
  final v = m['version'] as int;
  if (v <= _version) return false;
  final qs = [
    for (final q in m['questions'] as List)
      ArticleQuestion.fromJson(q as Map<String, dynamic>)
  ];
  final fs = [
    for (final f in m['festivals'] as List)
      Festival.fromJson(f as Map<String, dynamic>)
  ];
  if (qs.isEmpty || fs.isEmpty) return false;
  articleQuestions = qs;
  festivals = fs;
  _version = v;
  rebuildLearnDeck();
  return true;
}
