import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:iqro_mobile/app/providers.dart';
import 'package:iqro_mobile/core/storage/local_database.dart';
import 'package:iqro_mobile/core/storage/preferences_store.dart';
import 'package:iqro_mobile/core/theme/iqro_theme.dart';
import 'package:iqro_mobile/features/dua/dua_thematic_icon.dart';
import 'package:iqro_mobile/features/more/more_screen.dart';
import 'package:iqro_mobile/features/quiz/quiz_catalog_screen.dart';
import 'package:iqro_mobile/features/quiz/quiz_providers.dart';
import 'package:iqro_mobile/features/quiz/quiz_screen.dart';
import 'package:iqro_mobile/l10n/generated/app_localizations.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'course_test_data.dart';
import 'quiz_test_data.dart';

const _a1 = '0193a1b2-0000-7000-8000-0000000000a1';
const _a2 = '0193a1b2-0000-7000-8000-0000000000a2';
const _c3 = '0193a1b2-0000-7000-8000-0000000000c3';

void main() {
  testWidgets('«More» has a quiz tile right after the courses', (tester) async {
    // A phone: two tiles a row.
    tester.view.physicalSize = const Size(400, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final router = GoRouter(
      routes: <RouteBase>[
        GoRoute(
          path: '/',
          builder: (_, _) => const Scaffold(
            body: SingleChildScrollView(child: MoreToolsGrid()),
          ),
        ),
        GoRoute(
          path: '/quiz',
          builder: (_, _) => const Scaffold(body: Text('quiz-opened')),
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
    final tile = find.byKey(const ValueKey('more-quiz'));
    expect(
      find.descendant(of: tile, matching: find.text('Викторина')),
      findsOneWidget,
    );
    expect(
      tester
          .widget<DuaThematicIcon>(
            find.descendant(of: tile, matching: find.byType(DuaThematicIcon)),
          )
          .topic,
      'quiz',
    );
    // Next to «Courses» in the same row.
    final courses = tester.getRect(find.byKey(const ValueKey('more-courses')));
    expect(tester.getRect(tile).top, courses.top);
    await tester.tap(tile);
    await tester.pumpAndSettle();
    expect(find.text('quiz-opened'), findsOneWidget);
  });

  testWidgets('the section groups quizzes by course, then «Другие»', (
    tester,
  ) async {
    final harness = await _pump(tester);
    expect(find.byType(QuizCatalogScreen), findsOneWidget);
    final course = tester.getRect(
      find.byKey(const ValueKey('quiz-group-ramadan')),
    );
    final first = tester.getRect(
      find.byKey(const ValueKey('quiz-card-ramadan-1')),
    );
    final other = tester.getRect(
      find.byKey(const ValueKey('quiz-group-other')),
    );
    final second = tester.getRect(
      find.byKey(const ValueKey('quiz-card-adab-chteniya')),
    );
    expect(course.top, lessThan(first.top));
    expect(first.top, lessThan(other.top));
    expect(other.top, lessThan(second.top));
    expect(find.text('Рамадан'), findsOneWidget);
    expect(find.text('Другие'), findsOneWidget);
    expect(find.text('3 вопроса · 2 мин'), findsOneWidget);
    expect(find.text('1 вопрос · 1 мин'), findsOneWidget);
    expect(find.byKey(const ValueKey('quiz-offline')), findsNothing);
    harness.dispose();
  });

  testWidgets('offline: a banner and the quizzes kept', (tester) async {
    final harness = await _pump(tester);
    harness.remote.list = offlineError;
    harness.container.invalidate(quizCatalogProvider);
    await _settle(tester);
    expect(find.byKey(const ValueKey('quiz-offline')), findsOneWidget);
    expect(
      find.text('Нет интернета — показаны сохранённые викторины'),
      findsOneWidget,
    );
    expect(find.byKey(const ValueKey('quiz-card-ramadan-1')), findsOneWidget);
    harness.dispose();
  });

  testWidgets('a quiz: wrong answer explains, the result, repeat mistakes', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    final harness = await _pump(tester);
    await tester.tap(find.byKey(const ValueKey('quiz-card-ramadan-1')));
    await _settle(tester);
    expect(find.byType(QuizScreen), findsOneWidget);
    expect(find.text('Курс «Рамадан»'), findsOneWidget);
    expect(find.byKey(const ValueKey('quiz-repeat-mistakes')), findsNothing);
    await tester.tap(find.byKey(const ValueKey('quiz-start')));
    await _settle(tester);

    expect(find.text('Вопрос 1 из 3'), findsOneWidget);
    expect(find.byKey(const ValueKey('quiz-next')), findsNothing);
    await tester.tap(find.byKey(const ValueKey('quiz-option-$_a2')));
    await _settle(tester);
    expect(find.text('Неверно'), findsOneWidget);
    // The answer is locked: another tap changes nothing.
    await tester.tap(find.byKey(const ValueKey('quiz-option-$_a1')));
    await _settle(tester);
    expect(find.text('Неверно'), findsOneWidget);
    expect(
      tester.getSemantics(find.byKey(const ValueKey('quiz-option-$_a1'))),
      isSemantics(label: 'Удержание, верный ответ'),
    );
    expect(find.byKey(const ValueKey('quiz-explanation')), findsOneWidget);
    expect(
      find.text('Источник: «Булуг аль-марам», Книга уразы, № 1755'),
      findsOneWidget,
    );
    final link = find.text('Подробнее в теме «Смысл поста» →');
    expect(link, findsOneWidget);
    expect(
      tester.getSize(find.byKey(const ValueKey('quiz-lesson'))).height,
      greaterThanOrEqualTo(48),
    );
    await tester.ensureVisible(link);
    await tester.tap(link);
    await _settle(tester);
    expect(find.text('lesson ramadan/smysl-posta'), findsOneWidget);
    harness.router.pop();
    await _settle(tester);

    // The attempt goes on where it was.
    expect(find.text('Неверно'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('quiz-next')));
    await _settle(tester);
    expect(find.text('Вопрос 2 из 3'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('quiz-option-false')));
    await _settle(tester);
    expect(find.text('Верно!'), findsOneWidget);
    expect(find.byKey(const ValueKey('quiz-lesson')), findsNothing);
    await tester.tap(find.byKey(const ValueKey('quiz-next')));
    await _settle(tester);
    await tester.tap(find.byKey(const ValueKey('quiz-option-$_c3')));
    await _settle(tester);
    // No explanation for this one, and the last button is «Result».
    expect(find.byKey(const ValueKey('quiz-explanation')), findsNothing);
    expect(find.text('Результат'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('quiz-next')));
    await _settle(tester);

    expect(find.text('2 из 3'), findsOneWidget);
    expect(
      find.byKey(
        const ValueKey(
          'quiz-result-mistake-0193a1b2-0000-7000-8000-000000000001',
        ),
      ),
      findsOneWidget,
    );
    expect(find.text('Повторить ошибки (1)'), findsOneWidget);
    expect(find.byKey(const ValueKey('quiz-back-to-course')), findsOneWidget);
    final stored = await tester.runAsync(
      () => harness.database.readState('quiz.attempts.ramadan-1'),
    );
    expect(stored!['mistakes'], ['0193a1b2-0000-7000-8000-000000000001']);
    expect((stored['best']! as Map)['correct'], 2);

    await tester.tap(find.byKey(const ValueKey('quiz-result-repeat')));
    await _settle(tester);
    expect(find.text('Вопрос 1 из 1'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('quiz-option-$_a1')));
    await _settle(tester);
    expect(find.text('Верно!'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('quiz-next')));
    await _settle(tester);
    expect(find.text('1 из 1'), findsOneWidget);
    expect(find.byKey(const ValueKey('quiz-all-correct')), findsOneWidget);
    expect(find.byKey(const ValueKey('quiz-result-repeat')), findsNothing);
    final after = await tester.runAsync(
      () => harness.database.readState('quiz.attempts.ramadan-1'),
    );
    expect(after!['mistakes'], isEmpty);
    expect(after['attempts'], hasLength(2));
    // «Best» stays the full attempt.
    expect((after['best']! as Map)['total'], 3);

    await tester.ensureVisible(find.byKey(const ValueKey('quiz-all')));
    await tester.tap(find.byKey(const ValueKey('quiz-all')));
    await _settle(tester);
    expect(find.byType(QuizCatalogScreen), findsOneWidget);
    expect(find.byType(QuizScreen), findsNothing);
    expect(find.text('Лучший результат: 2 из 3'), findsOneWidget);
    harness.dispose();
    semantics.dispose();
  });

  testWidgets('mistakes are offered at the start and on the card', (
    tester,
  ) async {
    final harness = await _pump(tester);
    await tester.runAsync(
      () => harness.database.writeState('quiz.attempts.ramadan-1', {
        'schema': 1,
        'quiz': 'ramadan-1',
        'best': {
          'correct': 1,
          'total': 3,
          'release': '1',
          'finished_at': '2027-01-15T18:04:10.000Z',
        },
        'last': null,
        // A question gone from the release drops out on opening.
        'mistakes': ['0193a1b2-0000-7000-8000-000000000002', 'gone'],
        'attempts': [],
      }),
    );
    harness.container.invalidate(quizResultsProvider('ramadan-1'));
    await _settle(tester);
    expect(find.text('Ошибок: 2'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('quiz-card-ramadan-1')));
    await _settle(tester);
    expect(find.text('Повторить ошибки (1)'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('quiz-repeat-mistakes')));
    await _settle(tester);
    expect(find.text('Вопрос 1 из 1'), findsOneWidget);
    expect(find.byKey(const ValueKey('quiz-option-true')), findsOneWidget);
    final stored = await tester.runAsync(
      () => harness.database.readState('quiz.attempts.ramadan-1'),
    );
    expect(stored!['mistakes'], ['0193a1b2-0000-7000-8000-000000000002']);
    harness.dispose();
  });

  testWidgets('a newer schema asks to update the app', (tester) async {
    final harness = await _pump(
      tester,
      remote: FakeQuizGateway(
        documents: {'ramadan-1': quizDocumentJson()..['schema_version'] = 2},
      ),
    );
    await tester.tap(find.byKey(const ValueKey('quiz-card-ramadan-1')));
    await _settle(tester);
    expect(find.text('Обновите приложение'), findsOneWidget);
    harness.dispose();
  });

  testWidgets('right to left: the quiz runs without overflow', (tester) async {
    final harness = await _pump(
      tester,
      locale: 'ar',
      location: '/quiz/ramadan-1',
    );
    expect(
      Directionality.of(tester.element(find.byType(QuizScreen))),
      TextDirection.rtl,
    );
    await tester.tap(find.byKey(const ValueKey('quiz-start')));
    await _settle(tester);
    await tester.tap(find.byKey(const ValueKey('quiz-option-$_a2')));
    await _settle(tester);
    expect(find.text('المزيد في موضوع «Смысл поста» ←'), findsOneWidget);
    expect(tester.takeException(), isNull);
    harness.dispose();
  });
}

typedef _Harness = ({
  GoRouter router,
  LocalDatabase database,
  FakeQuizGateway remote,
  ProviderContainer container,
  void Function() dispose,
});

Future<_Harness> _pump(
  WidgetTester tester, {
  FakeQuizGateway? remote,
  String locale = 'ru',
  String location = '/quiz',
}) async {
  final gateway = remote ?? FakeQuizGateway();
  final (Database sql, LocalDatabase database) = (await tester.runAsync(
    openCourseTestDatabase,
  ))!;
  final router = GoRouter(
    initialLocation: '/quiz',
    routes: <RouteBase>[
      GoRoute(
        path: '/quiz',
        builder: (context, state) => const QuizCatalogScreen(),
      ),
      GoRoute(
        path: '/quiz/:quiz',
        builder: (context, state) =>
            QuizScreen(quizSlug: state.pathParameters['quiz']!),
      ),
      GoRoute(
        path: '/courses/:course',
        builder: (_, state) =>
            Scaffold(body: Text('course ${state.pathParameters['course']}')),
      ),
      GoRoute(
        path: '/courses/:course/:lesson',
        builder: (_, state) => Scaffold(
          body: Text(
            'lesson ${state.pathParameters['course']}/'
            '${state.pathParameters['lesson']}',
          ),
        ),
      ),
    ],
  );
  await tester.pumpWidget(
    ProviderScope(
      key: UniqueKey(),
      overrides: <Override>[
        quizGatewayProvider.overrideWithValue(gateway),
        localDatabaseProvider.overrideWithValue(database),
        activeAccountScopeKeyProvider.overrideWithValue((
          userId: 'test-owner',
          epoch: 1,
        )),
        appPreferencesProvider.overrideWith((ref) => _Preferences(locale)),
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
  if (location != '/quiz') {
    unawaited(router.push(location));
    await _settle(tester);
  }
  return (
    router: router,
    database: database,
    remote: gateway,
    container: ProviderScope.containerOf(
      tester.element(find.byType(QuizCatalogScreen, skipOffstage: false)),
    ),
    dispose: () {
      router.dispose();
      unawaited(sql.close());
    },
  );
}

Future<void> _settle(WidgetTester tester) async {
  for (var frame = 0; frame < 10; frame++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 5)),
    );
    await tester.pump(const Duration(milliseconds: 100));
  }
}

class _Preferences extends StateNotifier<AppPreferences>
    implements AppPreferencesController {
  _Preferences(String locale)
    : super(const AppPreferences.defaults().copyWith(locale: locale));
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
