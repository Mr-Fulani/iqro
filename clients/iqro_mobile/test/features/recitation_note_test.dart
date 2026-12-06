import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:iqro_mobile/features/quran/reader_flow_screen.dart';
import 'package:iqro_mobile/features/quran/recitation_follow.dart';
import 'package:iqro_mobile/features/quran/recitation_model/follow_core.dart';
import 'package:iqro_mobile/features/quran/recitation_note.dart';
import 'package:iqro_mobile/l10n/generated/app_localizations.dart';

const _hint = RecitationNote(
  'Не слышу. Читайте вслух, ближе к телефону',
  kind: RecitationNoteKind.hint,
  icon: Icons.hearing_disabled_rounded,
  stays: false,
);
const _mistake = RecitationNote(
  'Слово пропущено. Прочитайте его',
  kind: RecitationNoteKind.mistake,
  icon: Icons.error_outline_rounded,
  stays: true,
);

final _card = find.byKey(const ValueKey('recitation-note'));

/// The card over a text of [size], which takes taps.
Widget _over({
  required RecitationNote? note,
  ValueListenable<Rect?>? line,
  Size size = const Size(360, 640),
  double textScale = 1,
  Locale locale = const Locale('ru'),
  VoidCallback? onTap,
}) => MaterialApp(
  locale: locale,
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  supportedLocales: AppLocalizations.supportedLocales,
  home: MediaQuery(
    data: MediaQueryData(size: size, textScaler: TextScaler.linear(textScale)),
    child: Center(
      child: SizedBox.fromSize(
        size: size,
        child: Stack(
          children: <Widget>[
            Positioned.fill(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: onTap,
              ),
            ),
            Positioned.fill(
              child: RecitationNoteCard(note: note, line: line),
            ),
          ],
        ),
      ),
    ),
  ),
);

