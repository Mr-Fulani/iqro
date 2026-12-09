import 'package:flutter/material.dart';

import '../../core/design_system/iqro_widgets.dart';
import '../../core/theme/iqro_theme.dart';
import 'course_models.dart';
import 'course_notes_view.dart';

/// The notes of a course topic as a summary, the same as on the site
/// (services/web/lib/course-notes.ts, `sections`):
/// - each `##` section is a card; the cards take four colours in turn;
/// - a section with quotes is «Evidences»: a sand card, each quote a plate
///   with «Ayah» or «Hadith», the Arabic large and the source below;
/// - a line of bold text just before a quote is that quote's title;
/// - question numbers («(№ 1862)») are chips.

/// «(№ 1862)», «(No. 1862–1863)», «(رقم 1862)» or the same without brackets.
final _questionNumber = RegExp(
  r'\((№|Nos?\.|رقم)\s(\d+(?:[–-]\d+)?)\)|(№|Nos?\.|رقم)\s(\d+(?:[–-]\d+)?)',
);

/// A piece of text: a question number («№ 1862», without brackets) or the
/// text around it.
typedef NotePart = ({String text, bool number});

List<NotePart> splitQuestionNumbers(String text) {
  final parts = <NotePart>[];
  var start = 0;
  for (final match in _questionNumber.allMatches(text)) {
    if (match.start > start) {
      parts.add((text: text.substring(start, match.start), number: false));
    }
    final sign = match.group(1) ?? match.group(3)!;
    final digits = match.group(2) ?? match.group(4)!;
    parts.add((text: '$sign $digits', number: true));
    start = match.end;
  }
  if (start < text.length) {
    parts.add((text: text.substring(start), number: false));
  }
  return parts;
}

/// A question number found in a line, drawn as a chip.
class QuestionNumberSegment extends NoteSegment {
  const QuestionNumberSegment(super.text);
}

/// The line with its question numbers as [QuestionNumberSegment]s. The
/// server splits «رقم 1862» into an Arabic run and the digits, so plain runs
/// of one weight are searched together and cut back at their own edges.
NoteLine chipQuestionNumbers(NoteLine line) {
  final result = <NoteSegment>[];
  var index = 0;
  while (index < line.length) {
    final first = line[index];
    if (first.link != null || first.note != null) {
      result.add(first);
      index += 1;
      continue;
    }
    final run = <NoteSegment>[];
    while (index < line.length &&
        line[index].link == null &&
        line[index].note == null &&
        line[index].bold == first.bold) {
      run.add(line[index]);
      index += 1;
    }
    final text = run.map((segment) => segment.text).join();
    void pieces(int from, int to) {
      var offset = 0;
      for (final segment in run) {
        final start = (from - offset).clamp(0, segment.text.length);
        final end = (to - offset).clamp(0, segment.text.length);
        if (end > start) {
          result.add(
            NoteSegment(
              segment.text.substring(start, end),
              bold: segment.bold,
              arabic: segment.arabic,
            ),
          );
        }
        offset += segment.text.length;
      }
    }

    var position = 0;
    for (final match in _questionNumber.allMatches(text)) {
      pieces(position, match.start);
      final sign = match.group(1) ?? match.group(3)!;
      final digits = match.group(2) ?? match.group(4)!;
      result.add(QuestionNumberSegment('$sign\u00A0$digits'));
      position = match.end;
    }
    pieces(position, text.length);
  }
  return result;
}

/// A question number of the book in a small grey chip.
class QuestionNumberChip extends StatelessWidget {
  const QuestionNumberChip(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 2),
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 1),
      decoration: BoxDecoration(
        color: context.iqroColors.panelSoft,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        text,
        textDirection: text.startsWith('رقم')
            ? TextDirection.rtl
            : TextDirection.ltr,
        style: TextStyle(
          color: theme.colorScheme.onSurfaceVariant,
          fontSize: 12.5,
          fontWeight: FontWeight.w600,
          height: 1.4,
        ),
      ),
    );
  }
}

/// The colours of a section: its accent and a soft fill of it.
typedef _Accent = ({Color ink, Color soft});

