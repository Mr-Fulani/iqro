import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:iqro_mobile/app/providers.dart';
import 'package:iqro_mobile/features/quran/foundation_mushaf_page.dart';
import 'package:iqro_mobile/features/quran/native_mushaf_page.dart';
import 'package:iqro_mobile/features/quran/quran_models.dart';
import 'package:iqro_mobile/features/quran/quran_repository.dart';
import 'package:iqro_mobile/l10n/generated/app_localizations.dart';

// The owner's iPhone, 29.11.2026: with the phone on its side the page is
// taller than the screen, and the ayah being recited went out of sight.
void main() {
  testWidgets('on its side the page scrolls to the ayah being recited', (
    tester,
  ) async {
    final playing = await _pump(tester, const Size(800, 400));
    final viewport = tester.getRect(find.byType(InteractiveViewer));
    expect(_ayah(tester, 14).top, greaterThan(viewport.bottom));

    playing.value = _reference(14);
    await _settle(tester);
    expect(_within(viewport, _ayah(tester, 14)), isTrue);

    // Back up the page, to an ayah above the screen.
    playing.value = _reference(2);
    await _settle(tester);
    expect(_within(viewport, _ayah(tester, 2)), isTrue);
    expect(tester.takeException(), isNull);
  });

  testWidgets('an ayah already in sight leaves the page where it is', (
    tester,
  ) async {
    final playing = await _pump(tester, const Size(800, 400));
    final before = tester.getRect(find.byType(FoundationMushafPageContent));
    playing.value = _reference(2);
    await _settle(tester);
    expect(tester.getRect(find.byType(FoundationMushafPageContent)), before);
  });

  testWidgets('a page scrolled by hand is left alone until the next ayah', (
    tester,
  ) async {
    final playing = await _pump(tester, const Size(800, 400));
    final viewport = tester.getRect(find.byType(InteractiveViewer));
    playing.value = _reference(14);
    await _settle(tester);

    await tester.dragFrom(viewport.center, const Offset(0, 300));
    await _settle(tester);
    final byHand = tester.getRect(find.byType(FoundationMushafPageContent));
    expect(_within(viewport, _ayah(tester, 14)), isFalse);
    // Nothing pulls it back while the same ayah sounds.
    await tester.pump(const Duration(seconds: 3));
    expect(tester.getRect(find.byType(FoundationMushafPageContent)), byHand);

    playing.value = _reference(15);
    await _settle(tester);
    expect(_within(viewport, _ayah(tester, 15)), isTrue);
    expect(tester.takeException(), isNull);
  });

  testWidgets('turned on its side while an ayah sounds, the page shows it', (
    tester,
  ) async {
    final playing = await _pump(tester, const Size(400, 900));
    playing.value = _reference(14);
    await _settle(tester);

    tester.view.physicalSize = const Size(800, 400);
    await _settle(tester);
    final viewport = tester.getRect(find.byType(InteractiveViewer));
    expect(_within(viewport, _ayah(tester, 14)), isTrue);
    expect(tester.takeException(), isNull);
  });

  testWidgets('upright the whole page is in sight and never moves', (
    tester,
  ) async {
    final playing = await _pump(tester, const Size(400, 900));
    final before = tester.getRect(find.byType(FoundationMushafPageContent));
    playing.value = _reference(14);
    await _settle(tester);
    expect(tester.getRect(find.byType(FoundationMushafPageContent)), before);
  });
  // A Mushaf of page pictures has its own scroller.
  testWidgets('a page picture on its side scrolls to the ayah too', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(800, 400);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    final page = MushafPageData(
      number: 42,
      contentVersion: 'v1',
      checksumSha256: '',
      imageWidth: 900,
      imageHeight: 1380,
      assets: const <MushafAsset>[
        MushafAsset(
          url: 'https://example.test/p.webp',
          width: 2700,
          sha256: '',
        ),
      ],
      regions: <MushafAyahRegion>[
        for (final (ayah, y) in <(int, double)>[(1, .05), (2, .85)])
          MushafAyahRegion(
            id: '$ayah',
            ayah: _reference(ayah),
            readingOrder: ayah,
            polygon: const [],
            x: .1,
            y: y,
            width: .8,
            height: .06,
          ),
      ],
    );
    final playing = ValueNotifier<QuranAyahReference?>(null);
    addTearDown(playing.dispose);
    await tester.pumpWidget(_host(page, playing, _Pictures()));
    await _settle(tester);
    final scroller = find.byType(InteractiveViewer);
    double offset() => -tester
        .widget<InteractiveViewer>(scroller)
        .transformationController!
        .value
        .getTranslation()
        .y;
    expect(offset(), 0);

    playing.value = _reference(2);
    await _settle(tester);
    // The page is 800 wide and 1227 tall; the ayah starts at 85% of it.
    final top = 800 * 1380 / 900 * .85;
    expect(offset(), greaterThan(top - 400));
    expect(offset(), lessThanOrEqualTo(top));
    expect(tester.takeException(), isNull);
  });
}

