import 'dart:convert';
import 'dart:math';

import 'package:flutter/services.dart';

import '../models/word.dart';

class DictService {
  DictService._();
  static final DictService instance = DictService._();

  final Map<String, List<WordEntry>> _cache = {};
  final Random _random = Random();

  Future<List<WordEntry>> loadBook(String bookId) async {
    final cached = _cache[bookId];
    if (cached != null) return cached;

    final meta = WordBookMeta.byId(bookId);
    final raw = await rootBundle.loadString(meta.assetPath);
    final list = jsonDecode(raw) as List<dynamic>;
    final entries = list
        .whereType<Map<String, dynamic>>()
        .map(WordEntry.fromJson)
        .where((e) => e.word.isNotEmpty && e.meaning.isNotEmpty)
        .toList(growable: false);
    _cache[bookId] = entries;
    return entries;
  }

  /// Build a 4-choice question with 3 distinct distractors from the same book.
  QuizQuestion buildQuestion(WordEntry target, List<WordEntry> pool) {
    final correctText = target.shortMeaning;
    final distractors = <String>{};
    final targetLower = target.word.toLowerCase();

    var attempts = 0;
    while (distractors.length < 3 && attempts < 200 && pool.length > 4) {
      attempts++;
      final candidate = pool[_random.nextInt(pool.length)];
      if (candidate.word.toLowerCase() == targetLower) continue;
      final text = candidate.shortMeaning;
      if (text.isEmpty || text == correctText) continue;
      distractors.add(text);
    }

    // Fallback if pool is tiny or very repetitive
    const fallbacks = ['v. 继续；保持', 'n. 方向；趋势', 'adj. 明显的；清晰的'];
    for (final fb in fallbacks) {
      if (distractors.length >= 3) break;
      if (fb != correctText) distractors.add(fb);
    }

    final options = <String>[correctText, ...distractors];
    options.shuffle(_random);
    final correctIndex = options.indexOf(correctText);

    return QuizQuestion(
      target: target,
      options: options,
      correctIndex: correctIndex,
    );
  }
}
