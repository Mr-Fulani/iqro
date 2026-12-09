import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/providers.dart';
import '../../core/design_system/iqro_widgets.dart';
import '../../core/theme/iqro_theme.dart';
import '../dua/dua_thematic_icon.dart';
import '../names/names_models.dart';
import 'account_progress_sync.dart';
import 'course_models.dart';
import 'course_progress_store.dart';
import 'course_widgets.dart';

/// «Continue»: the first lesson not studied of the course studied last.
/// The course to go on with, its next topic and how many of its topics are
/// studied.
typedef CourseResume = ({
  CourseSummary course,
  CourseLesson lesson,
  int done,
  int total,
});

final courseResumeProvider = FutureProvider.autoDispose<CourseResume?>((
  ref,
) async {
  final catalog = await ref.watch(courseCatalogProvider.future);
  CourseSummary? latest;
  var latestAt = '';
  CourseProgress? latestProgress;
  for (final course in catalog.courses) {
    final progress = await ref.watch(
      courseProgressProvider(course.slug).future,
    );
    final at = progress.lastUpdatedAt;
    if (progress.isEmpty || (latest != null && at.compareTo(latestAt) <= 0)) {
      continue;
    }
    (latest, latestAt, latestProgress) = (course, at, progress);
  }
  if (latest == null) return null;
  final document = await ref.watch(courseDocumentProvider(latest.slug).future);
  final lesson = latestProgress!.resumeLesson(document);
  return lesson == null
      ? null
      : (
          course: latest,
          lesson: lesson,
          done: latestProgress.doneCount(document),
          total: document.lessons.length,
        );
});

/// «Courses»: the prayer and tajweed courses and the Names of Allah first,
/// then the courses of the API. Offline it lists the courses kept on the
/// device.
class CourseCatalogScreen extends ConsumerWidget {
  const CourseCatalogScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final catalog = ref.watch(courseCatalogProvider);
    final resume = ref.watch(courseResumeProvider).valueOrNull;
    final offline = catalog.valueOrNull?.offline ?? false;
    final covers = catalog.valueOrNull?.builtIn;
    return Scaffold(
      appBar: IqroTopBar(
        title: l10n.coursesTitle,
        subtitle: l10n.coursesSubtitle,
      ),
      body: IqroPage(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            if (offline) ...<Widget>[
              Semantics(
                liveRegion: true,
                child: IqroStatusBanner(
                  key: const ValueKey('courses-offline'),
                  icon: Icons.wifi_off_rounded,
                  title: l10n.coursesOfflineBanner,
                ),
              ),
              const SizedBox(height: 12),
            ],
            if (resume != null) ...<Widget>[
              _ResumeCard(resume: resume),
              const SizedBox(height: 12),
            ],
            _FixedCourseCard(
              key: const ValueKey('courses-salah'),
              art: 'remembrance',
              cover: covers?.salah,
              title: l10n.salahTitle,
              subtitle: l10n.salahHint,
              onTap: () => context.push('/salah'),
            ),
            const SizedBox(height: 12),
            _FixedCourseCard(
              key: const ValueKey('courses-tajweed'),
              art: 'quran',
              cover: covers?.tajweed,
              title: l10n.tajweedCourseTitle,
              subtitle: l10n.tajweedCourseHint,
              onTap: () => context.push('/tajweed'),
            ),
            const SizedBox(height: 12),
            // Only while their list is published.
            if (covers?.names case final names?) ...<Widget>[
              _NamesCourseCard(card: names),
              const SizedBox(height: 12),
            ],
            ...switch (catalog) {
              AsyncData(:final value) when value.courses.isEmpty => <Widget>[
                _EmptyNote(
                  text: value.offline
                      ? l10n.coursesOfflineEmpty
                      : l10n.coursesEmpty,
                ),
              ],
              AsyncData(:final value) => <Widget>[
                for (final course in value.courses) ...<Widget>[
                  _CourseCard(course: course),
                  const SizedBox(height: 12),
                ],
              ],
              AsyncError() => <Widget>[
                IqroStatusBanner(
                  key: const ValueKey('courses-error'),
                  icon: Icons.cloud_off_outlined,
                  title: l10n.coursesLoadFailed,
                  actionLabel: l10n.retry,
                  onAction: () => ref.invalidate(courseCatalogProvider),
                ),
              ],
              _ => <Widget>[const IqroLoading()],
            },
          ],
        ),
      ),
    );
  }
}

/// «Continue», as the topic notes look: a card with a green stripe on top,
/// the course's cover, the topic, how far the course is studied and a button
/// into the topic. The site draws the same (CourseContinueStrip).
class _ResumeCard extends ConsumerWidget {
  const _ResumeCard({required this.resume});

