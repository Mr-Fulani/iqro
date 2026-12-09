import 'dart:math' as math;

import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:iqro_mobile/core/storage/local_database.dart';
import 'package:iqro_mobile/features/courses/course_models.dart';
import 'package:iqro_mobile/features/quiz/quiz_models.dart';
import 'package:iqro_mobile/features/quiz/quiz_repository.dart';
import 'package:iqro_mobile/features/quiz/quiz_session.dart';
import 'package:iqro_mobile/features/quiz/quiz_store.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'course_test_data.dart';
import 'quiz_test_data.dart';

const _q1 = '0193a1b2-0000-7000-8000-000000000001';
const _q2 = '0193a1b2-0000-7000-8000-000000000002';
const _q3 = '0193a1b2-0000-7000-8000-000000000003';

void main() {
  group('models', () {
    test('the shared list example parses', () {
      final quizzes = parseQuizList(quizListJson());
      expect(quizzes.map((quiz) => quiz.slug), ['ramadan-1', 'adab-chteniya']);
      final first = quizzes.first;
      expect(first.version, '1');
      expect(first.questionCount, 3);
      expect(first.minutes, 2);
      expect(first.course?.slug, 'ramadan');
      expect(first.course?.title, 'Рамадан');
      expect(quizzes.last.course, isNull);
      final catalog = QuizCatalog(quizzes: quizzes);
      expect(catalog.ofCourse('ramadan').map((quiz) => quiz.slug), [
        'ramadan-1',
      ]);
    });

    test('the shared document example parses; unknown fields are ignored', () {
      final json = quizDocumentJson()..['added_later'] = {'x': 1};
      (json['questions']! as List).first['hint'] = 'new';
      final document = QuizDocument.fromJson(json);
      expect(document.quiz.slug, 'ramadan-1');
      expect(document.quiz.course?.slug, 'ramadan');
      expect(document.questions, hasLength(3));
      final first = document.questions.first;
      expect(first.kind, QuizQuestionKind.single);
      expect(first.keepOrder, isFalse);
      expect(first.direction, TextDirection.ltr);
      expect(first.options, hasLength(3));
      expect(first.correct, '0193a1b2-0000-7000-8000-0000000000a1');
      expect(first.explanation.single, isA<NoteParagraph>());
      expect(first.source, contains('№ 1755'));
      expect(first.lesson?.slug, 'smysl-posta');
      final second = document.questions[1];
      expect(second.kind, QuizQuestionKind.trueFalse);
      expect(second.keepOrder, isTrue);
      expect(second.options.map((option) => option.key), ['true', 'false']);
      expect(document.questions.last.lesson, isNull);
      expect(document.questions.last.explanation, isEmpty);
    });

    test('a newer schema asks for an update; a broken one fails', () {
      expect(
        () => QuizDocument.fromJson(quizDocumentJson()..['schema_version'] = 2),
        throwsA(isA<QuizNeedsUpdate>()),
      );
      final wrongCorrect = quizDocumentJson();
      (wrongCorrect['questions']! as List).first['correct'] = 'nope';
      expect(() => QuizDocument.fromJson(wrongCorrect), throwsFormatException);
      final unknownKind = quizDocumentJson();
      (unknownKind['questions']! as List).first['kind'] = 'multi';
      expect(() => QuizDocument.fromJson(unknownKind), throwsFormatException);
    });
  });

  group('chapters', () {
    test('the shared course example has two chapters', () {
      final document = CourseDocument.fromJson(courseDocumentJson());
      expect(document.chapters, hasLength(2));
      expect(document.chapters.first.number, 1);
      expect(document.chapters.first.title, 'Смысл и намерение');
      expect(document.chapters.first.lessons.map((lesson) => lesson.slug), [
        'smysl-posta',
        'namerenie',
      ]);
      expect(document.chapters.last.number, 2);
      expect(document.chapters.last.lessons.single.slug, 'taraviikh');
    });

    test('missing, empty or not matching the lessons: no chapters', () {
      expect(
        CourseDocument.fromJson(
          courseDocumentJson()..remove('chapters'),
        ).chapters,
        isEmpty,
      );
      expect(
        CourseDocument.fromJson(
          courseDocumentJson()..['chapters'] = [],
        ).chapters,
        isEmpty,
      );
      final missing = courseDocumentJson()
        ..['chapters'] = [
          {
            'title': 'A',
            'lessons': ['smysl-posta', 'namerenie'],
          },
        ];
      expect(CourseDocument.fromJson(missing).chapters, isEmpty);
      final reordered = courseDocumentJson()
        ..['chapters'] = [
          {
            'title': 'A',
            'lessons': ['namerenie', 'smysl-posta', 'taraviikh'],
          },
        ];
      expect(CourseDocument.fromJson(reordered).chapters, isEmpty);
    });
  });

  group('session', () {
    final document = QuizDocument.fromJson(quizDocumentJson());

    test('shuffles only what may be shuffled and checks answers', () {
      var shuffled = false;
      for (var seed = 0; seed < 20; seed++) {
        final session = QuizSession.start(document, random: math.Random(seed));
        expect(session.total, 3);
        final keys = [
          for (final asked in session.questions)
            asked.options.map((option) => option.key).toList(),
        ];
        // keep_order: true and true_false stay as the author wrote them.
        expect(keys[1], ['true', 'false']);
        expect(
          keys[2],
          document.questions[2].options.map((o) => o.key).toList(),
        );
        expect(
          keys[0].toSet(),
          document.questions[0].options.map((o) => o.key).toSet(),
        );
        if (keys[0].join() !=
            document.questions[0].options.map((o) => o.key).join()) {
          shuffled = true;
        }
      }
      expect(shuffled, isTrue);
    });

    test('one tap locks the answer; the result counts them', () {
      final session = QuizSession.start(document, random: math.Random(1));
      session.next(); // nothing answered: stays
      expect(session.index, 0);
      final first = session.answer('0193a1b2-0000-7000-8000-0000000000a2');
      expect(first.correct, isFalse);
      // A second tap changes nothing.
      expect(
        session.answer('0193a1b2-0000-7000-8000-0000000000a1').correct,
        isFalse,
      );
      session.next();
      expect(session.answer('false').correct, isTrue);
      session.next();
      expect(session.isLast, isTrue);
      session.answer('0193a1b2-0000-7000-8000-0000000000c3');
      expect(session.finished, isFalse);
      session.next();
      expect(session.finished, isTrue);
      expect(session.correctCount, 2);
      expect(session.wrongQuestions.map((q) => q.key), [_q1]);
      expect(session.answers.map((a) => a.question), [_q1, _q2, _q3]);
    });

    test('mistakes mode asks only the mistakes still in the quiz', () {
      final session = QuizSession.start(
        document,
        mode: QuizMode.mistakes,
        mistakes: [_q3, 'gone-question', _q1],
      );
      expect(session.questions.map((asked) => asked.question.key), [_q1, _q3]);
    });
  });

  group('store', () {
    late Database sql;
    late LocalDatabase database;
    var tick = 0;
    QuizStore store() => QuizStore(
      database,
      clock: () => DateTime.utc(2027, 1, 15, 18, 4, 10 + tick++, 0, 123),
      id: () => '6f1c1f62-8a35-4d6b-9e4c-2b0a8e6f3a1${tick % 10}',
    );

    setUp(() async {
      (sql, database) = await openCourseTestDatabase();
      tick = 0;
    });
    tearDown(() => sql.close());

    List<QuizAnswer> answers(Map<String, bool> marks) => [
      for (final MapEntry(:key, :value) in marks.entries)
        (question: key, option: value ? 'right' : 'wrong', correct: value),
    ];

    test('the exact format of quiz.md, best and mistakes', () async {
      final quizzes = store();
      await quizzes.record(
        quiz: 'ramadan-1',
        release: '1',
        mode: QuizMode.all,
        startedAt: DateTime.utc(2027, 1, 15, 18, 3, 20),
        answers: answers({_q1: true, _q2: false, _q3: true}),
        questions: [_q1, _q2, _q3],
      );
      final results = await quizzes.record(
        quiz: 'ramadan-1',
        release: '1',
        mode: QuizMode.mistakes,
        startedAt: DateTime.utc(2027, 1, 15, 18, 5, 40),
        answers: answers({_q2: true}),
        questions: [_q1, _q2, _q3],
      );
      expect(results.mistakes, isEmpty);
      final stored = (await database.readState('quiz.attempts.ramadan-1'))!;
      expect(stored.keys, [
        'schema',
        'quiz',
        'best',
        'last',
        'mistakes',
        'attempts',
      ]);
      expect(stored['schema'], 1);
      expect(stored['quiz'], 'ramadan-1');
      // «Best» is of a full attempt; «last» of any.
      expect(stored['best'], {
        'correct': 2,
        'total': 3,
        'release': '1',
        'finished_at': '2027-01-15T18:04:10.000Z',
      });
      expect(stored['last'], {
        'correct': 1,
        'total': 1,
        'release': '1',
        'finished_at': '2027-01-15T18:04:11.000Z',
      });
      final attempts = stored['attempts']! as List;
      expect(attempts, hasLength(2));
      final first = attempts.first as Map;
      expect(first.keys, [
        'id',
        'release',
        'mode',
        'local_date',
        'started_at',
        'finished_at',
        'answers',
      ]);
      expect(first['mode'], 'all');
      expect(first['started_at'], '2027-01-15T18:03:20.000Z');
      expect(first['local_date'], matches(RegExp(r'^\d{4}-\d{2}-\d{2}$')));
      expect((first['answers']! as List).first, {
        'question': _q1,
        'option': 'right',
        'correct': true,
      });
      expect((attempts.last as Map)['mode'], 'mistakes');
    });

    test(
      'a wrong answer keeps or adds a mistake; ties keep the later best',
      () async {
        final quizzes = store();
        var results = await quizzes.record(
          quiz: 'q',
          release: '1',
          mode: QuizMode.all,
          startedAt: DateTime.utc(2027),
          answers: answers({_q1: false, _q2: false, _q3: true}),
          questions: [_q1, _q2, _q3],
        );
        expect(results.mistakes, [_q1, _q2]);
        results = await quizzes.record(
          quiz: 'q',
          release: '1',
          mode: QuizMode.mistakes,
          startedAt: DateTime.utc(2027),
          answers: answers({_q1: true, _q2: false}),
          questions: [_q1, _q2, _q3],
        );
        expect(results.mistakes, [_q2]);
        expect(results.best?.correct, 1);
        final before = results.best!.finishedAt;
        results = await quizzes.record(
          quiz: 'q',
          release: '2',
          mode: QuizMode.all,
          startedAt: DateTime.utc(2027),
          answers: answers({_q1: true, _q2: false, _q3: false}),
          // Release 2 dropped _q3; it is answered here all the same.
          questions: [_q1, _q2],
        );
        expect(results.best?.release, '2');
        expect(results.best?.finishedAt, isNot(before));
        expect(results.mistakes, [_q2, _q3]);
        // A worse full attempt does not replace the best.
        results = await quizzes.record(
          quiz: 'q',
          release: '2',
          mode: QuizMode.all,
          startedAt: DateTime.utc(2027),
          answers: answers({_q1: false, _q2: false, _q3: false}),
          questions: [_q1, _q2, _q3],
        );
        expect(results.best?.correct, 1);
        expect(results.last?.correct, 0);
      },
    );

    test('keeps the last 20 attempts', () async {
      final quizzes = store();
      for (var i = 0; i < 23; i++) {
        await quizzes.record(
          quiz: 'q',
          release: '$i',
          mode: QuizMode.all,
          startedAt: DateTime.utc(2027),
          answers: answers({_q1: true}),
          questions: [_q1],
        );
      }
      final results = await quizzes.read('q');
      expect(results.attempts, hasLength(20));
      expect(results.attempts.first.release, '3');
      expect(results.attempts.last.release, '22');
    });

    test('a damaged value reads as empty', () async {
      final quizzes = store();
      for (final value in <Map<String, Object?>>[
        {'schema': 2, 'quiz': 'q', 'mistakes': [], 'attempts': []},
        {'schema': 1, 'quiz': 'other', 'mistakes': [], 'attempts': []},
        {'schema': 1, 'quiz': 'q', 'mistakes': 'x', 'attempts': []},
        {
          'schema': 1,
          'quiz': 'q',
          'best': {'correct': 'two'},
          'mistakes': [],
          'attempts': [],
        },
        {
          'schema': 1,
          'quiz': 'q',
          'mistakes': [],
          'attempts': [
            {'id': 'x'},
          ],
        },
      ]) {
        await database.writeState('quiz.attempts.q', value);
        final results = await quizzes.read('q');
        expect(results.best, isNull);
        expect(results.mistakes, isEmpty);
        expect(results.attempts, isEmpty);
      }
      // Recording over a damaged value starts afresh.
      final results = await quizzes.record(
        quiz: 'q',
        release: '1',
        mode: QuizMode.all,
        startedAt: DateTime.utc(2027),
        answers: answers({_q1: false}),
        questions: [_q1],
      );
      expect(results.attempts, hasLength(1));
      expect(results.mistakes, [_q1]);
    });

    test('ids are UUID v4 by default', () async {
      final results = await QuizStore(database).record(
        quiz: 'q',
        release: '1',
        mode: QuizMode.all,
        startedAt: DateTime.now(),
        answers: answers({_q1: true}),
        questions: [_q1],
      );
      expect(
        results.attempts.single.id,
        matches(
          RegExp(
            r'^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$',
          ),
        ),
      );
    });

    test('pruning drops mistakes gone from the release', () async {
      final quizzes = store();
      await quizzes.record(
        quiz: 'q',
        release: '1',
        mode: QuizMode.all,
        startedAt: DateTime.utc(2027),
        answers: answers({_q1: false, _q2: false}),
        questions: [_q1, _q2],
      );
      final results = await quizzes.prune('q', [_q2, _q3]);
      expect(results.mistakes, [_q2]);
      expect((await quizzes.read('q')).mistakes, [_q2]);
    });
  });

  group('repository', () {
    late Database sql;
    late LocalDatabase database;

    setUp(() async => (sql, database) = await openCourseTestDatabase());
    tearDown(() => sql.close());

    test(
      'online it saves the list and every document; offline it reads them',
      () async {
        final remote = FakeQuizGateway();
        final repository = QuizRepository(remote: remote, database: database);
        final online = await repository.catalog('ru');
        expect(online.offline, isFalse);
        expect(online.quizzes, hasLength(2));
        expect(
          remote.documentRequests,
          unorderedEquals(['ramadan-1.ru', 'adab-chteniya.ru']),
        );
        expect(await database.readCache('quizzes.list.ru'), isNotNull);
        expect(
          await database.readCache('quizzes.document.ramadan-1.ru.1'),
          isNotNull,
        );
        expect(
          await database.readCache('quizzes.document.adab-chteniya.ru.2'),
          isNotNull,
        );
        // Saved documents are not asked for again.
        final document = await repository.document(online.quizzes.first, 'ru');
        expect(document.questions, hasLength(3));
        expect(remote.documentRequests, hasLength(2));

        remote.list = offlineError;
        final offline = await repository.catalog('ru');
        expect(offline.offline, isTrue);
        expect(offline.quizzes.map((quiz) => quiz.slug), [
          'ramadan-1',
          'adab-chteniya',
        ]);
      },
    );

    test('a quiz gone from the online list is hidden', () async {
      final remote = FakeQuizGateway();
      final repository = QuizRepository(remote: remote, database: database);
      await repository.catalog('ru');
      final list = quizListJson();
      (list['quizzes']! as List).removeAt(0);
      remote.list = list;
      final catalog = await repository.catalog('ru');
      expect(catalog.quiz('ramadan-1'), isNull);
    });

    test('offline only quizzes whose document is kept are listed', () async {
      final remote = FakeQuizGateway(
        documents: {'ramadan-1': quizDocumentJson()},
      );
      final repository = QuizRepository(remote: remote, database: database);
      final online = await repository.catalog('ru');
      expect(online.quizzes, hasLength(2));
      remote.list = offlineError;
      final offline = await repository.catalog('ru');
      expect(offline.quizzes.map((quiz) => quiz.slug), ['ramadan-1']);
    });

    test('a server without the section has no quizzes', () async {
      final repository = QuizRepository(
        remote: FakeQuizGateway(list: notFoundError),
        database: database,
      );
      final catalog = await repository.catalog('ru');
      expect(catalog.quizzes, isEmpty);
      expect(catalog.offline, isFalse);
    });
  });
}
