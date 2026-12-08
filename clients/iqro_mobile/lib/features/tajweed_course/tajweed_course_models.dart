import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';

import '../courses/course_models.dart'
    show
        LessonMedia,
        NoteBlock,
        optionalCourseSource,
        optionalLessonSources,
        parseLessonMedia,
        parseNoteBlocks;
import '../tajweed/tajweed_models.dart';

/// The course of the first version (docs/tajweed/course.md).
const tajweedCourseSlug = 'tajweed';

/// Examples a lesson asks for first: three to read and one to find.
const tajweedFirstExamples = 4;

/// Examples «More examples» adds.
const tajweedMoreExamples = 3;

final _lessonSlug = RegExp(r'^[a-z0-9]+(?:-[a-z0-9]+)*$');
final _stepSlug = RegExp(r'^(?:intro|how|find|table|example-[1-9][0-9]?)$');

/// The steps of an «Alphabet and sounds» lesson: the explanation, its
/// tables, how to practise (docs/tajweed/course.md).
const tajweedBasicsSteps = <String>['intro', 'table', 'how'];
final _color = RegExp(r'^#[0-9a-fA-F]{6}$');

Color? _optionalColor(Object? value) =>
    value is String && _color.hasMatch(value)
    ? Color(0xff000000 | int.parse(value.substring(1), radix: 16))
    : null;

bool isTajweedLessonSlug(String value) =>
    value.length <= 64 && _lessonSlug.hasMatch(value);

bool isTajweedStepSlug(String value) => _stepSlug.hasMatch(value);

/// The course is not published, or was withdrawn.
class TajweedCourseUnavailable implements Exception {
  const TajweedCourseUnavailable(this.slug);

  final String slug;

  @override
  String toString() => 'Tajweed course "$slug" is not published';
}

/// The compiled course document in one language. A document of another
/// `schema_version`, or with a lesson that does not fit, is rejected, as on
/// the site; section entries without a lesson are dropped.
@immutable
class TajweedCourseDocument {
  const TajweedCourseDocument({
    required this.course,
    required this.targets,
    required this.sections,
    required this.lessons,
  });

  static const schemaVersion = 1;

  factory TajweedCourseDocument.fromJson(Object? value) {
    final json = _map(value, 'document');
    if (json['schema_version'] != schemaVersion) {
      throw FormatException(
        'Unsupported tajweed course schema version: ${json['schema_version']}',
      );
    }
    final targets = <String, TajweedCourseTarget>{
      for (final entry in _map(json['targets'], 'targets').entries)
        entry.key: TajweedCourseTarget.fromJson(entry.value),
    };
    final lessons = <TajweedCourseLesson>[
      for (final item in _list(json['lessons'], 'lessons'))
        TajweedCourseLesson.fromJson(item),
    ];
    for (final lesson in lessons) {
      if (!lesson.isBasics && !targets.containsKey(lesson.target)) {
        throw FormatException('Unknown tajweed target ${lesson.target}');
      }
    }
    final known = {for (final lesson in lessons) lesson.slug};
    return TajweedCourseDocument(
      course: TajweedCourseInfo.fromJson(json['course']),
      targets: targets,
      sections: <TajweedCourseSection>[
        for (final item in _list(json['sections'], 'sections'))
          TajweedCourseSection.fromJson(item, known),
      ],
      lessons: lessons,
    );
  }

  final TajweedCourseInfo course;
  final Map<String, TajweedCourseTarget> targets;
  final List<TajweedCourseSection> sections;
  final List<TajweedCourseLesson> lessons;

  bool get pendingReview => course.reviewStatus == 'pending_teacher_review';

  /// Whether the server sent the chapters of the course home.
  bool get hasChapters => sections.any((section) => section.color != null);

  TajweedCourseSection? sectionOf(TajweedCourseLesson lesson) => sections
      .where((section) => section.lessons.contains(lesson.slug))
      .firstOrNull;

  TajweedCourseLesson? lesson(String slug) =>
      lessons.where((lesson) => lesson.slug == slug).firstOrNull;

  /// The rule of a lesson; an «Alphabet and sounds» lesson has none.
  TajweedCourseTarget target(TajweedCourseLesson lesson) =>
      targets[lesson.target]!;

  TajweedCourseTarget? targetOrNull(TajweedCourseLesson lesson) =>
      targets[lesson.target];

