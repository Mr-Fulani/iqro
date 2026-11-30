// The App Store screenshots: nine screens in one language, reading aloud,
// the tajweed course and the reciters first (the owner, 30.11.2026), on the
// simulator the "App Store screenshots" workflow starts. The language comes
// from the driver (IQRO_LOCALE). flutter drive reinstalls the app for every
// run: only the guest session in the Keychain and what the server keeps carry
// over, so each run chooses the city again.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:iqro_mobile/app/app_shell.dart';
import 'package:iqro_mobile/app/providers.dart';
import 'package:iqro_mobile/core/storage/preferences_store.dart';
import 'package:iqro_mobile/features/audio/audio_screen.dart';
import 'package:iqro_mobile/features/courses/course_catalog_screen.dart';
import 'package:iqro_mobile/features/prayer/prayer_places.dart';
import 'package:iqro_mobile/features/prayer/prayer_screen.dart';
import 'package:iqro_mobile/features/quran/foundation_mushaf_page.dart';
import 'package:iqro_mobile/features/quran/mushaf_edition_picker.dart';
import 'package:iqro_mobile/features/quran/native_mushaf_page.dart';
import 'package:iqro_mobile/features/quran/reader_flow_screen.dart';
import 'package:iqro_mobile/features/quran/surah_name_art.dart';
import 'package:iqro_mobile/main.dart' as app;

import 'support/iqro_harness.dart';

