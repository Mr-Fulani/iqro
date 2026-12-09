import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';

import '../courses/course_models.dart';

/// The document schema this app draws (docs/courses/quiz.md). A larger one
/// means the app asks to be updated.
const quizSchemaVersion = 1;

/// The quiz is hidden, gone or not published in this language.
class QuizUnavailable implements Exception {
  const QuizUnavailable(this.slug);

  final String slug;

  @override
  String toString() => 'Quiz is not available: $slug';
}

/// The document has a newer schema than this app understands.
class QuizNeedsUpdate implements Exception {
  const QuizNeedsUpdate(this.schemaVersion);

  final int schemaVersion;

  @override
  String toString() => 'Quiz schema $schemaVersion needs an app update';
}

Map<String, Object?> _map(Object? value, String name) {
  if (value is Map) return Map<String, Object?>.from(value);
  throw FormatException('Quiz field $name must be an object');
}

List<Object?> _list(Object? value, String name) {
  if (value is List) return value;
  throw FormatException('Quiz field $name must be a list');
}

String _string(Map<String, Object?> json, String name) {
  final value = json[name];
  if (value is String) return value;
  throw FormatException('Quiz field $name must be a string');
}

String _nonEmpty(Map<String, Object?> json, String name) {
  final value = _string(json, name);
  if (value.isNotEmpty) return value;
  throw FormatException('Quiz field $name must not be empty');
}

String _slugField(Map<String, Object?> json, String name) {
  final value = _string(json, name);
  if (isCourseSlug(value)) return value;
  throw FormatException('Quiz field $name is not a slug');
}

int _int(Map<String, Object?> json, String name, {int min = 0}) {
  final value = json[name];
  if (value is int && value >= min) return value;
  throw FormatException('Quiz field $name must be an integer');
}

TextDirection _direction(Map<String, Object?> json) => switch (json['dir']) {
  'ltr' => TextDirection.ltr,
  'rtl' => TextDirection.rtl,
  _ => throw const FormatException('Quiz text has no direction'),
};

/// `course` of a quiz: the course it belongs to while that course is visible.
@immutable
class QuizCourse {
  const QuizCourse({required this.slug, required this.title});

  static QuizCourse? fromJson(Object? value) {
    if (value == null) return null;
    final json = _map(value, 'course');
    return QuizCourse(
      slug: _slugField(json, 'slug'),
      title: _nonEmpty(json, 'title'),
    );
  }

  final String slug;
  final String title;
}

/// A quiz of `GET /quizzes`.
@immutable
class QuizSummary {
  const QuizSummary({
    required this.slug,
    required this.version,
    required this.title,
    required this.summary,
    required this.questionCount,
    required this.minutes,
    required this.course,
    required this.publishedAt,
  });

  factory QuizSummary.fromJson(Object? value) {
    final json = _map(value, 'quizzes[]');
    return QuizSummary(
      slug: _slugField(json, 'slug'),
      version: _nonEmpty(json, 'version'),
      title: _nonEmpty(json, 'title'),
      summary: _string(json, 'summary'),
      questionCount: _int(json, 'question_count'),
      minutes: _int(json, 'minutes'),
      course: QuizCourse.fromJson(json['course']),
      publishedAt: _string(json, 'published_at'),
    );
  }

  final String slug;
  final String version;
  final String title;
  final String summary;
  final int questionCount;
  final int minutes;
  final QuizCourse? course;
  final String publishedAt;
}

/// Quizzes of one language, in the order of the list.
List<QuizSummary> parseQuizList(Object? payload) {
  final json = _map(payload, 'list');
  final quizzes = [
    for (final item in _list(json['quizzes'], 'quizzes'))
      QuizSummary.fromJson(item),
  ];
  if (quizzes.map((quiz) => quiz.slug).toSet().length != quizzes.length) {
    throw const FormatException('Quiz list repeats a quiz');
  }
  return List.unmodifiable(quizzes);
}

/// The section as shown: [offline] when the list could not be refreshed and
/// only the quizzes kept on the device are listed.
@immutable
class QuizCatalog {
  const QuizCatalog({required this.quizzes, this.offline = false});

  final List<QuizSummary> quizzes;
  final bool offline;

  QuizSummary? quiz(String slug) =>
      quizzes.where((quiz) => quiz.slug == slug).firstOrNull;

  /// The quizzes of [course], in the order of the list.
  List<QuizSummary> ofCourse(String course) =>
      quizzes.where((quiz) => quiz.course?.slug == course).toList();
}

/// `quiz` of the document.
@immutable
class QuizInfo {
  const QuizInfo({
    required this.slug,
    required this.version,
    required this.language,
    required this.title,
    required this.summary,
    required this.course,
  });