void main() {
  testWidgets('the card comes with a note, in larger letters, and a note '
      'that does not stay goes by itself', (tester) async {
    await tester.pumpWidget(_over(note: null));
    expect(_card, findsNothing);

    await tester.pumpWidget(_over(note: _hint));
    await tester.pump();
    // Fading in.
    expect(tester.widget<Opacity>(find.byType(Opacity)).opacity, lessThan(1));
    await tester.pumpAndSettle();
    expect(tester.widget<Opacity>(find.byType(Opacity)).opacity, 1);
    expect(find.text(_hint.text), findsOneWidget);
    expect(
      tester.widget<Text>(find.text(_hint.text)).style!.fontSize,
      greaterThanOrEqualTo(16),
    );
    // The text shows through it.
    final box = tester.widget<DecoratedBox>(_card).decoration as BoxDecoration;
    expect(box.color!.a, inInclusiveRange(.8, .95));

    await tester.pump(recitationNoteTime - const Duration(milliseconds: 100));
    expect(_card, findsOneWidget);
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pumpAndSettle();
    expect(_card, findsNothing);

    // The same note again after none: it is told again.
    await tester.pumpWidget(_over(note: null));
    await tester.pumpWidget(_over(note: _hint));
    await tester.pumpAndSettle();
    expect(_card, findsOneWidget);
    // Gone as soon as there is nothing to tell.
    await tester.pumpWidget(_over(note: null));
    await tester.pumpAndSettle();
    expect(_card, findsNothing);
  });

  testWidgets('a note of a word waited on stays until the reader reads on, '
      'in the red of the word', (tester) async {
    await tester.pumpWidget(_over(note: _mistake));
    await tester.pumpAndSettle();
    await tester.pump(recitationNoteTime * 5);
    await tester.pumpAndSettle();
    expect(find.text(_mistake.text), findsOneWidget);
    expect(
      tester.widget<Icon>(find.byIcon(Icons.error_outline_rounded)).color,
      recitationWrong,
    );
    // A hint is not red.
    await tester.pumpWidget(_over(note: _hint));
    await tester.pumpAndSettle();
    expect(
      tester.widget<Icon>(find.byIcon(Icons.hearing_disabled_rounded)).color,
      isNot(recitationWrong),
    );
    // A note that came in place of one that stays goes by itself.
    await tester.pump(recitationNoteTime);
    await tester.pumpAndSettle();
    expect(_card, findsNothing);
  });

  testWidgets('the card keeps clear of the line being read and does not '
      'move with every word', (tester) async {
    final line = ValueNotifier<Rect?>(const Rect.fromLTWH(200, 280, 80, 60));
    addTearDown(line.dispose);
    await tester.pumpWidget(_over(note: _mistake, line: line));
    await tester.pumpAndSettle();
    final host = tester.getRect(find.byType(RecitationNoteCard));
    // At the bottom, over the text.
    final bottom = tester.getRect(_card);
    expect(bottom.bottom, closeTo(host.bottom - 12, .01));
    expect(bottom.width, lessThanOrEqualTo(host.width - 32));

    // Words along the lines in the middle: it stays where it is.
    for (final top in <double>[300, 340, 380]) {
      line.value = Rect.fromLTWH(40, top, 80, 60);
      await tester.pump();
      expect(tester.getRect(_card), bottom);
    }
    // The line being read is under it: it goes to the top.
    Rect lineOnScreen() => line.value!.shift(host.topLeft);
    line.value = Rect.fromLTWH(40, 640 - 12 - bottom.height, 80, 60);
    await tester.pump();
    final top = tester.getRect(_card);
    expect(top.top, closeTo(host.top + 12, .01));
    expect(top.overlaps(lineOnScreen()), isFalse);
    // And stays there while the line is clear of it, lower or higher.
    line.value = const Rect.fromLTWH(40, 300, 80, 60);
    await tester.pump();
    expect(tester.getRect(_card), top);
    // Back down only when the line comes under it at the top.
    line.value = const Rect.fromLTWH(40, 20, 80, 60);
    await tester.pump();
    expect(tester.getRect(_card), bottom);
    expect(bottom.overlaps(lineOnScreen()), isFalse);
  });

  testWidgets('a tap on the card goes to the text under it', (tester) async {
    var taps = 0;
    await tester.pumpWidget(_over(note: _mistake, onTap: () => taps += 1));
    await tester.pumpAndSettle();
    await tester.tapAt(tester.getCenter(_card));
    expect(taps, 1);
  });

  testWidgets('every note fits in every language, on a narrow screen and '
      'with a large system font, in two or three lines or more, never cut', (
    tester,
  ) async {
    const ear = (heard: '', deaf: false, trouble: null as RecitationTrouble?);
    for (final locale in AppLocalizations.supportedLocales) {
      final l10n = lookupAppLocalizations(locale);
      final notes = <RecitationNote?>[
        for (final trouble in RecitationTrouble.values)
          recitationNoteOf(l10n, (
            heard: 'كلمة',
            deaf: false,
            trouble: trouble,
          ), onDevice: true),
        for (final onDevice in <bool>[true, false])
          recitationNoteOf(l10n, (
            heard: '',
            deaf: true,
            trouble: null,
          ), onDevice: onDevice),
        recitationNoteOf(l10n, ear, onDevice: true),
        for (final why in FollowWhy.values)
          for (final sounds in <(String, String)>[
            ('', ''),
            ('ب', 'ت'),
            ('َ', 'ِ'),
            ('ن', 'ں'),
            ('ن', '۾'),
            ('ب', 'ڇ'),
          ])
            recitationNoteOf(
              l10n,
              ear,
              onDevice: true,
              why: (why: why, expected: sounds.$2, heard: sounds.$1),
            ),
        recitationNoteOf(l10n, ear, onDevice: false, waited: 'ٱلْمُسْتَقِيمَ'),
        recitationNoteOf(
          l10n,
          ear,
          onDevice: false,
          waited: 'ٱلْمُسْتَقِيمَ',
          heardInstead: 'المستقيم',
        ),
      ];
      // Every one of them is something to tell.
      expect(notes, everyElement(isNotNull));
      for (final note in notes.toSet()) {
        for (final (size, scale) in <(Size, double)>[
          (const Size(320, 568), 1.0),
          (const Size(320, 568), 1.3),
          (const Size(320, 568), 2.0),
          (const Size(360, 640), 1.3),
          (const Size(640, 300), 1.3),
          (const Size(1024, 700), 1.0),
        ]) {
          await tester.pumpWidget(
            _over(note: note, size: size, textScale: scale, locale: locale),
          );
          await tester.pumpAndSettle();
          final reason = '${locale.languageCode} $size ×$scale: ${note!.text}';
          expect(tester.takeException(), isNull, reason: reason);
          final host = tester.getRect(find.byType(RecitationNoteCard));
          final card = tester.getRect(_card);
          expect(
            card.left,
            greaterThanOrEqualTo(host.left + 16),
            reason: reason,
          );
          expect(
            card.right,
            lessThanOrEqualTo(host.right - 16),
            reason: reason,
          );
          expect(card.top, greaterThanOrEqualTo(host.top + 12), reason: reason);
          expect(
            card.bottom,
            lessThanOrEqualTo(host.bottom - 12 + .01),
            reason: reason,
          );
          // All of the text is on the card: no line is cut off.
          final text = tester.renderObject<RenderParagraph>(
            find.descendant(
              of: find.byKey(const ValueKey('recitation-note-text')),
              matching: find.byType(RichText),
            ),
          );
          expect(text.didExceedMaxLines, isFalse, reason: reason);
          expect(
            text.size.height,
            greaterThanOrEqualTo(
              text.getMaxIntrinsicHeight(text.size.width) - .5,
            ),
            reason: reason,
          );
          // The system's font size is kept to.
          if (scale <= 1.6) {
            expect(
              text.textScaler.scale(10),
              closeTo(10 * scale, .01),
              reason: reason,
            );
          }
        }
      }
    }
    // Arabic: the icon leads on the right.
    await tester.pumpWidget(_over(note: _mistake, locale: const Locale('ar')));
    await tester.pumpAndSettle();
    expect(
      tester.getCenter(find.byIcon(Icons.error_outline_rounded)).dx,
      greaterThan(tester.getCenter(find.text(_mistake.text)).dx),
    );
  });

  testWidgets('a screen reader is told the note once, when it comes', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    final said = <String>[];
    tester.binding.defaultBinaryMessenger.setMockDecodedMessageHandler<dynamic>(
      SystemChannels.accessibility,
      (message) async {
        final event = message as Map<dynamic, dynamic>;
        if (event['type'] == 'announce') {
          said.add(
            (event['data'] as Map<dynamic, dynamic>)['message'] as String,
          );
        }
      },
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger
          .setMockDecodedMessageHandler<dynamic>(
            SystemChannels.accessibility,
            null,
          ),
    );
    // Android: a live region, which TalkBack reads out as it changes.
    await tester.pumpWidget(_over(note: _mistake));
    await tester.pumpAndSettle();
    expect(
      tester.getSemantics(_card),
      isSemantics(label: _mistake.text, isLiveRegion: true),
    );
    expect(said, isEmpty);
    await tester.pumpWidget(_over(note: null));
    await tester.pumpAndSettle();

    // iOS has no live regions: VoiceOver is told.
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    try {
      await tester.pumpWidget(_over(note: _mistake));
      await tester.pumpAndSettle();
      // Built again with the same note: not told again.
      await tester.pumpWidget(_over(note: _mistake));
      await tester.pump(const Duration(seconds: 2));
      expect(said, <String>[_mistake.text]);
    } finally {
      debugDefaultTargetPlatformOverride = null;
    }
    handle.dispose();
  });

  testWidgets('with animations off the card comes and goes at once', (
    tester,
  ) async {
    Widget still(RecitationNote? note) => MediaQuery(
      data: const MediaQueryData(disableAnimations: true),
      child: Directionality(
        textDirection: TextDirection.ltr,
        child: RecitationNoteCard(note: note),
      ),
    );
    await tester.pumpWidget(still(_hint));
    await tester.pump();
    expect(tester.widget<Opacity>(find.byType(Opacity)).opacity, 1);
    await tester.pumpWidget(still(null));
    await tester.pump();
    expect(_card, findsNothing);
  });
}
