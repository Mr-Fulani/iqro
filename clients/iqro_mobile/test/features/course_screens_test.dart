import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:iqro_mobile/app/providers.dart';
import 'package:iqro_mobile/core/auth/auth_session.dart';
import 'package:iqro_mobile/core/config/app_config.dart';
import 'package:iqro_mobile/core/storage/local_database.dart';
import 'package:iqro_mobile/core/storage/preferences_store.dart';
import 'package:iqro_mobile/core/theme/iqro_theme.dart';
import 'package:iqro_mobile/features/courses/account_progress_sync.dart';
import 'package:iqro_mobile/features/courses/course_catalog_screen.dart';
import 'package:iqro_mobile/features/courses/course_home_screen.dart';
import 'package:iqro_mobile/features/courses/course_lesson_screen.dart';
import 'package:iqro_mobile/features/courses/course_widgets.dart';
import 'package:iqro_mobile/features/dua/dua_thematic_icon.dart';
import 'package:iqro_mobile/core/network/api_exception.dart';
import 'package:iqro_mobile/features/more/more_screen.dart';
import 'package:iqro_mobile/features/quiz/quiz_providers.dart';
import 'package:iqro_mobile/l10n/generated/app_localizations.dart';
import 'package:share_plus/share_plus.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'course_test_data.dart';
import 'quiz_test_data.dart';
import 'lesson_media_test_data.dart';