void main() {
  final harness = IqroHarness.initialize();

  testWidgets(
    'App Store screenshots',
    (tester) => harness.run(tester, () async {
      debugPrint('IQRO DEVICE $platformName');
      await harness.prepare(quiet: true);
      final l10n = harness.l10n;
      app.main();
      await harness.waitFor(
        find.byType(AppShell),
        what: 'the app',
        timeout: const Duration(seconds: 90),
      );
      final reading = find.byKey(const ValueKey('home-reading'));
      await harness.waitFor(reading, what: 'Home');

      // Home's prayer card needs a city; Istanbul, as in the Google Play set.
      await _chooseIstanbul(harness);
      harness.router.go('/app');
      await harness.waitFor(reading, what: 'Home');
      await harness.waitForNone(
        find.descendant(of: reading, matching: find.text(l10n.loading)),
        what: 'the reading card loaded',
      );
      // An active announcement floats over Home until it has been opened
      // once and the app restarted: the setup run opens it, so the language
      // runs after it show Home without it.
      await _openAnnouncement(harness);
      if (harness.mode == 'setup') {
        expect(harness.errors, isEmpty, reason: 'Dart errors were reported');
        return;
      }
      await harness.settle(const Duration(seconds: 7));
      await harness.screenshot('home');

      // Reading aloud, the app's first feature (owner, 30.11.2026); listening
      // itself needs a microphone the simulator in CI does not have
      // (README.md).
      final navigator = Navigator.of(
        tester.element(find.byType(AppShell, skipOffstage: false).first),
      );
      navigator.push(ReaderFlowScreen.route(surah: 1, ayah: 1));
      await harness.waitFor(
        find.byKey(const ValueKey('reader-flow-follow')),
        what: 'reading aloud',
      );
      // The hint by the microphone ("Tap and read aloud") comes 2 s after
      // the text opens and stays 5 s: the screen shows what to do.
      // If it went before the screen was taken (run 46357156288, Arabic), the
      // screen is taken again when it next comes, 40 s on.
      final hint = find.byKey(const ValueKey('reader-flow-follow-hint'));
      bool hintUp() => tester.widget<AnimatedOpacity>(hint).opacity == 1;
      for (var take = 0; take < 3; take++) {
        await harness.waitUntil(
          hintUp,
          what: 'the reading-aloud hint',
          timeout: const Duration(seconds: 70),
        );
        await harness.settle(const Duration(milliseconds: 400));
        await harness.screenshot('reading-aloud', again: take > 0);
        if (hintUp()) break;
        debugPrint('IQRO NOTE the hint went before the screen was taken');
      }
      navigator.pop();
      await harness.settle();

      harness.router.go('/app');
      harness.router.push('/courses');
      await harness.waitFor(
        find.byKey(const ValueKey('courses-salah')),
        what: 'the courses',
      );
      await harness.waitForLoaded(
        scope: find.byType(CourseCatalogScreen),
        what: 'the course covers',
      );
      await _reopenWhile(
        harness,
        find.text(harness.l10n.coursesOfflineBanner),
        '/courses',
        what: 'the courses',
      );
      await harness.settle(const Duration(seconds: 2));
      await harness.screenshot('courses');
      harness.back();

      // The reciters: the catalog's people, from "All reciters" down.
      await harness.openTab(l10n.navAudio);
      final all = find.text(l10n.allReciters);
      // The catalog request can fail on the server (run 46362549748,
      // English): its "Try again" asks once more, three times at most.
      final noAudio = find.text(l10n.noAudio);
      await harness.waitUntil(
        () => all.evaluate().isNotEmpty || noAudio.evaluate().isNotEmpty,
        what: 'the reciters',
      );
      for (var i = 0; i < 3 && noAudio.evaluate().isNotEmpty; i++) {
        debugPrint('IQRO NOTE the reciters failed to load; trying again');
        await harness.tap(find.text(l10n.retry), what: 'Try again');
        await harness.settle(const Duration(seconds: 3));
      }
      await harness.waitFor(all, what: 'the reciters');
      await harness.waitForLoaded(
        scope: find.byType(AudioScreen),
        what: 'the reciters',
      );
      await Scrollable.ensureVisible(
        tester.element(all.first),
        alignment: 0.02,
      );
      await harness.settle(const Duration(seconds: 4));
      await harness.screenshot('reciters');
      await harness.openTab(l10n.navHome);
      await harness.settle();

      // The Mushaf opens on the page asked for only once the editions are
      // known (mushaf_screen.dart); the Quran tab loads them.
      await harness.openTab(l10n.navQuran);
      await harness.waitFor(
        find.byType(MushafEditionThumbnail),
        what: 'the Mushaf editions',
      );
      await _mushafPage(harness, 3);
      await harness.settle(const Duration(seconds: 2));
      await harness.screenshot('mushaf-tajweed');
      harness.back();

      if (harness.locale == 'ar') {
        // No translation in the Arabic interface: the Quran tab instead.
        await harness.openTab(l10n.navQuran);
        await harness.waitFor(
          find.byType(SegmentedButton<ReaderMode>),
          what: 'the Quran tab',
        );
        await harness.waitFor(find.byType(SurahNameArt), what: 'the surahs');
        await harness.waitFor(
          find.byType(MushafEditionThumbnail),
          what: 'the Mushaf editions',
        );
        await harness.settle(const Duration(seconds: 2));
        await harness.screenshot('quran');
        await harness.openTab(l10n.navHome);
      } else {
        harness.router.push('/reader/1');
        await harness.waitFor(
          find.byKey(const ValueKey('reader-translation-1')),
          what: 'the translation',
        );
        await harness.waitForLoaded(
          scope: find.byKey(const ValueKey('reader-translation-1')),
          what: 'the translations',
        );
        await harness.settle(const Duration(seconds: 2));
        await harness.screenshot('reader');
        harness.back();
        await harness.settle();
      }

      harness.router.push('/names');
      await harness.waitFor(
        find.byKey(const ValueKey('names-number')),
        what: 'the Names of Allah',
      );
      await harness.settle(const Duration(seconds: 3));
      await harness.screenshot('names-of-allah');
      harness.back();

      harness.router.go('/prayer');
      await harness.waitFor(find.byType(PrayerScreen), what: 'prayer times');
      await harness.waitForLoaded(
        scope: find.byType(PrayerScreen),
        what: 'the prayer times',
      );
      await _reopenWhile(
        harness,
        find.text(harness.l10n.prayerCalculationFailed),
        '/prayer',
        what: 'the prayer times',
      );
      await harness.settle(const Duration(seconds: 2));
      await harness.screenshot('prayer-qibla');

      final preferences = harness.container.read(
        appPreferencesProvider.notifier,
      );
      await preferences.setMushafNight(true);
      await _mushafPage(harness, 2);
      await _showMushafControls(harness, 2);
      await harness.screenshot('mushaf-night');
      harness.back();
      await preferences.setMushafNight(false);
      await harness.settle();

      expect(harness.errors, isEmpty, reason: 'Dart errors were reported');
    }),
    timeout: const Timeout(Duration(minutes: 15)),
  );
}