QuranAyahReference _reference(int ayah) =>
    QuranAyahReference(id: '', surah: 2, ayah: ayah);

/// Where the words of [ayah] are on the screen.
Rect _ayah(WidgetTester tester, int ayah) {
  final canvas = find.byWidgetPredicate(
    (widget) =>
        widget is CustomPaint && widget.painter is FoundationPagePainter,
  );
  final painter =
      tester.widget<CustomPaint>(canvas).painter! as FoundationPagePainter;
  final bounds = painter.layout.words
      .where((word) => word.reference.ayah == ayah)
      .map((word) => word.rect)
      .reduce((a, b) => a.expandToInclude(b));
  final box = tester.renderObject<RenderBox>(canvas);
  return MatrixUtils.transformRect(box.getTransformTo(null), bounds);
}

bool _within(Rect viewport, Rect ayah) =>
    ayah.top >= viewport.top - .5 && ayah.bottom <= viewport.bottom + .5;

Future<void> _settle(WidgetTester tester) async {
  for (var frame = 0; frame < 12; frame++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

/// A page of fifteen lines, one ayah on each.
Future<ValueNotifier<QuranAyahReference?>> _pump(
  WidgetTester tester,
  Size size,
) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = size;
  addTearDown(tester.view.resetDevicePixelRatio);
  addTearDown(tester.view.resetPhysicalSize);
  final page = MushafPageData.fromFoundation({
    'mushaf_id': 19,
    'page_number': 42,
    'pages_count': 604,
    'lines_per_page': 15,
    'source_checksum_sha256': 'f' * 64,
    'verse_mapping': {'2': '1-15'},
    'rendering': {
      'available': true,
      'version': 2,
      'mode': 'page-font',
      'native_font_url': 'https://example.test/follow.ttf',
    },
    'words': [
      for (var line = 1; line <= 15; line++)
        for (final (index, text) in ['وَلَمۡ', 'يَكُن', '٤'].indexed)
          {
            'id': line * 10 + index,
            'verse_key': '2:$line',
            'line_number': line,
            'position_in_verse': index + 1,
            'position_in_page': line * 3 + index,
            'char_type_name': index == 2 ? 'end' : 'word',
            'text': text,
          },
    ],
  });
  // The page font is loaded once outside the fake clock; the page then finds
  // it ready, as on a second opening.
  await tester.runAsync(
    () => loadFoundationPageResources(page.foundation!, _font),
  );
  final playing = ValueNotifier<QuranAyahReference?>(null);
  addTearDown(playing.dispose);
  await tester.pumpWidget(_host(page, playing, _Repository()));
  for (var frame = 0; frame < 6; frame++) {
    await tester.runAsync(() => Future<void>.delayed(Duration.zero));
    await tester.pump(const Duration(milliseconds: 100));
  }
  return playing;
}

Widget _host(
  MushafPageData page,
  ValueNotifier<QuranAyahReference?> playing,
  QuranRepository repository,
) => ProviderScope(
  overrides: [
    selectedMushafRepositoryProvider.overrideWithValue(repository),
    mushafPageProvider(42).overrideWith((ref) async => page),
  ],
  child: MaterialApp(
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    home: Scaffold(
      body: ValueListenableBuilder<QuranAyahReference?>(
        valueListenable: playing,
        builder: (context, value, child) => NativeMushafPage(
          page: 42,
          controller: NativeMushafPageController(),
          selectedAyah: null,
          playingAyah: value,
          onSelectAyah: (_) {},
          onOpenAyah: (_) {},
          onBackgroundTap: () {},
          onScale: (_) {},
        ),
      ),
    ),
  ),
);

Future<File> _font(Uri uri, String version) async =>
    File('assets/fonts/AmiriQuran-Regular.ttf');

class _Repository implements QuranRepository {
  @override
  Future<File> foundationAsset(Uri uri, String version) => _font(uri, version);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// The picture never arrives; the page's place and regions do not need it.
class _Pictures implements QuranRepository {
  @override
  Future<File> cachedMushafPageAsset(MushafPageData page, MushafAsset asset) =>
      Completer<File>().future;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
