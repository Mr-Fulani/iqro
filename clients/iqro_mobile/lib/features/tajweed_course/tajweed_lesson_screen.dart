import 'dart:async';

import 'package:flutter/foundation.dart' show listEquals;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/providers.dart';
import '../../core/analytics/analytics.dart';
import '../../core/audio/audio_controller.dart';
import '../../core/design_system/iqro_step_flow.dart';
import '../../core/design_system/iqro_widgets.dart';
import '../../core/theme/iqro_theme.dart';
import '../courses/course_feedback.dart';
import '../courses/course_models.dart' show NoteBlock;
import '../courses/course_notes_view.dart';
import '../courses/course_sources.dart';
import '../courses/lesson_media_view.dart';
import '../courses/lesson_video_player.dart';
import '../tajweed/tajweed_rule_card.dart' show tajweedMixedText;
import '../tajweed/tajweed_sheet.dart'
    show TajweedRuleDot, tajweedArabicStyle, tajweedBodyStyle, tajweedLabel;
import 'tajweed_course_home_screen.dart'
    show tajweedLessonPath, tajweedPracticePath;
import 'tajweed_course_models.dart';
import 'tajweed_course_progress.dart';
import 'tajweed_course_sound.dart';
import 'tajweed_course_words.dart';
import 'tajweed_lesson_simple.dart';

/// One lesson of the tajweed course. Opens on [stepSlug] once the lesson has
/// it, otherwise on the saved step of an unfinished lesson.
class TajweedLessonScreen extends ConsumerStatefulWidget {
  const TajweedLessonScreen({
    required this.lessonSlug,
    this.stepSlug,
    this.courseSlug = tajweedCourseSlug,
    super.key,
  });

  final String courseSlug;
  final String lessonSlug;
  final String? stepSlug;

  @override
  ConsumerState<TajweedLessonScreen> createState() =>
      _TajweedLessonScreenState();
}

class _TajweedLessonScreenState extends ConsumerState<TajweedLessonScreen> {
  late final Future<TajweedCourseProgress> _progress = _readProgress();

  Future<TajweedCourseProgress> _readProgress() async {
    final sync = ref.read(tajweedProgressSyncProvider);
    TajweedCourseProgress progress;
    try {
      progress = await ref
          .read(tajweedCourseProgressStoreProvider)
          .read(widget.courseSlug);
    } on Object {
      // Unreadable progress opens the lesson from its first step.
      progress = const TajweedCourseProgress();
    }
    // The lesson opens where it was left on this device; the account's copy
    // arrives for the next time.
    unawaited(sync.sync(widget.courseSlug));
    return progress;
  }

  @override
  Widget build(BuildContext context) {
    final course = ref.watch(tajweedCourseProvider(widget.courseSlug));
    final document = course.valueOrNull;
    if (document == null) {
      return Scaffold(
        appBar: IqroTopBar(title: context.l10n.tajweedCourseTitle),
        body: course.hasError
            ? IqroAsyncError(
                title: context.l10n.tajweedCourseUnavailable,
                onRetry: () =>
                    ref.invalidate(tajweedCourseProvider(widget.courseSlug)),
              )
            : const IqroLoading(),
      );
    }
    final lesson = document.lesson(widget.lessonSlug);
    if (lesson == null) {
      return Scaffold(
        appBar: IqroTopBar(title: context.l10n.tajweedCourseTitle),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Text(
              context.l10n.salahLessonNotFound,
              textAlign: TextAlign.center,
            ),
          ),
        ),
      );
    }
    return FutureBuilder<TajweedCourseProgress>(
      future: _progress,
      builder: (context, snapshot) {
        final progress = snapshot.data;
        if (progress == null) {
          return Scaffold(
            appBar: IqroTopBar(title: lesson.title),
            body: const IqroLoading(),
          );
        }
        return TajweedLessonPlayer(
          key: ValueKey(
            '${document.course.version}:${lesson.slug}:${widget.stepSlug}',
          ),
          courseSlug: widget.courseSlug,
          document: document,
          lesson: lesson,
          resume: progress.resumeSteps(lesson.slug, widget.stepSlug),
        );
      },
    );
  }
}

/// The steps of a lesson: the rule, how to read it, examples from the
/// Quran and «find the rule». The examples arrive after the lesson opens.
class TajweedLessonPlayer extends ConsumerStatefulWidget {
  const TajweedLessonPlayer({
    required this.courseSlug,
    required this.document,
    required this.lesson,
    this.resume = const [],
    super.key,
  });

  final String courseSlug;
  final TajweedCourseDocument document;
  final TajweedCourseLesson lesson;

  /// Steps to open on, by preference, once the lesson has them.
  final List<String> resume;

  @override
  ConsumerState<TajweedLessonPlayer> createState() =>
      _TajweedLessonPlayerState();
}

enum _Feedback { wrong, correct, shown }