  factory QuizInfo.fromJson(Object? value) {
    final json = _map(value, 'quiz');
    return QuizInfo(
      slug: _slugField(json, 'slug'),
      version: _nonEmpty(json, 'version'),
      language: _nonEmpty(json, 'language'),
      title: _nonEmpty(json, 'title'),
      summary: _string(json, 'summary'),
      course: QuizCourse.fromJson(json['course']),
    );
  }

  final String slug;
  final String version;
  final String language;
  final String title;
  final String summary;
  final QuizCourse? course;
}

enum QuizQuestionKind { single, trueFalse }

@immutable
class QuizOption {
  const QuizOption({
    required this.key,
    required this.text,
    required this.direction,
  });

  factory QuizOption.fromJson(Object? value) {
    final json = _map(value, 'options[]');
    return QuizOption(
      key: _nonEmpty(json, 'key'),
      text: _nonEmpty(json, 'text'),
      direction: _direction(json),
    );
  }

  final String key;
  final String text;
  final TextDirection direction;
}

/// `lesson` of a question: the topic that explains it.
@immutable
class QuizLessonLink {
  const QuizLessonLink({
    required this.course,
    required this.slug,
    required this.title,
  });

  static QuizLessonLink? fromJson(Object? value) {
    if (value == null) return null;
    final json = _map(value, 'lesson');
    return QuizLessonLink(
      course: _slugField(json, 'course'),
      slug: _slugField(json, 'slug'),
      title: _nonEmpty(json, 'title'),
    );
  }

  final String course;
  final String slug;
  final String title;
}

@immutable
class QuizQuestion {
  const QuizQuestion({
    required this.key,
    required this.kind,
    required this.keepOrder,
    required this.prompt,
    required this.direction,
    required this.options,
    required this.correct,
    required this.explanation,
    required this.source,
    required this.lesson,
  });

  factory QuizQuestion.fromJson(Object? value) {
    final json = _map(value, 'questions[]');
    final kind = switch (json['kind']) {
      'single' => QuizQuestionKind.single,
      'true_false' => QuizQuestionKind.trueFalse,
      _ => throw const FormatException('Unknown question kind'),
    };
    final keepOrder = json['keep_order'];
    if (keepOrder is! bool) {
      throw const FormatException('Quiz field keep_order must be a bool');
    }
    final options = [
      for (final item in _list(json['options'], 'options'))
        QuizOption.fromJson(item),
    ];
    final keys = options.map((option) => option.key).toSet();
    if (keys.length != options.length || options.length < 2) {
      throw const FormatException('Question options do not fit');
    }
    final correct = _nonEmpty(json, 'correct');
    if (!keys.contains(correct)) {
      throw const FormatException('The correct option is not among options');
    }
    return QuizQuestion(
      key: _nonEmpty(json, 'key'),
      kind: kind,
      keepOrder: keepOrder || kind == QuizQuestionKind.trueFalse,
      prompt: _nonEmpty(json, 'prompt'),
      direction: _direction(json),
      options: List.unmodifiable(options),
      correct: correct,
      explanation: parseNoteBlocks(json['explanation']),
      source: _string(json, 'source'),
      lesson: QuizLessonLink.fromJson(json['lesson']),
    );
  }

  final String key;
  final QuizQuestionKind kind;

  /// Options are not shuffled.
  final bool keepOrder;
  final String prompt;
  final TextDirection direction;
  final List<QuizOption> options;

  /// The key of the correct option.
  final String correct;
  final List<NoteBlock> explanation;
  final String source;
  final QuizLessonLink? lesson;
}

/// `GET /quizzes/{slug}`: one published version in one language.
@immutable
class QuizDocument {
  const QuizDocument({required this.quiz, required this.questions});

  /// Throws [QuizNeedsUpdate] for a newer schema and [FormatException] for a
  /// document that does not fit. Unknown fields are ignored.
  factory QuizDocument.fromJson(Object? payload) {
    final json = _map(payload, 'document');
    final schema = json['schema_version'];
    if (schema is int && schema > quizSchemaVersion) {
      throw QuizNeedsUpdate(schema);
    }
    if (schema != quizSchemaVersion) {
      throw const FormatException('Unknown quiz schema');
    }
    final questions = [
      for (final item in _list(json['questions'], 'questions'))
        QuizQuestion.fromJson(item),
    ];
    if (questions.map((question) => question.key).toSet().length !=
        questions.length) {
      throw const FormatException('Quiz repeats a question');
    }
    return QuizDocument(
      quiz: QuizInfo.fromJson(json['quiz']),
      questions: List.unmodifiable(questions),
    );
  }

  final QuizInfo quiz;

  /// In the author's order.
  final List<QuizQuestion> questions;

  QuizQuestion? question(String key) =>
      questions.where((question) => question.key == key).firstOrNull;
}
