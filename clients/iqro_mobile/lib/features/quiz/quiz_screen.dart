import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/design_system/iqro_widgets.dart';
import '../../core/theme/iqro_theme.dart';
import '../courses/course_notes_view.dart';
import '../courses/course_widgets.dart';
import 'quiz_models.dart';
import 'quiz_providers.dart';
import 'quiz_session.dart';
import 'quiz_store.dart';

const _arabicFallback = <String>[IqroTheme.arabicFontFamily];

/// A quiz: the start, the questions one by one, the result
/// (docs/courses/quiz.md, «Как проходит викторина»). An attempt left
/// unfinished is not saved.
class QuizScreen extends ConsumerStatefulWidget {
  const QuizScreen({required this.quizSlug, super.key});

  final String quizSlug;

  @override
  ConsumerState<QuizScreen> createState() => _QuizScreenState();
}

class _QuizScreenState extends ConsumerState<QuizScreen> {
  QuizSession? _session;
  DateTime _startedAt = DateTime.now();
  String? _prunedVersion;
  bool _saving = false;

  /// Mistakes after the attempt just saved.
  QuizResults? _saved;

  String get _slug => widget.quizSlug;

  void _start(QuizDocument document, QuizMode mode, List<String> mistakes) {
    setState(() {
      _session = QuizSession.start(document, mode: mode, mistakes: mistakes);
      _startedAt = DateTime.now();
      _saved = null;
    });
  }

  /// Questions gone from a new release drop out of the mistakes.
  void _prune(QuizDocument document) {
    if (_prunedVersion == document.quiz.version) return;
    _prunedVersion = document.quiz.version;
    final keys = [for (final question in document.questions) question.key];
    unawaited(
      ref
          .read(quizStoreProvider)
          .prune(_slug, keys)
          .then((_) {
            if (mounted) ref.invalidate(quizResultsProvider(_slug));
          })
          .catchError((Object _) {}),
    );
  }

  Future<void> _next() async {
    final session = _session;
    if (session == null || session.currentAnswer == null || _saving) return;
    if (!session.isLast) {
      setState(session.next);
      return;
    }
    setState(() {
      session.next();
      _saving = true;
    });
    QuizResults? saved;
    try {
      saved = await ref
          .read(quizStoreProvider)
          .record(
            quiz: _slug,
            release: session.document.quiz.version,
            mode: session.mode,
            startedAt: _startedAt,
            answers: session.answers,
            questions: [
              for (final question in session.document.questions) question.key,
            ],
          );
    } on Object {
      // The result is shown even when it could not be kept.
    }
    if (!mounted) return;
    ref.invalidate(quizResultsProvider(_slug));
    setState(() {
      _saving = false;
      _saved = saved;
    });
  }

  /// Back to [path] when it is the screen under this one, else to a new
  /// copy of it.
  void _leaveTo(String path) {
    final matches = GoRouter.of(
      context,
    ).routerDelegate.currentConfiguration.matches;
    final below = matches.length > 1
        ? matches[matches.length - 2].matchedLocation
        : null;
    if (below == path && context.canPop()) {
      context.pop();
    } else {
      context.pushReplacement(path);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final quiz = ref.watch(quizDocumentProvider(_slug));
    final document = quiz.valueOrNull;
    if (document == null) {
      return Scaffold(
        appBar: IqroTopBar(title: l10n.quiz),
        body: quiz.hasError
            ? _QuizProblem(
                error: quiz.error!,
                onRetry: () => ref.invalidate(quizCatalogProvider),
              )
            : const IqroLoading(),
      );
    }
    _prune(document);
    final results = ref.watch(quizResultsProvider(_slug)).valueOrNull;
    final keys = [for (final question in document.questions) question.key];
    final mistakes = (_saved ?? results)?.mistakesAmong(keys) ?? const [];
    final session = _session;
    void repeatMistakes() => _start(document, QuizMode.mistakes, mistakes);
    final Widget body;
    Widget? bar;
    if (session == null || session.total == 0) {
      body = _Intro(
        document: document,
        best: results?.best,
        mistakes: mistakes.length,
        onStart: () => _start(document, QuizMode.all, const []),
        onRepeat: repeatMistakes,
        onCourse: (course) => _leaveTo(coursePath(course)),
      );
    } else if (!session.finished) {
      body = _QuestionView(
        key: ValueKey('quiz-question-${session.index}'),
        session: session,
        onAnswer: (option) => setState(() => session.answer(option)),
      );
      if (session.currentAnswer != null) {
        bar = _BottomBar(
          child: FilledButton(
            key: const ValueKey('quiz-next'),
            onPressed: _next,
            child: Text(session.isLast ? l10n.quizShowResult : l10n.quizNext),
          ),
        );
      }
    } else {
      body = _Result(
        session: session,
        mistakes: _saving ? 0 : mistakes.length,
        onRepeat: repeatMistakes,
        onRetake: () => _start(document, QuizMode.all, const []),
        onAll: () => _leaveTo(quizzesPath),
        onCourse: document.quiz.course == null
            ? null
            : () => _leaveTo(coursePath(document.quiz.course!.slug)),
      );
    }
    return Scaffold(
      appBar: IqroTopBar(title: document.quiz.title),
      body: body,
      bottomNavigationBar: bar,
    );
  }
}

class _BottomBar extends StatelessWidget {
  const _BottomBar({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: Theme.of(context).colorScheme.surface,
      border: Border(top: BorderSide(color: context.iqroColors.line)),
    ),
    child: SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
        child: SizedBox(height: 48, child: child),
      ),
    ),
  );
}