const _lightAccents = <_Accent>[
  (ink: Color(0xFF0B5D4A), soft: Color(0xFFE3F2EC)),
  (ink: Color(0xFF1F5F8B), soft: Color(0xFFE3EEF7)),
  (ink: Color(0xFF9A6D22), soft: Color(0xFFF7EDD9)),
  (ink: Color(0xFF6A4C93), soft: Color(0xFFEEE8F6)),
];
const _darkAccents = <_Accent>[
  (ink: Color(0xFF91D7C3), soft: Color(0xFF123A30)),
  (ink: Color(0xFF9CC8EE), soft: Color(0xFF14304A)),
  (ink: Color(0xFFE7C27D), soft: Color(0xFF3A2E14)),
  (ink: Color(0xFFC9B3EE), soft: Color(0xFF2C2340)),
];

/// «Evidences»: gold on sand.
({Color ink, Color card, Color plate}) _evidenceColors(bool dark) => dark
    ? (
        ink: const Color(0xFFE7C27D),
        card: const Color(0xFF2A2414),
        plate: const Color(0xFF3A2E14),
      )
    : (
        ink: const Color(0xFF9A6D22),
        card: const Color(0xFFF5EAD5),
        plate: const Color(0xFFF5EAD5),
      );

/// The first strong letter decides, as the server decides a block's `dir`.
bool _isArabicLine(NoteLine line) {
  final text = line.map((segment) => segment.text).join();
  final letter = RegExp(
    r'[A-Za-zÀ-ɏͰ-ϿЀ-ӿ؀-ۿݐ-ݿࢠ-ࣿﭐ-﷿ﹰ-﻿]',
  ).firstMatch(text)?.group(0);
  return letter != null && RegExp(r'[؀-ۿݐ-ݿࢠ-ࣿﭐ-﷿ﹰ-﻿]').hasMatch(letter);
}

/// A line that is all bold: the title of the quote after it.
bool _isTitle(NoteBlock block) =>
    block is NoteParagraph &&
    block.lines.length == 1 &&
    block.lines.single.isNotEmpty &&
    block.lines.single.every(
      (segment) =>
          segment.bold || segment.note == null && segment.text.trim().isEmpty,
    );

/// A section of the notes: its heading (none for the text before the first
/// one), its blocks, its number and its colour; «Evidences» has neither.
class NoteSectionLayout {
  NoteSectionLayout(this.heading);

  final NoteHeading? heading;
  final blocks = <NoteBlock>[];

  /// «1», or «١» under an Arabic heading; numbered are headed sections only.
  String? number;

  /// One of four colours in turn; none for «Evidences».
  int? accent;

  /// Quotes with Arabic in them make a section «Evidences».
  bool get evidence => blocks.any(
    (block) => block is NoteQuote && block.lines.any(_isArabicLine),
  );
}

const _arabicDigits = '٠١٢٣٤٥٦٧٨٩';

List<NoteSectionLayout> layoutNoteSections(List<NoteBlock> blocks) {
  final sections = <NoteSectionLayout>[];
  for (final block in blocks) {
    if (block is NoteHeading) {
      sections.add(NoteSectionLayout(block));
    } else {
      if (sections.isEmpty) sections.add(NoteSectionLayout(null));
      sections.last.blocks.add(block);
    }
  }
  var coloured = 0;
  var numbered = 0;
  for (final section in sections) {
    if (section.evidence) continue;
    section.accent = coloured % 4;
    coloured += 1;
    final heading = section.heading;
    if (heading == null) continue;
    numbered += 1;
    section.number = heading.direction == TextDirection.rtl
        ? [
            for (final digit in '$numbered'.split(''))
              _arabicDigits[int.parse(digit)],
          ].join()
        : '$numbered';
  }
  return sections;
}

enum EvidenceKind { ayah, hadith }