class _TajweedLessonPlayerState extends ConsumerState<TajweedLessonPlayer>
    with WidgetsBindingObserver {
  late IqroStepController _pager;
  // A new pager opens a step right after the steps changed, see _restartAt.
  var _pagerGeneration = 0;
  late final TajweedCourseSound _sound;
  // Kept for dispose, when ref can no longer be read.
  late AudioController _audio;

  var _loading = true;
  var _failed = false;
  var _shown = const <TajweedCourseExample>[];
  TajweedCourseExample? _find;

  /// `next_offset` of the last answer: «More examples» and «Another ayah»
  /// both continue from it, so no ayah comes twice.
  int? _cursor;
  var _moreLoading = false;
  var _moreFailed = false;
  var _anotherLoading = false;
  var _anotherFailed = false;

  // «Find the rule».
  int? _chosen;
  final _wrong = <int>{};
  var _misses = 0;
  int? _revealed;
  var _found = false;

  /// Steps to resume on that wait for the examples; a turn of the page by
  /// the learner cancels them.
  var _pending = const <String>[];
  late List<String> _steps;
  var _finishing = false;
  var _completed = false;
  late final CourseEventQueue _events;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _audio = ref.read(audioControllerProvider.notifier);
    // The counters of «Статистика курсов», as a thematic course sends them.
    _events = ref.read(courseEventQueueProvider);
    _events.add(
      widget.courseSlug,
      widget.lesson.slug,
      CourseEvent.lessonOpened,
    );
    _sound = TajweedCourseSound(
      audio: _controller,
      repository: ref.read(audioRepositoryProvider),
      recitation: ref.read(tajweedCourseRecitationProvider),
    );
    // «Alphabet and sounds» has no examples to wait for.
    if (widget.lesson.isBasics) _loading = false;
    _steps = _stepSlugs();
    final first = widget.resume.isEmpty ? null : widget.resume.first;
    final initial = first == null ? -1 : _steps.indexOf(first);
    if (first != null && initial < 0) _pending = widget.resume;
    _pager = IqroStepController(initialIndex: initial < 0 ? 0 : initial);
    if (_pending.isEmpty) unawaited(_record(_pager.index.value));
    if (!widget.lesson.isBasics) unawaited(_loadExamples());
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Another screen over the lesson leaves the step too.
    if (!TickerMode.valuesOf(context).enabled) _stopAudio();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.hidden ||
        state == AppLifecycleState.paused) {
      _stopAudio();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _stopAudio();
    unawaited(_events.flush());
    _sound.dispose();
    _pager.dispose();
    super.dispose();
  }

  AudioController _controller() {
    // In dispose the element is already unmounted and ref is gone.
    if (context.mounted) _audio = ref.read(audioControllerProvider.notifier);
    return _audio;
  }

  void _stopAudio() => unawaited(_sound.stopAll());

  List<String> _stepSlugs() => widget.lesson.isBasics
      ? tajweedBasicsSteps
      : tajweedLessonStepSlugs(
          _loading || _failed ? 1 : _shown.length,
          find: _find != null,
        );

  Future<void> _loadExamples() async {
    if (!_loading) {
      setState(() {
        _loading = true;
        _failed = false;
      });
    }
    try {
      final page = await ref
          .read(tajweedCourseRepositoryProvider)
          .examples(
            widget.courseSlug,
            widget.lesson.slug,
            offset: 0,
            limit: tajweedFirstExamples,
          );
      if (!mounted) return;
      final split = splitFirstTajweedExamples(page.examples);
      setState(() {
        _loading = false;
        _failed = page.examples.isEmpty;
        _shown = split.shown;
        _find = split.find;
        _cursor = page.nextOffset;
        _steps = _stepSlugs();
      });
    } on Object {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _failed = true;
        _steps = _stepSlugs();
      });
    }
    _resume();
  }

  /// Opens the saved or linked step now that the examples are here; a step
  /// the lesson does not have leaves it where it is.
  void _resume() {
    final pending = _pending;
    if (pending.isEmpty || !mounted) return;
    _pending = const [];
    final target = pending
        .map(_steps.indexOf)
        .where((index) => index >= 0)
        .firstOrNull;
    if (target != null && target != _pager.index.value) {
      _restartAt(target);
    } else {
      unawaited(_record(_pager.index.value));
    }
  }

  /// Opens [index] right after the steps changed. A PageView lays out its new
  /// page count only when its visible page changes, so turning the old pager
  /// could stop short of [index]; a new pager starts on it.
  void _restartAt(int index) {
    final old = _pager;
    setState(() {
      _pager = IqroStepController(initialIndex: index);
      _pagerGeneration += 1;
    });
    WidgetsBinding.instance.addPostFrameCallback((_) => old.dispose());
    _onPageChanged(index);
  }

  void _onPageChanged(int index) {
    _pending = const [];
    _stopAudio();
    _sound.clearFailure();
    unawaited(_record(index));
  }

  Future<void> _record(int index) async {
    if (index < 0 || index >= _steps.length) return;
    try {
      await ref
          .read(tajweedCourseProgressStoreProvider)
          .recordStep(
            course: widget.courseSlug,
            lesson: widget.lesson.slug,
            stepSlug: _steps[index],
            contentVersion: widget.document.course.version,
          );
      if (mounted) {
        ref.invalidate(tajweedCourseProgressProvider(widget.courseSlug));
      }
    } on Object {
      // Progress is a convenience: a failed write must not stop the lesson.
    }
  }

  Future<void> _moreExamples() async {
    final cursor = _cursor;
    if (cursor == null || _moreLoading) return;
    setState(() {
      _moreLoading = true;
      _moreFailed = false;
    });
    try {
      final page = await ref
          .read(tajweedCourseRepositoryProvider)
          .examples(
            widget.courseSlug,
            widget.lesson.slug,
            offset: cursor,
            limit: tajweedMoreExamples,
          );
      if (!mounted) return;
      // The first new example comes right after the ones already read.
      final first = 2 + _shown.length;
      setState(() {
        _moreLoading = false;
        _shown = [..._shown, ...page.examples];
        _cursor = page.nextOffset;
        _steps = _stepSlugs();
      });
      if (page.examples.isNotEmpty) _restartAt(first);
    } on Object {
      if (!mounted) return;
      setState(() {
        _moreLoading = false;
        _moreFailed = true;
      });
    }
  }

  Future<void> _anotherAyah() async {
    final cursor = _cursor;
    if (cursor == null || _anotherLoading) return;
    _stopAudio();
    setState(() {
      _anotherLoading = true;
      _anotherFailed = false;
    });
    try {
      final page = await ref
          .read(tajweedCourseRepositoryProvider)
          .examples(
            widget.courseSlug,
            widget.lesson.slug,
            offset: cursor,
            limit: 1,
          );
      if (!mounted) return;
      setState(() {
        _anotherLoading = false;
        _cursor = page.nextOffset;
        if (page.examples.isNotEmpty) {
          _find = page.examples.first;
          _chosen = null;
          _wrong.clear();
          _misses = 0;
          _revealed = null;
          _found = false;
        }
      });
    } on Object {
      if (!mounted) return;
      setState(() {
        _anotherLoading = false;
        _anotherFailed = true;
      });
    }
  }

  void _onWord(int position) {
    final occurrence = _find?.occurrenceAt(position) ?? -1;
    setState(() {
      _chosen = position;
      if (occurrence >= 0) {
        _revealed = occurrence;
        _found = true;
      } else {
        _wrong.add(position);
        _misses += 1;
      }
    });
  }

  void _showAnswer() => setState(() {
    _revealed = 0;
    _found = false;
  });

  void _goTo(int index) => _pager.goTo(context, index, _steps.length);

  void _next() {
    final index = _pager.index.value;
    if (index >= _steps.length - 1) {
      unawaited(_finish());
    } else {
      _goTo(index + 1);
    }
  }

  void _previous() => _goTo(_pager.index.value - 1);

  Future<void> _finish() async {
    if (_finishing) return;
    _finishing = true;
    _stopAudio();
    final sync = ref.read(tajweedProgressSyncProvider);
    final store = ref.read(tajweedCourseProgressStoreProvider);
    try {
      // Counted when the lesson is not yet completed on this device.
      final before = await store.read(widget.courseSlug);
      if (before.statusOf(widget.lesson.slug) !=
          TajweedLessonStatus.completed) {
        _events.add(
          widget.courseSlug,
          widget.lesson.slug,
          CourseEvent.lessonCompleted,
        );
      }
    } on Object {
      // Counters are best effort.
    }
    try {
      await store.complete(
        course: widget.courseSlug,
        lesson: widget.lesson.slug,
        stepSlug: _steps[_pager.index.value],
        contentVersion: widget.document.course.version,
      );
    } on Object {
      // The lesson still ends; the next visit records it again.
    }
    unawaited(sync.sync(widget.courseSlug));
    if (!mounted) return;
    ref.read(analyticsProvider.notifier).track(AnalyticsEvent.lessonComplete, {
      'course': widget.courseSlug,
      'lesson': widget.lesson.slug,
    });
    ref.invalidate(tajweedCourseProgressProvider(widget.courseSlug));
    setState(() {
      _finishing = false;
      _completed = true;
    });
  }

  void _allLessons() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go('/tajweed');
    }
  }

  @override
  Widget build(BuildContext context) {
    final lesson = widget.lesson;
    final chapter = widget.document.sectionOf(lesson);
    return Scaffold(
      appBar: IqroTopBar(title: lesson.title),
      body: SafeArea(
        top: false,
        child: _completed
            ? _CompletedView(
                lesson: lesson,
                target: widget.document.targetOrNull(lesson),
                chapter: _chapterProgress(chapter),
                next: widget.document.nextLesson(lesson.slug),
                onNext: (next) =>
                    context.pushReplacement(tajweedLessonPath(next.slug)),
                onPractice: () => context.pushReplacement(tajweedPracticePath),
                onAllLessons: _allLessons,
              )
            : Column(
                children: <Widget>[
                  ValueListenableBuilder<int>(
                    valueListenable: _pager.index,
                    builder: (context, index, _) => _StepHeader(
                      chapter: chapter,
                      label: context.l10n.tajweedCourseStepOf(
                        index + 1,
                        _steps.length,
                      ),
                      value: (index + 1) / _steps.length,
                    ),
                  ),
                  Expanded(
                    child: IqroStepPager(
                      key: ValueKey('tajweed-course-pager-$_pagerGeneration'),
                      controller: _pager,
                      keyPrefix: 'tajweed-course',
                      nextLabel: context.l10n.tajweedNextStep,
                      previousLabel: context.l10n.tajweedPreviousStep,
                      onNext: _next,
                      onPrevious: _previous,
                      itemCount: _steps.length,
                      onPageChanged: _onPageChanged,
                      itemBuilder: (context, index) => KeyedSubtree(
                        key: ValueKey('tajweed-course-step-${_steps[index]}'),
                        child: index == _steps.length - 1
                            ? _LessonEnd(
                                sources: widget.lesson.sources,
                                child: _page(context, _steps[index]),
                              )
                            : _page(context, _steps[index]),
                      ),
                    ),
                  ),
                  ValueListenableBuilder<int>(
                    valueListenable: _pager.index,
                    builder: (context, index, _) => IqroStepButtons(
                      keyPrefix: 'tajweed-course',
                      isFirst: index == 0,
                      isLast: index == _steps.length - 1,
                      onBack: _previous,
                      onNext: _next,
                      backLabel: context.l10n.tajweedPrevious,
                      nextLabel: context.l10n.tajweedNext,
                      finishLabel: context.l10n.tajweedCourseFinish,
                    ),
                  ),
                ],
              ),
      ),
    );
  }

  /// The lesson's chapter and how much of it is done, this lesson included.
  ({String title, int done, int total})? _chapterProgress(
    TajweedCourseSection? chapter,
  ) {
    if (chapter == null || chapter.color == null) return null;
    final progress = ref
        .watch(tajweedCourseProgressProvider(widget.courseSlug))
        .valueOrNull;
    final lessons = widget.document.sectionLessons(chapter);
    final done = lessons
        .where(
          (lesson) =>
              lesson.slug == widget.lesson.slug ||
              progress?.statusOf(lesson.slug) == TajweedLessonStatus.completed,
        )
        .length;
    return (title: chapter.title, done: done, total: lessons.length);
  }

  Widget _page(BuildContext context, String slug) {
    final document = widget.document;
    final lesson = widget.lesson;
    if (lesson.isBasics) {
      return switch (slug) {
        'intro' => _BasicsIntroPage(
          lesson: lesson,
          pendingReview: document.pendingReview,
        ),
        'table' => _BasicsTablePage(lesson: lesson),
        _ => _HowPage(lesson: lesson),
      };
    }
    final target = document.target(lesson);
    if (slug == 'intro') {
      return _IntroPage(
        courseSlug: widget.courseSlug,
        language: document.course.language,
        lesson: lesson,
        target: target,
        pendingReview: document.pendingReview,
        example: _loading || _failed ? null : _shown.firstOrNull,
        examplesLoading: _loading,
        sound: _sound,
      );
    }
    if (slug == 'how') return _HowPage(lesson: lesson);
    if (slug == 'find') {
      final example = _find!;
      final revealed = _revealed;
      return _FindPage(
        example: example,
        target: target,
        sound: _sound,
        chosen: _chosen,
        wrong: _wrong,
        revealed: revealed,
        feedback: revealed != null
            ? (_found ? _Feedback.correct : _Feedback.shown)
            : _chosen != null
            ? _Feedback.wrong
            : null,
        canShowAnswer: revealed == null && _misses >= 2,
        onWord: _onWord,
        onShowAnswer: _showAnswer,
        onAnother: _cursor == null ? null : _anotherAyah,
        anotherLoading: _anotherLoading,
        anotherFailed: _anotherFailed,
      );
    }
    if (_loading) return const _ExamplesLoading();
    if (_failed) return _ExamplesError(onRetry: _loadExamples);
    final number = int.parse(slug.substring('example-'.length));
    final last = number == _shown.length;
    return _ExamplePage(
      example: _shown[number - 1],
      number: number,
      total: _shown.length,
      target: target,
      simple: lesson.simple,
      sound: _sound,
      onMore: last && _cursor != null ? _moreExamples : null,
      moreLoading: _moreLoading,
      moreFailed: last && _moreFailed,
    );
  }
}

