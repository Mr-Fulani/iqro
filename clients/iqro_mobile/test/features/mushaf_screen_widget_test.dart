import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:iqro_mobile/app/providers.dart';
import 'package:iqro_mobile/core/audio/audio_controller.dart';
import 'package:iqro_mobile/core/auth/account_scope.dart';
import 'package:iqro_mobile/core/auth/auth_session.dart';
import 'package:iqro_mobile/core/config/app_config.dart';
import 'package:iqro_mobile/core/theme/iqro_theme.dart';
import 'package:iqro_mobile/core/platform/reader_haptics.dart';
import 'package:iqro_mobile/core/storage/local_database.dart';
import 'package:iqro_mobile/core/storage/preferences_store.dart';
import 'package:iqro_mobile/features/audio/audio_models.dart';
import 'package:iqro_mobile/features/audio/mini_player.dart';
import 'package:iqro_mobile/features/audio/audio_repository.dart';
import 'package:iqro_mobile/features/plan/plan_repository.dart';
import 'package:iqro_mobile/features/quran/ayah_action_sheet.dart';
import 'package:iqro_mobile/features/quran/foundation_mushaf_page.dart';
import 'package:iqro_mobile/features/quran/mushaf_ayah_excerpt.dart';
import 'package:iqro_mobile/features/quran/mushaf_edition.dart';
import 'package:iqro_mobile/features/quran/mushaf_paper.dart';
import 'package:iqro_mobile/features/quran/mushaf_raster_layout.dart';
import 'package:iqro_mobile/features/quran/mushaf_reciter_sheet.dart';
import 'package:iqro_mobile/features/quran/mushaf_screen.dart';
import 'package:iqro_mobile/features/quran/native_mushaf_page.dart';
import 'package:iqro_mobile/features/quran/quran_models.dart';
import 'package:iqro_mobile/features/quran/quran_repository.dart';
import 'package:iqro_mobile/features/quran/rub_mark.dart';
import 'package:iqro_mobile/features/tajweed/tajweed_models.dart';
import 'package:iqro_mobile/l10n/generated/app_localizations.dart';
import 'package:just_audio/just_audio.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'tajweed_test_data.dart';