class _Intro extends StatelessWidget {
  const _Intro({
    required this.document,
    required this.best,
    required this.mistakes,
    required this.onStart,
    required this.onRepeat,
    required this.onCourse,
  });

  final QuizDocument document;
  final QuizScore? best;
  final int mistakes;
  final VoidCallback onStart;
  final VoidCallback onRepeat;
  final ValueChanged<String> onCourse;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final info = document.quiz;
    final course = info.course;
    final best = this.best;
    return IqroPage(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Text(
            info.title,
            style: theme.textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.w700,
              fontFamilyFallback: _arabicFallback,
            ),
          ),
          if (info.summary.isNotEmpty) ...<Widget>[
            const SizedBox(height: 8),
            Text(
              info.summary,
              style: theme.textTheme.bodyLarge?.copyWith(
                height: 1.5,
                fontFamilyFallback: _arabicFallback,
              ),
            ),
          ],
          const SizedBox(height: 8),
          Text(
            l10n.quizQuestionCount(document.questions.length),
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          if (course != null) ...<Widget>[
            const SizedBox(height: 4),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: TextButton.icon(
                key: const ValueKey('quiz-course'),
                style: TextButton.styleFrom(
                  minimumSize: const Size(48, 48),
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                ),
                onPressed: () => onCourse(course.slug),
                icon: const Icon(Icons.menu_book_outlined),
                label: Text(l10n.quizCourse(course.title)),
              ),
            ),
          ],
          if (best != null) ...<Widget>[
            const SizedBox(height: 8),
            Text(
              l10n.quizBest(best.correct, best.total),
              key: const ValueKey('quiz-intro-best'),
              style: theme.textTheme.titleSmall,
            ),
          ],
          const SizedBox(height: 20),
          SizedBox(
            height: 48,
            child: FilledButton.icon(
              key: const ValueKey('quiz-start'),
              onPressed: document.questions.isEmpty ? null : onStart,
              icon: const Icon(Icons.play_arrow_rounded),
              label: Text(l10n.quizStart),
            ),
          ),
          if (mistakes > 0) ...<Widget>[
            const SizedBox(height: 12),
            SizedBox(
              height: 48,
              child: OutlinedButton.icon(
                key: const ValueKey('quiz-repeat-mistakes'),
                onPressed: onRepeat,
                icon: const Icon(Icons.replay_rounded),
                label: Text(l10n.quizRepeatMistakes(mistakes)),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _QuestionView extends StatelessWidget {
  const _QuestionView({
    required this.session,
    required this.onAnswer,
    super.key,
  });

  final QuizSession session;
  final ValueChanged<String> onAnswer;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final asked = session.current;
    final question = asked.question;
    final answer = session.currentAnswer;
    final lesson = question.lesson;
    return IqroPage(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Text(
            l10n.quizQuestionOf(session.index + 1, session.total),
            key: const ValueKey('quiz-progress'),
            style: theme.textTheme.labelLarge?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 8),
          LinearProgressIndicator(
            value: (session.index + (answer == null ? 0 : 1)) / session.total,
            minHeight: 6,
            borderRadius: BorderRadius.circular(6),
            backgroundColor: context.iqroColors.line,
          ),
          const SizedBox(height: 16),
          Directionality(
            textDirection: question.direction,
            child: Text(
              question.prompt,
              key: const ValueKey('quiz-prompt'),
              style: theme.textTheme.titleLarge?.copyWith(
                height: 1.4,
                fontFamilyFallback: _arabicFallback,
              ),
            ),
          ),
          const SizedBox(height: 16),
          for (final option in asked.options) ...<Widget>[
            _OptionButton(
              option: option,
              state: answer == null
                  ? _OptionState.open
                  : option.key == question.correct
                  ? _OptionState.correct
                  : option.key == answer.option
                  ? _OptionState.wrong
                  : _OptionState.other,
              chosen: answer?.option == option.key,
              onTap: answer == null ? () => onAnswer(option.key) : null,
            ),
            const SizedBox(height: 10),
          ],
          if (answer != null) ...<Widget>[
            const SizedBox(height: 6),
            Semantics(
              liveRegion: true,
              child: Row(
                key: const ValueKey('quiz-verdict'),
                children: <Widget>[
                  Icon(
                    answer.correct
                        ? Icons.check_circle_rounded
                        : Icons.cancel_rounded,
                    color: answer.correct
                        ? theme.colorScheme.primary
                        : theme.colorScheme.error,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    answer.correct ? l10n.quizCorrect : l10n.quizWrong,
                    style: theme.textTheme.titleMedium?.copyWith(
                      color: answer.correct
                          ? theme.colorScheme.primary
                          : theme.colorScheme.error,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
            if (question.explanation.isNotEmpty) ...<Widget>[
              const SizedBox(height: 12),
              IqroCard(
                key: const ValueKey('quiz-explanation'),
                child: CourseNotesView(blocks: question.explanation),
              ),
            ],
            if (question.source.isNotEmpty) ...<Widget>[
              const SizedBox(height: 10),
              Text(
                l10n.quizSource(question.source),
                key: const ValueKey('quiz-source'),
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                  fontFamilyFallback: _arabicFallback,
                ),
              ),
            ],
            if (!answer.correct && lesson != null) ...<Widget>[
              const SizedBox(height: 4),
              _LessonLink(lesson: lesson, key: const ValueKey('quiz-lesson')),
            ],
          ],
        ],
      ),
    );
  }
}

class _LessonLink extends StatelessWidget {
  const _LessonLink({required this.lesson, super.key});

  final QuizLessonLink lesson;

  @override
  Widget build(BuildContext context) => Align(
    alignment: AlignmentDirectional.centerStart,
    child: TextButton(
      style: TextButton.styleFrom(
        minimumSize: const Size(48, 48),
        padding: const EdgeInsets.symmetric(horizontal: 4),
        alignment: AlignmentDirectional.centerStart,
      ),
      onPressed: () =>
          context.push(courseLessonPath(lesson.course, lesson.slug)),
      child: Text(
        context.l10n.quizLessonLink(lesson.title),
        style: const TextStyle(fontFamilyFallback: _arabicFallback),
      ),
    ),
  );
}

enum _OptionState { open, correct, wrong, other }

class _OptionButton extends StatelessWidget {
  const _OptionButton({
    required this.option,
    required this.state,
    required this.chosen,
    required this.onTap,
  });

  final QuizOption option;
  final _OptionState state;
  final bool chosen;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final (
      Color fill,
      Color border,
      IconData? icon,
      Color? iconColor,
    ) = switch (state) {
      _OptionState.open => (
        scheme.surface,
        context.iqroColors.line,
        null,
        null,
      ),
      _OptionState.correct => (
        scheme.primaryContainer,
        scheme.primary,
        Icons.check_circle_rounded,
        scheme.primary,
      ),
      _OptionState.wrong => (
        scheme.errorContainer,
        scheme.error,
        Icons.cancel_rounded,
        scheme.error,
      ),
      _OptionState.other => (
        scheme.surface,
        context.iqroColors.line,
        null,
        null,
      ),
    };
    final notes = <String>[
      if (chosen) l10n.quizYourAnswer,
      if (state == _OptionState.correct) l10n.quizRightAnswer,
    ];
    return Semantics(
      key: ValueKey('quiz-option-${option.key}'),
      button: onTap != null,
      selected: chosen,
      label: notes.isEmpty
          ? option.text
          : '${option.text}, ${notes.join(', ')}',
      excludeSemantics: true,
      onTap: onTap,
      child: Material(
        color: fill,
        shape: RoundedRectangleBorder(
          side: BorderSide(
            color: border,
            width: state == _OptionState.open ? 1 : 2,
          ),
          borderRadius: BorderRadius.circular(16),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 56),
            child: Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(16, 12, 12, 12),
              child: Row(
                children: <Widget>[
                  Expanded(
                    child: Directionality(
                      textDirection: option.direction,
                      child: Text(
                        option.text,
                        style: theme.textTheme.bodyLarge?.copyWith(
                          color: state == _OptionState.other
                              ? scheme.onSurfaceVariant
                              : null,
                          fontFamilyFallback: _arabicFallback,
                        ),
                      ),
                    ),
                  ),
                  if (icon != null) ...<Widget>[
                    const SizedBox(width: 8),
                    Icon(icon, color: iconColor),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Result extends StatelessWidget {
  const _Result({
    required this.session,
    required this.mistakes,
    required this.onRepeat,
    required this.onRetake,
    required this.onAll,
    required this.onCourse,
  });

  final QuizSession session;

  /// Mistakes kept after this attempt.
  final int mistakes;
  final VoidCallback onRepeat;
  final VoidCallback onRetake;
  final VoidCallback onAll;
  final VoidCallback? onCourse;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final wrong = session.wrongQuestions;
    Widget button(Widget child) => Padding(
      padding: const EdgeInsets.only(top: 12),
      child: SizedBox(height: 48, child: child),
    );
    return IqroPage(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          IqroCard(
            color: theme.colorScheme.primaryContainer,
            borderColor: Colors.transparent,
            child: Column(
              children: <Widget>[
                Text(l10n.quizShowResult, style: theme.textTheme.titleSmall),
                const SizedBox(height: 6),
                Semantics(
                  liveRegion: true,
                  child: Text(
                    l10n.quizScore(session.correctCount, session.total),
                    key: const ValueKey('quiz-score'),
                    style: theme.textTheme.displaySmall?.copyWith(
                      color: theme.colorScheme.primary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          if (wrong.isEmpty)
            Text(
              l10n.quizAllCorrect,
              key: const ValueKey('quiz-all-correct'),
              style: theme.textTheme.titleMedium,
              textAlign: TextAlign.center,
            )
          else ...<Widget>[
            Semantics(
              header: true,
              child: Text(
                l10n.quizMistakesTitle,
                style: theme.textTheme.titleMedium,
              ),
            ),
            const SizedBox(height: 8),
            for (final question in wrong) ...<Widget>[
              IqroCard(
                key: ValueKey('quiz-result-mistake-${question.key}'),
                padding: const EdgeInsetsDirectional.fromSTEB(16, 12, 12, 4),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    Directionality(
                      textDirection: question.direction,
                      child: Text(
                        question.prompt,
                        style: theme.textTheme.bodyLarge?.copyWith(
                          fontFamilyFallback: _arabicFallback,
                        ),
                      ),
                    ),
                    if (question.lesson case final lesson?)
                      _LessonLink(lesson: lesson)
                    else
                      const SizedBox(height: 8),
                  ],
                ),
              ),
              const SizedBox(height: 10),
            ],
          ],
          const SizedBox(height: 8),
          if (mistakes > 0)
            button(
              FilledButton.icon(
                key: const ValueKey('quiz-result-repeat'),
                onPressed: onRepeat,
                icon: const Icon(Icons.replay_rounded),
                label: Text(l10n.quizRepeatMistakes(mistakes)),
              ),
            ),
          button(
            OutlinedButton.icon(
              key: const ValueKey('quiz-retake'),
              onPressed: onRetake,
              icon: const Icon(Icons.restart_alt_rounded),
              label: Text(l10n.quizRetake),
            ),
          ),
          button(
            OutlinedButton(
              key: const ValueKey('quiz-all'),
              onPressed: onAll,
              child: Text(l10n.quizAllQuizzes),
            ),
          ),
          if (onCourse != null)
            button(
              OutlinedButton(
                key: const ValueKey('quiz-back-to-course'),
                onPressed: onCourse,
                child: Text(l10n.quizBackToCourse),
              ),
            ),
        ],
      ),
    );
  }
}

/// Why a quiz cannot be shown, with what can be done.
class _QuizProblem extends StatelessWidget {
  const _QuizProblem({required this.error, required this.onRetry});

  final Object error;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final (icon, title, message, retry) = switch (error) {
      QuizNeedsUpdate() => (
        Icons.system_update_outlined,
        l10n.coursesUpdateApp,
        l10n.quizUpdateAppMessage,
        false,
      ),
      QuizUnavailable() => (
        Icons.visibility_off_outlined,
        l10n.quizUnavailable,
        null,
        true,
      ),
      _ => (Icons.cloud_off_outlined, l10n.quizLoadFailed, null, true),
    };
    return Center(
      key: const ValueKey('quiz-problem'),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Icon(icon, size: 42, color: theme.colorScheme.primary),
            const SizedBox(height: 12),
            Text(
              title,
              textAlign: TextAlign.center,
              style: theme.textTheme.titleMedium,
            ),
            if (message != null) ...<Widget>[
              const SizedBox(height: 6),
              Text(message, textAlign: TextAlign.center),
            ],
            if (retry) ...<Widget>[
              const SizedBox(height: 16),
              OutlinedButton.icon(
                onPressed: onRetry,
                icon: const Icon(Icons.refresh),
                label: Text(l10n.retry),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