Future<void> _chooseIstanbul(IqroHarness harness) async {
  harness.router.go('/prayer');
  final choose = find.widgetWithText(TextButton, harness.l10n.chooseCity);
  await harness.waitFor(choose, what: 'the prayer times screen');
  await harness.waitUntil(
    () => harness.tester.widget<TextButton>(choose.first).onPressed != null,
    what: 'the city button enabled',
  );
  await harness.tap(choose, what: 'Choose city');
  final istanbul = prayerCities.firstWhere((city) => city.id == 'istanbul');
  final name = istanbul.names[harness.locale] ?? istanbul.names['en']!;
  await harness.tap(find.text(name).last, what: name);
  await harness.waitForNone(find.byType(BottomSheet), what: 'the city list');
  await harness.waitFor(find.textContaining(name), what: 'the times for $name');
  await harness.waitForLoaded(
    scope: find.byType(PrayerScreen),
    what: 'the prayer times',
  );
}

Future<void> _openAnnouncement(IqroHarness harness) async {
  // Each opening reads the first unread announcement; the bubble goes once
  // all are read.
  final bubble = find.byKey(const ValueKey('announcement-bubble'));
  final close = find.byKey(const ValueKey('announcement-close'));
  for (var i = 0; i < 5 && bubble.evaluate().isNotEmpty; i++) {
    await harness.tap(bubble, what: 'the announcement bubble');
    await harness.tap(close, what: 'the announcement close button');
    await harness.waitForNone(close, what: 'the announcement closed');
    await harness.settle(const Duration(seconds: 2));
  }
}

/// A screen whose request to the server failed ([failed] shows) is opened
/// again, three times at most: a passing network fault is not a screenshot.
Future<void> _reopenWhile(
  IqroHarness harness,
  Finder failed,
  String path, {
  required String what,
}) async {
  for (var i = 0; i < 3 && failed.evaluate().isNotEmpty; i++) {
    debugPrint('IQRO NOTE $what failed to load; opening $path again');
    harness.router.go('/app');
    await harness.settle(const Duration(seconds: 3));
    harness.router.push(path);
    await harness.settle(const Duration(seconds: 2));
    await harness.waitForLoaded(scope: find.byType(Scaffold).last, what: what);
  }
  if (failed.evaluate().isNotEmpty) {
    throw TestFailure('$what did not load from the server');
  }
}

Future<void> _mushafPage(IqroHarness harness, int number) async {
  harness.router.push('/mushaf?page=$number&layout=physical');
  final page = find.byWidgetPredicate(
    (widget) => widget is NativeMushafPage && widget.page == number,
  );
  await harness.waitFor(
    find.descendant(of: page, matching: find.byType(FoundationPageCanvas)),
    what: 'Mushaf page $number',
    timeout: const Duration(seconds: 90),
  );
  await harness.waitForLoaded(scope: page, what: 'Mushaf page $number');
  await harness.settle(const Duration(seconds: 2));
}

/// A tap on the paper beside the lines shows the Mushaf's bars; a tap on a
/// word would select its ayah instead, so it tries spots below the text.
Future<void> _showMushafControls(IqroHarness harness, int number) async {
  final tester = harness.tester;
  final night = find.byKey(const ValueKey('mushaf-night'));
  final opacity = find.ancestor(
    of: night,
    matching: find.byType(AnimatedOpacity),
  );
  bool shown() => tester.widget<AnimatedOpacity>(opacity.first).opacity == 1;
  final canvas = find.descendant(
    of: find.byWidgetPredicate(
      (widget) => widget is NativeMushafPage && widget.page == number,
    ),
    matching: find.byType(FoundationPageCanvas),
  );
  final area = tester.getRect(canvas.first);
  for (final spot in <Offset>[
    Offset(area.center.dx, area.bottom - 6),
    Offset(area.left + 6, area.bottom - 6),
    Offset(area.right - 6, area.bottom - 6),
    Offset(area.center.dx, area.top + 6),
  ]) {
    await tester.tapAt(spot);
    await harness.settle(const Duration(milliseconds: 800));
    if (shown()) {
      await harness.settle(const Duration(milliseconds: 1200));
      return;
    }
  }
  throw TestFailure('The Mushaf bars did not open for screen 8');
}
