import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:iqro_mobile/app/providers.dart';
import 'package:iqro_mobile/core/theme/iqro_theme.dart';
import 'package:iqro_mobile/features/quran/quran_models.dart';
import 'package:iqro_mobile/features/quran/quran_search.dart';
import 'package:iqro_mobile/features/quran/quran_search_screen.dart';
import 'package:iqro_mobile/l10n/generated/app_localizations.dart';

const _surahs = <Surah>[
  Surah(
    id: 's1',
    number: 1,
    nameAr: 'الفاتحة',
    nameEn: 'Al-Fatihah',
    nameRu: 'Аль-Фатиха',
    ayahCount: 7,
    revelationType: 'meccan',
    firstPage: 1,
  ),
  Surah(
    id: 's2',
    number: 2,
    nameAr: 'البقرة',
    nameEn: 'Al-Baqarah',
    nameRu: 'Аль-Бакара',
    ayahCount: 286,
    revelationType: 'medinan',
    firstPage: 2,
  ),
];

const _throne = QuranSearchResult(
  surah: 2,
  ayah: 255,
  page: 42,
  text: 'ٱللَّهُ لَآ إِلَٰهَ إِلَّا هُوَ ٱلْحَىُّ ٱلْقَيُّومُ',
  translation: 'Аллах - нет божества, кроме Него, Живого, Вседержителя.',
  textHighlights: <(int, int)>[(0, 7)],
  translationHighlights: <(int, int)>[(0, 5)],
);

