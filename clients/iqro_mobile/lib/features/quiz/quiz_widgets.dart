import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/design_system/iqro_widgets.dart';
import '../../core/theme/iqro_theme.dart';
import '../dua/dua_thematic_icon.dart';
import 'quiz_models.dart';
import 'quiz_providers.dart';

const _arabicFallback = <String>[IqroTheme.arabicFontFamily];

/// «6 вопросов · 3 мин».
String quizMetaLabel(BuildContext context, QuizSummary quiz) {
  final l10n = context.l10n;
  final count = l10n.quizQuestionCount(quiz.questionCount);
  return quiz.minutes > 0
      ? '$count · ${l10n.salahMinutes(quiz.minutes)}'
      : count;
}

/// «Проверить себя»: the quizzes of [course], from the list kept or fetched;
/// nothing while there are none.
class QuizCheckYourselfCard extends ConsumerWidget {
  const QuizCheckYourselfCard({
    required this.course,
    this.margin = const EdgeInsets.only(top: 16),
    super.key,
  });

  final String course;

  /// Around the card while it is shown.
  final EdgeInsetsGeometry margin;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final quizzes =
        ref.watch(quizCatalogProvider).valueOrNull?.ofCourse(course) ??
        const <QuizSummary>[];
    if (quizzes.isEmpty) return const SizedBox.shrink();
    final theme = Theme.of(context);
    final card = IqroCard(
      key: ValueKey('course-quizzes-$course'),
      color: context.iqroColors.lavender,
      borderColor: Colors.transparent,
      padding: const EdgeInsetsDirectional.fromSTEB(16, 14, 8, 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            children: <Widget>[
              const SizedBox(
                width: 36,
                height: 36,
                child: FittedBox(child: DuaThematicIcon(topic: 'quiz')),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Semantics(
                  header: true,
                  child: Text(
                    context.l10n.quizCheckYourself,
                    style: theme.textTheme.titleMedium,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          for (final quiz in quizzes) _QuizRow(quiz: quiz),
        ],
      ),
    );
    return Padding(padding: margin, child: card);
  }
}

class _QuizRow extends ConsumerWidget {
  const _QuizRow({required this.quiz});

  final QuizSummary quiz;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final best = ref.watch(quizResultsProvider(quiz.slug)).valueOrNull?.best;
    final count = context.l10n.quizQuestionCount(quiz.questionCount);
    return InkWell(
      key: ValueKey('course-quiz-${quiz.slug}'),
      borderRadius: BorderRadius.circular(14),
      onTap: () => context.push(quizPath(quiz.slug)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 48),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Row(
            children: <Widget>[
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      quiz.title,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontFamilyFallback: _arabicFallback,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      best == null
                          ? count
                          : '$count · ${context.l10n.quizBest(best.correct, best.total)}',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right),
            ],
          ),
        ),
      ),
    );
  }
}