  /// Whether the server sent «Alphabet and sounds» (asked for with
  /// `basics=1`); a copy saved before it is asked for again.
  bool get hasBasics => lessons.any((lesson) => lesson.isBasics);

  List<TajweedCourseLesson> sectionLessons(TajweedCourseSection section) => [
    for (final slug in section.lessons) ?lesson(slug),
  ];

  /// Lessons in the course order: by section, each lesson once.
  List<TajweedCourseLesson> get orderedLessons {
    final seen = <String>{};
    return [
      for (final section in sections)
        for (final lesson in sectionLessons(section))
          if (seen.add(lesson.slug)) lesson,
    ];
  }

  TajweedCourseLesson? nextLesson(String slug) {
    final ordered = orderedLessons;
    final index = ordered.indexWhere((lesson) => lesson.slug == slug);
    return index >= 0 && index + 1 < ordered.length ? ordered[index + 1] : null;
  }
}

@immutable
class TajweedCourseInfo {
  const TajweedCourseInfo({
    required this.slug,
    required this.version,
    required this.language,
    required this.title,
    required this.summary,
    required this.reviewStatus,
    this.source = '',
    this.publishedAt,
  });

  factory TajweedCourseInfo.fromJson(Object? value) {
    final json = _map(value, 'course');
    return TajweedCourseInfo(
      slug: _text(json, 'slug'),
      version: _text(json, 'version'),
      language: _text(json, 'language'),
      title: _text(json, 'title'),
      summary: _text(json, 'summary'),
      reviewStatus: _text(json, 'review_status'),
      source: optionalCourseSource(json['source']),
      publishedAt: json['published_at'] is String
          ? DateTime.tryParse(json['published_at']! as String)
          : null,
    );
  }

  final String slug;
  final String version;
  final String language;
  final String title;
  final String summary;

  /// «Author and sources»; `''` without it and in older documents.
  final String source;
  final String reviewStatus;
  final DateTime? publishedAt;
}

/// What a lesson looks for in an ayah: a Quran.Foundation class, or a
/// target the course reads from the letters ([rule] is null then).
@immutable
class TajweedCourseTarget {
  const TajweedCourseTarget({
    required this.name,
    required this.arabicName,
    required this.color,
    this.rule,
  });

  factory TajweedCourseTarget.fromJson(Object? value) {
    final json = _map(value, 'target');
    final color = _optionalColor(json['color']);
    if (color == null) {
      throw const FormatException('Tajweed target colour is invalid');
    }
    return TajweedCourseTarget(
      name: _text(json, 'name'),
      arabicName: _text(json, 'arabic_name'),
      color: color,
      rule: json['rule'] is String ? json['rule']! as String : null,
    );
  }

  final String name;
  final String arabicName;
  final Color color;
  final String? rule;
}

@immutable
class TajweedCourseSection {
  const TajweedCourseSection({
    required this.slug,
    required this.title,
    required this.lessons,
    this.color,
    this.glyph = '',
    this.summary = '',
  });

  factory TajweedCourseSection.fromJson(Object? value, Set<String> known) {
    final json = _map(value, 'section');
    return TajweedCourseSection(
      slug: _text(json, 'slug'),
      title: _text(json, 'title'),
      lessons: [
        for (final slug in _list(json['lessons'], 'section lessons'))
          if (slug is String && known.contains(slug)) slug,
      ],
      color: _optionalColor(json['color']),
      glyph: json['glyph'] is String ? json['glyph']! as String : '',
      summary: json['summary'] is String ? json['summary']! as String : '',
    );
  }

  final String slug;
  final String title;
  final List<String> lessons;

  /// The chapter's look on the course home: its colour (what the reader does
  /// in most of its lessons, as in the Mushaf), the letter that stands for it
  /// and one plain line. A server before chapters sends none of them.
  final Color? color;
  final String glyph;
  final String summary;
}

/// A lesson for a beginner: the plain name of its rule, what to do, when,
/// and what to listen for. A lesson on a rule of the coloured Mushaf says
/// what the rule's card in the Mushaf says.
@immutable
class TajweedLessonSimple {
  const TajweedLessonSimple({
    required this.name,
    required this.todo,
    required this.when,
    required this.listen,
    this.family = '',
    this.counts = const [],
  });