/// «Step N of M» over a bar; screen readers hear it as the step changes.
class _StepHeader extends StatelessWidget {
  const _StepHeader({
    required this.chapter,
    required this.label,
    required this.value,
  });

  /// Named over the step, with its colour, once the server sends chapters.
  final TajweedCourseSection? chapter;
  final String label;
  final double value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
      child: Semantics(
        liveRegion: true,
        label: chapter?.color == null ? label : '${chapter!.title}. $label',
        excludeSemantics: true,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            if (chapter case TajweedCourseSection(:final color?, :final title))
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Row(
                  children: <Widget>[
                    TajweedRuleDot(color),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        title,
                        key: const ValueKey('tajweed-course-chapter'),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.labelLarge,
                      ),
                    ),
                  ],
                ),
              ),
            Text(
              label,
              key: const ValueKey('tajweed-course-step-label'),
              style: theme.textTheme.labelLarge?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 6),
            LinearProgressIndicator(
              value: value,
              minHeight: 4,
              borderRadius: BorderRadius.circular(4),
              backgroundColor: context.iqroColors.line,
            ),
          ],
        ),
      ),
    );
  }
}

/// The last step of a lesson, whichever it is: its page ends with the
/// lesson's «Sources», as on the site.
class _LessonEnd extends InheritedWidget {
  const _LessonEnd({required this.sources, required super.child});

