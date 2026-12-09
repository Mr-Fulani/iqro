import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/design_system/iqro_widgets.dart';
import '../../core/theme/iqro_theme.dart';
import 'quiz_models.dart';
import 'quiz_providers.dart';
import 'quiz_widgets.dart';

const _arabicFallback = <String>[IqroTheme.arabicFontFamily];

/// «Викторина»: the quizzes grouped by course, then «Другие». Offline it
/// lists the quizzes kept on the device.
class QuizCatalogScreen extends ConsumerWidget {
  const QuizCatalogScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final catalog = ref.watch(quizCatalogProvider);
    final offline = catalog.valueOrNull?.offline ?? false;
    return Scaffold(
      appBar: IqroTopBar(title: l10n.quiz, subtitle: l10n.quizHint),
      body: IqroPage(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            if (offline) ...<Widget>[
              Semantics(
                liveRegion: true,
                child: IqroStatusBanner(
                  key: const ValueKey('quiz-offline'),
                  icon: Icons.wifi_off_rounded,
                  title: l10n.quizOfflineBanner,
                ),
              ),
              const SizedBox(height: 12),
            ],
            ...switch (catalog) {
              AsyncData(:final value) when value.quizzes.isEmpty => <Widget>[
                Padding(
                  key: const ValueKey('quiz-empty'),
                  padding: const EdgeInsets.symmetric(vertical: 24),
                  child: Text(
                    value.offline ? l10n.quizOfflineEmpty : l10n.quizEmpty,
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodyLarge,
                  ),
                ),
              ],
              AsyncData(:final value) => _groups(context, value),
              AsyncError() => <Widget>[
                IqroStatusBanner(
                  key: const ValueKey('quiz-error'),
                  icon: Icons.cloud_off_outlined,
                  title: l10n.quizLoadFailed,
                  actionLabel: l10n.retry,
                  onAction: () => ref.invalidate(quizCatalogProvider),
                ),
              ],
              _ => <Widget>[const IqroLoading()],
            },
          ],
        ),
      ),
    );
  }

  List<Widget> _groups(BuildContext context, QuizCatalog catalog) {
    final byCourse = <String, (QuizCourse, List<QuizSummary>)>{};
    final other = <QuizSummary>[];
    for (final quiz in catalog.quizzes) {
      final course = quiz.course;
      if (course == null) {
        other.add(quiz);
      } else {
        byCourse.putIfAbsent(course.slug, () => (course, [])).$2.add(quiz);
      }
    }
    List<Widget> group(String key, String? title, List<QuizSummary> quizzes) =>
        <Widget>[
          if (title != null) ...<Widget>[
            Semantics(
              header: true,
              child: Text(
                title,
                key: ValueKey('quiz-group-$key'),
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  fontFamilyFallback: _arabicFallback,
                ),
              ),
            ),
            const SizedBox(height: 10),
          ],
          for (final quiz in quizzes) ...<Widget>[
            _QuizCard(quiz: quiz),
            const SizedBox(height: 12),
          ],
          const SizedBox(height: 8),
        ];
    return <Widget>[
      for (final (course, quizzes) in byCourse.values)
        ...group(course.slug, course.title, quizzes),
      if (other.isNotEmpty)
        // Without courses above there is nothing to tell them apart from.
        ...group(
          'other',
          byCourse.isEmpty ? null : context.l10n.quizOther,
          other,
        ),
    ];
  }
}

class _QuizCard extends ConsumerWidget {
  const _QuizCard({required this.quiz});

  final QuizSummary quiz;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final results = ref.watch(quizResultsProvider(quiz.slug)).valueOrNull;
    final best = results?.best;
    final mistakes = results?.mistakes.length ?? 0;
    final muted = theme.textTheme.bodySmall?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    return IqroCard(
      key: ValueKey('quiz-card-${quiz.slug}'),
      onTap: () => context.push(quizPath(quiz.slug)),
      child: Row(
        children: <Widget>[
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  quiz.title,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontFamilyFallback: _arabicFallback,
                  ),
                ),
                const SizedBox(height: 4),
                Text(quizMetaLabel(context, quiz), style: muted),
                if (best != null || mistakes > 0) ...<Widget>[
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: <Widget>[
                      if (best != null)
                        _Badge(
                          key: ValueKey('quiz-best-${quiz.slug}'),
                          text: l10n.quizBest(best.correct, best.total),
                          color: theme.colorScheme.primaryContainer,
                        ),
                      if (mistakes > 0)
                        _Badge(
                          key: ValueKey('quiz-mistakes-${quiz.slug}'),
                          text: l10n.quizMistakes(mistakes),
                          color: theme.colorScheme.errorContainer,
                        ),
                    ],
                  ),
                ],
              ],
            ),
          ),
          const Icon(Icons.chevron_right),
        ],
      ),
    );
  }
}

class _Badge extends StatelessWidget {
  const _Badge({required this.text, required this.color, super.key});

  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: color,
      borderRadius: BorderRadius.circular(10),
    ),
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      child: Text(text, style: Theme.of(context).textTheme.labelMedium),
    ),
  );
}