  /// Null unless every text is there: a half-written lesson is drawn the old
  /// way rather than with holes.
  static TajweedLessonSimple? fromJson(Object? value) {
    if (value is! Map) return null;
    String text(String key) =>
        value[key] is String ? (value[key] as String).trim() : '';
    final simple = TajweedLessonSimple(
      name: text('name'),
      todo: text('do'),
      when: text('when'),
      listen: text('listen'),
      family: text('family'),
      counts: [
        if (value['counts'] case final List<Object?> counts)
          for (final count in counts)
            if (count is int && count > 0) count,
      ],
    );
    return simple.name.isEmpty ||
            simple.todo.isEmpty ||
            simple.when.isEmpty ||
            simple.listen.isEmpty
        ? null
        : simple;
  }

  final String name;

  /// «What to do».
  final String todo;
  final String when;
  final String listen;

  /// `madd`, `nasal`, `qalqalah`, `silent`, or `clear` for a letter read as
  /// written.
  final String family;

  /// How many counts a lengthening is held; empty for other rules.
  final List<int> counts;
}

@immutable
class TajweedCourseLesson {
  const TajweedCourseLesson({
    required this.slug,
    required this.section,
    required this.target,
    required this.title,
    this.kind = TajweedLessonKind.rule,
    this.tables = const [],
    this.minutes = 0,
    this.summary = '',
    this.explanation = '',
    this.how = '',
    this.letters = '',
    this.media = const [],
    this.sources = const [],
    this.explanationBlocks,
    this.howBlocks,
    this.simple,
  });

  factory TajweedCourseLesson.fromJson(Object? value) {
    final json = _map(value, 'lesson');
    final slug = _text(json, 'slug');
    if (!isTajweedLessonSlug(slug)) {
      throw FormatException('Tajweed lesson slug "$slug" is invalid');
    }
    final minutes = json['minutes'];
    final kind = json['kind'] == 'basics'
        ? TajweedLessonKind.basics
        : TajweedLessonKind.rule;
    return TajweedCourseLesson(
      slug: slug,
      section: _text(json, 'section'),
      kind: kind,
      tables: kind == TajweedLessonKind.basics
          ? [
              for (final item in _list(json['tables'], 'tables'))
                TajweedBasicsTable.fromJson(item),
            ]
          : const [],
      target: _text(json, 'target'),
      minutes: minutes is num ? minutes.toInt() : 0,
      title: _text(json, 'title'),
      summary: _text(json, 'summary'),
      explanation: _text(json, 'explanation'),
      how: _text(json, 'how'),
      letters: json['letters'] is String ? json['letters']! as String : '',
      // Documents built before lesson media have none.
      media: parseLessonMedia(json['media']),
      // Documents built before sources have none.
      sources: optionalLessonSources(json['sources']),
      // Documents built before links and notes have no blocks.
      explanationBlocks: json['explanation_blocks'] == null
          ? null
          : parseNoteBlocks(json['explanation_blocks']),
      howBlocks: json['how_blocks'] == null
          ? null
          : parseNoteBlocks(json['how_blocks']),
      simple: TajweedLessonSimple.fromJson(json['simple']),
    );
  }

  final String slug;
  final String section;
  final TajweedLessonKind kind;

  /// Empty in an «Alphabet and sounds» lesson.
  final String target;
  final int minutes;

  /// The tables of an «Alphabet and sounds» lesson; empty in the others.
  final List<TajweedBasicsTable> tables;

  bool get isBasics => kind == TajweedLessonKind.basics;
  final String title;
  final String summary;

  /// Paragraphs separated by an empty line, without markup.
  final String explanation;
  final String how;
  final String letters;

  /// The same texts as notes blocks: bold, Arabic runs, «!» and «?» notes
  /// and links; null in documents built before them.
  final List<NoteBlock>? explanationBlocks;
  final List<NoteBlock>? howBlocks;

  /// Videos, slides and banners above the explanation, in the author's
  /// order, in the format of the thematic courses.
  final List<LessonMedia> media;

  /// «Sources» at the end of the lesson.
  final List<String> sources;

  /// The lesson in plain words; null from a server before them.
  final TajweedLessonSimple? simple;
}

/// A lesson on a rule, with examples from the Quran, or a lesson of
/// «Alphabet and sounds», with tables and no examples.
enum TajweedLessonKind { rule, basics }

/// A table of an «Alphabet and sounds» lesson: rows under optional headings,
/// a cell per column; an [TajweedBasicsColumn.arabic] column is drawn in the
/// Arabic font, right to left.
@immutable
class TajweedBasicsTable {
  const TajweedBasicsTable({
    required this.title,
    required this.columns,
    required this.groups,
  });