  final List<String> sources;

  static List<String> sourcesOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_LessonEnd>()?.sources ??
      const <String>[];

  @override
  bool updateShouldNotify(_LessonEnd oldWidget) =>
      !listEquals(sources, oldWidget.sources);
}

class _StepScroll extends StatelessWidget {
  const _StepScroll({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final sources = _LessonEnd.sourcesOf(context);
    return SingleChildScrollView(
      padding: const EdgeInsetsDirectional.fromSTEB(16, 4, 16, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          ...children,
          if (sources.isNotEmpty) ...<Widget>[
            const SizedBox(height: 16),
            CourseLessonSources(sources: sources),
          ],
        ],
      ),
    );
  }
}

Widget _stepTitle(BuildContext context, String text, {Key? key}) => Semantics(
  header: true,
  child: Text(text, key: key, style: Theme.of(context).textTheme.titleLarge),
);

List<Widget> _paragraphs(BuildContext context, String text) {
  final style = tajweedBodyStyle(context)?.copyWith(fontSize: 16, height: 1.55);
  return <Widget>[
    for (final paragraph in text.split(RegExp(r'\n\s*\n')))
      if (paragraph.trim().isNotEmpty)
        Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Text(paragraph.trim(), style: style),
        ),
  ];
}

/// The explanation or «how» of a lesson: its notes blocks, with «!» and «?»
/// notes and links, or the plain paragraphs of an older document. An Arabic
/// lesson keeps its text font, as its paragraphs had.
List<Widget> _lessonText(
  BuildContext context,
  List<NoteBlock>? blocks,
  String text,
) {
  if (blocks == null) return _paragraphs(context, text);
  return <Widget>[
    Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: CourseNotesView(
        blocks: blocks,
        plainArabic: Localizations.localeOf(context).languageCode == 'ar',
      ),
    ),
  ];
}

