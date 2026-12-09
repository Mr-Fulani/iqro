import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';

import '../../core/auth/account_scope.dart';
import '../../core/storage/local_database.dart';
import '../tajweed_course/tajweed_course_progress.dart'
    show tajweedProgressTime;
import 'quiz_session.dart';

/// `best` and `last`: a finished attempt's score.
@immutable
class QuizScore {
  const QuizScore({
    required this.correct,
    required this.total,
    required this.release,
    required this.finishedAt,
  });

  static QuizScore? _fromJson(Object? value) {
    if (value == null) return null;
    if (value case {
      'correct': final int correct,
      'total': final int total,
      'release': final String release,
      'finished_at': final String finishedAt,
    } when correct >= 0 && total >= correct) {
      return QuizScore(
        correct: correct,
        total: total,
        release: release,
        finishedAt: finishedAt,
      );
    }
    throw const FormatException('Quiz score does not fit');
  }

  final int correct;
  final int total;
  final String release;
  final String finishedAt;

  /// More of the questions right than [other]; a tie is not better.
  bool betterThan(QuizScore other) =>
      correct * other.total > other.correct * total;

  Map<String, Object?> toJson() => <String, Object?>{
    'correct': correct,
    'total': total,
    'release': release,
    'finished_at': finishedAt,
  };
}

/// One finished attempt, the shape of the future `QuizAttempt` table.
@immutable
class QuizAttempt {
  const QuizAttempt({
    required this.id,
    required this.release,
    required this.mode,
    required this.localDate,
    required this.startedAt,
    required this.finishedAt,
    required this.answers,
  });

  static QuizAttempt _fromJson(Object? value) {
    if (value case {
      'id': final String id,
      'release': final String release,
      'mode': final String mode,
      'local_date': final String localDate,
      'started_at': final String startedAt,
      'finished_at': final String finishedAt,
      'answers': final List<Object?> answers,
    } when mode == 'all' || mode == 'mistakes') {
      return QuizAttempt(
        id: id,
        release: release,
        mode: mode == 'all' ? QuizMode.all : QuizMode.mistakes,
        localDate: localDate,
        startedAt: startedAt,
        finishedAt: finishedAt,
        answers: List.unmodifiable([
          for (final answer in answers)
            if (answer case {
              'question': final String question,
              'option': final String option,
              'correct': final bool correct,
            })
              (question: question, option: option, correct: correct)
            else
              throw const FormatException('Quiz answer does not fit'),
        ]),
      );
    }
    throw const FormatException('Quiz attempt does not fit');
  }

  final String id;
  final String release;
  final QuizMode mode;
  final String localDate;
  final String startedAt;
  final String finishedAt;
  final List<QuizAnswer> answers;

  Map<String, Object?> toJson() => <String, Object?>{
    'id': id,
    'release': release,
    'mode': mode.json,
    'local_date': localDate,
    'started_at': startedAt,
    'finished_at': finishedAt,
    'answers': <Object?>[
      for (final answer in answers)
        <String, Object?>{
          'question': answer.question,
          'option': answer.option,
          'correct': answer.correct,
        },
    ],
  };
}

/// `quiz.attempts.<slug>` (docs/courses/quiz.md, «Результаты на устройстве»),
/// the same JSON as the site's `localStorage`.
@immutable
class QuizResults {
  const QuizResults({
    required this.quiz,
    this.best,
    this.last,
    this.mistakes = const [],
    this.attempts = const [],
  });

  /// A damaged value reads as empty.
  factory QuizResults.fromJson(String quiz, Map<String, Object?>? json) {
    if (json == null) return QuizResults(quiz: quiz);
    try {
      final mistakes = json['mistakes'];
      final attempts = json['attempts'];
      if (json['schema'] != 1 ||
          json['quiz'] != quiz ||
          mistakes is! List ||
          attempts is! List) {
        throw const FormatException('Quiz results do not fit');
      }
      return QuizResults(
        quiz: quiz,
        best: QuizScore._fromJson(json['best']),
        last: QuizScore._fromJson(json['last']),
        mistakes: List.unmodifiable([
          for (final key in mistakes)
            if (key is String)
              key
            else
              throw const FormatException('Mistake is not a key'),
        ]),
        attempts: List.unmodifiable(attempts.map(QuizAttempt._fromJson)),
      );
    } on FormatException {
      return QuizResults(quiz: quiz);
    }
  }

  /// Attempts kept on the device.
  static const maxAttempts = 20;

