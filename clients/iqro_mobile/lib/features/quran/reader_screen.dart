import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/design_system/iqro_icon.dart';
import '../../app/providers.dart';
import '../../core/audio/audio_controller.dart';
import '../../core/auth/account_scope.dart';
import '../../core/design_system/iqro_widgets.dart';
import '../../core/network/api_exception.dart';
import '../../core/storage/preferences_store.dart';
import '../../core/theme/iqro_theme.dart';
import '../audio/audio_models.dart';
import '../audio/reciter_catalog.dart';
import '../audio/reciter_portraits.dart';
import '../plan/plan_repository.dart';
import 'ayah_annotations.dart';
import 'ayah_action_sheet.dart';
import 'quran_models.dart';
import 'quran_text_download.dart';
import '../../core/audio/playback_speed.dart';
import 'ayah_share.dart';
import 'mushaf_paper.dart';
import 'mushaf_script.dart';
import 'quick_jump_sheet.dart';
import 'next_surah.dart';
import '../dua/dua_arabic.dart';
import '../../core/analytics/analytics.dart';
import '../../core/share/content_share.dart';
import '../../core/text/arabic_digits.dart';
import 'surah_open_reporter.dart';
import 'reader_anchored_list.dart';
import 'reader_flow_screen.dart';
import 'reader_page_turn.dart';
import 'reader_words.dart';
import 'rub_mark.dart';
import 'word_range.dart';

/// The pause before the reader shows that its text can be swiped.
const readerSwipeHintDelay = Duration(milliseconds: 1200);

class ReaderScreen extends ConsumerStatefulWidget {
  const ReaderScreen({
    required this.surah,
    this.initialAyah = 1,
    this.savesReadingPlace = true,
    super.key,
  });
  final int surah;
  final int initialAyah;

  /// False when opened from a bookmark or favourite: reading there still
  /// counts for the plan, but it does not move the saved reading place.
  final bool savesReadingPlace;

  @override
  ConsumerState<ReaderScreen> createState() => _ReaderScreenState();
}

