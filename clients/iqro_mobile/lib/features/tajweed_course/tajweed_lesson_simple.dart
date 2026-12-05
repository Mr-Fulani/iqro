import 'package:flutter/material.dart';

import '../../core/design_system/iqro_widgets.dart';
import '../../core/theme/iqro_theme.dart';
import '../tajweed/tajweed_rule_card.dart' show TajweedCountDots;
import '../tajweed/tajweed_sheet.dart' show TajweedRuleDot, tajweedArabicStyle;
import 'tajweed_course_chapters.dart';
import 'tajweed_course_models.dart';

// Plain lines quote letters and Uthmani marks.
const _arabicFallback = <String>[IqroTheme.arabicFontFamily];

Widget _blockLabel(BuildContext context, String text) => Padding(
  padding: const EdgeInsets.only(bottom: 6),
  child: Semantics(
    header: true,
    child: Text(
      text.toUpperCase(),
      style: Theme.of(context).textTheme.labelMedium?.copyWith(
        color: Theme.of(context).colorScheme.onSurfaceVariant,
        // Spaced letters would break Arabic joining.
        letterSpacing: Localizations.localeOf(context).languageCode == 'ar'
            ? 0
            : .6,
        fontWeight: FontWeight.w700,
      ),
    ),
  ),
);

/// «What to do»: the one plain line of the lesson, large, on the colour its
/// letters have in the Mushaf; a lengthening shows how long it is held.
class TajweedWhatToDo extends StatelessWidget {
  const TajweedWhatToDo({required this.simple, required this.color, super.key});

  final TajweedLessonSimple simple;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(14),
    decoration: tajweedTintedBox(context, color),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        _blockLabel(context, context.l10n.tajweedCourseWhatToDo),
        Text(
          simple.todo,
          key: const ValueKey('tajweed-course-do'),
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
            fontSize: 19,
            height: 1.3,
            fontWeight: FontWeight.w600,
            fontFamilyFallback: _arabicFallback,
          ),
        ),
        if (simple.counts.isNotEmpty) ...<Widget>[
          const SizedBox(height: 10),
          TajweedCountDots(counts: simple.counts, color: color),
        ],
      ],
    ),
  );
}

/// A block of the rule step on the page's own surface.
class TajweedRuleBlock extends StatelessWidget {
  const TajweedRuleBlock({
    required this.label,
    required this.children,
    super.key,
  });

  final String label;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: Theme.of(context).colorScheme.surface,
      border: Border.all(color: context.iqroColors.line),
      borderRadius: BorderRadius.circular(16),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[_blockLabel(context, label), ...children],
    ),
  );
}

/// «When»: what triggers the rule, and its letters as large tiles.
class TajweedWhen extends StatelessWidget {
  const TajweedWhen({
    required this.simple,
    required this.letters,
    required this.color,
    super.key,
  });

  final TajweedLessonSimple simple;
  final String letters;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final tiles = letters.split(RegExp(r'\s+')).where((l) => l.isNotEmpty);
    return TajweedRuleBlock(
      label: context.l10n.tajweedCourseWhen,
      children: <Widget>[
        Text(
          simple.when,
          key: const ValueKey('tajweed-course-when'),
          style: Theme.of(context).textTheme.bodyLarge?.copyWith(
            height: 1.45,
            fontFamilyFallback: _arabicFallback,
          ),
        ),
        if (tiles.isNotEmpty) ...<Widget>[
          const SizedBox(height: 12),
          Semantics(
            label: '${context.l10n.tajweedCourseLetters}: ${tiles.join(' ')}',
            child: ExcludeSemantics(
              child: Directionality(
                textDirection: TextDirection.rtl,
                child: Wrap(
                  key: const ValueKey('tajweed-course-letters'),
                  spacing: 6,
                  runSpacing: 6,
                  children: <Widget>[
                    for (final letter in tiles)
                      Container(
                        width: 44,
                        height: 48,
                        alignment: Alignment.center,
                        decoration: tajweedTintedBox(
                          context,
                          color,
                          radius: 12,
                        ),
                        child: Text(
                          letter,
                          style: tajweedArabicStyle(
                            context,
                            24,
                          ).copyWith(height: 1.2),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }
}

/// «Listen for»: one line on what the ear should catch in the example.
class TajweedListenHint extends StatelessWidget {
  const TajweedListenHint({
    required this.simple,
    required this.color,
    super.key,
  });

  final TajweedLessonSimple simple;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: tajweedTintedBox(context, color, radius: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Icon(
            Icons.hearing_rounded,
            size: 20,
            color: theme.colorScheme.onSurfaceVariant,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text.rich(
                  TextSpan(
                    children: <InlineSpan>[
                      TextSpan(
                        text: '${context.l10n.tajweedCourseListenFor}: ',
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      TextSpan(text: simple.listen),
                    ],
                  ),
                  key: const ValueKey('tajweed-course-listen-for'),
                  style: theme.textTheme.bodyMedium?.copyWith(
                    height: 1.4,
                    fontFamilyFallback: _arabicFallback,
                  ),
                ),
                if (simple.counts.isNotEmpty) ...<Widget>[
                  const SizedBox(height: 6),
                  TajweedCountDots(counts: simple.counts, color: color),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// The rule just learned, in its colour: the plain name, then the term.
class TajweedLearnedBadge extends StatelessWidget {
  const TajweedLearnedBadge({
    required this.simple,
    required this.target,
    super.key,
  });

  final TajweedLessonSimple simple;
  final TajweedCourseTarget target;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      key: const ValueKey('tajweed-course-learned'),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: tajweedTintedBox(context, target.color),
      child: Column(
        children: <Widget>[
          Text(
            context.l10n.tajweedCourseLearned,
            textAlign: TextAlign.center,
            style: theme.textTheme.labelMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 4),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              TajweedRuleDot(target.color),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  simple.name,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                    fontFamilyFallback: _arabicFallback,
                  ),
                ),
              ),
            ],
          ),
          if (target.name != simple.name)
            Text(
              target.name,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
                fontFamilyFallback: _arabicFallback,
              ),
            ),
        ],
      ),
    );
  }
}

/// The full explanation of the lesson, folded until asked for.
class TajweedDetails extends StatefulWidget {
  const TajweedDetails({required this.children, super.key});

  final List<Widget> children;

  @override
  State<TajweedDetails> createState() => _TajweedDetailsState();
}

class _TajweedDetailsState extends State<TajweedDetails> {
  var _open = false;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: <Widget>[
      InkWell(
        key: const ValueKey('tajweed-course-details'),
        borderRadius: BorderRadius.circular(8),
        onTap: () => setState(() => _open = !_open),
        child: Semantics(
          button: true,
          expanded: _open,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48),
            child: Row(
              children: <Widget>[
                Expanded(
                  child: Text(
                    context.l10n.tajweedCourseDetails,
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                ),
                AnimatedRotation(
                  turns: _open ? .5 : 0,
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
      if (_open) ...widget.children,
    ],
  );
}