void main() {
  testWidgets('«More» opens the courses, which hold prayer and tajweed', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    final router = GoRouter(
      routes: <RouteBase>[
        GoRoute(
          path: '/',
          builder: (_, _) => const Scaffold(
            body: SingleChildScrollView(child: MoreToolsGrid()),
          ),
        ),
        GoRoute(
          path: '/courses',
          builder: (_, _) => const Scaffold(body: Text('courses-opened')),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      MaterialApp.router(
        routerConfig: router,
        locale: const Locale('ru'),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        theme: IqroTheme.light(),
      ),
    );
    // Both courses open from the catalog, not from tiles of their own.
    expect(find.text('Обучение намазу'), findsNothing);
    expect(find.text('Таджвид'), findsNothing);
    final tile = find.byKey(const ValueKey('more-courses'));
    expect(
      tester.getSemantics(tile),
      isSemantics(hint: 'Темы с конспектами', hasTapAction: true),
    );
    await tester.tap(tile);
    await tester.pumpAndSettle();
    expect(find.text('courses-opened'), findsOneWidget);
    semantics.dispose();
  });

  testWidgets('without the section on the server: prayer, tajweed, a note', (
    tester,
  ) async {
    final harness = await _pump(
      tester,
      remote: FakeCourseGateway(list: notFoundError),
    );
    expect(find.byKey(const ValueKey('courses-empty')), findsOneWidget);
    expect(find.text('Новые курсы появятся здесь.'), findsOneWidget);
    expect(find.byKey(const ValueKey('courses-error')), findsNothing);
    expect(find.byKey(const ValueKey('courses-offline')), findsNothing);
    expect(find.byKey(const ValueKey('courses-resume')), findsNothing);
    final salah = tester.getRect(find.byKey(const ValueKey('courses-salah')));
    final tajweed = tester.getRect(
      find.byKey(const ValueKey('courses-tajweed')),
    );
    final empty = tester.getRect(find.byKey(const ValueKey('courses-empty')));
    expect(salah.top, lessThan(tajweed.top));
    expect(tajweed.top, lessThan(empty.top));
    await tester.tap(find.byKey(const ValueKey('courses-tajweed')));
    await _settle(tester);
    expect(find.text('tajweed-opened'), findsOneWidget);
    harness.dispose();
  });

  testWidgets('prayer with a cover is a large card; tajweed keeps its icon', (
    tester,
  ) async {
    final harness = await _pump(tester);
    final salah = find.byKey(const ValueKey('courses-salah'));
    final cover = tester.widget<CourseCoverImage>(
      find.descendant(of: salah, matching: find.byType(CourseCoverImage)),
    );
    expect(
      cover.cover!.cardUrl,
      'https://media.iqro.forum/courses/covers/fedcba9876543210fedc-640.webp',
    );
    expect(cover.small, isTrue);
    // As wide as the thematic course's card, the picture in 16:9.
    final picture = tester.getRect(
      find.descendant(of: salah, matching: find.byType(AspectRatio)),
    );
    expect(picture.width / picture.height, closeTo(16 / 9, .01));
    expect(
      tester.getRect(salah).width,
      tester.getRect(find.byKey(const ValueKey('course-ramadan'))).width,
    );
    expect(
      find.descendant(of: salah, matching: find.byType(DuaThematicIcon)),
      findsNothing,
    );
    expect(
      find.descendant(of: salah, matching: find.text('Обучение намазу')),
      findsOneWidget,
    );

    final tajweed = find.byKey(const ValueKey('courses-tajweed'));
    expect(
      find.descendant(of: tajweed, matching: find.byType(CourseCoverImage)),
      findsNothing,
    );
    expect(
      find.descendant(of: tajweed, matching: find.byType(DuaThematicIcon)),
      findsOneWidget,
    );

    await tester.tap(salah);
    await _settle(tester);
    expect(find.text('salah-opened'), findsOneWidget);
    harness.dispose();
  });

  testWidgets('without covers both cards keep their icons', (tester) async {
    final harness = await _pump(
      tester,
      remote: FakeCourseGateway(list: courseListJson()..remove('built_in')),
    );
    expect(find.byType(DuaThematicIcon), findsNWidgets(2));
    // Only the thematic course has a cover.
    expect(find.byType(CourseCoverImage), findsOneWidget);
    harness.dispose();
  });

  testWidgets('the names are a card that opens their section', (tester) async {
    final list = courseListJson();
    (list['built_in']! as Map)['names'] = <String, Object?>{
      'cover': null,
      'lesson_count': 4,
    };
    final harness = await _pump(tester, remote: FakeCourseGateway(list: list));
    final names = find.byKey(const ValueKey('courses-names'));
    expect(
      find.descendant(of: names, matching: find.text('Имена Аллаха')),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: names,
        matching: find.text('Имён: 4 · значение, толкование и аят'),
      ),
      findsOneWidget,
    );
    // No cover is uploaded: the icon, like a built-in course without one.
    expect(
      find.descendant(of: names, matching: find.byType(DuaThematicIcon)),
      findsOneWidget,
    );
    // After prayer and tajweed, before the courses of the API.
    final top = tester.getRect(names).top;
    expect(
      tester.getRect(find.byKey(const ValueKey('courses-tajweed'))).top,
      lessThan(top),
    );
    expect(
      top,
      lessThan(
        tester.getRect(find.byKey(const ValueKey('course-ramadan'))).top,
      ),
    );
    // Nothing is seen or learned on this device yet; a signed-in reader's
    // marks are asked from the account.
    expect(find.byKey(const ValueKey('course-status-names')), findsNothing);
    expect(_synced, contains('names:asma-al-husna'));

    await tester.ensureVisible(names);
    await tester.tap(names);
    await _settle(tester);
    expect(find.text('names-opened'), findsOneWidget);
    harness.dispose();
  });

  testWidgets('the names card counts the names marked learned', (tester) async {
    final list = courseListJson();
    (list['built_in']! as Map)['names'] = <String, Object?>{
      'cover': (list['built_in']! as Map)['salah']['cover'],
      'lesson_count': 4,
    };
    final harness = await _pump(tester, remote: FakeCourseGateway(list: list));
    final container = ProviderScope.containerOf(
      tester.element(find.byType(CourseCatalogScreen)),
    );
    await tester.runAsync(() async {
      final store = container.read(namesProgressStoreProvider);
      // One name is learned, one only seen on the wheel.
      await store.markDone(
        course: 'asma-al-husna',
        lesson: 'ar-rahman',
        contentVersion: 'v1',
      );
      await store.recordOpen(
        course: 'asma-al-husna',
        lesson: 'ar-rahim',
        contentVersion: 'v1',
      );
    });
    container.invalidate(namesProgressProvider('asma-al-husna'));
    await _settle(tester);

    final names = find.byKey(const ValueKey('courses-names'));
    // With a cover the card is as large as a thematic course's.
    expect(
      find.descendant(of: names, matching: find.byType(CourseCoverImage)),
      findsOneWidget,
    );
    expect(
      tester
          .widget<CourseStatusChip>(
            find.byKey(const ValueKey('course-status-names')),
          )
          .label,
      'Выучено 1 из 4',
    );
    expect(
      tester
          .widget<LinearProgressIndicator>(
            find.descendant(
              of: names,
              matching: find.byType(LinearProgressIndicator),
            ),
          )
          .value,
      .25,
    );
    harness.dispose();
  });

  testWidgets('the API courses come after prayer and tajweed', (tester) async {
    final harness = await _pump(tester);
    final tajweed = tester.getRect(
      find.byKey(const ValueKey('courses-tajweed')),
    );
    final ramadan = tester.getRect(
      find.byKey(const ValueKey('course-ramadan')),
    );
    expect(tajweed.top, lessThan(ramadan.top));
    expect(find.text('Рамадан'), findsOneWidget);
    expect(find.text('3 темы · 30 мин'), findsOneWidget);
    expect(find.byKey(const ValueKey('course-status-ramadan')), findsNothing);
    harness.dispose();
  });

  testWidgets('offline without saved courses: a banner and a note', (
    tester,
  ) async {
    final harness = await _pump(
      tester,
      remote: FakeCourseGateway(list: offlineError),
    );
    expect(find.byKey(const ValueKey('courses-offline')), findsOneWidget);
    expect(
      find.text('Нет интернета — показаны сохранённые курсы'),
      findsOneWidget,
    );
    expect(find.textContaining('Сохранённых курсов пока нет'), findsOneWidget);
    expect(find.byKey(const ValueKey('courses-salah')), findsOneWidget);
    harness.dispose();
  });

  testWidgets('a course is studied lesson by lesson and continues', (
    tester,
  ) async {
    final harness = await _pump(tester);
    await tester.tap(find.byKey(const ValueKey('course-ramadan')));
    await _settle(tester);
    expect(find.byType(CourseHomeScreen), findsOneWidget);
    expect(find.text('Пройдено тем: 0 из 3'), findsOneWidget);
    // Opening the course asks the account for its progress.
    expect(_synced, ['courses:ramadan']);
    expect(find.text('[автор и источники — после проверки]'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('course-continue')));
    await _settle(tester);

    expect(find.byType(CourseLessonScreen), findsOneWidget);
    expect(find.text('Смысл поста'), findsOneWidget);
    expect(find.text('Рамадан · тема 1 из 3'), findsOneWidget);
    expect(find.text('Конспект'), findsOneWidget);
    // The opened lesson is sent too.
    expect(_synced, hasLength(2));
    // Sources are folded until asked for.
    expect(find.text('[источник 1 — после проверки]'), findsNothing);
    await tester.ensureVisible(
      find.byKey(const ValueKey('course-lesson-sources')),
    );
    await tester.tap(find.text('Источники'));
    await _settle(tester);
    expect(find.text('[источник 1 — после проверки]'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('course-lesson-done')));
    await _settle(tester);
    expect(find.text('Тема пройдена'), findsOneWidget);
    expect(_synced, List.filled(3, 'courses:ramadan'));
    final stored = await tester.runAsync(
      () => harness.database.readState('courses.progress.ramadan'),
    );
    final entry = (stored!['lessons']! as Map)['smysl-posta']! as Map;
    expect(entry['status'], 'completed');
    expect(entry['step_slug'], '');
    expect(entry['content_version'], '1');

    await tester.tap(find.byKey(const ValueKey('course-lesson-next')));
    await _settle(tester);
    expect(find.text('Намерение (ният)'), findsOneWidget);
    expect(find.byKey(const ValueKey('course-lesson-done')), findsOneWidget);

    // Back to the catalog: «Continue» opens the first lesson not studied.
    harness.router.go('/courses');
    await _settle(tester);
    expect(find.byKey(const ValueKey('courses-resume')), findsOneWidget);
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('courses-resume')),
        matching: find.text('Намерение (ният)'),
      ),
      findsOneWidget,
    );
    expect(find.text('Тема 2 из 3'), findsOneWidget);
    expect(find.text('Пройдено тем: 1 из 3'), findsOneWidget);
    expect(find.text('Начат · 1/3'), findsOneWidget);
    await tester.tap(
      find.descendant(
        of: find.byKey(const ValueKey('courses-resume')),
        matching: find.byType(FilledButton),
      ),
    );
    await _settle(tester);
    expect(find.text('Рамадан · тема 2 из 3'), findsOneWidget);
    harness.dispose();
  });

  testWidgets('topics are grouped by chapter with continuous numbers', (
    tester,
  ) async {
    final harness = await _pump(tester, location: '/courses/ramadan');
    final first = tester.getRect(
      find.byKey(const ValueKey('course-chapter-1')),
    );
    final second = tester.getRect(
      find.byKey(const ValueKey('course-chapter-2')),
    );
    expect(find.text('Глава 1 · Смысл и намерение'), findsOneWidget);
    expect(find.text('Глава 2 · Ночи Рамадана'), findsOneWidget);
    Rect lesson(String slug) =>
        tester.getRect(find.byKey(ValueKey('course-lesson-$slug')));
    expect(first.top, lessThan(lesson('smysl-posta').top));
    expect(lesson('namerenie').top, lessThan(second.top));
    expect(second.top, lessThan(lesson('taraviikh').top));
    // Numbers go on across chapters.
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('course-lesson-taraviikh')),
        matching: find.text('3'),
      ),
      findsOneWidget,
    );
    harness.dispose();
  });

  testWidgets('a course without chapters lists its topics as before', (
    tester,
  ) async {
    final harness = await _pump(
      tester,
      location: '/courses/ramadan',
      remote: FakeCourseGateway(
        documents: {'1': courseDocumentJson()..remove('chapters')},
      ),
    );
    expect(find.byKey(const ValueKey('course-chapter-1')), findsNothing);
    expect(find.textContaining('Глава'), findsNothing);
    expect(
      find.byKey(const ValueKey('course-lesson-taraviikh')),
      findsOneWidget,
    );
    harness.dispose();
  });

  testWidgets('«Проверить себя» lists the course quizzes on its page and '
      'after the last topic', (tester) async {
    var harness = await _pump(
      tester,
      location: '/courses/ramadan',
      quizzes: FakeQuizGateway(),
    );
    final card = find.byKey(const ValueKey('course-quizzes-ramadan'));
    expect(card, findsOneWidget);
    expect(
      find.descendant(of: card, matching: find.text('Проверить себя')),
      findsOneWidget,
    );
    // Only the quiz of this course; the one without a course is elsewhere.
    expect(find.byKey(const ValueKey('course-quiz-ramadan-1')), findsOneWidget);
    expect(
      find.byKey(const ValueKey('course-quiz-adab-chteniya')),
      findsNothing,
    );
    expect(find.text('3 вопроса'), findsOneWidget);
    await tester.ensureVisible(
      find.byKey(const ValueKey('course-quiz-ramadan-1')),
    );
    await tester.tap(find.byKey(const ValueKey('course-quiz-ramadan-1')));
    await _settle(tester);
    expect(find.text('quiz ramadan-1'), findsOneWidget);
    harness.dispose();

    harness = await _pump(
      tester,
      location: '/courses/ramadan/taraviikh',
      quizzes: FakeQuizGateway(),
    );
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('course-lesson-quizzes')),
        matching: find.byKey(const ValueKey('course-quiz-ramadan-1')),
      ),
      findsOneWidget,
    );
    harness.dispose();
    harness = await _pump(
      tester,
      location: '/courses/ramadan/namerenie',
      quizzes: FakeQuizGateway(),
    );
    expect(find.byKey(const ValueKey('course-lesson-quizzes')), findsNothing);
    harness.dispose();
  });

  testWidgets('the mark can be taken back; the last lesson leads to all', (
    tester,
  ) async {
    final harness = await _pump(tester, location: '/courses/ramadan/taraviikh');
    expect(find.text('Рамадан · тема 3 из 3'), findsOneWidget);
    // Without sources the section is not shown.
    expect(find.byKey(const ValueKey('course-lesson-sources')), findsNothing);
    await tester.tap(find.byKey(const ValueKey('course-lesson-done')));
    await _settle(tester);
    expect(find.text('Все темы'), findsOneWidget);
    final sent = _synced.length;
    await tester.tap(find.byKey(const ValueKey('course-lesson-unmark')));
    await _settle(tester);
    expect(find.byKey(const ValueKey('course-lesson-done')), findsOneWidget);
    // The mark taken back goes to the account as well.
    expect(_synced, hasLength(sent + 1));
    final stored = await tester.runAsync(
      () => harness.database.readState('courses.progress.ramadan'),
    );
    expect(stored!['lessons'], {
      'taraviikh': containsPair('status', 'in_progress'),
    });
    harness.dispose();
  });

  testWidgets('a lesson is shared as a link to its page on the site', (
    tester,
  ) async {
    var harness = await _pump(tester, location: '/courses/ramadan/namerenie');
    await tester.tap(find.byKey(const ValueKey('course-share')));
    await _settle(tester);
    expect(
      harness.shares.single.text,
      'Рамадан · Намерение (ният)\nhttps://iqro.forum/ru/courses/ramadan/namerenie',
    );
    expect(harness.shares.single.subject, 'Рамадан · Намерение (ният)');
    harness.dispose();
    harness = await _pump(tester, location: '/courses/ramadan');
    await tester.tap(find.byKey(const ValueKey('course-share')));
    await _settle(tester);
    expect(
      harness.shares.single.text,
      'Рамадан\nhttps://iqro.forum/ru/courses/ramadan',
    );
    harness.dispose();
  });

  testWidgets('one vote per lesson; counters go out when it is closed', (
    tester,
  ) async {
    final harness = await _pump(tester, location: '/courses/ramadan/namerenie');
    expect(find.text('Тема была полезной?'), findsOneWidget);
    await tester.ensureVisible(
      find.byKey(const ValueKey('course-lesson-helpful')),
    );
    await tester.tap(find.byKey(const ValueKey('course-lesson-helpful')));
    await _settle(tester);
    expect(find.text('Спасибо за отзыв'), findsOneWidget);
    expect(
      find.byKey(const ValueKey('course-lesson-not-helpful')),
      findsNothing,
    );
    final stored = await tester.runAsync(
      () => harness.database.readState('courses.vote.ramadan'),
    );
    expect(stored, {'namerenie': 'helpful'});
    // Nothing is sent while the lesson is open (the minute has not passed).
    expect(harness.feedback.events, isEmpty);

    await tester.tap(find.byKey(const ValueKey('course-lesson-done')));
    await _settle(tester);
    harness.router.pop();
    await _settle(tester);
    expect(harness.feedback.platforms.toSet(), {'android'});
    expect(harness.feedback.events, [
      {'course': 'ramadan', 'lesson': 'namerenie', 'event': 'lesson_opened'},
      {'course': 'ramadan', 'lesson': 'namerenie', 'event': 'lesson_helpful'},
      {'course': 'ramadan', 'lesson': 'namerenie', 'event': 'lesson_completed'},
    ]);
    harness.dispose();
  });

  testWidgets('a report files a ticket that points at the lesson', (
    tester,
  ) async {
    final harness = await _pump(tester, location: '/courses/ramadan/namerenie');
    await tester.ensureVisible(
      find.byKey(const ValueKey('course-lesson-report')),
    );
    await tester.tap(find.byKey(const ValueKey('course-lesson-report')));
    await _settle(tester);
    expect(find.text('Ошибка в религиозном содержании'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('course-report-send')));
    await _settle(tester);
    expect(find.text('Опишите замечание'), findsOneWidget);
    expect(harness.reports.reports, isEmpty);

    await tester.enterText(
      find.byKey(const ValueKey('course-report-message')),
      'В цитате неверный аят',
    );
    await tester.enterText(
      find.byKey(const ValueKey('course-report-email')),
      'student@example.com',
    );
    await tester.tap(find.byKey(const ValueKey('course-report-send')));
    await _settle(tester);

    expect(find.text('Спасибо! Номер обращения FB-test'), findsOneWidget);
    final report = harness.reports.reports.single;
    expect(report['category'], 'religious_content');
    expect(report['subject'], 'Рамадан · 2. Намерение (ният)');
    expect(report['locale'], 'ru');
    expect(report['route'], '/courses/ramadan/namerenie');
    expect(report['contact_email'], 'student@example.com');
    // The lesson has slides: the report names the first, on screen.
    expect(report['context'], {
      'course_slug': 'ramadan',
      'lesson_slug': 'namerenie',
      'content_version': '1',
      'slide_number': 1,
    });
    harness.dispose();
  });

  testWidgets('a report names the slide on screen', (tester) async {
    final harness = await _pump(tester, location: '/courses/ramadan/namerenie');
    final next = find.byKey(const ValueKey('lesson-media-slide-next'));
    await tester.ensureVisible(next);
    await tester.tap(next);
    await _settle(tester);
    await tester.ensureVisible(
      find.byKey(const ValueKey('course-lesson-report')),
    );
    await tester.tap(find.byKey(const ValueKey('course-lesson-report')));
    await _settle(tester);
    await tester.enterText(
      find.byKey(const ValueKey('course-report-message')),
      'На слайде опечатка',
    );
    await tester.tap(find.byKey(const ValueKey('course-report-send')));
    await _settle(tester);
    expect(
      (harness.reports.reports.single['context']! as Map)['slide_number'],
      2,
    );
    harness.dispose();
  });

  testWidgets('the last lesson studied asks to rate the course', (
    tester,
  ) async {
    final harness = await _pump(tester, location: '/courses/ramadan/taraviikh');
    expect(find.byKey(const ValueKey('course-rating')), findsNothing);
    await tester.tap(find.byKey(const ValueKey('course-lesson-done')));
    await _settle(tester);
    expect(find.text('Насколько курс был полезен?'), findsOneWidget);
    final send = find.byKey(const ValueKey('course-rating-send'));
    await tester.ensureVisible(send);
    expect(tester.widget<FilledButton>(send).onPressed, isNull);
    final star = find.byKey(const ValueKey('course-rating-star-4'));
    expect(tester.getSize(star).height, greaterThanOrEqualTo(48));
    expect(tester.getSemantics(find.bySemanticsLabel('4 из 5')), isNotNull);
    await tester.tap(star);
    await tester.enterText(
      find.byKey(const ValueKey('course-rating-comment')),
      '  Спасибо, всё понятно  ',
    );
    await tester.pump();
    await tester.tap(send);
    await _settle(tester);

    expect(find.text('Спасибо! Ваша оценка: 4 из 5'), findsOneWidget);
    expect(harness.feedback.ratings.single.$1, 'ramadan');
    expect(harness.feedback.ratings.single.$2, {
      'stars': 4,
      'comment': 'Спасибо, всё понятно',
      'language': 'ru',
      'platform': 'android',
    });
    final stored = await tester.runAsync(
      () => harness.database.readState('courses.rating.ramadan'),
    );
    expect(stored, {
      'stars': 4,
      'comment': 'Спасибо, всё понятно',
      'updated_at': '2027-01-20T10:00:00Z',
    });

    // «Change» opens the form again with the saved rating.
    await tester.tap(find.byKey(const ValueKey('course-rating-change')));
    await _settle(tester);
    expect(find.text('Спасибо, всё понятно'), findsOneWidget);
    harness.dispose();
  });

  testWidgets('the course page asks for a rating after a lesson; 429 is said', (
    tester,
  ) async {
    final feedback = FakeCourseFeedbackGateway()
      ..ratingError = const ApiException(message: 'slow', statusCode: 429);
    var harness = await _pump(
      tester,
      location: '/courses/ramadan',
      feedback: feedback,
    );
    expect(find.byKey(const ValueKey('course-rating')), findsNothing);
    harness.dispose();

    harness = await _pump(
      tester,
      location: '/courses/ramadan/smysl-posta',
      feedback: feedback,
    );
    await tester.tap(find.byKey(const ValueKey('course-lesson-done')));
    await _settle(tester);
    // Not the last lesson: no rating here.
    expect(find.byKey(const ValueKey('course-rating')), findsNothing);
    harness.router.pop();
    await _settle(tester);
    harness.router.push('/courses/ramadan');
    await _settle(tester);
    final card = find.byKey(const ValueKey('course-rating'));
    expect(card, findsOneWidget);
    await tester.ensureVisible(card);
    await tester.tap(find.byKey(const ValueKey('course-rating-star-2')));
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('course-rating-send')));
    await _settle(tester);
    expect(find.text('Слишком часто. Попробуйте позже.'), findsOneWidget);
    harness.dispose();
  });

  testWidgets('a newer document asks to update the app', (tester) async {
    final harness = await _pump(
      tester,
      location: '/courses/ramadan',
      remote: FakeCourseGateway(
        documents: {'1': courseDocumentJson()..['schema_version'] = 2},
      ),
    );
    expect(find.text('Обновите приложение'), findsOneWidget);
    expect(
      find.text('Этот курс сделан для новой версии IQRO.'),
      findsOneWidget,
    );
    harness.dispose();
  });

  testWidgets('a hidden course and a missing lesson say so', (tester) async {
    var harness = await _pump(tester, location: '/courses/fasting');
    expect(find.text('Курс сейчас недоступен'), findsOneWidget);
    harness.dispose();
    harness = await _pump(tester, location: '/courses/ramadan/nothing');
    expect(find.text('Такой темы нет в курсе'), findsOneWidget);
    harness.dispose();
  });

  testWidgets('an Arabic course reads right to left', (tester) async {
    final document = courseDocumentJson();
    (document['course']! as Map)['language'] = 'ar';
    final harness = await _pump(
      tester,
      locale: 'ar',
      location: '/courses/ramadan/taraviikh',
      remote: FakeCourseGateway(documents: {'1': document}),
    );
    expect(tester.takeException(), isNull);
    final done = tester.getRect(
      find.byKey(const ValueKey('course-lesson-done')),
    );
    final back = tester.getRect(
      find.byKey(const ValueKey('course-lesson-previous')),
    );
    // «Back» is at the start edge, which is on the right.
    expect(back.left, greaterThan(done.left));
    expect(harness.remote.listRequests, ['ar']);
    harness.dispose();
  });
}