class _ReaderScreenState extends ConsumerState<ReaderScreen>
    with WidgetsBindingObserver {
  final _bookmarks = <int>{};
  final _scrollController = ScrollController();
  final _viewportKey = GlobalKey();
  final _ayahKeys = <int, GlobalKey>{};
  final _wordRegistry = ReaderWordRegistry();
  final _stackKey = GlobalKey();

  /// Where the selected words are on screen, for the panel beside them.
  final _selectionBounds = ValueNotifier<Rect?>(null);

  /// The finger pulling a selection, in the reader's stack, for the loupe.
  Offset? _loupe;
  late final WordRangeController _words;
  late final _nextPull = NextSurahPull(onNext: _openNextSurah);
  var _leaving = false;
  var _showTranslation = true;
  var _showTafsir = true;
  var _selectedAyah = 1;
  var _contentInitialized = false;
  var _contentLoading = false;
  int? _audioLoadingAyah;
  List<QuranTranslationEdition> _translationEditions = const [];
  List<QuranTafsirEdition> _tafsirEditions = const [];
  int? _translationSourceId;
  int? _tafsirSourceId;
  Map<int, QuranAyahTranslation> _translations = const {};
  Map<int, QuranAyahTafsir> _tafsirs = const {};
  var _restoreScheduled = false;
  var _contentRestoreScheduled = false;
  var _restoringPosition = false;
  var _readerWasDragged = false;
  final _rubMark = RubMarkController();
  int? _lastPersistedAyah;
  AccountScopeKey? _accountKey;
  var _audioRequest = 0;
  AccountScopeSnapshot? _initialAccountScope;
  ReadingSessionRecorder? _readingSession;
  Timer? _swipeHintTimer;
  var _swipeHint = false;

  /// The cards are on screen: the Mushaf's script of the first of them is
  /// in, or was not to be had within [mushafScriptWait].
  var _opened = false;
  Timer? _scriptTimer;

  @override
  void initState() {
    super.initState();
    _swipeHintTimer = Timer(readerSwipeHintDelay, _offerSwipeHint);
    WidgetsBinding.instance.addObserver(this);
    _words = WordRangeController(ref)..addListener(_onWords);
    wordRangePulling.addListener(_onWords);
    _selectedAyah = widget.initialAyah;
    _showTafsir = ref.read(appPreferencesProvider).readerShowTafsir;
    _rubMark.addListener(_onRubMark);
    _initialAccountScope = ref.read(localDatabaseProvider).accountScope.current;
    _accountKey = _initialAccountScope == null
        ? null
        : accountScopeKey(_initialAccountScope!);
    if (_initialAccountScope != null) {
      _readingSession = ref
          .read(planRepositoryProvider)
          .startReadingSession(accountScope: _initialAccountScope!);
    }
    if (_accountKey != null) _loadBookmarks(_accountKey!);
  }

  @override
  void dispose() {
    _swipeHintTimer?.cancel();
    _scriptTimer?.cancel();
    _audioRequest += 1;
    wordRangePulling.removeListener(_onWords);
    _selectionBounds.dispose();
    _words
      ..removeListener(_onWords)
      ..dispose();
    WidgetsBinding.instance.removeObserver(this);
    _nextPull.dispose();
    _rubMark
      ..removeListener(_onRubMark)
      ..dispose();
    unawaited(_readingSession?.finish());
    _scrollController.dispose();
    super.dispose();
  }

  void _onRubMark() {
    if (mounted) setState(() {});
  }

  /// Shows, a moment after the text opens, that it can be swiped: until the
  /// reader swipes it, and [readerSwipeHintLimit] times at most.
  void _offerSwipeHint() {
    _swipeHintTimer = null;
    if (!mounted) return;
    if (!ref.read(ayahsProvider(widget.surah)).hasValue) {
      _swipeHintTimer = Timer(readerSwipeHintDelay, _offerSwipeHint);
      return;
    }
    final preferences = ref.read(appPreferencesProvider);
    if (preferences.readerSwipeHintsShown >= readerSwipeHintLimit ||
        _words.range != null ||
        ModalRoute.of(context)?.isCurrent == false) {
      return;
    }
    unawaited(ref.read(appPreferencesProvider.notifier).noteReaderSwipeHint());
    setState(() => _swipeHint = true);
  }

  /// The Mushaf page of [ayah], else of the selected ayah. A swipe sends
  /// [turn]: the page then turns in.
  Future<void> _openMushaf(Surah? surah, {int? ayah, bool turn = false}) async {
    final target = ayah ?? _selectedAyah;
    final items = ref.read(ayahsProvider(widget.surah)).valueOrNull;
    final page =
        items
            ?.where((item) => item.number == target)
            .firstOrNull
            ?.pages
            .firstOrNull ??
        surah?.firstPage ??
        1;
    await ref
        .read(appPreferencesProvider.notifier)
        .setReaderMode(ReaderMode.mushaf);
    if (!mounted) return;
    context.push(
      '/mushaf?page=$page&surah=${widget.surah}&ayah=$target'
      '${widget.savesReadingPlace ? '' : '&from=bookmark'}',
      extra: turn ? ReaderPageTurn.routeExtra : null,
    );
  }

  /// The surah as plain Arabic text from [ayah]; back here, the ayah the
  /// reader stopped at comes to the top.
  Future<void> _openPlainText(List<QuranAyah> items, int ayah) async {
    final stopped = await Navigator.of(context).push<ReaderFlowResult>(
      ReaderFlowScreen.route(surah: widget.surah, ayah: ayah),
    );
    if (stopped == null || !mounted) return;
    // The plain text moved on to a later surah: its cards open there.
    if (stopped.surah != widget.surah) {
      context.replace(
        '/reader/${stopped.surah}?ayah=${stopped.ayah}'
        '${widget.savesReadingPlace ? '' : '&from=bookmark'}',
      );
      return;
    }
    setState(() => _selectedAyah = stopped.ayah);
    await _showAyah(items, stopped.ayah);
  }

  /// The Mushaf's jump menu: the ayah chosen comes to the top, in this
  /// surah or in another one.
  Future<void> _showQuickJump(Surah? surah) async {
    try {
      final mushaf = ref.read(selectedMushafRepositoryProvider);
      final items = ref.read(ayahsProvider(widget.surah)).valueOrNull;
      // The ayah at the top of the screen, not the one last pressed.
      final ayah = items == null
          ? _selectedAyah
          : _ayahAt(items, const Offset(0, -1)) ?? _selectedAyah;
      final current = items?.where((item) => item.number == ayah).firstOrNull;
      final selection = await showQuranQuickJump(
        context,
        ref.read(quranRepositoryProvider),
        surah: widget.surah,
        ayah: ayah,
        page:
            mushafPageOfAyah(
              ref.read(mushafVersePagesProvider).valueOrNull,
              widget.surah,
              ayah,
              current?.pages ?? const <int>[],
            ) ??
            surah?.firstPage ??
            1,
        pagesCount: ref.read(selectedMushafPageCountProvider),
      );
      if (selection == null || !mounted) return;
      final target = await quickJumpAyah(selection, mushaf);
      if (!mounted) return;
      if (target.surah != widget.surah) {
        context.replace(
          '/reader/${target.surah}?ayah=${target.ayah}'
          '${widget.savesReadingPlace ? '' : '&from=bookmark'}',
        );
        return;
      }
      if (items == null) return;
      setState(() => _selectedAyah = target.ayah);
      await _showAyah(items, target.ayah);
    } on Object {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(context.l10n.networkError)));
    }
  }

  void _onSwipe(
    List<QuranAyah> items,
    Surah? surah,
    ReaderSwipeDirection direction,
    Offset start,
  ) {
    final ayah = _ayahAt(items, start) ?? _selectedAyah;
    _swipeHintTimer?.cancel();
    unawaited(
      ref.read(appPreferencesProvider.notifier).markReaderSwipeHintLearned(),
    );
    switch (direction) {
      case ReaderSwipeDirection.right:
        unawaited(_openPlainText(items, ayah));
      case ReaderSwipeDirection.left:
        unawaited(_openMushaf(surah, ayah: ayah, turn: true));
    }
  }

  /// The ayah whose card is under [global], else the first one on screen.
  int? _ayahAt(List<QuranAyah> items, Offset global) {
    final viewport = _viewportKey.currentContext?.findRenderObject();
    final viewportTop = viewport is RenderBox && viewport.attached
        ? viewport.localToGlobal(Offset.zero).dy
        : 0.0;
    int? top;
    for (final ayah in items) {
      final box = _ayahKeys[ayah.number]?.currentContext?.findRenderObject();
      if (box is! RenderBox || !box.attached || !box.hasSize) continue;
      final rect = box.localToGlobal(Offset.zero) & box.size;
      if (rect.top <= global.dy && global.dy <= rect.bottom) return ayah.number;
      if (top == null && rect.bottom > viewportTop) top = ayah.number;
    }
    return top;
  }

  /// Scrolls [number]'s card to the top and keeps the place there.
  Future<void> _showAyah(List<QuranAyah> items, int number) async {
    final target = items.where((item) => item.number == number).firstOrNull;
    if (target == null) return;
    for (var attempt = 0; attempt < 4 && mounted; attempt++) {
      final targetContext = _ayahKeys[number]?.currentContext;
      if (targetContext != null && targetContext.mounted) {
        await Scrollable.ensureVisible(targetContext, alignment: .03);
        break;
      }
      if (!_scrollController.hasClients) return;
      final position = _scrollController.position;
      // The list starts at the ayah it opened at, not at the first one.
      _scrollController.jumpTo(
        position.minScrollExtent +
            (position.maxScrollExtent - position.minScrollExtent) *
                (number - 1) /
                items.length,
      );
      await WidgetsBinding.instance.endOfFrame;
    }
    if (mounted) await _persistPosition(target);
  }

  bool _scriptSettled(List<QuranAyah> items) {
    if (_opened) return true;
    _scriptTimer ??= Timer(mushafScriptWait, () {
      if (mounted) setState(() => _opened = true);
    });
    return _opened = watchMushafScriptSettled(ref, items, widget.initialAyah);
  }

  /// The next surah from its first ayah, rising in over this one.
  void _openNextSurah() {
    if (!mounted || _leaving || widget.surah >= lastSurah) return;
    if (_words.range != null) return;
    _leaving = true;
    context.replace(
      '/reader/${widget.surah + 1}?ayah=1'
      '${widget.savesReadingPlace ? '' : '&from=bookmark'}',
      extra: NextSurahTransition.routeExtra,
    );
  }

  void _onWords() {
    if (!mounted) return;
    setState(() {
      if (!wordRangePulling.value) _loupe = null;
    });
    WidgetsBinding.instance.addPostFrameCallback((_) => _reportBounds());
  }

  /// Tells the panel where the selected words are, once they are laid out
  /// and as the list scrolls.
  void _reportBounds() {
    final range = _words.range;
    Rect? bounds;
    if (mounted && range != null) {
      for (final word in <QuranWord>[range.start, range.end]) {
        final rect = _wordRegistry.wordRect(word);
        if (rect == null) continue;
        bounds = bounds == null ? rect : bounds.expandToInclude(rect);
      }
    }
    if (_selectionBounds.value != bounds) _selectionBounds.value = bounds;
  }

  void _selectWords(List<QuranAyah> items, QuranWordRange range) {
    var count = 0;
    for (final ayah in items) {
      if (ayah.number < range.start.ayah || ayah.number > range.end.ayah) {
        continue;
      }
      final words = ayahWords(ayah).length;
      final from = ayah.number == range.start.ayah ? range.start.position : 1;
      final to = ayah.number == range.end.ayah ? range.end.position : words;
      count += math.max(0, to - from + 1);
    }
    _words.select(range, wordCount: count);
  }

  /// Scrolls the list while the finger pulls a selection near its edge, and
  /// moves the loupe with it.
  void _followWordDrag(Offset global) {
    final stack = _stackKey.currentContext?.findRenderObject() as RenderBox?;
    if (stack != null && stack.attached && wordRangePulling.value) {
      setState(() => _loupe = stack.globalToLocal(global));
    }
    final box = _viewportKey.currentContext?.findRenderObject() as RenderBox?;
    if (box == null || !box.attached || !_scrollController.hasClients) return;
    final local = box.globalToLocal(global);
    const edge = 56.0;
    final step = local.dy < edge
        ? -(edge - local.dy) / 2
        : local.dy > box.size.height - edge
        ? (local.dy - box.size.height + edge) / 2
        : 0.0;
    if (step == 0) return;
    final position = _scrollController.position;
    _scrollController.jumpTo(
      (position.pixels + step).clamp(
        position.minScrollExtent,
        position.maxScrollExtent,
      ),
    );
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _readingSession?.resume();
    } else {
      _readingSession?.pause();
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_contentInitialized) return;
    _contentInitialized = true;
    unawaited(_loadReaderContent());
  }

  Future<void> _loadBookmarks(AccountScopeKey expectedAccount) async {
    late final List<Map<String, Object?>> rows;
    try {
      rows = await ref.read(quranRepositoryProvider).bookmarks();
    } on AccountScopeChanged {
      // A rapid account switch invalidates the scoped read. The next owner
      // schedules its own reload from build().
      return;
    } on Object catch (error, stack) {
      if (_isCurrentKey(expectedAccount)) {
        FlutterError.reportError(
          FlutterErrorDetails(exception: error, stack: stack),
        );
      }
      return;
    }
    if (!_isCurrentKey(expectedAccount)) return;
    setState(() {
      _bookmarks
        ..clear()
        ..addAll(
          rows
              .where((row) => row['surah'] == widget.surah)
              .map((row) => row['ayah']! as int),
        );
    });
  }

  @override
  Widget build(BuildContext context) {
    final activeAccount = ref.watch(activeAccountScopeKeyProvider);
    if (activeAccount != _accountKey) {
      _accountKey = activeAccount;
      _audioRequest += 1;
      _audioLoadingAyah = null;
      _bookmarks.clear();
      _lastPersistedAyah = null;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _currentAccountKey() == activeAccount) {
          context.go('/app?tab=1');
        }
      });
      // Never paint or persist the previous account's route-derived location.
      return const Scaffold(body: IqroLoading());
    }
    final annotationRows = activeAccount == null
        ? const <Map<String, Object?>>[]
        : ref.watch(ayahAnnotationsProvider(activeAccount)).valueOrNull ??
              const <Map<String, Object?>>[];
    final annotationColors = ayahHighlightColorsFromRows(annotationRows);
    final highlightColors = <int, String>{
      for (final entry in annotationColors.entries)
        if (entry.key.surah == widget.surah) entry.key.ayah: entry.value,
    };
    final ayahs = ref.watch(ayahsProvider(widget.surah));
    final catalog = ref.watch(quranCatalogProvider).valueOrNull;
    final presentation = ref.watch(
      appPreferencesProvider.select(
        (value) => (
          fontSize: value.readerArabicFontSize,
          lineHeight: value.readerLineHeight,
          ayahSpacing: value.readerAyahSpacing,
          focusMode: value.readerFocusMode,
        ),
      ),
    );
    final audio = ref.watch(
      audioControllerProvider.select(
        (value) => (
          surah: value.track?.surah,
          ayah: value.activeAyah,
          playing: value.playing,
          active: value.channel == AudioPlaybackChannel.mushaf,
          repeat: value.repeatEnabled,
          speed: value.speed,
        ),
      ),
    );
    final locale = Localizations.localeOf(context).languageCode;
    final surah = catalog?.surahs
        .where((item) => item.number == widget.surah)
        .firstOrNull;
    final title =
        surah?.nameFor(locale) ?? '${context.l10n.surah} ${widget.surah}';
    return Scaffold(
      appBar: presentation.focusMode
          ? null
          : IqroTopBar(
              title: title,
              subtitle:
                  '${context.l10n.surah} ${widget.surah} · ${surah?.ayahCount ?? ''} ${context.l10n.ayahs}',
              onTitleTap: () => unawaited(_showQuickJump(surah)),
              actions: <Widget>[
                IconButton(
                  tooltip: context.l10n.readerSettings,
                  onPressed: _showSettings,
                  icon: const Icon(Icons.tune),
                ),
                const SizedBox(width: 6),
              ],
            ),
      floatingActionButton: presentation.focusMode
          ? FloatingActionButton.small(
              tooltip: context.l10n.exitFocusMode,
              onPressed: () => ref
                  .read(appPreferencesProvider.notifier)
                  .setReaderFocusMode(false),
              child: const Icon(Icons.fullscreen_exit_rounded),
            )
          : null,
      body: ayahs.when(
        loading: () => const IqroLoading(),
        error: (error, stack) => quranTextError(
          context,
          error,
          onRetry: () => ref.invalidate(ayahsProvider(widget.surah)),
        ),
        data: (items) => Column(
          children: <Widget>[
            SurahOpenReporter(surah: widget.surah),
            Expanded(
              child: ReaderSwipeArea(
                enabled: _words.range == null && !wordRangePulling.value,
                right: ReaderSwipeTarget(
                  icon: Icons.text_fields_rounded,
                  label: context.l10n.readerPlainText,
                ),
                left: ReaderSwipeTarget(
                  icon: Icons.menu_book_outlined,
                  label: context.l10n.mushafMode,
                ),
                onSwipe: (direction, start) =>
                    _onSwipe(items, surah, direction, start),
                hint: _swipeHint ? context.l10n.readerSwipeHint : null,
                onHintEnd: () => setState(() => _swipeHint = false),
                child: Stack(
                  key: _stackKey,
                  children: <Widget>[
                    Positioned.fill(
                      child: _scriptSettled(items)
                          ? _readerList(
                              items,
                              surah,
                              title,
                              audio,
                              highlightColors,
                              presentation,
                            )
                          : const SizedBox.shrink(),
                    ),
                    if (_words.range != null)
                      Positioned.fill(
                        child: WordRangePanelLayer(
                          controller: _words,
                          selection: _selectionBounds,
                          onMore: () {
                            final start = _words.range?.start;
                            final ayah = items
                                .where((item) => item.number == start?.ayah)
                                .firstOrNull;
                            if (ayah != null) unawaited(_select(ayah));
                          },
                        ),
                      ),
                    if (_loupe case final point?) WordRangeLoupe(point: point),
                    RubMarkToast(controller: _rubMark),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _readerList(
    List<QuranAyah> items,
    Surah? surah,
    String title,
    ({
      int? surah,
      int? ayah,
      bool playing,
      bool active,
      bool repeat,
      double speed,
    })
    audio,
    Map<int, String> highlightColors,
    ({double fontSize, double lineHeight, double ayahSpacing, bool focusMode})
    presentation,
  ) {
    _schedulePositionRestore(items);
    final versePages = ref.watch(mushafVersePagesProvider).valueOrNull;
    int? pageOf(QuranAyah ayah) =>
        mushafPageOfAyah(versePages, ayah.surahNumber, ayah.number, ayah.pages);
    final language = Localizations.localeOf(context).languageCode;
    return NotificationListener<ScrollNotification>(
      onNotification: (notification) {
        if (notification.depth != 0) return false;
        if (notification is ScrollStartNotification &&
            notification.dragDetails != null) {
          _readerWasDragged = true;
        }
        if (notification is ScrollUpdateNotification && _words.range != null) {
          _reportBounds();
        }
        if (notification is ScrollEndNotification && !_restoringPosition) {
          unawaited(_persistTopVisibleAyah(items));
          if (_readerWasDragged) unawaited(_markVisibleRub());
        }
        _nextPull.handle(
          notification,
          enabled: _words.range == null && widget.surah < lastSurah,
        );
        return false;
      },
      child: ReaderAnchoredList(
        key: _viewportKey,
        controller: _scrollController,
        // The surah's title comes with its first ayah.
        initialIndex: widget.initialAyah <= 1
            ? 0
            : items.indexWhere((item) => item.number == widget.initialAyah) + 1,
        padding: EdgeInsetsDirectional.fromSTEB(
          14,
          8,
          14,
          _words.range == null ? 100 : 280,
        ),
        itemCount: items.length + 2,
        itemBuilder: (context, index) {
          if (index == 0) {
            return _ReaderIntro(surah: surah, title: title);
          }
          if (index == items.length + 1) {
            final surahs =
                ref.watch(quranCatalogProvider).valueOrNull?.surahs ??
                const <Surah>[];
            final next = widget.surah + 1;
            return Padding(
              padding: const EdgeInsets.only(top: 6),
              child: widget.surah >= lastSurah
                  ? QuranEndCard(surah: surah)
                  : NextSurahCard(
                      number: next,
                      surah: surahs
                          .where((item) => item.number == next)
                          .firstOrNull,
                      progress: _nextPull.progress,
                      onTap: _words.range == null ? _openNextSurah : null,
                    ),
            );
          }
          final ayah = items[index - 1];
          final audioActive =
              audio.active &&
              audio.surah == ayah.surahNumber &&
              audio.ayah == ayah.number;
          final page = pageOf(ayah);
          final pageEnded =
              index > 1 && page != null && page != pageOf(items[index - 2]);
          final card = Consumer(
            builder: (context, ref, _) => ReaderAyahCard(
              script: watchMushafAyahScript(
                ref,
                surah: ayah.surahNumber,
                ayah: ayah.number,
                wordCount: ayahWords(ayah).length,
              ),
              ayah: ayah,
              selected: ayah.number == _selectedAyah,
              highlightColorKey: highlightColors[ayah.number],
              marked:
                  _rubMark.mark?.startAyah ==
                  QuranAyahReference(
                    id: '',
                    surah: ayah.surahNumber,
                    ayah: ayah.number,
                  ),
              audioActive: audioActive,
              audioPlaying: audioActive && audio.playing,
              audioLoading: _audioLoadingAyah == ayah.number,
              bookmarked: _bookmarks.contains(ayah.number),
              showTranslation: _showTranslation,
              showTafsir: _showTafsir,
              translation: _translations[ayah.number],
              tafsir: _tafsirs[ayah.number],
              tafsirGroupStart: tafsirGroupStartAyah(
                _tafsirs,
                widget.surah,
                ayah.number,
              ),
              onOpenTafsirGroup: (start) => unawaited(_showAyah(items, start)),
              contentLoading: _contentLoading,
              arabicFontSize: presentation.fontSize,
              arabicLineHeight: presentation.lineHeight,
              ayahCount: surah?.ayahCount ?? items.length,
              repeatEnabled: audioActive && audio.repeat,
              speed: audioActive ? audio.speed : 1,
              onSelected: () =>
                  _words.range != null ? _words.clear() : _select(ayah),
              wordRegistry: _wordRegistry,
              wordRange: _words.range,
              playingWord: _words.playingWord,
              onWordRange: (range) => _selectWords(items, range),
              onWordDrag: _followWordDrag,
              onBookmark: () => _toggleBookmark(ayah),
              onPlay: () => audioActive
                  ? ref.read(audioControllerProvider.notifier).toggle()
                  : _play(ayah, title),
              onToggleRepeat: audioActive
                  ? () => unawaited(
                      ref.read(audioControllerProvider.notifier).toggleRepeat(),
                    )
                  : null,
              onCycleSpeed: audioActive
                  ? () => unawaited(
                      ref
                          .read(audioControllerProvider.notifier)
                          .setSpeed(nextPlaybackSpeed(audio.speed)),
                    )
                  : null,
              onShare: (origin) => _share(ayah, title, origin),
            ),
          );
          return Padding(
            key: _ayahKeys.putIfAbsent(ayah.number, GlobalKey.new),
            padding: EdgeInsets.only(bottom: presentation.ayahSpacing),
            child: pageEnded
                ? Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      ReaderPageBreak(
                        key: ValueKey('reader-page-end-${page - 1}'),
                        label:
                            '${context.l10n.page} ${readerDigits(language, page - 1)}',
                      ),
                      SizedBox(height: presentation.ayahSpacing),
                      card,
                    ],
                  )
                : card,
          );
        },
      ),
    );
  }

  void _schedulePositionRestore(List<QuranAyah> items) {
    if (items.isEmpty) return;
    final scope = _initialAccountScope;
    if (scope == null) return;
    if (!_restoreScheduled) {
      _restoreScheduled = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) unawaited(_restorePosition(items, scope));
      });
      return;
    }
    if (!_contentLoading && !_contentRestoreScheduled && !_readerLeftPlace) {
      _contentRestoreScheduled = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && !_readerLeftPlace) {
          unawaited(_restorePosition(items, scope));
        }
      });
    }
  }

  /// The reader has taken the list elsewhere: dragged it, or selects words,
  /// which scrolls it under the finger. Aligning the opened ayah again after
  /// the translations load would pull the list from under them.
  bool get _readerLeftPlace => _readerWasDragged || _words.range != null;

  Future<void> _restorePosition(
    List<QuranAyah> items,
    AccountScopeSnapshot scope,
  ) async {
    if (!_isCurrentAccount(scope)) return;
    final target = items
        .where((item) => item.number == widget.initialAyah)
        .firstOrNull;
    if (target == null || !_scrollController.hasClients) {
      return;
    }
    if (target.number <= 1) {
      await _persistPosition(target, accountScope: scope);
      return;
    }
    _restoringPosition = true;
    try {
      for (var attempt = 0; attempt < 24 && mounted; attempt++) {
        final targetContext = _ayahKeys[target.number]?.currentContext;
        if (targetContext != null && targetContext.mounted) {
          await Scrollable.ensureVisible(
            targetContext,
            alignment: .03,
            duration: attempt == 0
                ? Duration.zero
                : const Duration(milliseconds: 180),
          );
          if (!_isCurrentAccount(scope)) return;
          await _persistPosition(target, accountScope: scope);
          return;
        }
        final position = _scrollController.position;
        final built = _builtAyahs();
        // The list knows the heights of the cards it has built only, so a
        // jump by the target's share of its estimated length lands a few
        // ayahs off where ayahs differ in length. From the built cards the
        // jump is measured in real card heights and closes in on the target.
        final offset = built == null
            ? position.minScrollExtent +
                  (position.maxScrollExtent - position.minScrollExtent) *
                      (target.number - 1) /
                      items.length
            : position.pixels +
                  (target.number -
                          (target.number < built.first
                              ? built.first
                              : built.last)) *
                      built.extent;
        _scrollController.jumpTo(
          offset.clamp(position.minScrollExtent, position.maxScrollExtent),
        );
        await WidgetsBinding.instance.endOfFrame;
        if (!_isCurrentAccount(scope)) return;
      }
      await _persistPosition(target, accountScope: scope);
    } finally {
      _restoringPosition = false;
    }
  }

  /// The first and last ayahs whose cards are built, and their average
  /// height; null before any is.
  ({int first, int last, double extent})? _builtAyahs() {
    int? first;
    int? last;
    var height = 0.0;
    var count = 0;
    for (final MapEntry(key: number, value: key) in _ayahKeys.entries) {
      final box = key.currentContext?.findRenderObject();
      if (box is! RenderBox || !box.attached || !box.hasSize) continue;
      if (first == null || number < first) first = number;
      if (last == null || number > last) last = number;
      height += box.size.height;
      count++;
    }
    if (first == null || last == null || count == 0) return null;
    return (first: first, last: last, extent: height / count);
  }

  /// Announces the quarter of a hizb whose first ayah the reader has
  /// scrolled to, once it is fairly in view.
  Future<void> _markVisibleRub() async {
    final List<QuranDivision> rubs;
    try {
      rubs = await ref.read(quranRubElHizbProvider.future);
    } on Object {
      return;
    }
    if (!mounted) return;
    _rubMark.reached(
      rubVisibleIn(
        surah: widget.surah,
        rubs: rubs,
        viewportKey: _viewportKey,
        ayahKeys: _ayahKeys,
      ),
    );
  }

  Future<void> _persistTopVisibleAyah(List<QuranAyah> items) async {
    final scope = ref.read(localDatabaseProvider).accountScope.current;
    if (scope == null || !_isCurrentAccount(scope)) return;
    final viewportContext = _viewportKey.currentContext;
    if (viewportContext == null) return;
    final viewportBox = viewportContext.findRenderObject();
    if (viewportBox is! RenderBox || !viewportBox.hasSize) return;
    final viewportTop = viewportBox.localToGlobal(Offset.zero).dy;
    final viewportBottom = viewportTop + viewportBox.size.height;
    QuranAyah? candidate;
    QuranAyah? fallback;
    var fallbackVisible = 0.0;
    for (final ayah in items) {
      final itemContext = _ayahKeys[ayah.number]?.currentContext;
      final itemBox = itemContext?.findRenderObject();
      if (itemBox is! RenderBox || !itemBox.hasSize) continue;
      final itemTop = itemBox.localToGlobal(Offset.zero).dy;
      final itemBottom = itemTop + itemBox.size.height;
      final visible =
          (itemBottom.clamp(viewportTop, viewportBottom) -
                  itemTop.clamp(viewportTop, viewportBottom))
              .clamp(0, itemBox.size.height)
              .toDouble();
      if (visible > fallbackVisible) {
        fallback = ayah;
        fallbackVisible = visible;
      }
      if (visible >= (itemBox.size.height * .2).clamp(36, 96)) {
        candidate = ayah;
        break;
      }
    }
    await _persistPosition(candidate ?? fallback, accountScope: scope);
  }

  Future<void> _persistPosition(
    QuranAyah? ayah, {
    AccountScopeSnapshot? accountScope,
  }) async {
    if (ayah == null || ayah.number == _lastPersistedAyah) return;
    final scope =
        accountScope ?? ref.read(localDatabaseProvider).accountScope.current;
    if (scope == null || !_isCurrentAccount(scope)) return;
    final previousAyah = _lastPersistedAyah;
    _lastPersistedAyah = ayah.number;
    if (!widget.savesReadingPlace) {
      _readingSession?.observe(
        surah: ayah.surahNumber,
        ayah: ayah.number,
        page: ayah.pages.firstOrNull ?? 1,
      );
      return;
    }
    try {
      await ref
          .read(quranRepositoryProvider)
          .savePosition(
            surah: ayah.surahNumber,
            ayah: ayah.number,
            page: ayah.pages.firstOrNull ?? 1,
            accountScope: scope,
          );
      _readingSession?.observe(
        surah: ayah.surahNumber,
        ayah: ayah.number,
        page: ayah.pages.firstOrNull ?? 1,
      );
      if (_isCurrentAccount(scope)) {
        ref.invalidate(readingPositionProvider(accountScopeKey(scope)));
      }
    } on AccountScopeChanged {
      if (_lastPersistedAyah == ayah.number) {
        _lastPersistedAyah = previousAyah;
      }
    }
  }

  Future<void> _select(QuranAyah ayah) async {
    final scope = ref.read(localDatabaseProvider).accountScope.current;
    if (scope == null || !_isCurrentAccount(scope)) return;
    setState(() => _selectedAyah = ayah.number);
    _lastPersistedAyah = null;
    await _persistPosition(ayah, accountScope: scope);
    if (!_isCurrentAccount(scope) || !mounted) return;
    await showIqroSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: false,
      builder: (context) => AyahActionSheet(
        reference: QuranAyahReference(
          id: ayah.id,
          surah: ayah.surahNumber,
          ayah: ayah.number,
        ),
        page: ayah.pages.firstOrNull ?? 1,
      ),
    );
  }

  Future<void> _toggleBookmark(QuranAyah ayah) async {
    final scope = ref.read(localDatabaseProvider).accountScope.current;
    if (scope == null || !_isCurrentAccount(scope)) return;
    try {
      final active = await ref
          .read(quranRepositoryProvider)
          .toggleBookmark(
            ayah.surahNumber,
            ayah.number,
            page: ayah.pages.firstOrNull,
            accountScope: scope,
          );
      if (!_isCurrentAccount(scope) || !mounted) return;
      setState(
        () => active
            ? _bookmarks.add(ayah.number)
            : _bookmarks.remove(ayah.number),
      );
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            active ? context.l10n.bookmarkAdded : context.l10n.bookmarkRemoved,
          ),
        ),
      );
    } on AccountScopeChanged {
      return;
    } on Object {
      if (_isCurrentAccount(scope) && mounted) _showOptionalContentError();
    }
  }

  bool _isCurrentAccount(AccountScopeSnapshot scope) {
    return mounted &&
        _accountKey == accountScopeKey(scope) &&
        ref.read(localDatabaseProvider).accountScope.isCurrent(scope);
  }

  bool _isCurrentKey(AccountScopeKey key) =>
      mounted && _accountKey == key && _currentAccountKey() == key;

  AccountScopeKey? _currentAccountKey() {
    final scope = ref.read(localDatabaseProvider).accountScope.current;
    return scope == null ? null : accountScopeKey(scope);
  }

  Future<void> _share(QuranAyah ayah, String surahName, Rect? origin) async {
    final analytics = ref.read(analyticsProvider.notifier);
    final glyphs = await ayahShareGlyphs(
      ref.read(selectedMushafRepositoryProvider),
      ayah.surahNumber,
      ayah.number,
    );
    if (!mounted) return;
    final shared = await shareContent(
      context,
      ayahContentShare(
        locale: Localizations.localeOf(context).languageCode,
        surahName: surahName,
        surah: ayah.surahNumber,
        ayah: ayah.number,
        arabic: ayah.textUthmani,
        glyphs: glyphs,
        translation: _translations[ayah.number]?.text ?? '',
        readInIqro: context.l10n.shareReadInIqro,
      ),
      origin: origin,
    );
    if (shared) {
      analytics.track(AnalyticsEvent.share, const {
        'content_type': 'ayah',
        'method': 'native',
      });
    }
  }

  Future<void> _play(QuranAyah ayah, String surahName) async {
    if (_audioLoadingAyah != null) return;
    final database = ref.read(localDatabaseProvider);
    final scope = database.accountScope.current;
    if (scope == null) return;
    final controller = ref.read(audioControllerProvider.notifier);
    final navigationEpoch = controller.navigationEpoch;
    final repository = ref.read(audioRepositoryProvider);
    final currentAudio = ref.read(audioControllerProvider);
    final activeReciterId = currentAudio.channel == AudioPlaybackChannel.mushaf
        ? currentAudio.reciter?.id
        : null;
    final preferredRecitationId = ref
        .read(appPreferencesProvider)
        .mushafRecitationId;
    final request = ++_audioRequest;
    setState(() => _audioLoadingAyah = ayah.number);
    try {
      final recitations = await repository.recitationsForRole(
        AudioRecitationRole.ayahPlayback,
      );
      if (!_isCurrentAudioRequest(
        scope,
        controller,
        request,
        navigationEpoch: navigationEpoch,
      )) {
        return;
      }
      final recitation =
          recitations
              .where((item) => item.id == preferredRecitationId)
              .firstOrNull ??
          recitations
              .where((item) => item.reciter.id == activeReciterId)
              .firstOrNull ??
          teachingRecitation(recitations) ??
          recitations
              .where((item) => item.code.startsWith('qf-7-'))
              .firstOrNull ??
          recitations.firstOrNull;
      if (recitation == null) throw const FormatException('no recitation');
      final playback = await repository.playback(
        recitationId: recitation.id,
        surah: ayah.surahNumber,
      );
      if (!_isCurrentAudioRequest(
        scope,
        controller,
        request,
        navigationEpoch: navigationEpoch,
      )) {
        return;
      }
      await controller.loadPlayback(
        playback: playback,
        reciter: reciterWithPersonPortrait(
          recitation.reciter,
          apiBaseUrl: ref.read(appConfigProvider).apiBaseUrl,
          reciters: recitations.map((item) => item.reciter),
        ),
        surahName: surahName,
        channel: AudioPlaybackChannel.mushaf,
        startAyah: ayah.number,
        endAyah: ayah.number,
      );
      if (playback.segments.isEmpty && mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(context.l10n.surahPlaysWhole)));
      }
    } on AccountScopeChanged {
      return;
    } on Object {
      if (_isCurrentAudioRequest(
        scope,
        controller,
        request,
        navigationEpoch: navigationEpoch,
      )) {
        if (!mounted) return;
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(context.l10n.noAudio)));
      }
    } finally {
      if (mounted && request == _audioRequest) {
        setState(() => _audioLoadingAyah = null);
      }
    }
  }

  bool _isCurrentAudioRequest(
    AccountScopeSnapshot scope,
    AudioController controller,
    int request, {
    int? navigationEpoch,
  }) {
    return mounted &&
        request == _audioRequest &&
        (navigationEpoch == null ||
            controller.navigationEpoch == navigationEpoch) &&
        ref.read(localDatabaseProvider).accountScope.isCurrent(scope) &&
        identical(ref.read(audioControllerProvider.notifier), controller);
  }

  Future<void> _loadReaderContent() async {
    setState(() => _contentLoading = true);
    try {
      final locale = Localizations.localeOf(context).languageCode;
      final repository = ref.read(quranRepositoryProvider);
      final catalogs = await Future.wait<Object>(<Future<Object>>[
        repository.translationEditions(locale),
        repository.tafsirEditions(locale),
      ]);
      final translations = catalogs[0] as List<QuranTranslationEdition>;
      final tafsirs = catalogs[1] as List<QuranTafsirEdition>;
      final preferences = ref.read(appPreferencesProvider);
      _translationSourceId ??=
          translations
              .where(
                (item) =>
                    item.sourceId == preferences.preferredTranslationSourceId,
              )
              .firstOrNull
              ?.sourceId ??
          translations.firstOrNull?.sourceId;
      _tafsirSourceId ??= initialTafsirSource(
        tafsirs,
        locale: locale,
        preferred: preferences.preferredTafsirSourceId,
      );
      if (!mounted) return;
      setState(() {
        _translationEditions = translations;
        _tafsirEditions = tafsirs;
      });
      await Future.wait<void>(<Future<void>>[
        if (_translationSourceId != null)
          _loadTranslation(_translationSourceId!),
        if (_tafsirSourceId != null) _loadTafsir(_tafsirSourceId!),
      ]);
    } on Object {
      // The reader remains usable with Arabic text when optional localized
      // content has not yet been cached and the network is unavailable.
    } finally {
      if (mounted) setState(() => _contentLoading = false);
    }
  }

  Future<void> _loadTranslation(int sourceId) async {
    _translationSourceId = sourceId;
    try {
      final items = await ref
          .read(quranRepositoryProvider)
          .translations(sourceId: sourceId, surah: widget.surah);
      if (!mounted || _translationSourceId != sourceId) return;
      setState(() {
        _translations = <int, QuranAyahTranslation>{
          for (final item in items) item.ayah: item,
        };
      });
      unawaited(
        ref
            .read(appPreferencesProvider.notifier)
            .setPreferredTranslationSource(sourceId),
      );
    } on Object {
      if (mounted) _showOptionalContentError();
    }
  }

  Future<void> _loadTafsir(int sourceId) async {
    _tafsirSourceId = sourceId;
    try {
      final items = await ref
          .read(quranRepositoryProvider)
          .tafsirs(sourceId: sourceId, surah: widget.surah);
      if (!mounted || _tafsirSourceId != sourceId) return;
      setState(() {
        _tafsirs = _indexTafsirs(items);
      });
      unawaited(
        ref
            .read(appPreferencesProvider.notifier)
            .setPreferredTafsirSource(sourceId),
      );
    } on Object catch (error) {
      // A tafsir is not kept for offline: without a network the surah is
      // read without it, and that is no error to report.
      if (mounted && !(error is ApiException && error.isOffline)) {
        _showOptionalContentError();
      }
    }
  }

  Map<int, QuranAyahTafsir> _indexTafsirs(List<QuranAyahTafsir> items) {
    final indexed = <int, QuranAyahTafsir>{};
    for (final item in items) {
      for (var ayah = 1; ayah <= 286; ayah++) {
        if (item.covers(widget.surah, ayah)) indexed[ayah] = item;
      }
    }
    return indexed;
  }

  void _showOptionalContentError() {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(context.l10n.networkError)));
  }

  Future<void> _showSettings() async {
    final preferences = ref.read(appPreferencesProvider);
    var arabicFontSize = preferences.readerArabicFontSize;
    var lineHeight = preferences.readerLineHeight;
    var ayahSpacing = preferences.readerAyahSpacing;
    var focusMode = preferences.readerFocusMode;
    var typographyWrite = Future<void>.value();
    void persistTypography() {
      final nextFontSize = arabicFontSize;
      final nextLineHeight = lineHeight;
      final nextAyahSpacing = ayahSpacing;
      typographyWrite = typographyWrite.then(
        (_) => ref
            .read(appPreferencesProvider.notifier)
            .setReaderTypography(
              arabicFontSize: nextFontSize,
              lineHeight: nextLineHeight,
              ayahSpacing: nextAyahSpacing,
            ),
      );
    }

    await showIqroSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (context) => StatefulBuilder(
        builder: (context, setSheetState) {
          return SingleChildScrollView(
            padding: const EdgeInsetsDirectional.fromSTEB(20, 12, 20, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Container(
                  width: 42,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Theme.of(context).dividerColor,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
                const SizedBox(height: 18),
                Row(
                  children: <Widget>[
                    Expanded(
                      child: Text(
                        context.l10n.readerSettings,
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.pop(context),
                      icon: const Icon(Icons.close),
                    ),
                  ],
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(context.l10n.focusMode),
                  subtitle: Text(context.l10n.focusModeDescription),
                  secondary: const Icon(Icons.fullscreen_rounded),
                  value: focusMode,
                  onChanged: (value) {
                    setSheetState(() => focusMode = value);
                    unawaited(
                      ref
                          .read(appPreferencesProvider.notifier)
                          .setReaderFocusMode(value),
                    );
                  },
                ),
                const Divider(height: 28),
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: Text(
                    context.l10n.textAppearance,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                const SizedBox(height: 8),
                _ReaderSettingSlider(
                  title: context.l10n.arabicTextSize,
                  valueLabel: '${arabicFontSize.round()}',
                  value: arabicFontSize,
                  min: minReaderArabicFontSize,
                  max: maxReaderArabicFontSize,
                  divisions: 8,
                  onChanged: (value) =>
                      setSheetState(() => arabicFontSize = value),
                  onChangeEnd: (_) => persistTypography(),
                ),
                _ReaderSettingSlider(
                  title: context.l10n.lineSpacing,
                  valueLabel: lineHeight.toStringAsFixed(1),
                  value: lineHeight,
                  min: minReaderLineHeight,
                  max: maxReaderLineHeight,
                  divisions: 9,
                  onChanged: (value) => setSheetState(() => lineHeight = value),
                  onChangeEnd: (_) => persistTypography(),
                ),
                _ReaderSettingSlider(
                  title: context.l10n.ayahSpacing,
                  valueLabel: '${ayahSpacing.round()}',
                  value: ayahSpacing,
                  min: minReaderAyahSpacing,
                  max: maxReaderAyahSpacing,
                  divisions: 8,
                  onChanged: (value) =>
                      setSheetState(() => ayahSpacing = value),
                  onChangeEnd: (_) => persistTypography(),
                ),
                Align(
                  alignment: AlignmentDirectional.centerEnd,
                  child: TextButton.icon(
                    onPressed: () {
                      setSheetState(() {
                        arabicFontSize = defaultReaderArabicFontSize;
                        lineHeight = defaultReaderLineHeight;
                        ayahSpacing = defaultReaderAyahSpacing;
                      });
                      persistTypography();
                    },
                    icon: const Icon(Icons.restart_alt_rounded),
                    label: Text(context.l10n.reset),
                  ),
                ),
                const Divider(height: 28),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(context.l10n.translation),
                  subtitle: Text(
                    _translationEditions
                            .where(
                              (item) => item.sourceId == _translationSourceId,
                            )
                            .firstOrNull
                            ?.name ??
                        context.l10n.translationUnavailable,
                  ),
                  value: _showTranslation,
                  onChanged: _translationEditions.isEmpty
                      ? null
                      : (value) {
                          setState(() => _showTranslation = value);
                          setSheetState(() {});
                        },
                ),
                if (_translationEditions.length > 1 && _showTranslation)
                  DropdownButtonFormField<int>(
                    initialValue: _translationSourceId,
                    isExpanded: true,
                    decoration: InputDecoration(
                      labelText: context.l10n.translation,
                    ),
                    items: _translationEditions
                        .map(
                          (item) => DropdownMenuItem<int>(
                            value: item.sourceId,
                            child: Text(
                              item.name,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        )
                        .toList(growable: false),
                    onChanged: (value) {
                      if (value == null) return;
                      unawaited(_loadTranslation(value));
                      setSheetState(() {});
                    },
                  ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(context.l10n.tafsir),
                  subtitle: Text(
                    _tafsirEditions
                            .where((item) => item.sourceId == _tafsirSourceId)
                            .firstOrNull
                            ?.name ??
                        context.l10n.tafsirUnavailable,
                  ),
                  value: _showTafsir && _tafsirEditions.isNotEmpty,
                  onChanged: _tafsirEditions.isEmpty
                      ? null
                      : (value) {
                          setState(() => _showTafsir = value);
                          setSheetState(() {});
                          unawaited(
                            ref
                                .read(appPreferencesProvider.notifier)
                                .setReaderShowTafsir(value),
                          );
                        },
                ),
                if (_tafsirEditions.length > 1 && _showTafsir)
                  DropdownButtonFormField<int>(
                    initialValue: _tafsirSourceId,
                    isExpanded: true,
                    decoration: InputDecoration(labelText: context.l10n.tafsir),
                    items: _tafsirEditions
                        .map(
                          (item) => DropdownMenuItem<int>(
                            value: item.sourceId,
                            child: Text(
                              item.name,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        )
                        .toList(growable: false),
                    onChanged: (value) {
                      if (value == null) return;
                      unawaited(_loadTafsir(value));
                      setSheetState(() {});
                    },
                  ),
              ],
            ),
          );
        },
      ),
    );
    await typographyWrite;
  }
}

class _ReaderSettingSlider extends StatelessWidget {
  const _ReaderSettingSlider({
    required this.title,
    required this.valueLabel,
    required this.value,
    required this.min,
    required this.max,
    required this.divisions,
    required this.onChanged,
    required this.onChangeEnd,
  });

  final String title;
  final String valueLabel;
  final double value;
  final double min;
  final double max;
  final int divisions;
  final ValueChanged<double> onChanged;
  final ValueChanged<double> onChangeEnd;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: title,
      value: valueLabel,
      child: Column(
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(child: Text(title)),
              Text(valueLabel, style: Theme.of(context).textTheme.labelLarge),
            ],
          ),
          Slider(
            value: value,
            min: min,
            max: max,
            divisions: divisions,
            label: valueLabel,
            onChanged: onChanged,
            onChangeEnd: onChangeEnd,
          ),
        ],
      ),
    );
  }
}