/// The target's colour dot and name; the Arabic name when it is another.
class _TargetHeading extends StatelessWidget {
  const _TargetHeading({required this.target, this.plainName});

  final TajweedCourseTarget target;

  /// The rule in plain words, over its term; null from a server before them.
  final String? plainName;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        if (plainName case final plain? when plain != target.name)
          Padding(
            padding: const EdgeInsets.only(bottom: 2),
            child: tajweedMixedText(
              plain,
              key: const ValueKey('tajweed-course-plain-name'),
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        Row(
          children: <Widget>[
            TajweedRuleDot(target.color),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                target.name,
                key: const ValueKey('tajweed-course-target'),
                style: theme.textTheme.titleMedium,
              ),
            ),
          ],
        ),
        if (target.arabicName != target.name)
          Padding(
            padding: const EdgeInsetsDirectional.only(start: 22),
            child: Text(
              target.arabicName,
              textDirection: TextDirection.rtl,
              style: tajweedArabicStyle(context, 20),
            ),
          ),
      ],
    );
  }
}

/// The lesson's media, then the rule: its name, the explanation and the
/// letters.
/// The video stops when the learner turns the page, as the page goes.
class _IntroPage extends StatelessWidget {
  const _IntroPage({
    required this.courseSlug,
    required this.language,
    required this.lesson,
    required this.target,
    required this.pendingReview,
    required this.example,
    required this.examplesLoading,
    required this.sound,
  });

  /// Keeps the video's position, under `courses.position.<courseSlug>`.
  final String courseSlug;
  final String language;
  final TajweedCourseLesson lesson;
  final TajweedCourseTarget target;
  final bool pendingReview;

  /// «What it looks like»: the first example of the lesson, once it is here.
  final TajweedCourseExample? example;
  final bool examplesLoading;
  final TajweedCourseSound sound;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return _StepScroll(
      children: <Widget>[
        // Under the lesson's title and above the rule, as on the site.
        // Each block is followed by its gap.
        if (lesson.media.isNotEmpty)
          LessonMediaView(
            media: lesson.media,
            videoBuilder: (context, video) => Consumer(
              builder: (context, ref, _) => LessonVideo(
                course: courseSlug,
                lesson: lesson.slug,
                lessonTitle: lesson.title,
                video: video,
                language: language,
                onStarted: () => ref
                    .read(courseEventQueueProvider)
                    .add(courseSlug, lesson.slug, CourseEvent.videoStarted),
                onWatched: () => ref
                    .read(courseEventQueueProvider)
                    .add(courseSlug, lesson.slug, CourseEvent.videoFinished),
              ),
            ),
          ),
        _stepTitle(context, context.l10n.tajweedCourseRule),
        const SizedBox(height: 10),
        _TargetHeading(target: target, plainName: lesson.simple?.name),
        const SizedBox(height: 14),
        if (lesson.simple case final simple?) ...<Widget>[
          // For a beginner: what to do, when, and what it looks like; the
          // full explanation waits under «Detailed explanation».
          TajweedWhatToDo(simple: simple, color: target.color),
          const SizedBox(height: 10),
          TajweedWhen(
            simple: simple,
            letters: lesson.letters,
            color: target.color,
          ),
          if (example != null || examplesLoading) ...<Widget>[
            const SizedBox(height: 10),
            _LooksBlock(example: example, target: target, sound: sound),
          ],
          const SizedBox(height: 4),
          TajweedDetails(
            children: _lessonText(
              context,
              lesson.explanationBlocks,
              lesson.explanation,
            ),
          ),
        ] else ...<Widget>[
          ..._lessonText(context, lesson.explanationBlocks, lesson.explanation),
          if (lesson.letters.trim().isNotEmpty) ...<Widget>[
            const SizedBox(height: 4),
            tajweedLabel(context, context.l10n.tajweedCourseLetters),
            Text(
              lesson.letters,
              key: const ValueKey('tajweed-course-letters'),
              textAlign: TextAlign.center,
              textDirection: TextDirection.rtl,
              style: tajweedArabicStyle(context, 34),
            ),
          ],
        ],
        if (pendingReview) ...<Widget>[
          const SizedBox(height: 16),
          Text(
            context.l10n.tajweedReviewNote,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ],
    );
  }
}

/// The explanation of an «Alphabet and sounds» lesson: no rule and no
/// example from the Quran, these lessons come before the rules.
class _BasicsIntroPage extends StatelessWidget {
  const _BasicsIntroPage({required this.lesson, required this.pendingReview});