typedef _Harness = ({
  GoRouter router,
  LocalDatabase database,
  FakeCourseGateway remote,
  FakeCourseFeedbackGateway feedback,
  FakeFeedbackRepository reports,
  List<ShareParams> shares,
  void Function() dispose,
});

Future<_Harness> _pump(
  WidgetTester tester, {
  String location = '/courses',
  String locale = 'ru',
  FakeCourseGateway? remote,
  FakeCourseFeedbackGateway? feedback,
  // No quizzes unless a test gives them.
  FakeQuizGateway? quizzes,
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = const Size(400, 900);
  addTearDown(tester.view.resetDevicePixelRatio);
  addTearDown(tester.view.resetPhysicalSize);
  _synced.clear();
  final gateway = remote ?? FakeCourseGateway();
  final feedbackGateway = feedback ?? FakeCourseFeedbackGateway();
  final reports = FakeFeedbackRepository();
  final shares = <ShareParams>[];
  final (Database sql, LocalDatabase database) = (await tester.runAsync(
    openCourseTestDatabase,
  ))!;
  final router = GoRouter(
    initialLocation: '/courses',
    routes: <RouteBase>[
      GoRoute(
        path: '/courses',
        builder: (context, state) => const CourseCatalogScreen(),
      ),
      GoRoute(
        path: '/courses/:course',
        builder: (context, state) =>
            CourseHomeScreen(courseSlug: state.pathParameters['course']!),
      ),
      GoRoute(
        path: '/courses/:course/:lesson',
        builder: (context, state) => CourseLessonScreen(
          courseSlug: state.pathParameters['course']!,
          lessonSlug: state.pathParameters['lesson']!,
        ),
      ),
      GoRoute(
        path: '/salah',
        builder: (_, _) => const Scaffold(body: Text('salah-opened')),
      ),
      GoRoute(
        path: '/quiz/:quiz',
        builder: (_, state) =>
            Scaffold(body: Text('quiz ${state.pathParameters['quiz']}')),
      ),
      GoRoute(
        path: '/tajweed',
        builder: (_, _) => const Scaffold(body: Text('tajweed-opened')),
      ),
      GoRoute(
        path: '/names',
        builder: (_, _) => const Scaffold(body: Text('names-opened')),
      ),
    ],
  );
  await tester.pumpWidget(
    ProviderScope(
      key: UniqueKey(),
      overrides: <Override>[
        courseGatewayProvider.overrideWithValue(gateway),
        quizGatewayProvider.overrideWithValue(
          quizzes ?? FakeQuizGateway(list: notFoundError),
        ),
        courseFeedbackGatewayProvider.overrideWithValue(feedbackGateway),
        feedbackRepositoryProvider.overrideWithValue(reports),
        courseShareProvider.overrideWithValue((params) async {
          shares.add(params);
          return const ShareResult('', ShareResultStatus.dismissed);
        }),
        sessionProvider.overrideWith((ref) => _Guest()),
        accountProgressSyncProvider.overrideWithValue(_RecordingSync()),
        localDatabaseProvider.overrideWithValue(database),
        activeAccountScopeKeyProvider.overrideWithValue((
          userId: 'test-owner',
          epoch: 1,
        )),
        appPreferencesProvider.overrideWith((ref) => _Preferences(locale)),
        appConfigProvider.overrideWithValue(
          const AppConfig(
            apiBaseUrl: 'https://iqro.forum',
            fallbackDownloadUrl: 'https://iqro.forum',
            environment: 'production',
          ),
        ),
        // Covers fall back to their placeholder.
        courseImageProvider.overrideWithValue((_) => MemoryImage(Uint8List(0))),
        ...lessonMediaOverrides(),
      ],
      child: MaterialApp.router(
        debugShowCheckedModeBanner: false,
        routerConfig: router,
        locale: Locale(locale),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        theme: IqroTheme.light(),
      ),
    ),
  );
  await _settle(tester);
  if (location != '/courses') {
    unawaited(router.push(location));
    await _settle(tester);
  }
  return (
    router: router,
    database: database,
    remote: gateway,
    feedback: feedbackGateway,
    reports: reports,
    shares: shares,
    dispose: () {
      router.dispose();
      unawaited(sql.close());
    },
  );
}

/// What the screens asked to synchronize with the account, as `kind:course`.
final _synced = <String>[];

class _RecordingSync implements AccountProgressSync {
  @override
  Future<bool> sync(String kind, String course) async {
    _synced.add('$kind:$course');
    return false;
  }
}

Future<void> _settle(WidgetTester tester) async {
  for (var frame = 0; frame < 10; frame++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 5)),
    );
    await tester.pump(const Duration(milliseconds: 100));
  }
}

class _Guest extends StateNotifier<AsyncValue<AuthSession?>>
    implements SessionController {
  _Guest() : super(const AsyncData(null));
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Preferences extends StateNotifier<AppPreferences>
    implements AppPreferencesController {
  _Preferences(String locale)
    : super(const AppPreferences.defaults().copyWith(locale: locale));
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