/// A quote split as it is drawn: its Arabic lines, the translation and
/// «Ayah» if the Arabic opens with ﴿, «Hadith» if not, none without Arabic.
({List<NoteLine> arabic, List<NoteLine> translation, EvidenceKind? kind})
splitEvidence(NoteQuote quote) {
  final arabic = quote.lines.where(_isArabicLine).toList();
  final translation = quote.lines
      .where((line) => !_isArabicLine(line))
      .toList();
  final ayah = arabic.any(
    (line) =>
        line.map((segment) => segment.text).join().trimLeft().startsWith('﴿'),
  );
  return (
    arabic: arabic,
    translation: translation,
    kind: arabic.isEmpty
        ? null
        : (ayah ? EvidenceKind.ayah : EvidenceKind.hadith),
  );
}

/// The title of the quote at [index]: the line of bold text just before it.
NoteLine? evidenceTitle(List<NoteBlock> blocks, int index) {
  final previous = blocks.elementAtOrNull(index - 1);
  return index > 0 && _isTitle(previous!)
      ? (previous as NoteParagraph).lines.single
      : null;
}

class NoteSections extends StatelessWidget {
  const NoteSections({required this.blocks, super.key});

  final List<NoteBlock> blocks;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final accents = dark ? _darkAccents : _lightAccents;
    final sections = layoutNoteSections(blocks);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        for (final (index, section) in sections.indexed)
          Padding(
            padding: EdgeInsets.only(top: index == 0 ? 0 : 14),
            child: _SectionCard(
              section: section,
              accent: section.accent == null ? null : accents[section.accent!],
            ),
          ),
      ],
    );
  }
}

class _SectionCard extends StatelessWidget {
  const _SectionCard({required this.section, required this.accent});

  final NoteSectionLayout section;