  final TajweedCourseLesson lesson;
  final bool pendingReview;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return _StepScroll(
      children: <Widget>[
        _stepTitle(context, context.l10n.tajweedCourseStepExplanation),
        const SizedBox(height: 14),
        ..._lessonText(context, lesson.explanationBlocks, lesson.explanation),
        if (pendingReview) ...<Widget>[
          const SizedBox(height: 16),
          Text(
            context.l10n.tajweedReviewNote,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ],
    );
  }
}

/// The tables of an «Alphabet and sounds» lesson. A table wider than the
/// screen scrolls sideways in its own frame.
class _BasicsTablePage extends StatelessWidget {
  const _BasicsTablePage({required this.lesson});

  final TajweedCourseLesson lesson;

  @override
  Widget build(BuildContext context) => _StepScroll(
    children: <Widget>[
      _stepTitle(context, context.l10n.tajweedCourseStepTable),
      const SizedBox(height: 14),
      for (final (index, table) in lesson.tables.indexed) ...<Widget>[
        if (table.title.isNotEmpty) ...<Widget>[
          Semantics(
            header: true,
            child: Text(
              table.title,
              style: Theme.of(context).textTheme.titleMedium,
            ),
          ),
          const SizedBox(height: 8),
        ],
        TajweedBasicsTableView(
          key: ValueKey('tajweed-basics-table-$index'),
          table: table,
        ),
        const SizedBox(height: 20),
      ],
    ],
  );
}

/// One table: a header row, then the rows of each group under its heading.
class TajweedBasicsTableView extends StatelessWidget {
  const TajweedBasicsTableView({required this.table, super.key});

  final TajweedBasicsTable table;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final line = BorderSide(color: context.iqroColors.line);
    final arabic = tajweedArabicStyle(context, 26);
    final body = theme.textTheme.bodyMedium;
    Widget cell(String text, TajweedBasicsColumn column) => Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      child: column.arabic
          ? Text(
              text,
              textAlign: TextAlign.center,
              textDirection: TextDirection.rtl,
              style: arabic,
            )
          : Text(text, style: body),
    );
    final rows = <TableRow>[
      TableRow(
        decoration: BoxDecoration(border: Border(bottom: line)),
        children: <Widget>[
          for (final column in table.columns)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
              child: Text(
                column.label,
                style: theme.textTheme.labelMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ),
        ],
      ),
      for (final group in table.groups) ...<TableRow>[
        if (group.title.isNotEmpty)
          TableRow(
            decoration: BoxDecoration(
              color: theme.colorScheme.surfaceContainerHighest,
            ),
            children: <Widget>[
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                child: Text(group.title, style: theme.textTheme.labelLarge),
              ),
              for (var i = 1; i < table.columns.length; i++)
                const SizedBox.shrink(),
            ],
          ),
        for (final row in group.rows)
          TableRow(
            decoration: BoxDecoration(border: Border(bottom: line)),
            children: <Widget>[
              for (final (index, text) in row.indexed)
                cell(text, table.columns[index]),
            ],
          ),
      ],
    ];
    // Short text columns size to their content; a long description takes
    // the rest of the width and wraps.
    final wide = table.columns.length <= 2;
    return LayoutBuilder(
      builder: (context, constraints) => SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: ConstrainedBox(
          constraints: BoxConstraints(
            minWidth: constraints.maxWidth,
            maxWidth: wide ? constraints.maxWidth : double.infinity,
          ),
          child: Table(
            defaultVerticalAlignment: TableCellVerticalAlignment.middle,
            columnWidths: <int, TableColumnWidth>{
              for (var i = 0; i < table.columns.length; i++)
                // A group heading sits in the first cell: in a two-column
                // table the letters get a fixed share, not its width.
                i: !wide
                    ? const IntrinsicColumnWidth()
                    : table.columns[i].arabic
                    ? const FractionColumnWidth(0.3)
                    : const FlexColumnWidth(),
            },
            children: rows,
          ),
        ),
      ),
    );
  }
}

/// «What it looks like»: one word of the Quran with the rule's letters in
/// colour, and its sound.
class _LooksBlock extends StatelessWidget {
  const _LooksBlock({
    required this.example,
    required this.target,
    required this.sound,
  });

  /// Null while the examples load.
  final TajweedCourseExample? example;
  final TajweedCourseTarget target;
  final TajweedCourseSound sound;

  @override
  Widget build(BuildContext context) {
    final example = this.example;
    return TajweedRuleBlock(
      label: context.l10n.tajweedCourseLooks,
      children: <Widget>[
        if (example == null)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 16),
            child: Center(
              child: SizedBox.square(
                dimension: 22,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
            ),
          )
        else ...<Widget>[
          Text.rich(
            tajweedOccurrenceSpan(example, example.occurrences.first, target),
            key: const ValueKey('tajweed-course-looks'),
            textAlign: TextAlign.center,
            textDirection: TextDirection.rtl,
            // Room for the marks under the letters.
            style: tajweedArabicStyle(context, 36).copyWith(height: 2.1),
          ),
          const SizedBox(height: 6),
          Text(
            context.l10n.tajweedCourseAyahReference(
              example.surah,
              example.ayah,
            ),
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: 8),
          TajweedCourseSoundControls(
            sound: sound,
            example: example,
            occurrence: example.occurrences.first,
            part: 'intro',
            wholeAyah: false,
            keyPrefix: 'tajweed-course-intro',
            listenLabel: context.l10n.tajweedCourseHear,
          ),
        ],
      ],
    );
  }
}

class _HowPage extends StatelessWidget {
  const _HowPage({required this.lesson});