class _ReaderIntro extends StatelessWidget {
  const _ReaderIntro({required this.surah, required this.title});
  final Surah? surah;
  final String title;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.symmetric(vertical: 22, horizontal: 18),
      decoration: BoxDecoration(
        color: context.iqroColors.ink,
        borderRadius: BorderRadius.circular(22),
      ),
      child: Column(
        children: <Widget>[
          Text(
            surah?.nameAr ?? title,
            textDirection: TextDirection.rtl,
            style: Theme.of(context).textTheme.headlineMedium?.copyWith(
              color: Colors.white,
              fontFamily: IqroTheme.arabicFontFamily,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            surah?.revelationType == 'meccan'
                ? context.l10n.meccan
                : context.l10n.medinan,
            style: TextStyle(color: Colors.white.withValues(alpha: .72)),
          ),
        ],
      ),
    );
  }
}

/// One ayah in the text reader: the Arabic, its meaning and the actions —
/// listen, repeat, speed, favourite, share — with its place in the surah.
class ReaderAyahCard extends StatelessWidget {
  const ReaderAyahCard({
    super.key,
    required this.ayah,
    required this.selected,
    required this.highlightColorKey,
    this.marked = false,
    required this.audioActive,
    required this.audioPlaying,
    required this.audioLoading,
    required this.bookmarked,
    required this.showTranslation,
    required this.showTafsir,
    required this.translation,
    required this.tafsir,
    this.tafsirGroupStart,
    this.onOpenTafsirGroup,
    required this.contentLoading,
    required this.arabicFontSize,
    required this.arabicLineHeight,
    required this.ayahCount,
    required this.repeatEnabled,
    required this.speed,
    required this.onSelected,
    required this.onBookmark,
    required this.onPlay,
    required this.onToggleRepeat,
    required this.onCycleSpeed,
    required this.onShare,
    this.wordRegistry,
    this.wordRange,
    this.playingWord,
    this.onWordRange,
    this.onWordDrag,
    this.script,
  });
  final QuranAyah ayah;
  final bool selected;
  final String? highlightColorKey;

