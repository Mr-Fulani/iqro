import 'package:flutter/painting.dart';

import 'quran_models.dart';

/// An ayah a search found, with the places of the found words in its text
/// and in its translation (UTF-16 offsets, as the server counts them).
class QuranSearchResult {
  const QuranSearchResult({
    required this.surah,
    required this.ayah,
    required this.text,
    this.page,
    this.translation,
    this.textHighlights = const <(int, int)>[],
    this.translationHighlights = const <(int, int)>[],
  });

  factory QuranSearchResult.fromJson(Map<String, Object?> json) =>
      QuranSearchResult(
        surah: (json['surah_number'] as num?)?.toInt() ?? 0,
        ayah: (json['ayah_number'] as num?)?.toInt() ?? 0,
        page: (json['page'] as num?)?.toInt(),
        text: json['text_uthmani']?.toString() ?? '',
        translation: json['translation'] as String?,
        textHighlights: _ranges(json['arabic_highlights']),
        translationHighlights: _ranges(json['translation_highlights']),
      );

  final int surah;
  final int ayah;
  final int? page;
  final String text;
  final String? translation;
  final List<(int, int)> textHighlights;
  final List<(int, int)> translationHighlights;

  static List<(int, int)> _ranges(Object? value) => <(int, int)>[
    for (final item in value is List ? value : const <Object?>[])
      if (item is List && item.length == 2 && item[0] is num && item[1] is num)
        ((item[0] as num).toInt(), (item[1] as num).toInt()),
  ];
}

class QuranSearchPage {
  const QuranSearchPage({
    required this.count,
    required this.hasNext,
    required this.results,
  });

  factory QuranSearchPage.fromJson(Map<String, Object?> json) =>
      QuranSearchPage(
        count: (json['count'] as num?)?.toInt() ?? 0,
        hasNext: json['has_next'] == true,
        results: <QuranSearchResult>[
          for (final item in json['results'] as List? ?? const <Object?>[])
            if (item is Map)
              QuranSearchResult.fromJson(Map<String, Object?>.from(item)),
        ],
      );

  final int count;
  final bool hasNext;
  final List<QuranSearchResult> results;
}

typedef QuranSearchFetcher =
    Future<QuranSearchPage> Function(String query, {required int page});

final _reference = RegExp(r'^\s*(\d{1,3})\s*[:.\s,/-]\s*(\d{1,3})\s*$');
final _number = RegExp(r'^\s*(\d{1,3})\s*$');
final _letters = RegExp(r'[^\p{L}\p{N}]', unicode: true);
final _notLetters = RegExp(r'[^\p{L}]', unicode: true);

String _plain(String value) => value
    .toLowerCase()
    .replaceAll('ё', 'е')
    .replaceAll(RegExp('[ً-ٰٟ]'), '')
    .replaceAll(RegExp('[آأإٱ]'), 'ا')
    .replaceAll(_letters, '');

/// Whether [query] has a word long enough to search the text for: two
/// letters. Numbers alone name a place and are not searched for.
bool quranSearchLongEnough(String query) => query
    .split(RegExp(r'\s+'))
    .any((word) => _plain(word).replaceAll(_notLetters, '').runes.length >= 2);

/// The ayah a query like «2:255» or «2 255» names, when there is one.
({Surah surah, int ayah})? quranSearchReference(
  String query,
  List<Surah> surahs,
) {
  final match = _reference.firstMatch(query);
  if (match == null) return null;
  final number = int.parse(match.group(1)!);
  final ayah = int.parse(match.group(2)!);
  final surah = surahs.where((item) => item.number == number).firstOrNull;
  if (surah == null || ayah < 1 || ayah > surah.ayahCount) return null;
  return (surah: surah, ayah: ayah);
}

/// Surahs a query names: by number, or by a part of the name in any of the
/// languages it is written in.
List<Surah> quranSearchSurahs(
  String query,
  List<Surah> surahs, {
  int limit = 4,
}) {
  final number = _number.firstMatch(query)?.group(1);
  if (number != null) {
    return surahs
        .where((surah) => surah.number == int.parse(number))
        .toList(growable: false);
  }
  final needle = _plain(query);
  if (needle.runes.length < 3) return const <Surah>[];
  return surahs
      .where(
        (surah) => <String>[
          surah.nameAr,
          surah.nameEn,
          surah.nameRu,
        ].any((name) => _plain(name).contains(needle)),
      )
      .take(limit)
      .toList(growable: false);
}

/// [text] with the found words marked. Ranges outside the text (a server
/// counting otherwise than this device) are left unmarked.
List<InlineSpan> quranSearchSpans(
  String text,
  List<(int, int)> ranges,
  TextStyle marked,
) {
  final spans = <InlineSpan>[];
  var position = 0;
  for (final (start, end) in ranges) {
    if (start < position || end <= start || end > text.length) continue;
    if (start > position) {
      spans.add(TextSpan(text: text.substring(position, start)));
    }
    spans.add(TextSpan(text: text.substring(start, end), style: marked));
    position = end;
  }
  if (position < text.length) {
    spans.add(TextSpan(text: text.substring(position)));
  }
  return spans;
}