  final TajweedCourseLesson lesson;

  @override
  Widget build(BuildContext context) => _StepScroll(
    children: <Widget>[
      _stepTitle(
        context,
        lesson.isBasics
            ? context.l10n.tajweedCourseStepPractise
            : context.l10n.tajweedHowToRead,
      ),
      const SizedBox(height: 14),
      ..._lessonText(context, lesson.howBlocks, lesson.how),
    ],
  );
}

class _ExamplesLoading extends StatelessWidget {
  const _ExamplesLoading();

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          const CircularProgressIndicator(
            key: ValueKey('tajweed-course-examples-loading'),
          ),
          const SizedBox(height: 16),
          Text(
            context.l10n.tajweedCourseExamplesLoading,
            textAlign: TextAlign.center,
          ),
        ],
      ),
    ),
  );
}

class _ExamplesError extends StatelessWidget {
  const _ExamplesError({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Semantics(
            liveRegion: true,
            child: Text(
              context.l10n.tajweedCourseExamplesError,
              textAlign: TextAlign.center,
            ),
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            key: const ValueKey('tajweed-course-examples-retry'),
            onPressed: onRetry,
            icon: const Icon(Icons.refresh_rounded),
            label: Text(context.l10n.tajweedCourseRetry),
          ),
        ],
      ),
    ),
  );
}

Widget _reference(BuildContext context, TajweedCourseExample example) => Text(
  context.l10n.tajweedCourseAyahReference(example.surah, example.ayah),
  key: const ValueKey('tajweed-course-reference'),
  textAlign: TextAlign.center,
  style: Theme.of(context).textTheme.bodySmall,
);

class _ExamplePage extends StatelessWidget {
  const _ExamplePage({
    required this.example,
    required this.number,
    required this.total,
    required this.target,
    required this.simple,
    required this.sound,
    required this.onMore,
    required this.moreLoading,
    required this.moreFailed,
  });

  final TajweedCourseExample example;
  final int number;
  final int total;
  final TajweedCourseTarget target;

  /// Gives the «listen for» line; null from a server before plain texts.
  final TajweedLessonSimple? simple;
  final TajweedCourseSound sound;

  /// «More examples», on the last example while there are more.
  final VoidCallback? onMore;
  final bool moreLoading;
  final bool moreFailed;

  @override
  Widget build(BuildContext context) {
    final occurrence = example.occurrences.first;
    return _StepScroll(
      children: <Widget>[
        _stepTitle(
          context,
          context.l10n.tajweedCourseExampleOf(number, total),
          key: const ValueKey('tajweed-course-example-title'),
        ),
        const SizedBox(height: 12),
        TajweedAyahWords(example: example, target: target, lit: occurrence),
        const SizedBox(height: 6),
        _reference(context, example),
        const SizedBox(height: 12),
        Text.rich(
          tajweedOccurrenceSpan(example, occurrence, target),
          key: const ValueKey('tajweed-course-occurrence'),
          textAlign: TextAlign.center,
          textDirection: TextDirection.rtl,
          // Room for the marks under the letters.
          style: tajweedArabicStyle(context, 36).copyWith(height: 2.1),
        ),
        const SizedBox(height: 8),
        if (simple case final simple?) ...<Widget>[
          TajweedListenHint(simple: simple, color: target.color),
          const SizedBox(height: 10),
        ],
        TajweedCourseSoundControls(
          sound: sound,
          example: example,
          occurrence: occurrence,
          part: 'occurrence0',
        ),
        if (onMore != null) ...<Widget>[
          const SizedBox(height: 16),
          OutlinedButton.icon(
            key: const ValueKey('tajweed-course-more'),
            onPressed: moreLoading ? null : onMore,
            icon: moreLoading
                ? const SizedBox.square(
                    dimension: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.add_rounded),
            label: Text(context.l10n.tajweedCourseMoreExamples),
          ),
          if (moreFailed)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Semantics(
                liveRegion: true,
                child: Text(
                  context.l10n.tajweedCourseExamplesError,
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ),
            ),
        ],
      ],
    );
  }
}

class _FindPage extends StatelessWidget {
  const _FindPage({
    required this.example,
    required this.target,
    required this.sound,
    required this.chosen,
    required this.wrong,
    required this.revealed,
    required this.feedback,
    required this.canShowAnswer,
    required this.onWord,
    required this.onShowAnswer,
    required this.onAnother,
    required this.anotherLoading,
    required this.anotherFailed,
  });

  final TajweedCourseExample example;
  final TajweedCourseTarget target;
  final TajweedCourseSound sound;
  final int? chosen;
  final Set<int> wrong;

  /// The occurrence shown in colour once found or given away.
  final int? revealed;
  final _Feedback? feedback;
  final bool canShowAnswer;
  final ValueChanged<int> onWord;
  final VoidCallback onShowAnswer;