  /// A quarter of a hizb starts at this ayah and is being announced.
  final bool marked;
  final bool audioActive;
  final bool audioPlaying;
  final bool audioLoading;
  final bool bookmarked;
  final bool showTranslation;
  final bool showTafsir;
  final QuranAyahTranslation? translation;
  final QuranAyahTafsir? tafsir;

  /// The group's first ayah when [tafsir] is shown under it instead of here.
  final int? tafsirGroupStart;
  final ValueChanged<int>? onOpenTafsirGroup;
  final bool contentLoading;
  final double arabicFontSize;
  final double arabicLineHeight;
  final int ayahCount;
  final bool repeatEnabled;
  final double speed;
  final VoidCallback onSelected;
  final VoidCallback onBookmark;
  final VoidCallback onPlay;

  /// Null while another ayah, or nothing, is playing.
  final VoidCallback? onToggleRepeat;
  final VoidCallback? onCycleSpeed;
  final ValueChanged<Rect?> onShare;

  /// Turns on word selection: a long press on the Arabic text selects words.
  final ReaderWordRegistry? wordRegistry;
  final QuranWordRange? wordRange;
  final QuranWord? playingWord;
  final ValueChanged<QuranWordRange>? onWordRange;
  final ValueChanged<Offset>? onWordDrag;