void main() {
  testWidgets(
    'the ayah menu opens bookmarks and jumps to the mapped Mushaf page',
    (tester) async {
      final harness = await _pump(tester, bookmarks: {'5:84'});
      await _tapAyah(tester, .35);
      await _openBookmarks(tester);
      expect(find.byKey(const ValueKey('bookmark-5-84')), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('bookmark-5-84')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pump();
      expect(harness.quran.mappedAyah, (5, 84));
      expect(find.text('Страница 123'), findsOneWidget);
      expect(find.text('Аят 5:84'), findsOneWidget);
      expect(harness.quran.saved.last, 84);
      expect(find.text('Закладки'), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('the bottom left opens the text, the ayah menu holds the rest of '
      'the old reader menu', (tester) async {
    await _pump(tester);
    await _tapAyah(tester, .35);
    expect(find.byIcon(Icons.more_horiz), findsNothing);
    expect(find.byKey(const ValueKey('mushaf-open-text')), findsOneWidget);
    expect(find.byTooltip('Текст'), findsOneWidget);
    await _openAyahMenu(tester);
    for (final key in <String>[
      'mushaf-zoom',
      'mushaf-bookmarks',
      'mushaf-edition',
      'mushaf-notes',
    ]) {
      await tester.ensureVisible(find.byKey(ValueKey(key)));
      expect(find.byKey(ValueKey(key)), findsOneWidget, reason: key);
    }
    // «Сейчас играет» led to the Audio tab's player, not the Mushaf's.
    expect(find.byKey(const ValueKey('mushaf-now-playing')), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('the moon turns the page dark, the choice is remembered', (
    tester,
  ) async {
    await _pump(tester);
    Color? paper() =>
        tester.widget<Scaffold>(find.byType(Scaffold).first).backgroundColor;
    Finder filtered() => find.ancestor(
      of: find.byType(NativeMushafPage),
      matching: find.byWidgetPredicate(
        (widget) =>
            widget is ColorFiltered && widget.colorFilter == mushafNightFilter,
      ),
    );
    expect(paper(), mushafPaperColor);
    expect(filtered(), findsNothing);
    await _tapAyah(tester, .35);
    expect(find.byTooltip('Ночной режим'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('mushaf-night')));
    await tester.pump();
    // Dark paper, light ink.
    expect(paper()!.computeLuminance(), lessThan(.02));
    expect(
      mushafNightColor(mushafInkColor).computeLuminance(),
      greaterThan(.5),
    );
    expect(filtered(), findsWidgets);
    final preferences = await SharedPreferences.getInstance();
    expect(preferences.getBool('mushaf_night'), isTrue);
    expect(find.byTooltip('Светлая страница'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('mushaf-night')));
    await tester.pump();
    expect(paper(), mushafPaperColor);
    expect(filtered(), findsNothing);
    expect(preferences.getBool('mushaf_night'), isFalse);
    expect(tester.takeException(), isNull);
  });

  // The owner's iPhone, 29.11.2026: the moon opened another page. The colour
  // filter came and went around the pages, which were then built anew and
  // opened where the Mushaf had first been opened.
  testWidgets('the moon keeps the page that is open', (tester) async {
    await _pump(tester);
    PageController controller() =>
        tester.widget<PageView>(find.byType(PageView)).controller!;
    controller().jumpToPage(129);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    final page = tester.state(
      find.byWidgetPredicate(
        (widget) => widget is NativeMushafPage && widget.page == 130,
      ),
    );

    for (final night in <bool>[true, false]) {
      // Shown again each time: the page turn above hid the bars.
      if (find
          .byKey(const ValueKey('mushaf-night'))
          .hitTestable()
          .evaluate()
          .isEmpty) {
        await _tapAyah(tester, .35);
      }
      await tester.tap(find.byKey(const ValueKey('mushaf-night')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      final preferences = await SharedPreferences.getInstance();
      expect(preferences.getBool('mushaf_night'), night);
      expect(controller().page, 129);
      expect(find.text('Страница 130'), findsOneWidget);
      // The same page, not one built anew: its zoom and picture stay.
      expect(
        tester.state(
          find.byWidgetPredicate(
            (widget) => widget is NativeMushafPage && widget.page == 130,
          ),
        ),
        same(page),
      );
    }
    expect(tester.takeException(), isNull);
  });

  testWidgets('a Mushaf opened after the night choice is dark at once', (
    tester,
  ) async {
    await _pump(tester, stored: const <String, Object>{'mushaf_night': true});
    expect(
      tester
          .widget<Scaffold>(find.byType(Scaffold).first)
          .backgroundColor!
          .computeLuminance(),
      lessThan(.02),
    );
    expect(tester.takeException(), isNull);
  });

  // Phones on their side, iPhone and Android: the play button joins the
  // bottom row, so the bars cover one row of the page, not two.
  for (final size in const <Size>[Size(852, 393), Size(800, 360)]) {
    testWidgets('on its side ($size) the play button sits in the bottom row', (
      tester,
    ) async {
      await _pump(tester, size: size);
      await tester.tapAt(size.center(Offset.zero));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 250));
      final play = tester.getRect(find.byType(FloatingActionButton));
      final text = tester.getRect(
        find.byKey(const ValueKey('mushaf-open-text')),
      );
      expect(play.center.dy, moreOrLessEquals(text.center.dy, epsilon: 3));
      expect(play.left, greaterThan(text.right));
      expect(size.height - play.top, lessThan(80));
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('upright the play button stays above the bottom row', (
    tester,
  ) async {
    await _pump(tester);
    await _tapAyah(tester, .35);
    final play = tester.getRect(find.byType(FloatingActionButton));
    final text = tester.getRect(find.byKey(const ValueKey('mushaf-open-text')));
    expect(play.bottom, lessThanOrEqualTo(text.top));
    expect(tester.takeException(), isNull);
  });

  testWidgets('the ayah menu opens the choice of the Mushaf', (tester) async {
    const shots = String.fromEnvironment('SCREENSHOT_DIR');
    if (shots.isNotEmpty) {
      // For docs/guides/mushaf-script-in-text: the real interface fonts.
      final fonts =
          '${Platform.environment['FLUTTER_ROOT']}/bin/cache/artifacts/material_fonts';
      for (final (family, file) in [
        ('Roboto', 'Roboto-Regular.ttf'),
        ('Roboto', 'Roboto-Medium.ttf'),
        ('MaterialIcons', 'MaterialIcons-Regular.otf'),
      ]) {
        await (FontLoader(family)..addFont(
              Future.value(
                ByteData.sublistView(File('$fonts/$file').readAsBytesSync()),
              ),
            ))
            .load();
      }
    }
    await _pump(tester);
    await _tapAyah(tester, .35);
    await _openAyahMenu(tester);
    final choose = find.byKey(const ValueKey('mushaf-edition'));
    await tester.ensureVisible(choose);
    await tester.pump();
    expect(
      find.descendant(of: choose, matching: find.text('Выберите Мусхаф')),
      findsOneWidget,
    );
    if (shots.isNotEmpty) {
      // The seal of the item decodes outside the fake clock.
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 300)),
      );
      await tester.pump();
      final view = tester.binding.renderViews.first;
      final bytes = await tester.runAsync(() async {
        final image = await (view.debugLayer! as OffsetLayer).toImage(
          view.paintBounds,
          pixelRatio: 3,
        );
        final data = await image.toByteData(format: ui.ImageByteFormat.png);
        return data!.buffer.asUint8List();
      });
      File('$shots/app-mushaf-menu.png')
        ..createSync(recursive: true)
        ..writeAsBytesSync(bytes!);
    }
    await tester.tap(choose);
    for (var frame = 0; frame < 4; frame++) {
      await tester.pump(const Duration(milliseconds: 200));
    }
    // The menu has closed; the sheet of editions is open.
    expect(choose, findsNothing);
    expect(find.text('Выберите Мусхаф'), findsOneWidget);
    expect(
      find.text('Нажмите на страницу, чтобы рассмотреть её'),
      findsOneWidget,
    );
    // The sheet's offline card has no storage in this harness.
    tester.takeException();
  });

  testWidgets('a swipe reuses the data of the ±2 page window', (tester) async {
    final pageBuilds = <int, int>{};
    await _pump(tester, pageBuilds: pageBuilds);
    await tester.pump(const Duration(milliseconds: 100));
    expect(
      pageBuilds.keys.toSet(),
      containsAll(<int>{120, 121, 122, 123, 124}),
    );

    await tester.fling(find.byType(PageView), const Offset(300, 0), 1500);
    for (var frame = 0; frame < 20; frame++) {
      await tester.pump(const Duration(milliseconds: 50));
    }

    final current = pageBuilds.keys.contains(125) ? 123 : 121;
    for (var page = current - 2; page <= current + 2; page++) {
      expect(pageBuilds[page], 1, reason: 'page $page was rebuilt');
    }
    expect(tester.takeException(), isNull);
  });

  testWidgets('a turned page announces the quarter of a hizb that starts '
      'on it and highlights its first ayah', (tester) async {
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async => null,
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        null,
      ),
    );
    // Every test page holds 5:84 and 5:85; a quarter starts at 5:85.
    await _pump(tester, rubs: const <QuranDivision>[_rub51]);
    await tester.pump(const Duration(milliseconds: 100));
    QuranAyahReference? selected() => tester
        .widget<NativeMushafPage>(find.byType(NativeMushafPage).first)
        .selectedAyah;
    Future<void> turn(Offset by) async {
      await tester.fling(find.byType(PageView), by, 1500);
      for (var frame = 0; frame < 20; frame++) {
        await tester.pump(const Duration(milliseconds: 50));
      }
    }

    double toastOpacity() => tester
        .widget<AnimatedOpacity>(
          find
              .ancestor(
                of: find.byKey(const ValueKey('rub-mark-toast')),
                matching: find.byType(AnimatedOpacity),
              )
              .first,
        )
        .opacity;

    // Opening the Mushaf announces nothing.
    expect(find.byKey(const ValueKey('rub-mark-toast')), findsNothing);

    await turn(const Offset(300, 0));
    expect(find.text('½ Хизб 13'), findsOneWidget);
    expect(selected(), const QuranAyahReference(id: '', surah: 5, ayah: 85));

    await tester.pump(rubMarkDuration);
    await tester.pump(const Duration(milliseconds: 300));
    expect(toastOpacity(), 0);
    expect(selected(), isNull);

    // The test's next page holds the same quarter, so it never left view
    // and is not announced again.
    await turn(const Offset(-300, 0));
    expect(toastOpacity(), 0);
    expect(selected(), isNull);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a fast swipe turns the page instead of feeding the zoom', (
    tester,
  ) async {
    await _pump(tester);
    await tester.pump(const Duration(milliseconds: 100));
    final controller = tester
        .widget<PageView>(find.byType(PageView))
        .controller!;
    final before = controller.page!.round();

    // A fast flick's first sample already passes both the drag slop and
    // InteractiveViewer's pan slop (36 px), which decides the gesture arena.
    final gesture = await tester.startGesture(
      tester.getCenter(find.byType(PageView)),
    );
    await gesture.moveBy(const Offset(60, 0));
    for (var step = 0; step < 4; step++) {
      await tester.pump(const Duration(milliseconds: 8));
      await gesture.moveBy(const Offset(60, 0));
    }
    await gesture.up();
    for (var frame = 0; frame < 20; frame++) {
      await tester.pump(const Duration(milliseconds: 50));
    }

    expect(controller.page!.round(), isNot(before));
    expect(tester.takeException(), isNull);
  });

  testWidgets('empty bookmarks explain how to save an ayah', (tester) async {
    await _pump(tester);
    await _tapAyah(tester, .35);
    await _openBookmarks(tester);
    expect(find.textContaining('Пока нет закладок.'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('bookmark list can retry a failed local read', (tester) async {
    final harness = await _pump(tester, bookmarks: {'5:85'});
    harness.quran.failBookmarkRead = true;
    await _tapAyah(tester, .35);
    await _openBookmarks(tester);
    expect(find.text('Не удалось загрузить закладки'), findsOneWidget);
    harness.quran.failBookmarkRead = false;
    await tester.tap(find.byIcon(Icons.refresh_rounded));
    await tester.pump();
    await tester.pump();
    expect(find.byKey(const ValueKey('bookmark-5-85')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('bookmark icon follows saved ayahs, addition and removal', (
    tester,
  ) async {
    final harness = await _pump(tester, bookmarks: {'5:84'});
    final button = find.byKey(const ValueKey('mushaf-bookmark'));
    expect(tester.widget<IconButton>(button).isSelected, true);
    await _tapAyah(tester, .35);
    expect(tester.widget<IconButton>(button).isSelected, false);
    await tester.tap(button);
    await tester.pump();
    await tester.pump();
    expect(harness.quran.bookmarked, contains('5:85'));
    expect(tester.widget<IconButton>(button).isSelected, true);
    expect(
      find.descendant(
        of: button,
        matching: find.byIcon(Icons.bookmark_rounded),
      ),
      findsOneWidget,
    );
    await tester.tap(button);
    await tester.pump();
    await tester.pump();
    expect(harness.quran.bookmarked, isNot(contains('5:85')));
    expect(tester.widget<IconButton>(button).isSelected, false);
    await _tapAyah(tester, .15);
    expect(tester.widget<IconButton>(button).isSelected, true);
    expect(tester.takeException(), isNull);
  });

  testWidgets('late bookmark save does not mark another selected ayah', (
    tester,
  ) async {
    final harness = await _pump(tester);
    final button = find.byKey(const ValueKey('mushaf-bookmark'));
    await _tapAyah(tester, .35);
    harness.quran.pendingBookmark = Completer<void>();
    await tester.tap(button);
    await tester.pump();
    expect(tester.widget<IconButton>(button).onPressed, isNull);
    await _tapAyah(tester, .15);
    harness.quran.pendingBookmark!.complete();
    await tester.pump();
    await tester.pump();
    expect(find.text('Аят 5:84'), findsOneWidget);
    expect(tester.widget<IconButton>(button).isSelected, false);
    await _tapAyah(tester, .35);
    expect(tester.widget<IconButton>(button).isSelected, true);
    expect(tester.takeException(), isNull);
  });

  testWidgets('failed bookmark removal keeps the filled icon', (tester) async {
    final harness = await _pump(tester, bookmarks: {'5:85'});
    final button = find.byKey(const ValueKey('mushaf-bookmark'));
    await _tapAyah(tester, .35);
    harness.quran.failBookmark = true;
    await tester.tap(button);
    await tester.pump();
    expect(tester.widget<IconButton>(button).isSelected, true);
    expect(tester.widget<IconButton>(button).onPressed, isNotNull);
    expect(tester.takeException(), isNull);
  });
  testWidgets(
    'page dots keep controls visible and vibrate once per actual page change',
    (tester) async {
      final vibrations = <MethodCall>[];
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        ReaderHaptics.channel,
        (call) async {
          vibrations.add(call);
          return 'played';
        },
      );
      addTearDown(
        () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          ReaderHaptics.channel,
          null,
        ),
      );
      await _pump(tester);
      expect(vibrations, isEmpty);
      await _tapAyah(tester, .35);
      await tester.tap(find.byKey(const ValueKey('mushaf-page-dot-123')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.text('Страница 123').hitTestable(), findsOneWidget);
      expect(find.byType(FloatingActionButton).hitTestable(), findsOneWidget);
      expect(vibrations, hasLength(1));
      expect(vibrations.single.method, 'pageTick');
      await tester.tap(find.byKey(const ValueKey('mushaf-page-dot-123')));
      await tester.pump();
      expect(vibrations, hasLength(1));
      await tester.drag(find.byType(PageView), const Offset(600, 0));
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.byType(FloatingActionButton).hitTestable(), findsNothing);
      expect(vibrations, hasLength(2));
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets(
    'tap selects without autoplay, round play button plays only that ayah',
    (tester) async {
      final harness = await _pump(tester);
      expect(find.byType(FloatingActionButton).hitTestable(), findsNothing);
      await _tapAyah(tester, .35);
      expect(find.text('Аят 5:85'), findsOneWidget);
      expect(find.byType(FloatingActionButton).hitTestable(), findsOneWidget);
      expect(harness.controller.ranges, isEmpty);
      await tester.tap(find.byType(FloatingActionButton));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(harness.controller.ranges, <(int?, int?)>[(85, 85)]);
      expect(harness.audio.requestedSurah, 5);
      expect(harness.quran.saved.last, 85);
      expect(find.byType(FloatingActionButton), findsNothing);
      await tester.tap(find.byKey(const ValueKey('mini-player-play-toggle')));
      await tester.pump();
      expect(harness.controller.toggles, 1);
      expect(harness.controller.ranges, hasLength(1));
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('the player folds by a swipe and changes the Mushaf reciter '
      'from its name, keeping the ayah', (tester) async {
    final harness = await _pump(tester);
    Recitation timed(String id, String name, String style) => Recitation(
      id: id,
      code: id,
      reciter: Reciter.fromJson(<String, Object?>{
        'id': id,
        'slug': id,
        'name_ru': name,
      }),
      style: style,
      timingsAvailable: true,
      timingsComplete: true,
      surahCount: 114,
      streamAllowed: true,
      offlineDownloadAllowed: false,
    );
    harness.audio.more = <Recitation>[
      timed('yasser', 'Ясир ад-Дусари', 'murattal'),
      timed('basit', 'Абдуль-Басит', 'mujawwad'),
    ];
    await _tapAyah(tester, .35);
    await tester.tap(find.byType(FloatingActionButton));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(harness.controller.ranges, <(int?, int?)>[(85, 85)]);
    expect(find.byTooltip('Предыдущая сура'), findsNothing);
    expect(find.byTooltip('Следующая сура'), findsNothing);
    expect(find.byTooltip('Закрыть'), findsNothing);

    await tester.fling(
      find.byKey(const ValueKey('mini-player-bar')),
      const Offset(0, 80),
      800,
    );
    await _settle(tester);
    expect(find.byType(IqroMiniPlayer), findsNothing);
    expect(find.byType(FloatingActionButton).hitTestable(), findsOneWidget);
    // The sound plays on; the round button pauses it and brings the bar back.
    expect(harness.controller.state.playing, isTrue);
    await tester.tap(find.byType(FloatingActionButton));
    await tester.pump();
    expect(harness.controller.toggles, 1);
    expect(find.byType(IqroMiniPlayer), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('mini-player-play-toggle')));
    await tester.pump();
    expect(harness.controller.state.playing, isTrue);

    await tester.tap(find.byKey(const ValueKey('mushaf-player-reciter')));
    await _settle(tester);
    expect(find.text('Чтец Мусхафа'), findsOneWidget);
    double top(String name) => tester
        .getTopLeft(
          find.descendant(
            of: find.byType(MushafReciterSheet),
            matching: find.text(name),
          ),
        )
        .dy;
    expect(top('Абдуль-Басит'), lessThan(top('Тестовый чтец')));
    expect(top('Тестовый чтец'), lessThan(top('Ясир ад-Дусари')));
    await tester.enterText(
      find.byKey(const ValueKey('mushaf-reciter-search')),
      'дусари',
    );
    await tester.pump();
    expect(find.text('Абдуль-Басит'), findsNothing);
    await tester.tap(find.text('Ясир ад-Дусари'));
    await _settle(tester);

    expect(harness.audio.requestedRecitation, 'yasser');
    expect(harness.controller.ranges, <(int?, int?)>[(85, 85), (85, 85)]);
    expect(harness.controller.state.playing, isTrue);
    expect(harness.controller.state.track?.recitationId, 'yasser');
    final container = ProviderScope.containerOf(
      tester.element(find.byType(MushafScreen)),
    );
    expect(container.read(appPreferencesProvider).mushafRecitationId, 'yasser');
    expect(tester.takeException(), isNull);
  });

  test('the play button reads the page by surah runs from the chosen ayah', () {
    const page = <QuranAyahReference>[
      QuranAyahReference(id: '', surah: 4, ayah: 175),
      QuranAyahReference(id: '', surah: 4, ayah: 176),
      QuranAyahReference(id: '', surah: 5, ayah: 1),
      QuranAyahReference(id: '', surah: 5, ayah: 2),
    ];
    expect(mushafPageRuns(page), <MushafPageRun>[
      (surah: 4, start: 175, end: 176),
      (surah: 5, start: 1, end: 2),
    ]);
    expect(
      mushafPageRuns(
        page,
        from: const QuranAyahReference(id: '', surah: 4, ayah: 176),
      ),
      <MushafPageRun>[
        (surah: 4, start: 176, end: 176),
        (surah: 5, start: 1, end: 2),
      ],
    );
    expect(
      mushafPageRuns(
        page,
        from: const QuranAyahReference(id: '', surah: 5, ayah: 2),
      ),
      <MushafPageRun>[(surah: 5, start: 2, end: 2)],
    );
    // An ayah from another page starts at the top of this one.
    expect(
      mushafPageRuns(
        page,
        from: const QuranAyahReference(id: '', surah: 9, ayah: 1),
      ),
      hasLength(2),
    );
  });

  testWidgets('the round button reads the page on from the selected ayah, '
      'repeat holds one ayah, and a page turn stops the sound and folds the '
      'player', (tester) async {
    final harness = await _pump(tester);
    await _tapAyah(tester, .15);
    expect(find.text('Аят 5:84'), findsOneWidget);
    await tester.tap(find.byType(FloatingActionButton));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(harness.controller.ranges, <(int?, int?)>[(84, 85)]);
    expect(find.byType(IqroMiniPlayer), findsOneWidget);
    expect(find.text('1×'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('mushaf-player-repeat')));
    await tester.pump();
    expect(harness.controller.state.repeatEnabled, isTrue);
    expect(harness.controller.ranges.last, (84, 84));
    await tester.tap(find.byKey(const ValueKey('mushaf-player-repeat')));
    await tester.pump();
    expect(harness.controller.state.repeatEnabled, isFalse);
    expect(harness.controller.ranges.last, (84, 85));
    expect(harness.controller.state.playing, isTrue);

    await tester.drag(find.byType(PageView), const Offset(600, 0));
    await _settle(tester);
    expect(harness.controller.state.playing, isFalse);
    expect(find.byType(IqroMiniPlayer), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'another selected ayah cancels an obsolete pending audio request',
    (tester) async {
      final harness = await _pump(tester);
      harness.audio.pending = Completer<List<Recitation>>();
      await _tapAyah(tester, .35);
      await tester.tap(find.byType(FloatingActionButton));
      await tester.pump();
      await _tapAyah(tester, .15);
      harness.audio.pending!.complete(<Recitation>[_recitation]);
      await tester.pump();
      expect(find.text('Аят 5:84'), findsOneWidget);
      expect(harness.controller.ranges, isEmpty);
      expect(harness.audio.requestedSurah, isNull);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('opened from a bookmark it keeps the saved reading place', (
    tester,
  ) async {
    final harness = await _pump(tester, savesReadingPlace: false);
    await tester.pump(const Duration(milliseconds: 600));
    await _tapAyah(tester, .35);
    await tester.pump(const Duration(milliseconds: 600));

    expect(find.text('Аят 5:85'), findsOneWidget);
    expect(harness.quran.saved, isEmpty);
    expect(tester.takeException(), isNull);
  });

  testWidgets('same-ayah second tap hides controls but keeps selection', (
    tester,
  ) async {
    await _pump(tester);
    await _tapAyah(tester, .35);
    await _tapAyah(tester, .35);
    expect(find.byType(FloatingActionButton).hitTestable(), findsNothing);
    expect(find.text('Аят 5:85'), findsOneWidget);
  });

  testWidgets('a coloured tajweed word selects without showing controls', (
    tester,
  ) async {
    await _pump(tester, tajweed: true);
    await _tapTajweedWord(tester, 2);
    expect(find.text('Таджвид в слове'), findsOneWidget);
    expect(find.text('Аят 112:4'), findsOneWidget);
    expect(find.byType(FloatingActionButton).hitTestable(), findsNothing);

    await tester.tap(find.byTooltip('Закрыть'));
    await _settleFoundation(tester);
    expect(find.text('Таджвид в слове'), findsNothing);
    await _tapTajweedWord(tester, 1);
    expect(find.text('Таджвид в слове'), findsNothing);
    expect(find.byType(FloatingActionButton).hitTestable(), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a tap under the lines of a tajweed page toggles the controls', (
    tester,
  ) async {
    await _pump(tester, tajweed: true);
    expect(find.byKey(const ValueKey('mushaf-tajweed-legend')), findsNothing);
    expect(find.byType(ActionChip), findsNothing);
    // Where the rule chips used to be: just above the page number.
    final footer = find
        .byKey(const ValueKey('mushaf-page-footer'))
        .evaluate()
        .map((element) => tester.getRect(find.byWidget(element.widget)))
        .singleWhere((rect) => rect.left == 0);
    final spot = footer.topCenter - const Offset(0, 24);

    await tester.tapAt(spot);
    await _settleFoundation(tester);
    expect(find.byType(FloatingActionButton).hitTestable(), findsOneWidget);
    expect(find.text('Таджвид в слове'), findsNothing);

    await tester.tapAt(spot);
    await _settleFoundation(tester);
    expect(find.byType(FloatingActionButton).hitTestable(), findsNothing);
    expect(tester.takeException(), isNull);
  });

  // The owner's iPhone, 28.11.2026: on the way back to its top the menu was
  // thrown down again and again. Its list was lazy: the ayah picture, dropped
  // once far above, came back as a taller placeholder every time.
  testWidgets('the ayah menu scrolls back to its top without being thrown '
      'back', (tester) async {
    final harness = await _pump(tester, tajweed: true, signedIn: true);
    harness.quran.surahAyahs = const <QuranAyah>[
      QuranAyah(
        id: 'ayah-112-4',
        surahNumber: 112,
        number: 4,
        textUthmani: 'وَلَمْ يَكُن لَّهُۥ كُفُوًا أَحَدٌۢ',
        pages: <int>[1],
      ),
    ];
    await _settleFoundation(tester);
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async => null,
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        null,
      ),
    );
    // The ayah's number opens its menu.
    final canvas = find
        .byWidgetPredicate(
          (widget) =>
              widget is CustomPaint && widget.painter is FoundationPagePainter,
        )
        .evaluate()
        .where((element) {
          final box = element.renderObject! as RenderBox;
          final left = box.localToGlobal(Offset.zero).dx;
          return left >= 0 && left < box.size.width;
        })
        .single;
    final number =
        ((canvas.widget as CustomPaint).painter! as FoundationPagePainter)
            .layout
            .words
            .firstWhere((word) => word.position == null);
    await tester.tapAt(
      (canvas.renderObject! as RenderBox).localToGlobal(number.rect.center),
    );
    await _settleFoundation(tester);
    await _settleFoundation(tester);

    final sheet = find.byType(AyahActionSheet);
    final list = find.descendant(
      of: sheet,
      matching: find.byType(CustomScrollView),
    );
    expect(list, findsOneWidget);
    final picture = find.byType(MushafAyahExcerpt);
    final pictureHeight = tester.getSize(picture).height;
    final position = tester
        .state<ScrollableState>(
          find.descendant(of: list, matching: find.byType(Scrollable)).first,
        )
        .position;
    for (var drag = 0; drag < 3; drag++) {
      await tester.dragFrom(const Offset(180, 600), const Offset(0, -420));
      await _settleFoundation(tester);
    }
    expect(position.pixels, greaterThan(500));

    var before = position.pixels;
    for (var drag = 0; drag < 3; drag++) {
      final finger = await tester.startGesture(const Offset(180, 260));
      for (var move = 0; move < 25; move++) {
        await finger.moveBy(const Offset(0, 14));
        await tester.pump(const Duration(milliseconds: 16));
        await tester.runAsync(() => Future<void>.delayed(Duration.zero));
        expect(position.pixels, lessThanOrEqualTo(before));
        before = position.pixels;
      }
      await finger.up();
      await _settleFoundation(tester);
      before = position.pixels;
    }
    expect(position.pixels, 0);
    expect(tester.getSize(picture).height, pictureHeight);
    expect(tester.takeException(), isNull);
  });

  // The window stood on a transparent sheet: beside an iPhone's Home
  // indicator a strip of the page showed under its straight bottom edge.
  testWidgets('in a surah without ayah timings the ayah menu says that the '
      'whole surah plays', (tester) async {
    final harness = await _pump(tester, tajweed: true, signedIn: true);
    harness.audio.untimed = true;
    harness.quran.surahAyahs = const <QuranAyah>[
      QuranAyah(
        id: 'ayah-112-4',
        surahNumber: 112,
        number: 4,
        textUthmani: 'وَلَمْ يَكُن لَّهُۥ كُفُوًا أَحَدٌۢ',
        pages: <int>[1],
      ),
    ];
    await _settleFoundation(tester);
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async => null,
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        null,
      ),
    );
    final canvas = find
        .byWidgetPredicate(
          (widget) =>
              widget is CustomPaint && widget.painter is FoundationPagePainter,
        )
        .evaluate()
        .where((element) {
          final box = element.renderObject! as RenderBox;
          final left = box.localToGlobal(Offset.zero).dx;
          return left >= 0 && left < box.size.width;
        })
        .single;
    final number =
        ((canvas.widget as CustomPaint).painter! as FoundationPagePainter)
            .layout
            .words
            .firstWhere((word) => word.position == null);
    await tester.tapAt(
      (canvas.renderObject! as RenderBox).localToGlobal(number.rect.center),
    );
    await _settleFoundation(tester);
    await _settleFoundation(tester);
    final note = find.byKey(const ValueKey('ayah-sheet-surah-plays-whole'));
    expect(note, findsNothing);
    await tester.tap(find.text('Слушать'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(note, findsOneWidget);
    expect(
      find.descendant(
        of: find.byType(AyahActionSheet),
        matching: find.text(
          'У этого чтеца в этой суре нет разметки аятов — играет вся сура.',
        ),
      ),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('the ayah menu window reaches the bottom of the screen', (
    tester,
  ) async {
    tester.view.padding = const FakeViewPadding(bottom: 34);
    addTearDown(tester.view.resetPadding);
    await _pump(tester);
    await _openAyahMenu(tester);
    final sheet = find.byType(AyahActionSheet);
    final window = find.ancestor(of: sheet, matching: find.byType(BottomSheet));
    expect(tester.getRect(window.first).bottom, 800);
    expect(
      tester
          .widget<Material>(
            find.descendant(of: window, matching: find.byType(Material)).first,
          )
          .color,
      Theme.of(tester.element(sheet)).colorScheme.surface,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('page labels give way to the reader controls', (tester) async {
    await _pump(tester);
    // Every built page (the current one and its neighbours) follows suit.
    Set<double> opacity(String key) => tester
        .widgetList<AnimatedOpacity>(find.byKey(ValueKey(key)))
        .map((label) => label.opacity)
        .toSet();

    await _tapAyah(tester, .35);
    expect(find.byType(FloatingActionButton).hitTestable(), findsOneWidget);
    expect(opacity('mushaf-page-header'), {0.0});
    expect(opacity('mushaf-page-footer'), {0.0});

    await _tapAyah(tester, .35);
    expect(find.byType(FloatingActionButton).hitTestable(), findsNothing);
    expect(opacity('mushaf-page-header'), {1.0});
    expect(opacity('mushaf-page-footer'), {1.0});
  });

  testWidgets('page labels are Arabic in a Russian interface', (tester) async {
    await _pump(tester, pageNames: true);
    Finder label(String key, String text) => find.descendant(
      of: find.byKey(ValueKey(key)),
      matching: find.text(text),
    );

    expect(label('mushaf-page-header', 'سورة المائدة'), findsWidgets);
    expect(label('mushaf-page-header', 'الجزء ٧'), findsWidgets);
    expect(label('mushaf-page-footer', '١٢٢'), findsOneWidget);
    expect(label('mushaf-page-header', 'Аль-Маида'), findsNothing);
    // As large as the site's labels on a phone, not the 14 px body text.
    for (final text in <String>['سورة المائدة', 'الجزء ٧', '١٢٢']) {
      final size = tester.widget<Text>(find.text(text).first).style?.fontSize;
      expect(size, 16, reason: text);
    }
  });
}

/// The ayah menu, from a long press on the ayah (also the button at the
/// bottom right, while the controls show).
Future<void> _openAyahMenu(WidgetTester tester) async {
  // The menu hides the system bars first; the test has no platform for it.
  tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
    SystemChannels.platform,
    (call) async => null,
  );
  addTearDown(
    () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      null,
    ),
  );
  final detector = find
      .byWidgetPredicate(
        (w) => w is GestureDetector && w.onLongPressStart != null,
      )
      .first;
  final box = tester.renderObject<RenderBox>(detector);
  final layout = MushafRasterLayout.page(
    page: _page(122),
    size: box.size,
    portrait: true,
  );
  await tester.longPressAt(
    box.localToGlobal(layout.displayPoint(const Offset(.5, .35))),
  );
  for (var frame = 0; frame < 4; frame++) {
    await tester.pump(const Duration(milliseconds: 200));
  }
}

/// Bookmarks, from the ayah menu: the old reader menu is gone.
Future<void> _openBookmarks(WidgetTester tester) async {
  await _openAyahMenu(tester);
  final bookmarks = find.byKey(const ValueKey('mushaf-bookmarks'));
  await tester.ensureVisible(bookmarks);
  await tester.pump();
  await tester.tap(bookmarks);
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 400));
}

Future<void> _tapAyah(WidgetTester tester, double y) async {
  final detector = find
      .byWidgetPredicate(
        (w) => w is GestureDetector && w.onLongPressStart != null,
      )
      .first;
  final box = tester.renderObject<RenderBox>(detector);
  final layout = MushafRasterLayout.page(
    page: _page(122),
    size: box.size,
    portrait: true,
  );
  await tester.tapAt(box.localToGlobal(layout.displayPoint(Offset(.5, y))));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 250));
}

Future<void> _tapTajweedWord(WidgetTester tester, int position) async {
  final canvas = find
      .byWidgetPredicate(
        (widget) =>
            widget is CustomPaint && widget.painter is FoundationPagePainter,
      )
      .evaluate()
      .where((element) {
        final box = element.renderObject! as RenderBox;
        final left = box.localToGlobal(Offset.zero).dx;
        return left >= 0 && left < box.size.width;
      })
      .single;
  final painter =
      (canvas.widget as CustomPaint).painter! as FoundationPagePainter;
  final word = painter.layout.words.firstWhere(
    (word) => word.position == position,
  );
  await tester.tapAt(
    (canvas.renderObject! as RenderBox).localToGlobal(word.rect.center),
  );
  await _settleFoundation(tester);
}

/// The page font loads on the real clock; let it finish between frames.
Future<void> _settleFoundation(WidgetTester tester) async {
  for (var frame = 0; frame < 6; frame++) {
    await tester.runAsync(() => Future<void>.delayed(Duration.zero));
    await tester.pump(const Duration(milliseconds: 100));
  }
}

Map<String, Object?> _foundationPage(int number) => {
  'mushaf_id': 19,
  'page_number': number,
  'pages_count': 604,
  'lines_per_page': 15,
  'source_checksum_sha256': 'a' * 64,
  'verse_mapping': {'112': '4'},
  'rendering': {
    'available': true,
    'version': 2,
    'mode': 'page-font',
    'native_font_url': 'https://verses.quran.foundation/fonts/quran/p.ttf',
  },
  'words': page604Words,
};

Future<File> _font(Uri uri, String version) async =>
    File('assets/fonts/AmiriQuran-Regular.ttf');

Future<({_Audio controller, _AudioRepository audio, _Quran quran})> _pump(
  WidgetTester tester, {
  Set<String> bookmarks = const {},
  Map<int, int>? pageBuilds,
  bool savesReadingPlace = true,
  bool tajweed = false,
  bool pageNames = false,
  List<QuranDivision> rubs = const <QuranDivision>[],
  Map<String, Object> stored = const <String, Object>{},
  Size size = const Size(360, 800),
  bool signedIn = false,
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = size;
  addTearDown(tester.view.resetDevicePixelRatio);
  addTearDown(tester.view.resetPhysicalSize);
  SharedPreferences.setMockInitialValues(stored);
  final store = PreferencesStore(await SharedPreferences.getInstance());
  final database = _Database();
  final plan = _Plan();
  final quran = _Quran(database.accountScope)..bookmarked.addAll(bookmarks);
  final audio = _AudioRepository();
  final controller = _Audio();
  if (tajweed) {
    // Every page shares one font; loaded once here, the pages find it ready.
    await tester.runAsync(
      () => loadFoundationPageResources(
        MushafPageData.fromFoundation(_foundationPage(1)).foundation!,
        _font,
      ),
    );
  }
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        if (tajweed) ...[
          selectedMushafIdentityProvider.overrideWithValue(
            MushafIdentity.defaultEdition,
          ),
          mushafPageProvider.overrideWith(
            (ref, page) async =>
                MushafPageData.fromFoundation(_foundationPage(page)),
          ),
          tajweedRulesProvider.overrideWith(
            (ref) async => TajweedReference.fromJson(tajweedRulesJson),
          ),
          tajweedPageProvider.overrideWith(
            (ref, page) async => TajweedPage.fromJson({
              ...tajweedPage604Json,
              'page_number': page,
            }, page),
          ),
        ],
        sessionProvider.overrideWith(
          (ref) => signedIn ? _SignedIn() : _SignedOut(),
        ),
        localDatabaseProvider.overrideWithValue(database),
        activeAccountScopeKeyProvider.overrideWith(
          (ref) => accountScopeKey(database.accountScope.current!),
        ),
        appConfigProvider.overrideWithValue(
          const AppConfig(
            apiBaseUrl: 'https://iqro.forum',
            environment: 'production',
            fallbackDownloadUrl: 'https://iqro.forum',
          ),
        ),
        appPreferencesProvider.overrideWith(
          (ref) => AppPreferencesController(store, plan),
        ),
        planRepositoryProvider.overrideWithValue(plan),
        quranRepositoryProvider.overrideWithValue(quran),
        if (!tajweed)
          mushafPageProvider.overrideWith((ref, page) async {
            pageBuilds?.update(page, (count) => count + 1, ifAbsent: () => 1);
            return _page(page);
          }),
        quranCatalogProvider.overrideWith(
          (ref) async => QuranCatalog(
            surahs: pageNames ? const <Surah>[_maida] : const <Surah>[],
            fromCache: true,
          ),
        ),
        quranJuzProvider.overrideWith(
          (ref) async =>
              pageNames ? const <QuranDivision>[_juz7] : <QuranDivision>[],
        ),
        quranRubElHizbProvider.overrideWith((ref) async => rubs),
        audioRepositoryProvider.overrideWithValue(audio),
        audioControllerProvider.overrideWith((ref) => controller),
        recitersProvider.overrideWith((ref) async => <Reciter>[_reciter]),
      ],
      child: MaterialApp(
        theme: IqroTheme.dark(),
        locale: const Locale('ru'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: MushafScreen(
          initialPage: 122,
          surah: 5,
          ayah: 84,
          savesReadingPlace: savesReadingPlace,
        ),
      ),
    ),
  );
  await tester.pump();
  await tester.pump();
  if (tajweed) await _settleFoundation(tester);
  return (controller: controller, audio: audio, quran: quran);
}

const _maida = Surah(
  id: '5',
  number: 5,
  nameAr: 'المائدة',
  nameEn: "Al-Ma'ida",
  nameRu: 'Аль-Маида',
  ayahCount: 120,
  revelationType: 'medinan',
);

const _rub51 = QuranDivision(
  number: 51,
  startAyah: QuranAyahReference(id: '', surah: 5, ayah: 85),
  endAyah: QuranAyahReference(id: '', surah: 5, ayah: 108),
  startPage: 122,
  endPage: 124,
  hizbNumber: 13,
  quarterNumber: 3,
);

const _juz7 = QuranDivision(
  number: 7,
  startAyah: QuranAyahReference(id: '', surah: 5, ayah: 82),
  endAyah: QuranAyahReference(id: '', surah: 6, ayah: 110),
  startPage: 121,
  endPage: 141,
);

MushafPageData _page(int number) => MushafPageData(
  number: number,
  contentVersion: 'v1',
  checksumSha256: '',
  imageWidth: 900,
  imageHeight: 1380,
  assets: const <MushafAsset>[
    MushafAsset(url: 'https://example.test/page.webp', width: 2700, sha256: ''),
  ],
  regions: <MushafAyahRegion>[
    for (final (ayah, y) in <(int, double)>[(84, .1), (85, .3)])
      MushafAyahRegion(
        id: '$ayah',
        ayah: QuranAyahReference(id: '', surah: 5, ayah: ayah),
        readingOrder: ayah,
        polygon: const [],
        x: .1,
        y: y,
        width: .8,
        height: .1,
      ),
  ],
);

/// The pages keep a spinner going, so frames are pumped for a fixed time.
Future<void> _settle(WidgetTester tester) async {
  for (var frame = 0; frame < 10; frame++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

class _Database implements LocalDatabase {
  @override
  final accountScope = AccountScope.forTesting('reader');
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Quran implements QuranRepository {
  _Quran(this.scope);
  final AccountScope scope;
  final saved = <int>[];
  final bookmarked = <String>{};
  Completer<void>? pendingBookmark;
  bool failBookmark = false;
  bool failBookmarkRead = false;
  (int, int)? mappedAyah;
  @override
  Future<int> pageForAyah(int surah, int ayah, {required int fallback}) async {
    mappedAyah = (surah, ayah);
    return 123;
  }

  @override
  Future<List<Map<String, Object?>>> bookmarks({
    AccountScopeSnapshot? accountScope,
  }) async {
    if (failBookmarkRead) throw StateError('read failed');
    return bookmarked.map((key) {
      final parts = key.split(':');
      return <String, Object?>{
        'surah': int.parse(parts[0]),
        'ayah': int.parse(parts[1]),
      };
    }).toList();
  }

  @override
  Future<bool> isBookmarked(
    int surah,
    int ayah, {
    AccountScopeSnapshot? accountScope,
  }) async => bookmarked.contains('$surah:$ayah');
  @override
  Future<bool> toggleBookmark(
    int surah,
    int ayah, {
    int? page,
    AccountScopeSnapshot? accountScope,
  }) async {
    if (pendingBookmark != null) await pendingBookmark!.future;
    if (failBookmark) throw StateError('write failed');
    final key = '$surah:$ayah';
    if (bookmarked.remove(key)) return false;
    bookmarked.add(key);
    return true;
  }

  final pendingImage = Completer<File>();
  @override
  QuranRepository forMushaf(MushafIdentity identity) => this;
  @override
  QuranRepository withFoundationVersion(String version) => this;
  @override
  Future<AccountScopeSnapshot> captureAccount() => scope.capture();
  @override
  Future<ReadingPosition> position({
    AccountScopeSnapshot? accountScope,
  }) async => const ReadingPosition(
    edition: 'madani-hafs',
    entityId: 'position',
    surah: 5,
    ayah: 84,
    page: 122,
    revision: 1,
  );
  @override
  Future<void> savePosition({
    required int surah,
    required int ayah,
    required int page,
    AccountScopeSnapshot? accountScope,
  }) async {
    saved.add(ayah);
  }

  @override
  Future<File> cachedMushafPageAsset(MushafPageData page, MushafAsset asset) =>
      pendingImage.future;
  @override
  Future<File> foundationAsset(Uri uri, String version) => _font(uri, version);

  /// The ayah menu shows its list only once the surah's ayahs are read, and
  /// then draws the ayah from its page.
  List<QuranAyah>? surahAyahs;
  @override
  Future<List<QuranAyah>> ayahs(int surah, {bool forceRefresh = false}) async =>
      surahAyahs ?? (throw StateError('no ayahs'));
  @override
  String get foundationVersion => '2';
  @override
  Future<Map<String, List<int>>> foundationPageIndex() async => {
    for (final ayah in surahAyahs ?? (throw StateError('no ayahs')))
      '${ayah.surahNumber}:${ayah.number}': ayah.pages,
  };
  @override
  Future<MushafPageData> mushafPage(
    int page, {
    bool forceRefresh = false,
  }) async => surahAyahs == null
      ? throw StateError('no page')
      : MushafPageData.fromFoundation(_foundationPage(page));
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Plan implements PlanRepository {
  @override
  ReadingSessionRecorder startReadingSession({
    required AccountScopeSnapshot accountScope,
    DateTime Function()? clock,
  }) => _Recorder();
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Recorder implements ReadingSessionRecorder {
  @override
  void observe({required int page, required int surah, required int ayah}) {}
  @override
  Future<void> finish() async {}
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

final _reciter = Reciter.fromJson(<String, Object?>{
  'id': 'test-reciter',
  'name_ru': 'Тестовый чтец',
});
final _recitation = Recitation(
  id: 'test-recitation',
  code: 'test',
  reciter: _reciter,
  style: 'murattal',
  timingsAvailable: true,
  timingsComplete: true,
  surahCount: 114,
  streamAllowed: true,
  offlineDownloadAllowed: false,
);

class _AudioRepository implements AudioRepository {
  Completer<List<Recitation>>? pending;
  int? requestedSurah;

  /// Plays like a reciter whose timings were withheld for every surah.
  bool untimed = false;
  String? requestedRecitation;
  var more = const <Recitation>[];
  @override
  Future<List<Recitation>> recitations({
    String? reciterId,
    bool forceRefresh = false,
  }) async => pending == null
      ? <Recitation>[_recitation, ...more]
      : await pending!.future;

  @override
  Future<List<Recitation>> recitationsForRole(
    AudioRecitationRole role, {
    bool forceRefresh = false,
  }) async => (await recitations(
    forceRefresh: forceRefresh,
  )).where((item) => item.supports(role)).toList(growable: false);

  @override
  Future<SurahPlayback> playback({
    required String recitationId,
    required int surah,
    bool forceRefresh = false,
  }) async {
    requestedSurah = surah;
    requestedRecitation = recitationId;
    return SurahPlayback(
      track: AudioTrack(
        id: 'test-track',
        recitationId: recitationId,
        surah: surah,
        url: 'https://example.test/audio.mp3',
        duration: const Duration(minutes: 5),
        offlineDownloadAllowed: false,
      ),
      // A timed reciter: an untimed surah would play whole and say so.
      segments: untimed
          ? const <AudioSegment>[]
          : <AudioSegment>[
              for (var ayah = 1; ayah <= 286; ayah += 1)
                AudioSegment(
                  ayahId: '$surah:$ayah',
                  surah: surah,
                  ayah: ayah,
                  start: Duration(milliseconds: (ayah - 1) * 1000),
                  end: Duration(milliseconds: ayah * 1000),
                ),
            ],
    );
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Audio extends AudioController {
  _Audio() : super(engine: _Engine());
  final ranges = <(int?, int?)>[];
  var toggles = 0;
  @override
  Future<void> loadPlayback({
    required SurahPlayback playback,
    required Reciter reciter,
    required String surahName,
    AudioPlaybackSource source = AudioPlaybackSource.audio,
    AudioPlaybackChannel? channel,
    int? startAyah,
    int? endAyah,
    bool autoplay = true,
  }) async {
    ranges.add((startAyah, endAyah));
    state = IqroAudioState(
      track: playback.track,
      reciter: reciter,
      source: source,
      channel: channel,
      surahName: surahName,
      playing: autoplay,
      activeAyah: startAyah,
      rangeStartAyah: startAyah,
      rangeEndAyah: endAyah,
    );
  }

  @override
  Future<void> toggle() async {
    toggles++;
    state = state.copyWith(playing: !state.playing);
  }

  @override
  Future<void> toggleRepeat() async {
    state = state.copyWith(repeatEnabled: !state.repeatEnabled);
  }

  @override
  Future<void> setAyahRange(
    int startAyah,
    int endAyah, {
    bool autoplay = true,
  }) async {
    ranges.add((startAyah, endAyah));
    state = state.copyWith(
      playing: autoplay,
      activeAyah: startAyah,
      rangeStartAyah: startAyah,
      rangeEndAyah: endAyah,
    );
  }
}

class _Engine implements IqroAudioEngine {
  @override
  Stream<PlayerState> get playerStateStream => const Stream.empty();
  @override
  Stream<Duration> get positionStream => const Stream.empty();
  @override
  Stream<Duration?> get durationStream => const Stream.empty();
  @override
  Stream<PlayerException> get errorStream => const Stream.empty();
  @override
  Future<void> dispose() async {}
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// The owner of the test database: the ayah menu loads only for its account.
class _SignedIn extends StateNotifier<AsyncValue<AuthSession?>>
    implements SessionController {
  _SignedIn()
    : super(
        AsyncData(
          AuthSession(
            accessToken: 'access',
            refreshToken: 'refresh',
            accessExpiresAt: DateTime.utc(2100),
            refreshExpiresAt: DateTime.utc(2100),
            bootstrapGeneration: 1,
            userId: 'reader',
            userStatus: 'guest',
            deviceId: 'device',
          ),
        ),
      );
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _SignedOut extends StateNotifier<AsyncValue<AuthSession?>>
    implements SessionController {
  _SignedOut() : super(const AsyncData(null));
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