  final CourseResume resume;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final l10n = context.l10n;
    final resumeAt = resume.lesson.video == null
        ? null
        : ref
              .watch(coursePositionsProvider(resume.course.slug))
              .valueOrNull
              ?.of(resume.lesson.slug);
    final muted = theme.textTheme.bodySmall?.copyWith(
      color: scheme.onSurfaceVariant,
    );
    return ClipRRect(
      key: const ValueKey('courses-resume'),
      borderRadius: BorderRadius.circular(22),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: scheme.surface,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: scheme.outlineVariant),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Container(height: 5, color: scheme.primary),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  Row(
                    children: <Widget>[
                      ClipRRect(
                        borderRadius: BorderRadius.circular(16),
                        child: SizedBox.square(
                          dimension: 88,
                          child: FittedBox(
                            fit: BoxFit.cover,
                            clipBehavior: Clip.hardEdge,
                            child: SizedBox(
                              width: 160,
                              height: 90,
                              child: CourseCoverImage(
                                cover: resume.course.cover,
                                small: true,
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            ExcludeSemantics(
                              child: Container(
                                padding: const EdgeInsetsDirectional.fromSTEB(
                                  6,
                                  2,
                                  10,
                                  2,
                                ),
                                decoration: BoxDecoration(
                                  color: scheme.primaryContainer,
                                  borderRadius: BorderRadius.circular(999),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: <Widget>[
                                    Icon(
                                      Icons.play_arrow_rounded,
                                      size: 16,
                                      color: scheme.onPrimaryContainer,
                                    ),
                                    const SizedBox(width: 2),
                                    Text(
                                      l10n.coursesContinue,
                                      style: TextStyle(
                                        color: scheme.onPrimaryContainer,
                                        fontSize: 12,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              resume.course.title,
                              style: theme.textTheme.bodyMedium?.copyWith(
                                color: scheme.onSurfaceVariant,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            Text(
                              resume.lesson.title,
                              key: const ValueKey('courses-resume-lesson'),
                              style: theme.textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w700,
                                height: 1.3,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: <Widget>[
                      Expanded(
                        child: Text(
                          l10n.coursesTopicOf(
                            resume.lesson.number,
                            resume.total,
                          ),
                          style: muted,
                        ),
                      ),
                      Text(
                        l10n.coursesProgress(resume.done, resume.total),
                        key: const ValueKey('courses-resume-progress'),
                        style: muted,
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(99),
                    child: LinearProgressIndicator(
                      value: resume.total == 0 ? 0 : resume.done / resume.total,
                      minHeight: 8,
                      backgroundColor: scheme.outlineVariant,
                      color: scheme.primary,
                    ),
                  ),
                  if (resumeAt != null) ...<Widget>[
                    const SizedBox(height: 8),
                    Text(
                      l10n.coursesVideoFrom(courseVideoTime(resumeAt)),
                      key: const ValueKey('courses-resume-video'),
                      style: muted,
                    ),
                  ],
                  const SizedBox(height: 12),
                  FilledButton.icon(
                    style: FilledButton.styleFrom(
                      minimumSize: const Size.fromHeight(48),
                    ),
                    onPressed: () => context.push(
                      courseLessonPath(resume.course.slug, resume.lesson.slug),
                    ),
                    icon: const Icon(Icons.play_arrow_rounded),
                    label: Text(l10n.coursesContinueTopic),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// «Имена Аллаха» as a course: the card opens the section with the wheel
/// and shows how many names are learned once one was seen. A guest's marks
/// are the device's; a signed-in reader's are merged with the account when
/// the catalog opens.
class _NamesCourseCard extends ConsumerStatefulWidget {
  const _NamesCourseCard({required this.card});

  final NamesCourseCard card;

  @override
  ConsumerState<_NamesCourseCard> createState() => _NamesCourseCardState();
}

class _NamesCourseCardState extends ConsumerState<_NamesCourseCard> {
  @override
  void initState() {
    super.initState();
    unawaited(
      ref
          .read(accountProgressSyncProvider)
          .sync(AccountProgressSync.names, namesDefaultCollection),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final total = widget.card.count;
    final progress = ref
        .watch(namesProgressProvider(namesDefaultCollection))
        .valueOrNull;
    // A name removed from the list may still be marked on the device.
    final learned = progress == null
        ? 0
        : progress.lessons.values
              .where((lesson) => lesson.completed)
              .length
              .clamp(0, total);
    return _FixedCourseCard(
      key: const ValueKey('courses-names'),
      art: 'remembrance',
      cover: widget.card.cover,
      title: l10n.namesOfAllah,
      subtitle: l10n.coursesNamesHint(total),
      onTap: () => context.push('/names'),
      footer: progress == null || progress.isEmpty
          ? null
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                CourseStatusChip(
                  key: const ValueKey('course-status-names'),
                  completed: learned >= total,
                  label: l10n.coursesNamesLearned(learned, total),
                ),
                const SizedBox(height: 10),
                LinearProgressIndicator(
                  value: learned / total,
                  minHeight: 6,
                  borderRadius: BorderRadius.circular(6),
                  backgroundColor: context.iqroColors.line,
                ),
              ],
            ),
    );
  }
}

/// The prayer and tajweed courses and the Names of Allah open their own
/// screens. With a cover from the list the card looks like a thematic
/// course's; without one it keeps its icon.
class _FixedCourseCard extends StatelessWidget {
  const _FixedCourseCard({
    required this.art,
    required this.cover,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.footer,
    super.key,
  });

  final String art;
  final CourseCover? cover;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  /// Under the subtitle: the progress of the names.
  final Widget? footer;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cover = this.cover;
    if (cover != null) {
      return IqroCard(
        padding: EdgeInsets.zero,
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            CourseCoverImage(cover: cover, small: true),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  Text(
                    title,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(subtitle, style: theme.textTheme.bodySmall),
                  if (footer case final footer?) ...<Widget>[
                    const SizedBox(height: 8),
                    footer,
                  ],
                ],
              ),
            ),
          ],
        ),
      );
    }
    return IqroCard(
      onTap: onTap,
      child: Row(
        children: <Widget>[
          Container(
            width: 64,
            height: 64,
            padding: const EdgeInsets.all(5),
            decoration: BoxDecoration(
              color: context.iqroColors.sand,
              borderRadius: BorderRadius.circular(18),
            ),
            child: FittedBox(child: DuaThematicIcon(topic: art)),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(title, style: theme.textTheme.titleMedium),
                const SizedBox(height: 4),
                Text(subtitle, style: theme.textTheme.bodySmall),
                if (footer case final footer?) ...<Widget>[
                  const SizedBox(height: 8),
                  footer,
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

class _CourseCard extends ConsumerWidget {
  const _CourseCard({required this.course});

  final CourseSummary course;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final progress = ref.watch(courseProgressProvider(course.slug)).valueOrNull;
    // The count needs the lessons of the current version; a course with
    // progress was opened, so its document is usually stored.
    final document = progress == null || progress.isEmpty
        ? null
        : ref.watch(courseDocumentProvider(course.slug)).valueOrNull;
    final done = document == null ? 0 : progress!.doneCount(document);
    final total = document?.lessons.length ?? course.lessonCount;
    return IqroCard(
      key: ValueKey('course-${course.slug}'),
      padding: EdgeInsets.zero,
      onTap: () => context.push(coursePath(course.slug)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          CourseCoverImage(cover: course.cover, small: true),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Text(
                  course.title,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                if (course.summary.isNotEmpty) ...<Widget>[
                  const SizedBox(height: 6),
                  Text(
                    course.summary,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodySmall,
                  ),
                ],
                const SizedBox(height: 8),
                Row(
                  children: <Widget>[
                    Expanded(
                      child: Text(
                        courseMetaLabel(
                          context,
                          course.lessonCount,
                          course.minutes,
                        ),
                        style: theme.textTheme.labelMedium?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                    if (document != null)
                      CourseStatusChip(
                        key: ValueKey('course-status-${course.slug}'),
                        completed: done >= total,
                        label: done >= total
                            ? context.l10n.coursesStatusCompleted
                            : context.l10n.coursesStatusStarted(done, total),
                      ),
                  ],
                ),
                if (document != null) ...<Widget>[
                  const SizedBox(height: 10),
                  LinearProgressIndicator(
                    value: total == 0 ? 0 : done / total,
                    minHeight: 6,
                    borderRadius: BorderRadius.circular(6),
                    backgroundColor: context.iqroColors.line,
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// «Started · 2/8», «Completed».
class CourseStatusChip extends StatelessWidget {
  const CourseStatusChip({
    required this.label,
    required this.completed,
    super.key,
  });

  final String label;
  final bool completed;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: completed ? scheme.primaryContainer : context.iqroColors.sand,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
        child: Text(
          label,
          style: Theme.of(context).textTheme.labelMedium?.copyWith(
            fontWeight: FontWeight.w700,
            color: completed ? scheme.onPrimaryContainer : null,
          ),
        ),
      ),
    );
  }
}

class _EmptyNote extends StatelessWidget {
  const _EmptyNote({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) => IqroCard(
    key: const ValueKey('courses-empty'),
    color: context.iqroColors.panelSoft,
    borderColor: Colors.transparent,
    child: Row(
      children: <Widget>[
        Icon(Icons.auto_stories_outlined, color: context.iqroColors.gold),
        const SizedBox(width: 12),
        Expanded(
          child: Text(text, style: Theme.of(context).textTheme.bodyMedium),
        ),
      ],
    ),
  );
}
