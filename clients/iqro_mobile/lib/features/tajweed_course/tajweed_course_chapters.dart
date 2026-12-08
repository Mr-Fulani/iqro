import 'package:flutter/material.dart';

import '../../core/design_system/iqro_widgets.dart';
import '../../core/theme/iqro_theme.dart';
import '../tajweed/tajweed_rule_card.dart' show tajweedMixedText;
import '../tajweed/tajweed_sheet.dart' show TajweedRuleDot;
import 'tajweed_course_models.dart';
import 'tajweed_course_progress.dart';

/// A surface tinted with a tajweed colour, as the rule cards of the Mushaf.
Color tajweedTint(BuildContext context, Color color) {
  final theme = Theme.of(context);
  return Color.alphaBlend(
    color.withValues(alpha: theme.brightness == Brightness.dark ? .16 : .10),
    theme.colorScheme.surface,
  );
}

/// Ink that reads on a disc of [color]: the Mushaf's green, blue, orange and
/// grey take dark ink, the purple of «clear reading» takes white.
Color tajweedInkOn(Color color) =>
    color.computeLuminance() > .3 ? const Color(0xff1b1b1b) : Colors.white;

BoxDecoration tajweedTintedBox(
  BuildContext context,
  Color color, {
  double radius = 16,
}) => BoxDecoration(
  color: tajweedTint(context, color),
  border: Border.all(color: color.withValues(alpha: .5)),
  borderRadius: BorderRadius.circular(radius),
);

/// The letter a chapter is about, on a disc of the chapter's colour.
class TajweedChapterGlyph extends StatelessWidget {
  const TajweedChapterGlyph({
    required this.glyph,
    required this.color,
    this.size = 44,
    super.key,
  });

  final String glyph;
  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      // The Quran font sets its letters low on the line.
      padding: EdgeInsets.only(bottom: size * .16),
      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
      child: Text(
        glyph,
        textDirection: TextDirection.rtl,
        // The marks above and under the letter stay inside the disc.
        style: TextStyle(
          fontFamily: IqroTheme.arabicFontFamily,
          fontSize: size * .5,
          height: 1,
          color: tajweedInkOn(color),
        ),
      ),
    ),
  );
}

/// A chapter of the course home: its colour, letter, one plain line and how
/// much of it is done; open, it shows its lessons as a path.
class TajweedChapterCard extends StatelessWidget {
  const TajweedChapterCard({
    required this.section,
    required this.lessons,
    required this.document,
    required this.progress,
    required this.current,
    required this.started,
    required this.open,
    required this.onToggle,
    required this.onOpenLesson,
    super.key,
  });

  final TajweedCourseSection section;
  final List<TajweedCourseLesson> lessons;
  final TajweedCourseDocument document;
  final TajweedCourseProgress progress;

  /// The lesson «Continue» opens, when it is in this chapter.
  final TajweedCourseLesson? current;