void main() {
  test('a reference and a surah name lead to the place', () {
    expect(quranSearchReference('2:255', _surahs)?.ayah, 255);
    expect(quranSearchReference(' 2 255 ', _surahs)?.surah.number, 2);
    expect(quranSearchReference('2.7', _surahs)?.ayah, 7);
    expect(quranSearchReference('2:287', _surahs), isNull);
    expect(quranSearchReference('115:1', _surahs), isNull);
    expect(quranSearchReference('милость', _surahs), isNull);
    expect(quranSearchSurahs('бакара', _surahs).single.number, 2);
    expect(quranSearchSurahs('BAQAR', _surahs).single.number, 2);
    expect(quranSearchSurahs('البقره', _surahs), isEmpty);
    expect(quranSearchSurahs('البقر', _surahs).single.number, 2);
    expect(quranSearchSurahs('1', _surahs).single.number, 1);
    expect(quranSearchSurahs('ал', _surahs), isEmpty);
  });

  test('a query needs a word of two letters', () {
    expect(quranSearchLongEnough('و'), isFalse);
    expect(quranSearchLongEnough(' я  '), isFalse);
    expect(quranSearchLongEnough('رَ'), isFalse);
    expect(quranSearchLongEnough('رب'), isTrue);
    expect(quranSearchLongEnough('я он'), isTrue);
  });

  test('found words are marked and stray ranges are ignored', () {
    const marked = TextStyle(fontWeight: FontWeight.bold);
    final spans = quranSearchSpans('one two three', const <(int, int)>[
      (4, 7),
      (5, 6),
      (20, 30),
    ], marked).cast<TextSpan>();
    expect(spans.map((span) => span.text), <String>['one ', 'two', ' three']);
    expect(spans.map((span) => span.style), <TextStyle?>[null, marked, null]);
  });

  test('a server page is read with its highlights', () {
    final page = QuranSearchPage.fromJson(<String, Object?>{
      'count': 41,
      'has_next': true,
      'results': <Object?>[
        <String, Object?>{
          'surah_number': 2,
          'ayah_number': 255,
          'page': 42,
          'text_uthmani': 'ٱللَّهُ',
          'arabic_highlights': <Object?>[
            <Object?>[0, 7],
          ],
          'translation': null,
          'translation_highlights': <Object?>[],
        },
      ],
    });
    expect(page.count, 41);
    expect(page.hasNext, isTrue);
    expect(page.results.single.textHighlights, <(int, int)>[(0, 7)]);
    expect(page.results.single.translation, isNull);
  });

  for (final locale in <String>['ru', 'en', 'ar', 'tr']) {
    testWidgets('$locale: results fit a narrow screen and open the ayah', (
      tester,
    ) async {
      final opened = <String>[];
      final asked = <String>[];
      await _pump(
        tester,
        locale: locale,
        search: (query, {required page}) async {
          asked.add('$query/$page');
          return QuranSearchPage(
            count: 21,
            hasNext: page == 1,
            results: <QuranSearchResult>[
              if (page == 1)
                _throne
              else
                const QuranSearchResult(surah: 1, ayah: 2, text: 'ٱلْحَمْدُ'),
            ],
          );
        },
        onOpen: (surah, ayah, page) => opened.add('$surah:$ayah@$page'),
      );
      expect(tester.takeException(), isNull);

      await tester.enterText(find.byType(TextField), 'الله');
      await tester.pump(const Duration(milliseconds: 450));
      await tester.pumpAndSettle();

      expect(asked, <String>['الله/1']);
      expect(tester.takeException(), isNull);
      final card = find.byKey(const ValueKey('quran-search-result-2-255'));
      expect(card, findsOneWidget);
      final arabic = tester.widget<Text>(
        find.descendant(of: card, matching: find.byType(Text)).at(1),
      );
      expect(arabic.textDirection, TextDirection.rtl);
      expect(
        Directionality.of(tester.element(card)),
        locale == 'ar' ? TextDirection.rtl : TextDirection.ltr,
      );
      await tester.tap(card);
      expect(opened, <String>['2:255@42']);

      await tester.scrollUntilVisible(
        find.byKey(const ValueKey('quran-search-more')),
        200,
        scrollable: find.descendant(
          of: find.byType(ListView),
          matching: find.byType(Scrollable),
        ),
      );
      await tester.tap(find.byKey(const ValueKey('quran-search-more')));
      await tester.pumpAndSettle();
      expect(asked.last, 'الله/2');
      expect(
        find.byKey(const ValueKey('quran-search-result-1-2')),
        findsOneWidget,
      );
      expect(find.byKey(const ValueKey('quran-search-more')), findsNothing);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('shows the hint, the short query, nothing found and no network', (
    tester,
  ) async {
    var fail = true;
    await _pump(
      tester,
      locale: 'ru',
      search: (query, {required page}) async {
        if (fail) throw StateError('offline');
        return const QuranSearchPage(
          count: 0,
          hasNext: false,
          results: <QuranSearchResult>[],
        );
      },
      onOpen: (surah, ayah, page) {},
    );
    expect(find.textContaining('Напишите слово'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'я');
    await tester.pump();
    expect(find.text('Введите минимум 2 символа для поиска'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'престол');
    await tester.pump(const Duration(milliseconds: 450));
    await tester.pumpAndSettle();
    expect(
      find.textContaining('Поиск работает через интернет'),
      findsOneWidget,
    );

    fail = false;
    await tester.tap(find.text('Повторить'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Ничего не найдено'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a reference and a surah name are offered above the ayahs', (
    tester,
  ) async {
    final opened = <String>[];
    var asked = 0;
    await _pump(
      tester,
      locale: 'ru',
      search: (query, {required page}) async {
        asked += 1;
        return const QuranSearchPage(
          count: 1,
          hasNext: false,
          results: <QuranSearchResult>[_throne],
        );
      },
      onOpen: (surah, ayah, page) => opened.add('$surah:$ayah@$page'),
    );

    await tester.enterText(find.byType(TextField), '2:255');
    await tester.pump(const Duration(milliseconds: 450));
    await tester.pumpAndSettle();
    expect(asked, 0);
    await tester.tap(find.byKey(const ValueKey('quran-search-reference')));
    expect(opened, <String>['2:255@null']);

    await tester.enterText(find.byType(TextField), 'Бакара');
    await tester.pump(const Duration(milliseconds: 450));
    await tester.pumpAndSettle();
    expect(asked, 1);
    await tester.tap(find.byKey(const ValueKey('quran-search-surah-2')));
    expect(opened.last, '2:1@2');
    expect(
      find.byKey(const ValueKey('quran-search-result-2-255')),
      findsOneWidget,
    );
  });

  testWidgets('a link to the search searches for its query at once', (
    tester,
  ) async {
    final asked = <String>[];
    await _pump(
      tester,
      locale: 'ru',
      initialQuery: ' милость ',
      search: (query, {required page}) async {
        asked.add(query);
        return const QuranSearchPage(
          count: 1,
          hasNext: false,
          results: <QuranSearchResult>[_throne],
        );
      },
      onOpen: (surah, ayah, page) {},
    );
    expect(asked, <String>['милость']);
    expect(find.text('милость'), findsOneWidget);
    expect(
      find.byKey(const ValueKey('quran-search-result-2-255')),
      findsOneWidget,
    );
  });

  testWidgets('an answer to an older query does not replace a newer one', (
    tester,
  ) async {
    final slow = Completer<QuranSearchPage>();
    await _pump(
      tester,
      locale: 'ru',
      search: (query, {required page}) => query == 'милость'
          ? slow.future
          : Future<QuranSearchPage>.value(
              const QuranSearchPage(
                count: 1,
                hasNext: false,
                results: <QuranSearchResult>[_throne],
              ),
            ),
      onOpen: (surah, ayah, page) {},
    );
    await tester.enterText(find.byType(TextField), 'милость');
    await tester.pump(const Duration(milliseconds: 450));
    await tester.enterText(find.byType(TextField), 'престол');
    await tester.pump(const Duration(milliseconds: 450));
    slow.complete(
      const QuranSearchPage(
        count: 0,
        hasNext: false,
        results: <QuranSearchResult>[],
      ),
    );
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey('quran-search-result-2-255')),
      findsOneWidget,
    );
  });
}

Future<void> _pump(
  WidgetTester tester, {
  String initialQuery = '',
  required String locale,
  required QuranSearchFetcher search,
  required void Function(int surah, int ayah, int? page) onOpen,
}) async {
  tester.view.physicalSize = const Size(320, 640);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        quranCatalogProvider.overrideWith(
          (ref) async => const QuranCatalog(surahs: _surahs, fromCache: false),
        ),
      ],
      child: MaterialApp(
        theme: IqroTheme.light(),
        locale: Locale(locale),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        home: QuranSearchScreen(
          initialQuery: initialQuery,
          search: search,
          onOpen: onOpen,
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}
