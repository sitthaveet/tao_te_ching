import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show rootBundle;

/// The two halves the book is named after: 道经 (chapters 1–37) and 德经
/// (38–81). "Tao Te Ching" is literally "the 道 book and the 德 book", so the
/// division is part of the title rather than an editor's convenience.
enum Section {
  tao(chinese: '道经', english: 'The Way', first: 1, last: 37),
  te(chinese: '德经', english: 'Its Power', first: 38, last: 81);

  const Section({
    required this.chinese,
    required this.english,
    required this.first,
    required this.last,
  });

  final String chinese;
  final String english;
  final int first;
  final int last;

  String get range => '$first–$last';
}

/// One of the 81 chapters, as stored in `assets/content.json`.
@immutable
class Chapter {
  const Chapter({
    required this.number,
    required this.chinese,
    required this.english,
  });

  factory Chapter.fromJson(Map<String, dynamic> json) {
    return Chapter(
      number: json['chapter'] as int,
      chinese: json['chinese_content'] as String,
      english: json['english_translation'] as String,
    );
  }

  /// 1–81.
  final int number;

  /// Simplified Chinese source text.
  final String chinese;

  /// English translation of [chinese].
  final String english;

  /// Which half of the book this chapter belongs to.
  Section get section => number <= Section.tao.last ? Section.tao : Section.te;

  /// Chapter heading in Chinese, e.g. `第八十一章`.
  String get chineseTitle => '第${chineseNumeral(number)}章';

  /// Chapter heading in English, e.g. `Chapter 81`.
  String get englishTitle => 'Chapter $number';

  /// Where this chapter falls across the whole book, from 0 to 1. Drives the
  /// wave colour in `AppColors.tide`.
  double get tide => (number - 1) / 80;

  /// The chapter's opening words in Chinese, cut at a punctuation boundary.
  ///
  /// Chapters of this book have always been referred to by how they open —
  /// 道可道, 天地不仁, 上善若水 — the way psalms are. An incipit is a whole
  /// unit of sense, which is what makes it worth reading in a list; text
  /// clipped at a fixed width is not.
  String get incipit => _cutChinese(chinese, limit: 16);

  /// The same opening in English.
  String get incipitEnglish => _cutEnglish(english, limit: 64);

  /// Reads and parses every chapter from the bundled asset.
  ///
  /// The file is ~60 KB, so a single read at startup is cheaper than paging
  /// chapters in one at a time — hold the returned list for the app's lifetime
  /// rather than calling this per screen.
  static Future<List<Chapter>> loadAll() async {
    final String raw = await rootBundle.loadString('assets/content.json');
    final Map<String, dynamic> data = json.decode(raw) as Map<String, dynamic>;
    final List<dynamic> chapters = data['chapters'] as List<dynamic>;
    return <Chapter>[
      for (final dynamic entry in chapters)
        Chapter.fromJson(entry as Map<String, dynamic>),
    ];
  }
}

const String _sentenceEnd = '。！？';
const String _clauseEnd = '，；：、';

/// The first sentence of [text], or its first clause when that sentence runs
/// past [limit] characters. Never cuts mid-phrase.
String _cutChinese(String text, {required int limit}) {
  int end = _firstIndexOf(text, _sentenceEnd) ?? text.length;
  if (end > limit) {
    end = _firstIndexOf(text, _clauseEnd, before: end) ?? end;
  }
  return text.substring(0, end);
}

/// The first sentence or clause of [text]. Falls back to eliding on a word
/// boundary when even that runs past [limit].
String _cutEnglish(String text, {required int limit}) {
  final Match? boundary = RegExp(r'(?<=[.!?;])\s').firstMatch(text);
  final String opening = text
      .substring(0, boundary?.start ?? text.length)
      .replaceAll(RegExp(r'[.;!?\s]+$'), '');
  if (opening.length <= limit) {
    return opening;
  }
  final int space = opening.lastIndexOf(' ', limit);
  final String cut = space > 0
      ? opening.substring(0, space)
      : opening.substring(0, limit);
  return '${cut.replaceAll(RegExp(r'[,;:\s]+$'), '')}…';
}

/// Index of the first character of [text] that appears in [chars], searching
/// only before [before]. Null when there is none.
int? _firstIndexOf(String text, String chars, {int? before}) {
  final int stop = before ?? text.length;
  for (int i = 0; i < stop; i++) {
    if (chars.contains(text[i])) {
      return i;
    }
  }
  return null;
}

const List<String> _digits = <String>[
  '零',
  '一',
  '二',
  '三',
  '四',
  '五',
  '六',
  '七',
  '八',
  '九',
];

/// Chinese numeral for [n], valid over the 1–99 range the chapters need.
String chineseNumeral(int n) {
  if (n < 10) {
    return _digits[n];
  }
  final int tens = n ~/ 10;
  final int ones = n % 10;
  // 十 rather than 一十 for the teens.
  final String tensPart = tens == 1 ? '十' : '${_digits[tens]}十';
  return ones == 0 ? tensPart : '$tensPart${_digits[ones]}';
}