  /// The ayah as the selected Mushaf writes it; null draws the plain text.
  final MushafAyahScript? script;

  /// "Tafsir of ayahs 16–19" over an explanation written for a group.
  String _tafsirTitle(BuildContext context) {
    final record = tafsir;
    if (record == null) return context.l10n.tafsir;
    final start = record.rangeStart;
    final end = record.rangeEnd;
    if (start.$1 != end.$1 || start.$2 >= end.$2) return context.l10n.tafsir;
    return context.l10n.tafsirRangeTitle(start.$2, end.$2);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    // A tajweed font paints black letters itself: on a dark card they need
    // the Mushaf's paper under them.
    final onPaper =
        (this.script?.colored ?? false) && theme.brightness == Brightness.dark;
    final arabicStyle = theme.textTheme.headlineMedium?.copyWith(
      color: onPaper ? mushafInkColor : IqroTheme.arabicInk(context),
      fontFamily: IqroTheme.arabicFontFamily,
      fontWeight: FontWeight.normal,
      fontSize: arabicFontSize,
      height: arabicLineHeight,
    );
    // Every surah but al-Fatiha and at-Tawba opens with the basmala, which
    // is not counted as its first ayah: it stands on its own line.
    final parts =
        ayah.number == 1 && ayah.surahNumber != 1 && ayah.surahNumber != 9
        ? splitDuaArabic(ayah.textUthmani)
        : <DuaArabicPart>[DuaArabicPart(ayah.textUthmani)];
    final translationText = translation?.text.trim() ?? '';
    final script = parts.where((part) => !part.opening).length == 1
        ? this.script
        : null;
    return Semantics(
      selected: selected || audioActive,
      child: IqroCard(
        onTap: onSelected,
        padding: const EdgeInsets.fromLTRB(18, 22, 18, 14),
        color: highlightColorKey != null
            ? ayahHighlightCardColor(context, highlightColorKey)
            : marked
            ? Color.alphaBlend(
                scheme.onSurface.withValues(alpha: .08),
                scheme.surface,
              )
            : null,
        borderColor: audioActive
            ? scheme.tertiary
            : selected
            ? scheme.primary
            : null,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            for (final (index, part) in parts.indexed) ...<Widget>[
              if (index > 0) const SizedBox(height: 10),
              if (script != null && !part.opening)
                _onPaper(
                  onPaper,
                  wordRegistry != null && onWordRange != null
                      ? ReaderAyahWords(
                          key: ValueKey('reader-ayah-${ayah.number}'),
                          surah: ayah.surahNumber,
                          ayah: ayah.number,
                          words: quranWords(part.text),
                          spans: script.words,
                          markerSpan: TextSpan(
                            children: <InlineSpan>[
                              const TextSpan(text: '\u00A0'),
                              ?script.marker,
                            ],
                          ),
                          style: arabicStyle,
                          registry: wordRegistry!,
                          range: wordRange,
                          playingWord: playingWord,
                          onRange: onWordRange!,
                          onDrag: onWordDrag,
                        )
                      : Text.rich(
                          script.span(arabicStyle),
                          key: ValueKey('reader-ayah-${ayah.number}'),
                          textAlign: TextAlign.center,
                          textDirection: TextDirection.rtl,
                        ),
                )
              else if (wordRegistry != null &&
                  onWordRange != null &&
                  !part.opening)
                ReaderAyahWords(
                  key: part == parts.last
                      ? ValueKey('reader-ayah-${ayah.number}')
                      : null,
                  surah: ayah.surahNumber,
                  ayah: ayah.number,
                  words: quranWords(part.text),
                  firstPosition:
                      1 +
                      parts
                          .take(index)
                          .where((item) => !item.opening)
                          .fold(
                            0,
                            (sum, item) => sum + quranWords(item.text).length,
                          ),
                  marker: part == parts.last
                      ? '  ﴿${arabicIndicDigits(ayah.number)}﴾'
                      : '',
                  style: arabicStyle,
                  registry: wordRegistry!,
                  range: wordRange,
                  playingWord: playingWord,
                  onRange: onWordRange!,
                  onDrag: onWordDrag,
                )
              else
                Text(
                  part == parts.last
                      ? '${part.text}  ﴿${arabicIndicDigits(ayah.number)}﴾'
                      : part.text,
                  key: part == parts.last
                      ? ValueKey('reader-ayah-${ayah.number}')
                      : null,
                  textAlign: TextAlign.center,
                  textDirection: TextDirection.rtl,
                  style: part.opening
                      ? arabicStyle?.copyWith(
                          fontSize: arabicFontSize * .8,
                          color: scheme.primary,
                        )
                      : arabicStyle,
                ),
            ],
            if (showTranslation) ...<Widget>[
              const SizedBox(height: 16),
              if (contentLoading && translationText.isEmpty)
                const Center(
                  child: SizedBox.square(
                    dimension: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                )
              else
                Text(
                  translationText.isEmpty
                      ? context.l10n.translationUnavailable
                      : translationText,
                  key: ValueKey('reader-translation-${ayah.number}'),
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyLarge?.copyWith(
                    color: translationText.isEmpty
                        ? scheme.onSurfaceVariant
                        : scheme.primary,
                    height: 1.55,
                  ),
                ),
            ],
            if (showTafsir && tafsirGroupStart != null) ...<Widget>[
              const SizedBox(height: 14),
              _TafsirGroupNote(
                key: ValueKey('reader-tafsir-note-${ayah.number}'),
                text: context.l10n.tafsirSharedNote(
                  tafsirGroupStart!,
                  tafsir!.rangeEnd.$2,
                  tafsirGroupStart!,
                ),
                onTap: onOpenTafsirGroup == null
                    ? null
                    : () => onOpenTafsirGroup!(tafsirGroupStart!),
              ),
            ] else if (showTafsir &&
                tafsir?.text.trim().isNotEmpty == true) ...<Widget>[
              // No tafsir in the app's language, or none without the
              // network: the card stays as it is without one.
              const SizedBox(height: 14),
              _ReaderContentBlock(
                key: ValueKey('reader-tafsir-${ayah.number}'),
                icon: Icons.auto_stories_outlined,
                title: _tafsirTitle(context),
                text: tafsir!.text.trim(),
              ),
            ],
            const SizedBox(height: 16),
            DecoratedBox(
              decoration: BoxDecoration(
                color: scheme.primaryContainer.withValues(alpha: .7),
                borderRadius: BorderRadius.circular(22),
              ),
              child: IconButtonTheme(
                data: IconButtonThemeData(
                  style: IconButton.styleFrom(foregroundColor: scheme.primary),
                ),
                child: Row(
                  children: <Widget>[
                    Expanded(
                      child: audioLoading
                          ? const Center(
                              child: SizedBox.square(
                                dimension: 22,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              ),
                            )
                          : IconButton(
                              tooltip: audioPlaying
                                  ? context.l10n.pause
                                  : context.l10n.listen,
                              onPressed: onPlay,
                              icon: Icon(
                                audioPlaying ? Icons.pause : Icons.play_arrow,
                              ),
                            ),
                    ),
                    Expanded(
                      child: IconButton(
                        tooltip: context.l10n.repeat,
                        isSelected: repeatEnabled,
                        onPressed: onToggleRepeat,
                        selectedIcon: const Icon(Icons.repeat_one),
                        icon: const Icon(Icons.repeat),
                      ),
                    ),
                    Expanded(
                      child: TextButton(
                        onPressed: onCycleSpeed,
                        child: Text(
                          '${playbackSpeedLabel(speed)}×',
                          semanticsLabel: context.l10n.speed,
                        ),
                      ),
                    ),
                    Expanded(
                      child: IconButton(
                        tooltip: context.l10n.favorites,
                        isSelected: bookmarked,
                        onPressed: onBookmark,
                        selectedIcon: const Icon(Icons.bookmark),
                        icon: const Icon(Icons.bookmark_border),
                      ),
                    ),
                    Expanded(
                      child: Builder(
                        builder: (buttonContext) => IconButton(
                          tooltip: context.l10n.shareAyah,
                          icon: const Icon(Icons.ios_share_outlined),
                          onPressed: () {
                            final box = buttonContext.findRenderObject();
                            onShare(
                              box is RenderBox
                                  ? box.localToGlobal(Offset.zero) & box.size
                                  : null,
                            );
                          },
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsetsDirectional.only(end: 8),
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: scheme.surface.withValues(alpha: .7),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 6,
                          ),
                          child: Text(
                            '${ayah.number}/$ayahCount',
                            style: theme.textTheme.labelLarge,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

Widget _onPaper(bool paper, Widget child) => paper
    ? DecoratedBox(
        decoration: BoxDecoration(
          color: mushafPaperColor,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          child: child,
        ),
      )
    : child;

/// Under the second and later ayahs of a group: where its explanation is.
class _TafsirGroupNote extends StatelessWidget {
  const _TafsirGroupNote({super.key, required this.text, required this.onTap});

  final String text;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Material(
      color: scheme.surfaceContainerLow,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            children: <Widget>[
              const IqroIcon(Icons.auto_stories_outlined, size: 18),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  text,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ),
              if (onTap != null) ...<Widget>[
                const SizedBox(width: 8),
                IqroIcon(
                  Icons.arrow_upward_rounded,
                  size: 18,
                  color: scheme.primary,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// The tafsir under an ayah. A long one opens with its first lines, so the
/// next ayah stays near; the button below opens the rest.
class _ReaderContentBlock extends StatefulWidget {
  const _ReaderContentBlock({
    required this.icon,
    required this.title,
    required this.text,
    super.key,
  });

  final IconData icon;
  final String title;
  final String text;

  @override
  State<_ReaderContentBlock> createState() => _ReaderContentBlockState();
}

class _ReaderContentBlockState extends State<_ReaderContentBlock> {
  /// Lines of a long tafsir shown before the reader asks for all of it.
  static const _collapsedLines = 6;

  var _expanded = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final style = theme.textTheme.bodyMedium?.copyWith(height: 1.5);
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 6),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(16),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final painter = TextPainter(
            text: TextSpan(text: widget.text, style: style),
            textDirection: Directionality.of(context),
            textScaler: MediaQuery.textScalerOf(context),
            maxLines: _collapsedLines,
          )..layout(maxWidth: constraints.maxWidth);
          final long = painter.didExceedMaxLines;
          painter.dispose();
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Row(
                children: <Widget>[
                  IqroIcon(widget.icon, size: 18),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      widget.title,
                      style: theme.textTheme.titleSmall,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 9),
              Text(
                widget.text,
                style: style,
                maxLines: long && !_expanded ? _collapsedLines : null,
                overflow: long && !_expanded ? TextOverflow.ellipsis : null,
              ),
              if (long)
                Align(
                  alignment: AlignmentDirectional.centerEnd,
                  child: TextButton(
                    onPressed: () => setState(() => _expanded = !_expanded),
                    child: Text(
                      _expanded
                          ? context.l10n.tafsirCollapse
                          : context.l10n.tafsirShowAll,
                    ),
                  ),
                )
              else
                const SizedBox(height: 8),
            ],
          );
        },
      ),
    );
  }
}