  final String quiz;
  final QuizScore? best;
  final QuizScore? last;

  /// Questions whose last answer was wrong.
  final List<String> mistakes;
  final List<QuizAttempt> attempts;

  /// [mistakes] that are still questions of the quiz.
  List<String> mistakesAmong(Iterable<String> questions) {
    final present = questions.toSet();
    return mistakes.where(present.contains).toList();
  }

  Map<String, Object?> toJson() => <String, Object?>{
    'schema': 1,
    'quiz': quiz,
    'best': best?.toJson(),
    'last': last?.toJson(),
    'mistakes': mistakes,
    'attempts': [for (final attempt in attempts) attempt.toJson()],
  };
}

/// `YYYY-MM-DD` of [moment] in the device's time zone.
String quizLocalDate(DateTime moment) {
  final local = moment.toLocal();
  String two(int value) => value.toString().padLeft(2, '0');
  return '${local.year.toString().padLeft(4, '0')}-${two(local.month)}-'
      '${two(local.day)}';
}

/// Keeps quiz results in `app_state` under `quiz.attempts.<slug>`.
class QuizStore {
  QuizStore(this._database, {DateTime Function()? clock, String Function()? id})
    : _clock = clock ?? DateTime.now,
      _id = id ?? const Uuid().v4;

  final LocalDatabase _database;
  final DateTime Function() _clock;
  final String Function() _id;

  // Writes are read-modify-write; a queue keeps them in order.
  Future<void> _queue = Future<void>.value();

  static String stateKey(String quiz) => 'quiz.attempts.$quiz';

  Future<QuizResults> read(String quiz) async =>
      _current(quiz, await _database.captureAccount());

  /// A value that is not JSON reads as empty too.
  Future<QuizResults> _current(String quiz, AccountScopeSnapshot scope) async {
    try {
      return QuizResults.fromJson(
        quiz,
        await _database.readState(stateKey(quiz), accountScope: scope),
      );
    } on FormatException {
      return QuizResults(quiz: quiz);
    }
  }

  /// Saves a finished attempt. [questions] are the keys of the current
  /// release: mistakes of questions gone from it are dropped.
  Future<QuizResults> record({
    required String quiz,
    required String release,
    required QuizMode mode,
    required DateTime startedAt,
    required List<QuizAnswer> answers,
    required Iterable<String> questions,
  }) => _enqueue(() async {
    final scope = await _database.captureAccount();
    final current = await _current(quiz, scope);
    final finished = _clock();
    final finishedAt = tajweedProgressTime(finished);
    final score = QuizScore(
      correct: answers.where((answer) => answer.correct).length,
      total: answers.length,
      release: release,
      finishedAt: finishedAt,
    );
    final mistakes = current.mistakesAmong(questions);
    for (final answer in answers) {
      mistakes.remove(answer.question);
      if (!answer.correct) mistakes.add(answer.question);
    }
    final best = current.best;
    final attempts = [
      ...current.attempts,
      QuizAttempt(
        id: _id(),
        release: release,
        mode: mode,
        localDate: quizLocalDate(finished),
        startedAt: tajweedProgressTime(startedAt),
        finishedAt: finishedAt,
        answers: answers,
      ),
    ];
    final next = QuizResults(
      quiz: quiz,
      best: mode == QuizMode.all && (best == null || !best.betterThan(score))
          ? score
          : best,
      last: score,
      mistakes: mistakes,
      attempts: attempts.length > QuizResults.maxAttempts
          ? attempts.sublist(attempts.length - QuizResults.maxAttempts)
          : attempts,
    );
    await _database.writeState(
      stateKey(quiz),
      next.toJson(),
      accountScope: scope,
    );
    return next;
  });

  /// Drops mistakes of questions gone from the current release.
  Future<QuizResults> prune(String quiz, Iterable<String> questions) =>
      _enqueue(() async {
        final scope = await _database.captureAccount();
        final current = await _current(quiz, scope);
        final kept = current.mistakesAmong(questions);
        if (kept.length == current.mistakes.length) return current;
        final next = QuizResults(
          quiz: quiz,
          best: current.best,
          last: current.last,
          mistakes: kept,
          attempts: current.attempts,
        );
        await _database.writeState(
          stateKey(quiz),
          next.toJson(),
          accountScope: scope,
        );
        return next;
      });

  Future<T> _enqueue<T>(Future<T> Function() write) {
    final result = _queue.then((_) => write());
    _queue = result.then<void>((_) {}, onError: (Object _) {});
    return result;
  }
}
