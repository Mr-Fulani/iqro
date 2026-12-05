import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:iqro_mobile/app/providers.dart';
import 'package:iqro_mobile/core/audio/audio_controller.dart';
import 'package:iqro_mobile/core/theme/iqro_theme.dart';
import 'package:iqro_mobile/features/audio/audio_models.dart';
import 'package:iqro_mobile/features/audio/audio_repository.dart';
import 'package:iqro_mobile/features/memorization/memorization_tajweed_text.dart';
import 'package:iqro_mobile/features/quran/foundation_mushaf_page.dart';
import 'package:iqro_mobile/features/quran/native_mushaf_page.dart';
import 'package:iqro_mobile/features/quran/quran_models.dart';
import 'package:iqro_mobile/features/quran/quran_repository.dart';
import 'package:iqro_mobile/features/quran/word_range.dart';
import 'package:iqro_mobile/features/tajweed/tajweed_models.dart';
import 'package:iqro_mobile/features/tajweed/tajweed_sheet.dart';
import 'package:iqro_mobile/l10n/generated/app_localizations.dart';
import 'package:just_audio/just_audio.dart';

import 'tajweed_test_data.dart';

void main() {
  testWidgets('the page has no rule chips; a tap under its lines is the '
      'background', (tester) async {
    final harness = await _pumpMushaf(tester);
    expect(find.byKey(const ValueKey('mushaf-tajweed-legend')), findsNothing);
    expect(find.byType(ActionChip), findsNothing);
    // Where the chips used to be: just above the page number.
    await tester.tapAt(
      tester
              .getRect(find.byKey(const ValueKey('mushaf-page-footer')))
              .topCenter -
          const Offset(0, 24),
    );
    await _settle(tester);
    expect(harness.backgroundTaps, [1]);
    expect(harness.selected, isEmpty);
    expect(harness.tajweedWords, isEmpty);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a coloured word opens its card and still selects the ayah', (
    tester,
  ) async {
    final harness = await _pumpMushaf(tester);
    await tester.tapAt(_wordCenter(tester, 2));
    await _settle(tester);

    expect(harness.tajweedWords.map((ayah) => ayah.key), ['112:4']);
    expect(harness.selected, isEmpty);
    expect(find.text('В этом слове 1 правило'), findsOneWidget);
    // The family and how to read come first, the term is small print.
    expect(find.text('НЕ ЧИТАЕТСЯ'), findsOneWidget);
    expect(find.text('Пропустите нун.'), findsOneWidget);
    expect(
      _plain(tester, 'tajweed-term-idgham_wo_ghunnah'),
      'Идгам без гунны · الإدغام بغير غنة',
    );
    expect(
      tester.getTopLeft(find.text('Пропустите нун.')).dy,
      lessThan(
        tester
            .getTopLeft(
              find.byKey(const ValueKey('tajweed-term-idgham_wo_ghunnah')),
            )
            .dy,
      ),
    );
    // Only lengthenings have duration dots.
    expect(find.byType(TajweedCountDots), findsNothing);
    // The reason is folded until asked for.
    expect(find.text('Почему здесь'), findsOneWidget);
    expect(find.text('Как читать — подробно'), findsNothing);
    expect(
      find.byKey(const ValueKey('tajweed-why-idgham_wo_ghunnah')),
      findsNothing,
    );
    await _more(tester, 'idgham_wo_ghunnah');
    expect(find.text('Как читать — подробно'), findsOneWidget);
    expect(
      find.text(
        'Нун с сукуном или танвин в конце слова перед ل или ر.',
        findRichText: true,
      ),
      findsOneWidget,
    );
    expect(
      find.text(
        'Нун не произносится: сразу читайте удвоенную ل или ر.',
        findRichText: true,
      ),
      findsOneWidget,
    );
    // The idgham crosses into the next word: both words are shown together.
    expect(
      tester
          .widget<Text>(
            find.byKey(const ValueKey('tajweed-why-idgham_wo_ghunnah')),
          )
          .textSpan!
          .toPlainText(),
      'يَكُن لَّهُۥ',
    );
    expect(
      find.text('Пояснения проходят проверку у преподавателя таджвида.'),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('each rule of a word has its section, variant texts included', (
    tester,
  ) async {
    await _pumpMushaf(tester);
    await tester.tapAt(_wordCenter(tester, 3));
    await _settle(tester);

    expect(find.text('В этом слове 2 правила'), findsOneWidget);
    expect(find.text('УДЛИНЕНИЯ'), findsOneWidget);
    expect(find.text('Читаете дальше — тяните на 2 счёта.'), findsOneWidget);
    expect(find.bySemanticsLabel('Счётов: 2'), findsOneWidget);
    await _more(tester, 'idgham_wo_ghunnah');
    await _more(tester, 'madda_normal');
    expect(
      tester
          .widget<Text>(
            find.byKey(const ValueKey('tajweed-why-idgham_wo_ghunnah')),
          )
          .textSpan!
          .toPlainText(),
      'يَكُن لَّهُۥ',
    );
    expect(
      _plain(tester, 'tajweed-term-madda_normal'),
      'Мадд табии · Мадд силя сугра · المد الطبيعي',
    );
    expect(
      find.text('Хаъ местоимения между огласованными буквами.'),
      findsOneWidget,
    );
    expect(
      find.text('При слитном чтении тяните на 2 хараката.'),
      findsOneWidget,
    );
    expect(
      tester
          .widget<Text>(find.byKey(const ValueKey('tajweed-why-madda_normal')))
          .textSpan!
          .toPlainText(),
      'لَّهُۥ',
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('words without rules and ayah markers select as before', (
    tester,
  ) async {
    final harness = await _pumpMushaf(tester);
    await tester.tapAt(_wordCenter(tester, 1));
    await tester.tapAt(_wordCenter(tester, 4));
    await _settle(tester);
    expect(harness.selected.map((ayah) => ayah.key), ['112:4', '112:4']);
    expect(harness.tajweedWords, isEmpty);
    expect(find.byType(TajweedRuleCard), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('without any voice for the words the button stays and says '
      'why', (tester) async {
    await _pumpMushaf(tester, timings: const {});
    await tester.tapAt(_wordCenter(tester, 2));
    await _settle(tester);
    expect(find.text('В этом слове 1 правило'), findsOneWidget);
    final listen = find.byKey(const ValueKey('tajweed-listen'));
    expect(listen, findsOneWidget);
    expect(tester.widget<FilledButton>(listen).onPressed, isNull);
    expect(
      find.byKey(const ValueKey('tajweed-audio-unavailable')),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('every coloured word of the page has a listen button', (
    tester,
  ) async {
    await _pumpMushaf(tester, timings: _allTimings);
    final page = TajweedPage.fromJson(tajweedPage604Json, 604);
    final words = <TajweedWord>[
      for (final ayah in page.ayahs)
        for (final word in ayah.words)
          if (word.rules.isNotEmpty) word,
    ];
    // Within a word (qalqala, madd) and across two words (idgham).
    expect(
      words.expand((word) => word.rules.map((rule) => rule.code)).toSet(),
      page.rules.toSet(),
    );
    for (final word in words) {
      await tester.tapAt(_wordCenter(tester, word.position));
      await _settle(tester);
      final listen = find.byKey(const ValueKey('tajweed-listen'));
      expect(listen, findsOneWidget, reason: 'word ${word.position}');
      expect(
        tester.widget<FilledButton>(listen).onPressed,
        isNotNull,
        reason: 'word ${word.position}',
      );
      await tester.tap(find.byTooltip('Закрыть'));
      await _settle(tester);
    }
  });

  testWidgets('listen plays the word with the one its idgham joins, slower '
      'when 0.75× is on', (tester) async {
    final harness = await _pumpMushaf(tester);
    await harness.audio.loadStandalone(
      id: 'dua:1',
      url: 'https://cdn.example/dua.mp3',
      title: 'Dua',
    );
    await tester.tapAt(_wordCenter(tester, 2));
    await _settle(tester);

    expect(find.text('Прослушать фрагмент'), findsOneWidget);
    final slow = find.byKey(const ValueKey('tajweed-slow'));
    expect(tester.widget<FilterChip>(slow).selected, isFalse);
    await tester.tap(slow);
    await tester.pump();
    expect(tester.widget<FilterChip>(slow).selected, isTrue);
    expect(
      tester.semantics.find(slow).getSemanticsData().tooltip,
      'Медленнее, 0,75×',
    );

    final stopsBefore = harness.engine.stopCalls;
    await tester.tap(find.byKey(const ValueKey('tajweed-listen')));
    await _settle(tester);

    final source = harness.engine.sources.last as ClippingAudioSource;
    expect(source.child.uri, Uri.parse('https://cdn.example/112.mp3'));
    expect(source.start, const Duration(milliseconds: 9600));
    // The idgham of word 2 continues into word 3: both words sound.
    expect(source.end, const Duration(milliseconds: 10600));
    expect(harness.engine.speed, .75);
    expect(harness.engine.stopCalls, greaterThan(stopsBefore));
    expect(harness.repository.requested, ('recitation-1', 112, 4));
    expect(
      harness.audio.state.standalone?.mediaItem.id,
      'tajweed:recitation-1:112:4:2-3',
    );
    expect(find.text('Остановить'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('tajweed-listen')));
    await _settle(tester);
    expect(harness.audio.state.standalone, isNull);
    expect(find.text('Прослушать фрагмент'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('listen and «Select from here» come first on the card', (
    tester,
  ) async {
    final harness = await _pumpMushaf(tester, selectsWords: true);
    await tester.tapAt(_wordCenter(tester, 2));
    await _settle(tester);

    final listen = find.byKey(const ValueKey('tajweed-listen'));
    final selectFrom = find.byKey(const ValueKey('tajweed-select-from'));
    expect(listen, findsOneWidget);
    expect(selectFrom, findsOneWidget);
    expect(
      tester.getRect(listen).bottom,
      lessThan(tester.getRect(find.text('Почему здесь').first).top),
    );

    await tester.tap(selectFrom);
    await _settle(tester);
    expect(harness.ranges, [const QuranWordRange.single(QuranWord(112, 4, 2))]);
    expect(find.byType(TajweedRuleCard), findsNothing);
  });

  testWidgets('without the chosen reciter\'s timing a stand-in voice plays', (
    tester,
  ) async {
    final harness = await _pumpMushaf(
      tester,
      timings: const {},
      standIns: {'qf-6-murattal': _defaultTimings},
    );
    await tester.tapAt(_wordCenter(tester, 2));
    await _settle(tester);

    expect(find.byKey(const ValueKey('tajweed-voice')), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('tajweed-listen')));
    await _settle(tester);
    expect(
      harness.audio.state.standalone?.mediaItem.id,
      'tajweed:qf-6-murattal:112:4:2-3',
    );
    final source = harness.engine.sources.last as ClippingAudioSource;
    expect(source.start, const Duration(milliseconds: 9600));
    expect(tester.takeException(), isNull);
  });

  testWidgets('without tajweed data the page behaves as before', (
    tester,
  ) async {
    final harness = await _pumpMushaf(tester, tajweed: false);
    expect(find.byType(ActionChip), findsNothing);
    await tester.tapAt(_wordCenter(tester, 2));
    await _settle(tester);
    expect(harness.selected.map((ayah) => ayah.key), ['112:4']);
    expect(find.byType(TajweedRuleCard), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('another Mushaf edition never shows tajweed', (tester) async {
    final harness = await _pumpMushaf(tester, mushafId: 5);
    expect(find.byType(ActionChip), findsNothing);
    await tester.tapAt(_wordCenter(tester, 2));
    await _settle(tester);
    expect(harness.selected.map((ayah) => ayah.key), ['112:4']);
    expect(harness.tajweedWords, isEmpty);
    expect(tester.takeException(), isNull);
  });

  group('memorization', () {
    testWidgets('coloured words open their card; the ayah has its legend', (
      tester,
    ) async {
      await _pumpMemorization(tester);
      expect(find.text('Правила таджвида в аяте'), findsOneWidget);
      expect(find.text('plain'), findsNothing);
      expect(find.byKey(const ValueKey('tajweed-word-4-1')), findsNothing);

      // A section per family with its plain line; a chip counts its places.
      expect(
        find.text('Удлинения — тянуть звук', findRichText: true),
        findsOneWidget,
      );
      expect(
        [
          for (final family in ['madd', 'nasal', 'qalqalah', 'silent'])
            find.byKey(ValueKey('tajweed-section-$family')).evaluate().length,
        ],
        [1, 0, 1, 1],
      );
      expect(
        tester
            .getTopLeft(find.byKey(const ValueKey('tajweed-section-madd')))
            .dy,
        lessThan(
          tester
              .getTopLeft(find.byKey(const ValueKey('tajweed-section-silent')))
              .dy,
        ),
      );
      expect(find.bySemanticsLabel('Отскок: 1'), findsOneWidget);
      expect(find.bySemanticsLabel('Нун не читается: 1'), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('tajweed-word-4-2')));
      await _settle(tester);
      expect(find.text('В этом слове 1 правило'), findsOneWidget);
      await _more(tester, 'idgham_wo_ghunnah');
      expect(_plain(tester, 'tajweed-why-idgham_wo_ghunnah'), 'يَكُن لَّهُۥ');
      expect(find.text('Прослушать фрагмент'), findsOneWidget);
      await tester.ensureVisible(find.byTooltip('Закрыть'));
      await tester.pump();
      await tester.tap(find.byTooltip('Закрыть'));
      await _settle(tester);

      await tester.tap(find.byKey(const ValueKey('tajweed-chip-qalaqah')));
      await _settle(tester);
      expect(find.text('Произнесите с отскоком.'), findsOneWidget);
      expect(find.text('Когда действует'), findsOneWidget);
      expect(find.text('Где в этом аяте'), findsOneWidget);
      expect(
        find.descendant(
          of: find.byType(ListTile),
          matching: find.text('أَحَدُۢ', findRichText: true),
        ),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('«Термины» renames chips and cards; the choice is kept', (
      tester,
    ) async {
      await _pumpMemorization(tester);
      expect(find.bySemanticsLabel('Отскок: 1'), findsOneWidget);
      await tester.tap(find.text('Термины'));
      await _settle(tester);
      expect(find.bySemanticsLabel('Калькаля: 1'), findsOneWidget);
      expect(find.bySemanticsLabel('Отскок: 1'), findsNothing);

      // The card of a word puts the term first now.
      await tester.tap(find.byKey(const ValueKey('tajweed-word-4-2')));
      await _settle(tester);
      expect(
        tester
            .getTopLeft(
              find.byKey(const ValueKey('tajweed-term-idgham_wo_ghunnah')),
            )
            .dy,
        lessThan(tester.getTopLeft(find.text('Пропустите нун.')).dy),
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('without the glyphs the plain text stays', (tester) async {
      await _pumpMemorization(tester, glyphs: false);
      expect(find.text('plain'), findsOneWidget);
      expect(find.byType(ActionChip), findsNothing);
      expect(tester.takeException(), isNull);
    });
  });
}

const _fontUrl =
    'https://verses.quran.foundation/fonts/quran/hafs/v4/colrv1/ttf/p604.ttf';

Map<String, Object?> _pageJson(int mushafId) => {
  'mushaf_id': mushafId,
  'page_number': 604,
  'pages_count': 604,
  'lines_per_page': 15,
  'source_checksum_sha256': 'a' * 64,
  'verse_mapping': {'112': '4'},
  'rendering': {
    'available': true,
    'version': 2,
    'mode': 'page-font',
    'native_font_url': _fontUrl,
  },
  'words': page604Words,
};

Future<File> _asset(Uri uri, String version) async =>
    File('assets/fonts/AmiriQuran-Regular.ttf');

final _defaultTimings = {
  2: (
    start: const Duration(milliseconds: 9600),
    end: const Duration(milliseconds: 10100),
  ),
  3: (
    start: const Duration(milliseconds: 10100),
    end: const Duration(milliseconds: 10600),
  ),
};

/// Timings of every word of 112:4.
final _allTimings = {
  for (var position = 1; position <= 6; position++)
    position: (
      start: Duration(milliseconds: 9000 + position * 500),
      end: Duration(milliseconds: 9500 + position * 500),
    ),
};

typedef _Harness = ({
  List<QuranAyahReference> selected,
  List<QuranAyahReference> tajweedWords,
  AudioController audio,
  _Engine engine,
  _AudioRepository repository,
  List<QuranWordRange> ranges,
  List<int> backgroundTaps,
});

Future<_Harness> _pumpMushaf(
  WidgetTester tester, {
  bool tajweed = true,
  int mushafId = 19,
  Map<int, ({Duration start, Duration end})>? timings,
  Map<String, Map<int, ({Duration start, Duration end})>> standIns = const {},
  bool selectsWords = false,
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = const Size(400, 900);
  addTearDown(tester.view.resetDevicePixelRatio);
  addTearDown(tester.view.resetPhysicalSize);
  final page = MushafPageData.fromFoundation(_pageJson(mushafId));
  // The page font is loaded once outside the fake clock; the page then finds
  // it ready, as on a second opening.
  await tester.runAsync(
    () => loadFoundationPageResources(page.foundation!, _asset),
  );
  final selected = <QuranAyahReference>[];
  final tajweedWords = <QuranAyahReference>[];
  final engine = _Engine();
  final audio = AudioController(engine: engine);
  addTearDown(audio.dispose);
  final repository = _AudioRepository(
    timings ?? _defaultTimings,
    standIns: standIns,
  );
  final ranges = <QuranWordRange>[];
  final backgroundTaps = <int>[];
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        selectedMushafRepositoryProvider.overrideWithValue(_Quran()),
        mushafPageProvider(604).overrideWith((ref) async => page),
        tajweedRulesProvider.overrideWith(
          (ref) async => TajweedReference.fromJson(tajweedRulesJson),
        ),
        tajweedPageProvider(604).overrideWith(
          (ref) async =>
              tajweed ? TajweedPage.fromJson(tajweedPage604Json, 604) : null,
        ),
        audioRepositoryProvider.overrideWithValue(repository),
        audioControllerProvider.overrideWith((ref) => audio),
      ],
      child: MaterialApp(
        theme: IqroTheme.light(),
        locale: const Locale('ru'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: NativeMushafPage(
            page: 604,
            controller: NativeMushafPageController(),
            selectedAyah: null,
            playingAyah: null,
            onSelectAyah: selected.add,
            onOpenAyah: (_) {},
            onBackgroundTap: () => backgroundTaps.add(1),
            onScale: (_) {},
            onTajweedWord: tajweedWords.add,
            tajweedRecitation: () async => 'recitation-1',
            onWordRange: selectsWords ? (range, _) => ranges.add(range) : null,
          ),
        ),
      ),
    ),
  );
  await _settle(tester);
  return (
    selected: selected,
    tajweedWords: tajweedWords,
    audio: audio,
    engine: engine,
    repository: repository,
    ranges: ranges,
    backgroundTaps: backgroundTaps,
  );
}

Future<void> _pumpMemorization(
  WidgetTester tester, {
  bool glyphs = true,
}) async {
  const range = (surah: 112, start: 4, end: 4);
  final engine = _Engine();
  final audio = AudioController(engine: engine);
  addTearDown(audio.dispose);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        memorizationTajweedTextProvider(range).overrideWith((ref) async {
          if (!glyphs) throw const FormatException('No page font');
          return MemorizationTajweedText(
            words: {
              4: [
                for (final word in page604Words)
                  (
                    word: word,
                    fontFamily: IqroTheme.arabicFontFamily,
                    position: word['char_type_name'] == 'word'
                        ? word['position_in_verse']! as int
                        : null,
                  ),
              ],
            },
            pages: {4: 604},
          );
        }),
        tajweedRulesProvider.overrideWith(
          (ref) async => TajweedReference.fromJson(tajweedRulesJson),
        ),
        tajweedPageProvider(604).overrideWith(
          (ref) async => TajweedPage.fromJson(tajweedPage604Json, 604),
        ),
        audioRepositoryProvider.overrideWithValue(
          _AudioRepository(_defaultTimings),
        ),
        audioControllerProvider.overrideWith((ref) => audio),
      ],
      child: MaterialApp(
        theme: IqroTheme.dark(),
        locale: const Locale('ru'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: const Scaffold(
          body: SingleChildScrollView(
            child: MemorizationTajweedAyah(
              ayah: QuranAyah(
                id: 'a',
                surahNumber: 112,
                number: 4,
                textUthmani: 'وَلَمْ يَكُن لَّهُۥ كُفُوًا أَحَدٌۢ',
                pages: [604],
              ),
              range: range,
              recitationId: 'recitation-1',
              fallback: Text('plain'),
            ),
          ),
        ),
      ),
    ),
  );
  await _settle(tester);
}

/// The page font was loaded on the real clock, so the page also needs real
/// event-loop turns between frames.
Future<void> _settle(WidgetTester tester) async {
  for (var frame = 0; frame < 6; frame++) {
    await tester.runAsync(() => Future<void>.delayed(Duration.zero));
    await tester.pump(const Duration(milliseconds: 100));
  }
}

Offset _wordCenter(WidgetTester tester, int position) {
  final canvas = find.byWidgetPredicate(
    (widget) =>
        widget is CustomPaint && widget.painter is FoundationPagePainter,
  );
  final painter =
      tester.widget<CustomPaint>(canvas).painter! as FoundationPagePainter;
  final word = painter.layout.words.firstWhere(
    (word) => word.reference.key == '112:4' && word.position == position,
    orElse: () => painter.layout.words.last,
  );
  return tester.getTopLeft(canvas) + word.rect.center;
}

class _Quran implements QuranRepository {
  @override
  Future<File> foundationAsset(Uri uri, String version) => _asset(uri, version);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _AudioRepository implements AudioRepository {
  _AudioRepository(this.timings, {this.standIns = const {}});
  final Map<int, ({Duration start, Duration end})> timings;

  /// The timings of other recitations, by code (also their id).
  final Map<String, Map<int, ({Duration start, Duration end})>> standIns;
  (String, int, int)? requested;

  @override
  Future<List<Recitation>> recitationsForRole(
    AudioRecitationRole role, {
    bool forceRefresh = false,
  }) async => <Recitation>[
    for (final code in standIns.keys)
      Recitation.fromJson(<String, Object?>{
        'id': code,
        'code': code,
        'style': 'murattal',
        'reciter': {'id': code, 'name_en': 'al-Husary'},
        'rights': {'stream': true},
        'coverage': {'surah_count': 114},
        'capabilities': {'listen': true, 'ayah_playback': true},
      }),
  ];

  @override
  Future<AyahPlayback> ayahPlayback({
    required String recitationId,
    required int surah,
    required int ayah,
  }) async {
    requested = (recitationId, surah, ayah);
    return AyahPlayback(
      track: AudioTrack(
        id: 'track-112',
        recitationId: recitationId,
        surah: surah,
        url: 'https://cdn.example/112.mp3',
        duration: const Duration(minutes: 1),
        offlineDownloadAllowed: false,
      ),
      words: standIns[recitationId] ?? timings,
    );
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Engine implements IqroAudioEngine {
  final _states = StreamController<PlayerState>.broadcast(sync: true);
  final sources = <AudioSource>[];
  var speed = 1.0;
  var stopCalls = 0;

  @override
  Stream<PlayerState> get playerStateStream => _states.stream;
  @override
  Stream<Duration> get positionStream => const Stream.empty();
  @override
  Stream<Duration?> get durationStream => const Stream.empty();
  @override
  Stream<PlayerException> get errorStream => const Stream.empty();
  @override
  bool playing = false;
  @override
  ProcessingState processingState = ProcessingState.idle;

  @override
  Future<Duration?> setAudioSource(AudioSource source) async {
    sources.add(source);
    processingState = ProcessingState.ready;
    return null;
  }

  @override
  Future<void> clearAudioSources() async =>
      processingState = ProcessingState.idle;
  @override
  Future<void> setSpeed(double value) async => speed = value;
  @override
  Future<void> setLoopMode(LoopMode mode) async {}
  @override
  Future<void> play() async => playing = true;
  @override
  Future<void> pause() async => playing = false;
  @override
  Future<void> seek(Duration position) async {}
  @override
  Future<void> stop() async {
    stopCalls++;
    playing = false;
    processingState = ProcessingState.idle;
  }

  @override
  Future<void> dispose() => _states.close();
}

String _plain(WidgetTester tester, String key) =>
    tester.widget<Text>(find.byKey(ValueKey(key))).textSpan!.toPlainText();

/// Unfolds «Почему здесь» of a rule's card.
Future<void> _more(WidgetTester tester, String code) async {
  final more = find.byKey(ValueKey('tajweed-more-$code'));
  await tester.ensureVisible(more);
  await tester.pump();
  await tester.tap(more);
  await tester.pump(const Duration(milliseconds: 200));
}