  factory TajweedBasicsTable.fromJson(Object? value) {
    final json = _map(value, 'table');
    final columns = [
      for (final item in _list(json['columns'], 'columns'))
        TajweedBasicsColumn(
          label: _text(_map(item, 'column'), 'label'),
          arabic: _map(item, 'column')['arabic'] == true,
        ),
    ];
    final groups = <TajweedBasicsGroup>[];
    for (final item in _list(json['groups'], 'groups')) {
      final group = _map(item, 'group');
      final rows = <List<String>>[];
      for (final row in _list(group['rows'], 'rows')) {
        if (row is! List || row.length != columns.length) {
          throw const FormatException('A table row does not fit its columns');
        }
        rows.add([
          for (final cell in row)
            if (cell is String)
              cell
            else
              throw const FormatException('A table cell is not a string'),
        ]);
      }
      groups.add(
        TajweedBasicsGroup(
          title: group['title'] is String ? group['title']! as String : '',
          rows: rows,
        ),
      );
    }
    return TajweedBasicsTable(
      title: json['title'] is String ? json['title']! as String : '',
      columns: columns,
      groups: groups,
    );
  }

  final String title;
  final List<TajweedBasicsColumn> columns;
  final List<TajweedBasicsGroup> groups;
}

@immutable
class TajweedBasicsColumn {
  const TajweedBasicsColumn({required this.label, required this.arabic});

  final String label;
  final bool arabic;
}

@immutable
class TajweedBasicsGroup {
  const TajweedBasicsGroup({required this.title, required this.rows});

  final String title;
  final List<List<String>> rows;
}

/// One entry of `GET /tajweed/courses`.
@immutable
class TajweedCourseSummary {
  const TajweedCourseSummary({
    required this.slug,
    required this.version,
    this.languages = const [],
  });

  factory TajweedCourseSummary.fromJson(Object? value) {
    final json = _map(value, 'course summary');
    final languages = json['languages'];
    return TajweedCourseSummary(
      slug: _text(json, 'slug'),
      version: _text(json, 'version'),
      languages: [
        if (languages is List)
          for (final item in languages)
            if (item is String) item,
      ],
    );
  }

  final String slug;
  final String version;
  final List<String> languages;
}

/// A part of an occurrence: letters [start]..[end] of the word at [position].
typedef TajweedOccurrencePart = ({int position, int start, int end});

typedef TajweedCourseWord = ({int position, String text});

@immutable
class TajweedOccurrence {
  const TajweedOccurrence({required this.parts, this.variant});

  final List<TajweedOccurrencePart> parts;
  final String? variant;

  /// Positions of the occurrence's words, in reading order.
  List<int> get positions =>
      ({for (final part in parts) part.position}.toList()..sort());

  bool contains(int position) => parts.any((part) => part.position == position);

  /// The occurrence's letters in the word at [position], as fragments for
  /// [tajweedRuns].
  List<TajweedFragment> fragments(int position) => [
    for (final part in parts)
      if (part.position == position)
        TajweedFragment(code: 'target', start: part.start, end: part.end),
  ];
}

/// One ayah where a lesson's target occurs.
@immutable
class TajweedCourseExample {
  const TajweedCourseExample({
    required this.surah,
    required this.ayah,
    required this.words,
    required this.occurrences,
    this.page = 0,
  });

  final int surah;
  final int ayah;
  final int page;

  /// Every word of the ayah, by Quran.Foundation position.
  final List<TajweedCourseWord> words;

  /// Every place of the target, in reading order.
  final List<TajweedOccurrence> occurrences;

  String get verseKey => '$surah:$ayah';

  /// Index of the occurrence with a part in the word at [position], or -1.
  int occurrenceAt(int position) =>
      occurrences.indexWhere((occurrence) => occurrence.contains(position));