  /// Whether the learner has opened any lesson of the course.
  final bool started;
  final bool open;
  final VoidCallback onToggle;
  final ValueChanged<TajweedCourseLesson> onOpenLesson;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final color = section.color ?? scheme.primary;
    final done = lessons
        .where(
          (lesson) =>
              progress.statusOf(lesson.slug) == TajweedLessonStatus.completed,
        )
        .length;
    final complete = done == lessons.length;
    final count = context.l10n.tajweedCourseChapterCount(done, lessons.length);
    return Container(
      key: ValueKey('tajweed-chapter-${section.slug}'),
      clipBehavior: Clip.antiAlias,
      decoration: tajweedTintedBox(context, color, radius: 22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Semantics(
            button: true,
            expanded: open,
            child: InkWell(
              key: ValueKey('tajweed-chapter-toggle-${section.slug}'),
              onTap: onToggle,
              child: Padding(
                padding: const EdgeInsetsDirectional.fromSTEB(14, 12, 10, 12),
                child: Row(
                  children: <Widget>[
                    TajweedChapterGlyph(glyph: section.glyph, color: color),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            section.title,
                            style: theme.textTheme.titleMedium,
                          ),
                          if (section.summary.isNotEmpty) ...<Widget>[
                            const SizedBox(height: 2),
                            Text(
                              section.summary,
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: scheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Semantics(
                      label: context.l10n.tajweedCourseChapterProgress(
                        done,
                        lessons.length,
                      ),
                      child: ExcludeSemantics(
                        child: Row(
                          key: ValueKey(
                            'tajweed-chapter-count-${section.slug}',
                          ),
                          mainAxisSize: MainAxisSize.min,
                          children: <Widget>[
                            if (complete)
                              Padding(
                                padding: const EdgeInsetsDirectional.only(
                                  end: 4,
                                ),
                                child: Icon(
                                  Icons.check_circle_rounded,
                                  key: ValueKey(
                                    'tajweed-chapter-done-${section.slug}',
                                  ),
                                  size: 18,
                                  color: scheme.primary,
                                ),
                              ),
                            Text(
                              count,
                              style: theme.textTheme.labelLarge?.copyWith(
                                fontFeatures: const [
                                  FontFeature.tabularFigures(),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    AnimatedRotation(
                      turns: open ? .5 : 0,
                      duration: MediaQuery.disableAnimationsOf(context)
                          ? Duration.zero
                          : const Duration(milliseconds: 150),
                      child: const Icon(Icons.expand_more_rounded),
                    ),
                  ],
                ),
              ),
            ),
          ),
          if (open)
            Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(14, 0, 10, 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  for (final (index, lesson) in lessons.indexed)
                    _PathRow(
                      lesson: lesson,
                      number: index + 1,
                      first: index == 0,
                      last: index == lessons.length - 1,
                      color: color,
                      target: document.targetOrNull(lesson),
                      status: progress.statusOf(lesson.slug),
                      current: lesson.slug == current?.slug,
                      started: started,
                      onTap: () => onOpenLesson(lesson),
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

/// One lesson on the path of its chapter: done, current or still ahead.
class _PathRow extends StatelessWidget {
  const _PathRow({
    required this.lesson,
    required this.number,
    required this.first,
    required this.last,
    required this.color,
    required this.target,
    required this.status,
    required this.current,
    required this.started,
    required this.onTap,
  });

  final TajweedCourseLesson lesson;
  final int number;
  final bool first;
  final bool last;
  final Color color;

  /// Null for an «Alphabet and sounds» lesson: it names no rule.
  final TajweedCourseTarget? target;
  final TajweedLessonStatus status;
  final bool current;
  final bool started;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final completed = status == TajweedLessonStatus.completed;
    final statusLabel = switch (status) {
      TajweedLessonStatus.completed =>
        context.l10n.tajweedCourseStatusCompleted,
      TajweedLessonStatus.inProgress =>
        context.l10n.tajweedCourseStatusInProgress,
      TajweedLessonStatus.notStarted => null,
    };
    final small = theme.textTheme.labelSmall?.copyWith(
      color: scheme.onSurfaceVariant,
    );
    final rail = color.withValues(alpha: .5);
    return InkWell(
      key: ValueKey('tajweed-lesson-${lesson.slug}'),
      borderRadius: BorderRadius.circular(12),
      onTap: onTap,
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            // The path: a rail through the markers of the chapter's lessons.
            SizedBox(
              width: 44,
              child: Column(
                children: <Widget>[
                  Expanded(
                    child: first
                        ? const SizedBox.shrink()
                        : VerticalDivider(width: 2, thickness: 2, color: rail),
                  ),
                  Semantics(
                    label: statusLabel,
                    child: Container(
                      key: ValueKey('tajweed-lesson-status-${lesson.slug}'),
                      width: 30,
                      height: 30,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: completed ? color : scheme.surface,
                        border: Border.all(
                          color: completed || current
                              ? color
                              : scheme.outlineVariant,
                          width: current ? 2.5 : 1.5,
                        ),
                      ),
                      child: completed
                          ? Icon(
                              Icons.check_rounded,
                              size: 18,
                              color: tajweedInkOn(color),
                            )
                          : ExcludeSemantics(
                              child: Text(
                                '$number',
                                style: theme.textTheme.labelLarge?.copyWith(
                                  fontWeight: current
                                      ? FontWeight.w800
                                      : FontWeight.w500,
                                  color: current
                                      ? scheme.onSurface
                                      : scheme.onSurfaceVariant,
                                ),
                              ),
                            ),
                    ),
                  ),
                  Expanded(
                    child: last
                        ? const SizedBox.shrink()
                        : VerticalDivider(width: 2, thickness: 2, color: rail),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: <Widget>[
                    tajweedMixedText(
                      lesson.title,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: current ? FontWeight.w800 : FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Wrap(
                      spacing: 8,
                      runSpacing: 2,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: <Widget>[
                        if (target case final target?)
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: <Widget>[
                              TajweedRuleDot(target.color),
                              const SizedBox(width: 6),
                              Flexible(
                                child: tajweedMixedText(
                                  lesson.simple?.name ?? target.name,
                                  style: small,
                                ),
                              ),
                            ],
                          ),
                        if (lesson.minutes > 0)
                          Text(
                            context.l10n.salahMinutes(lesson.minutes),
                            style: small,
                          ),
                        if (status == TajweedLessonStatus.inProgress &&
                            !current)
                          Text(statusLabel!, style: small),
                      ],
                    ),
                    if (current) ...<Widget>[
                      const SizedBox(height: 8),
                      FilledButton.tonalIcon(
                        key: const ValueKey('tajweed-lesson-continue'),
                        onPressed: onTap,
                        style: FilledButton.styleFrom(
                          visualDensity: VisualDensity.compact,
                        ),
                        icon: const Icon(Icons.play_arrow_rounded, size: 18),
                        label: Text(
                          started
                              ? context.l10n.tajweedCourseContinue
                              : context.l10n.tajweedCourseLessonOpen,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            const Icon(Icons.chevron_right),
          ],
        ),
      ),
    );
  }
}
