import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:iqro_mobile/core/theme/iqro_theme.dart';
import 'package:iqro_mobile/features/quran/mushaf_paper.dart';
import 'package:iqro_mobile/features/quran/mushaf_script.dart';
import 'package:iqro_mobile/features/quran/quran_models.dart';
import 'package:iqro_mobile/features/quran/reader_screen.dart';
import 'package:iqro_mobile/l10n/generated/app_localizations.dart';

void main() {
  Rect? sharedFrom;
  var shared = 0;

  Future<void> pump(
    WidgetTester tester, {
    required int surah,
    required String text,
    bool active = false,
    ThemeData? theme,
    MushafAyahScript? script,
    QuranAyahTafsir? tafsir,
    bool? showTafsir,
    int? tafsirGroupStart,
    ValueChanged<int>? onOpenTafsirGroup,
  }) async {
    shared = 0;
    sharedFrom = null;
    await tester.pumpWidget(
      MaterialApp(
        theme: theme ?? IqroTheme.light(),
        locale: const Locale('ru'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: SingleChildScrollView(
            child: ReaderAyahCard(
              script: script,
              ayah: QuranAyah(
                id: '$surah:1',
                surahNumber: surah,
                number: 1,
                textUthmani: text,
                pages: const <int>[2],
              ),
              selected: false,
              highlightColorKey: null,
              audioActive: active,
              audioPlaying: active,
              audioLoading: false,
              bookmarked: false,
              showTranslation: true,
              showTafsir: showTafsir ?? tafsir != null,
              translation: const QuranAyahTranslation(
                verseKey: '2:1',
                surah: 2,
                ayah: 1,
                text: 'Алиф. Лям. Мим.',
                footnotes: <String>[],
              ),
              tafsir: tafsir,
              tafsirGroupStart: tafsirGroupStart,
              onOpenTafsirGroup: onOpenTafsirGroup,
              contentLoading: false,
              arabicFontSize: 28,
              arabicLineHeight: 2,
              ayahCount: 286,
              repeatEnabled: false,
              speed: 1.25,
              onSelected: () {},
              onBookmark: () {},
              onPlay: () {},
              onToggleRepeat: active ? () {} : null,
              onCycleSpeed: active ? () {} : null,
              onShare: (origin) {
                shared++;
                sharedFrom = origin;
              },
            ),
          ),
        ),
      ),
    );
  }

  testWidgets('a group explanation is shown once, the next ayahs point to '
      'its first ayah', (tester) async {
    final tafsir = QuranAyahTafsir.fromJson(<String, Object?>{
      'verse_key': '75:17',
      'start_verse_key': '75:16',
      'end_verse_key': '75:19',
      'text': 'Когда Джибрил приносил Пророку откровение…',
    });

    await pump(tester, surah: 75, text: 'لَا', tafsir: tafsir);
    expect(find.text('Тафсир аятов 16–19'), findsOneWidget);
    expect(find.text(tafsir.text), findsOneWidget);

    int? opened;
    await pump(
      tester,
      surah: 75,
      text: 'لَا',
      tafsir: tafsir,
      tafsirGroupStart: 16,
      onOpenTafsirGroup: (ayah) => opened = ayah,
    );
    expect(find.text(tafsir.text), findsNothing);
    await tester.tap(find.text('Тафсир аятов 16–19 — см. аят 16'));
    expect(opened, 16);
  });

  testWidgets('with no tafsir for the ayah (none in the language, or none '
      'without the network) the card keeps its text and translation and has '
      'no empty block', (tester) async {
    await pump(tester, surah: 2, text: 'الٓمٓ', showTafsir: true);

    expect(find.byKey(const ValueKey('reader-ayah-1')), findsOneWidget);
    expect(find.text('Алиф. Лям. Мим.'), findsOneWidget);
    expect(find.byKey(const ValueKey('reader-tafsir-1')), findsNothing);
    expect(find.text('Тафсир'), findsNothing);
    expect(
      find.text('Тафсир появится после выбора одобренной редакции.'),
      findsNothing,
    );
  });

  testWidgets('a short tafsir is shown whole; a long one opens with its '
      'first lines and a button for the rest', (tester) async {
    QuranAyahTafsir tafsir(String text) =>
        QuranAyahTafsir.fromJson(<String, Object?>{
          'verse_key': '2:1',
          'start_verse_key': '2:1',
          'end_verse_key': '2:1',
          'text': text,
        });
    Text body(String text) => tester.widget<Text>(find.text(text));

    const short = 'Отдельные буквы в начале суры.';
    await pump(tester, surah: 2, text: 'الٓمٓ', tafsir: tafsir(short));
    expect(body(short).maxLines, isNull);
    expect(find.text('Читать полностью'), findsNothing);

    final long = List<String>.filled(
      60,
      'Это длинное объяснение аята.',
    ).join(' ');
    await pump(tester, surah: 2, text: 'الٓمٓ', tafsir: tafsir(long));
    expect(body(long).maxLines, 6);

    await tester.ensureVisible(find.text('Читать полностью'));
    await tester.tap(find.text('Читать полностью'));
    await tester.pump();
    expect(body(long).maxLines, isNull);
    expect(find.text('Свернуть'), findsOneWidget);
  });

  testWidgets('a tajweed Mushaf font lies on paper in the dark theme, the '
      'basmala stays above it', (tester) async {
    const script = MushafAyahScript(
      words: <TextSpan>[
        TextSpan(
          text: 'ﱁ',
          style: TextStyle(fontFamily: 'qf-page-2'),
        ),
      ],
      marker: TextSpan(
        text: 'ﱂ',
        style: TextStyle(fontFamily: 'qf-page-2'),
      ),
      colored: true,
    );
    bool paper() => tester
        .widgetList<DecoratedBox>(find.byType(DecoratedBox))
        .any(
          (box) => (box.decoration as BoxDecoration).color == mushafPaperColor,
        );
    const text = 'بِسْمِ ٱللَّهِ ٱلرَّحْمَٰنِ ٱلرَّحِيمِ الٓمٓ';

    await pump(tester, surah: 2, text: text, script: script);
    final ayah = tester.widget<Text>(
      find.byKey(const ValueKey('reader-ayah-1')),
    );
    expect(ayah.textSpan!.toPlainText(), 'ﱁ\u00A0ﱂ');
    expect(find.text('بِسْمِ ٱللَّهِ ٱلرَّحْمَٰنِ ٱلرَّحِيمِ'), findsOneWidget);
    expect(paper(), isFalse);

    await pump(
      tester,
      surah: 2,
      text: text,
      script: script,
      theme: IqroTheme.dark(),
    );
    // The theme changes over a moment.
    await tester.pumpAndSettle();
    expect(paper(), isTrue);
    expect(
      tester
          .widget<Text>(find.byKey(const ValueKey('reader-ayah-1')))
          .textSpan!
          .style!
          .color,
      mushafInkColor,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('the basmala before a surah stands on its own line', (
    tester,
  ) async {
    await pump(
      tester,
      surah: 2,
      text: 'بِسْمِ ٱللَّهِ ٱلرَّحْمَٰنِ ٱلرَّحِيمِ الٓمٓ',
    );

    expect(find.text('بِسْمِ ٱللَّهِ ٱلرَّحْمَٰنِ ٱلرَّحِيمِ'), findsOneWidget);
    expect(find.text('الٓمٓ  ﴿١﴾'), findsOneWidget);
    expect(find.text('Алиф. Лям. Мим.'), findsOneWidget);
  });

  testWidgets('al-Fatiha keeps the basmala as its first ayah', (tester) async {
    await pump(
      tester,
      surah: 1,
      text: 'بِسْمِ ٱللَّهِ ٱلرَّحْمَٰنِ ٱلرَّحِيمِ',
    );

    expect(
      find.text('بِسْمِ ٱللَّهِ ٱلرَّحْمَٰنِ ٱلرَّحِيمِ  ﴿١﴾'),
      findsOneWidget,
    );
  });

  testWidgets('the bar holds the actions and the place in the surah', (
    tester,
  ) async {
    await pump(tester, surah: 2, text: 'الٓمٓ');

    for (final tooltip in <String>['Слушать', 'Повтор', 'Избранное']) {
      expect(find.byTooltip(tooltip), findsOneWidget, reason: tooltip);
    }
    expect(find.text('1/286'), findsOneWidget);
    // Repeat and speed act on this ayah only while it plays.
    expect(
      tester
          .widget<IconButton>(find.widgetWithIcon(IconButton, Icons.repeat))
          .onPressed,
      isNull,
    );
    expect(
      tester
          .widget<TextButton>(find.widgetWithText(TextButton, '1.25×'))
          .onPressed,
      isNull,
    );

    await tester.tap(find.byTooltip('Поделиться аятом'));
    expect(shared, 1);
    expect(sharedFrom, isNotNull);

    await pump(tester, surah: 2, text: 'الٓمٓ', active: true);
    expect(find.byTooltip('Пауза'), findsOneWidget);
    expect(
      tester
          .widget<TextButton>(find.widgetWithText(TextButton, '1.25×'))
          .onPressed,
      isNotNull,
    );
  });

  testWidgets('dark theme writes the Arabic in warm ivory', (tester) async {
    await pump(tester, surah: 2, text: 'الٓمٓ', theme: IqroTheme.dark());

    final arabic = tester.widget<Text>(
      find.byKey(const ValueKey('reader-ayah-1')),
    );
    expect(arabic.style?.color, const Color(0xFFEFE6CF));
  });
}