  /// None for «Evidences».
  final _Accent? accent;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final evidence = _evidenceColors(dark);
    final ink = accent?.ink ?? evidence.ink;
    final onInk = dark ? const Color(0xFF071A16) : Colors.white;
    final body = theme.textTheme.bodyLarge!.copyWith(height: 1.6);
    final heading = section.heading;
    final number = section.number;
    final children = <Widget>[];
    if (heading != null) {
      children.add(
        Directionality(
          textDirection: heading.direction,
          child: Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Row(
              children: <Widget>[
                if (number != null)
                  Container(
                    constraints: const BoxConstraints(minWidth: 30),
                    height: 30,
                    padding: const EdgeInsets.symmetric(horizontal: 6),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: ink,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: ExcludeSemantics(
                      child: Text(
                        number,
                        style: TextStyle(
                          color: onInk,
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  )
                else
                  ExcludeSemantics(
                    child: Icon(Icons.auto_stories, color: ink, size: 24),
                  ),
                const SizedBox(width: 10),
                Expanded(
                  child: Semantics(
                    header: true,
                    child: NoteText(
                      [heading.text],
                      chips: true,
                      color: ink,
                      style: theme.textTheme.titleMedium!.copyWith(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        height: 1.3,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }
    final blocks = section.blocks;
    for (var index = 0; index < blocks.length; index += 1) {
      final block = blocks[index];
      final next = blocks.elementAtOrNull(index + 1);
      if (_isTitle(block) && next is NoteQuote) continue;
      final title = block is NoteQuote ? evidenceTitle(blocks, index) : null;
      final Widget child = switch (block) {
        NoteParagraph(:final lines) => NoteText(
          lines,
          chips: true,
          style: accent == null
              ? theme.textTheme.bodyMedium!.copyWith(
                  height: 1.55,
                  color: theme.colorScheme.onSurfaceVariant,
                )
              : body,
        ),
        NoteList(:final ordered, :final items) => _List(
          ordered: ordered,
          items: items,
          ink: ink,
          soft: accent?.soft ?? evidence.plate,
          style: body,
        ),
        NoteQuote() => _EvidenceQuote(quote: block, title: title),
        NoteCallout() || NoteHeading() => CourseNotesView(blocks: [block]),
      };
      children.add(
        Padding(
          padding: EdgeInsets.only(top: children.isEmpty ? 0 : 10),
          child: Directionality(textDirection: block.direction, child: child),
        ),
      );
    }
    return ClipRRect(
      borderRadius: BorderRadius.circular(22),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: accent == null ? evidence.card : theme.colorScheme.surface,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: theme.colorScheme.outlineVariant),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Container(height: 5, color: ink),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: children,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Points as small squares of the section's colour, numbers in its circles.
class _List extends StatelessWidget {
  const _List({
    required this.ordered,
    required this.items,
    required this.ink,
    required this.soft,
    required this.style,
  });

  final bool ordered;
  final List<NoteLine> items;
  final Color ink;
  final Color soft;
  final TextStyle style;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: <Widget>[
      for (final (index, item) in items.indexed)
        Padding(
          padding: EdgeInsets.only(top: index == 0 ? 0 : 10),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              if (ordered)
                Container(
                  width: 24,
                  height: 24,
                  margin: const EdgeInsets.only(top: 1),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: soft,
                    shape: BoxShape.circle,
                  ),
                  child: Text(
                    '${index + 1}',
                    style: TextStyle(
                      color: ink,
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                )
              else
                Container(
                  width: 8,
                  height: 8,
                  margin: const EdgeInsets.only(top: 10),
                  decoration: BoxDecoration(
                    color: ink,
                    borderRadius: BorderRadius.circular(3),
                  ),
                ),
              SizedBox(width: ordered ? 10 : 12),
              Expanded(child: NoteText([item], chips: true, style: style)),
            ],
          ),
        ),
    ],
  );
}

/// A quote of «Evidences»: «Ayah» if its Arabic opens with ﴿, else «Hadith»;
/// the Arabic large on a tinted plate, the translation below, the source last.
class _EvidenceQuote extends StatelessWidget {
  const _EvidenceQuote({required this.quote, required this.title});

  final NoteQuote quote;
  final NoteLine? title;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final evidence = _evidenceColors(dark);
    final accent = (dark ? _darkAccents : _lightAccents).first;
    final (:arabic, :translation, :kind) = splitEvidence(quote);
    final ayah = kind == EvidenceKind.ayah;
    final kindInk = ayah ? accent.ink : evidence.ink;
    final onInk = dark ? const Color(0xFF071A16) : Colors.white;
    final source = quote.source;
    final body = theme.textTheme.bodyLarge!.copyWith(height: 1.6);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: theme.colorScheme.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          if (arabic.isNotEmpty || title != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 10, 14, 0),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  if (arabic.isNotEmpty) ...<Widget>[
                    Container(
                      margin: const EdgeInsets.only(top: 1),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 9,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: kindInk,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        ayah
                            ? context.l10n.coursesEvidenceAyah
                            : context.l10n.coursesEvidenceHadith,
                        style: TextStyle(
                          color: onInk,
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                  ],
                  if (title != null)
                    Expanded(
                      child: NoteText(
                        [title!],
                        chips: true,
                        style: theme.textTheme.titleSmall!.copyWith(
                          fontWeight: FontWeight.w700,
                          height: 1.4,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          if (arabic.isNotEmpty)
            Container(
              key: const ValueKey('course-note-evidence-arabic'),
              margin: const EdgeInsets.fromLTRB(12, 10, 12, 0),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(
                color: ayah ? accent.soft : evidence.plate,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Directionality(
                textDirection: TextDirection.rtl,
                child: NoteText(
                  arabic,
                  textAlign: TextAlign.center,
                  style: body.copyWith(fontSize: 18),
                ),
              ),
            ),
          if (translation.isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
              child: NoteText(
                translation,
                chips: true,
                style: body.copyWith(fontSize: 15.5),
              ),
            ),
          if (source != null && source.isNotEmpty) ...<Widget>[
            const SizedBox(height: 12),
            Divider(height: 1, color: theme.colorScheme.outlineVariant),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
              child: Row(
                // In the source's own direction: «— Коран» under an Arabic
                // verse keeps the icon before the name.
                textDirection: _isArabicLine([NoteSegment(source)])
                    ? TextDirection.rtl
                    : TextDirection.ltr,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Icon(
                    Icons.menu_book_outlined,
                    size: 16,
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      source,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                        height: 1.45,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ] else
            const SizedBox(height: 12),
        ],
      ),
    );
  }
}