  /// «Another ayah», while there are more examples.
  final VoidCallback? onAnother;
  final bool anotherLoading;
  final bool anotherFailed;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final occurrence = revealed == null ? null : example.occurrences[revealed!];
    final message = switch (feedback) {
      _Feedback.correct => context.l10n.tajweedCourseFindCorrect(target.name),
      _Feedback.shown => context.l10n.tajweedCourseAnswerShown(target.name),
      _Feedback.wrong => context.l10n.tajweedCourseFindWrong,
      null => null,
    };
    return _StepScroll(
      children: <Widget>[
        _stepTitle(context, context.l10n.tajweedCourseFindTitle),
        const SizedBox(height: 6),
        Text(
          context.l10n.tajweedCourseFindPrompt(target.name),
          style: tajweedBodyStyle(context)?.copyWith(fontSize: 16),
        ),
        const SizedBox(height: 12),
        TajweedAyahWords(
          example: example,
          target: target,
          lit: occurrence,
          buttons: true,
          chosen: chosen,
          wrong: wrong,
          // Once the place is shown the exercise is over.
          onWord: occurrence == null ? onWord : null,
        ),
        const SizedBox(height: 6),
        _reference(context, example),
        if (message != null) ...<Widget>[
          const SizedBox(height: 12),
          Semantics(
            liveRegion: true,
            child: Text(
              message,
              key: const ValueKey('tajweed-course-feedback'),
              textAlign: TextAlign.center,
              style: theme.textTheme.titleSmall?.copyWith(
                color: feedback == _Feedback.wrong
                    ? scheme.error
                    : scheme.primary,
                fontFamilyFallback: const [IqroTheme.arabicFontFamily],
              ),
            ),
          ),
        ],
        if (canShowAnswer) ...<Widget>[
          const SizedBox(height: 8),
          Center(
            child: TextButton(
              key: const ValueKey('tajweed-course-show-answer'),
              onPressed: onShowAnswer,
              child: Text(context.l10n.tajweedCourseShowAnswer),
            ),
          ),
        ],
        if (occurrence != null) ...<Widget>[
          const SizedBox(height: 12),
          TajweedCourseSoundControls(
            sound: sound,
            example: example,
            occurrence: occurrence,
            part: 'occurrence$revealed',
          ),
        ],
        if (onAnother != null) ...<Widget>[
          const SizedBox(height: 16),
          OutlinedButton.icon(
            key: const ValueKey('tajweed-course-another'),
            onPressed: anotherLoading ? null : onAnother,
            icon: anotherLoading
                ? const SizedBox.square(
                    dimension: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.refresh_rounded),
            label: Text(context.l10n.tajweedCourseAnotherAyah),
          ),
        ],
        if (anotherFailed)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Semantics(
              liveRegion: true,
              child: Text(
                context.l10n.tajweedCourseExamplesError,
                textAlign: TextAlign.center,
                style: TextStyle(color: scheme.error),
              ),
            ),
          ),
      ],
    );
  }
}

/// «Lesson completed», the next lesson, the practice and the way back to
/// all lessons.
class _CompletedView extends StatelessWidget {
  const _CompletedView({
    required this.lesson,
    required this.target,
    required this.chapter,
    required this.next,
    required this.onNext,
    required this.onPractice,
    required this.onAllLessons,
  });

  final TajweedCourseLesson lesson;

  /// Null for an «Alphabet and sounds» lesson.
  final TajweedCourseTarget? target;

  /// The lesson's chapter and how many of its lessons are done; null from a
  /// server before chapters.
  final ({String title, int done, int total})? chapter;
  final TajweedCourseLesson? next;
  final ValueChanged<TajweedCourseLesson> onNext;
  final VoidCallback onPractice;
  final VoidCallback onAllLessons;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final next = this.next;
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Icon(
                Icons.check_circle_rounded,
                size: 56,
                color: theme.colorScheme.primary,
              ),
              const SizedBox(height: 12),
              Semantics(
                liveRegion: true,
                header: true,
                child: Text(
                  context.l10n.tajweedCourseLessonCompleted,
                  key: const ValueKey('tajweed-course-completed'),
                  textAlign: TextAlign.center,
                  style: theme.textTheme.headlineSmall,
                ),
              ),
              if ((lesson.simple, target) case (
                final simple?,
                final target?,
              )) ...<Widget>[
                const SizedBox(height: 16),
                TajweedLearnedBadge(simple: simple, target: target),
              ],
              if (chapter case final chapter?) ...<Widget>[
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: <Widget>[
                    if (chapter.done == chapter.total)
                      Padding(
                        padding: const EdgeInsetsDirectional.only(end: 6),
                        child: Icon(
                          Icons.check_circle_rounded,
                          size: 18,
                          color: theme.colorScheme.primary,
                        ),
                      ),
                    Flexible(
                      child: Text(
                        context.l10n.tajweedCourseChapterOf(
                          chapter.title,
                          chapter.done,
                          chapter.total,
                        ),
                        key: const ValueKey('tajweed-course-chapter-count'),
                        textAlign: TextAlign.center,
                        style: theme.textTheme.bodyMedium,
                      ),
                    ),
                  ],
                ),
              ],
              const SizedBox(height: 24),
              if (next != null) ...<Widget>[
                FilledButton.icon(
                  key: const ValueKey('tajweed-course-next-lesson'),
                  onPressed: () => onNext(next),
                  icon: const Icon(Icons.arrow_forward),
                  label: Text(
                    context.l10n.tajweedCourseNextLesson(next.title),
                    textAlign: TextAlign.center,
                  ),
                ),
                const SizedBox(height: 10),
              ],
              FilledButton.tonalIcon(
                key: const ValueKey('tajweed-course-practice'),
                onPressed: onPractice,
                icon: const Icon(Icons.fact_check_outlined),
                label: Text(context.l10n.tajweedPracticeShort),
              ),
              const SizedBox(height: 10),
              OutlinedButton(
                key: const ValueKey('tajweed-course-all-lessons'),
                onPressed: onAllLessons,
                child: Text(context.l10n.tajweedCourseAllLessons),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