  /// The example from the API, or null when it does not fit.
  static TajweedCourseExample? tryParse(Object? value) {
    if (value is! Map) return null;
    final key = value['verse_key'];
    if (key is! String) return null;
    final match = RegExp(r'^(\d{1,3}):(\d{1,3})$').firstMatch(key);
    final surah = value['surah_number'] is int
        ? value['surah_number'] as int
        : int.tryParse(match?.group(1) ?? '');
    final ayah = value['ayah_number'] is int
        ? value['ayah_number'] as int
        : int.tryParse(match?.group(2) ?? '');
    final rawWords = value['words'];
    final rawOccurrences = value['occurrences'];
    if (surah == null ||
        ayah == null ||
        rawWords is! List ||
        rawOccurrences is! List ||
        rawOccurrences.isEmpty) {
      return null;
    }
    final words = <TajweedCourseWord>[];
    for (final word in rawWords) {
      if (word is! Map || word['position'] is! int || word['text'] is! String) {
        return null;
      }
      words.add((
        position: word['position'] as int,
        text: word['text'] as String,
      ));
    }
    final occurrences = <TajweedOccurrence>[];
    for (final occurrence in rawOccurrences) {
      final rawParts = occurrence is Map ? occurrence['parts'] : null;
      if (rawParts is! List || rawParts.isEmpty) return null;
      final parts = <TajweedOccurrencePart>[];
      for (final part in rawParts) {
        if (part is! Map ||
            part['position'] is! int ||
            part['start'] is! int ||
            part['end'] is! int) {
          return null;
        }
        parts.add((
          position: part['position'] as int,
          start: part['start'] as int,
          end: part['end'] as int,
        ));
      }
      final variant = (occurrence as Map)['variant'];
      occurrences.add(
        TajweedOccurrence(
          parts: parts,
          variant: variant is String ? variant : null,
        ),
      );
    }
    return TajweedCourseExample(
      surah: surah,
      ayah: ayah,
      page: value['page_number'] is int ? value['page_number'] as int : 0,
      words: words,
      occurrences: occurrences,
    );
  }
}

/// A page of lesson examples; examples that do not fit are dropped.
@immutable
class TajweedExamplesPage {
  const TajweedExamplesPage({
    required this.offset,
    required this.nextOffset,
    required this.examples,
  });

  factory TajweedExamplesPage.fromJson(Object? value) {
    if (value is! Map || value['examples'] is! List) {
      return const TajweedExamplesPage(
        offset: 0,
        nextOffset: null,
        examples: [],
      );
    }
    return TajweedExamplesPage(
      offset: value['offset'] is int ? value['offset'] as int : 0,
      nextOffset: value['next_offset'] is int
          ? value['next_offset'] as int
          : null,
      examples: [
        for (final item in value['examples'] as List)
          ?TajweedCourseExample.tryParse(item),
      ],
    );
  }

  final int offset;

  /// Null when there are no more examples.
  final int? nextOffset;
  final List<TajweedCourseExample> examples;
}

/// Step slugs of a lesson with [shown] examples to read and, maybe, the
/// «find the rule» exercise. `example-1` is there even before the examples
/// arrive: it shows their loading.
List<String> tajweedLessonStepSlugs(int shown, {required bool find}) => [
  'intro',
  'how',
  for (var index = 1; index <= (shown < 1 ? 1 : shown); index++)
    'example-$index',
  if (find) 'find',
];

/// The first page of examples: all but the last are read, the last is found.
/// A single example is only read.
({List<TajweedCourseExample> shown, TajweedCourseExample? find})
splitFirstTajweedExamples(List<TajweedCourseExample> examples) =>
    examples.length < 2
    ? (shown: [...examples], find: null)
    : (shown: examples.sublist(0, examples.length - 1), find: examples.last);

/// `[start, end)` of an occurrence in the reciter's track, from its first
/// word's start to its last word's end; null when one is not timed.
({Duration start, Duration end})? tajweedOccurrenceTiming(
  Map<int, ({Duration start, Duration end})> words,
  TajweedOccurrence occurrence,
) {
  final positions = occurrence.positions;
  if (positions.isEmpty) return null;
  final first = words[positions.first];
  final last = words[positions.last];
  return first == null || last == null || last.end <= first.start
      ? null
      : (start: first.start, end: last.end);
}

Map<String, Object?> _map(Object? value, String where) {
  if (value is Map) return Map<String, Object?>.from(value);
  throw FormatException('Tajweed course $where is not an object');
}

List<Object?> _list(Object? value, String where) {
  if (value is List) return List<Object?>.from(value);
  throw FormatException('Tajweed course $where is not a list');
}

String _text(Map<String, Object?> json, String key) {
  final value = json[key];
  if (value is! String) {
    throw FormatException('Tajweed course field "$key" is not a string');
  }
  return value;
}
