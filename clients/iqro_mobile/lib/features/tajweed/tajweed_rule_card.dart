import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../core/design_system/iqro_widgets.dart';
import '../../core/storage/local_database.dart';
import '../../core/theme/iqro_theme.dart';
import 'tajweed_models.dart';

/// Whether rules are named in plain words or by their terms. The choice is
/// remembered on the device; plain words until the reader chooses.
final tajweedNamesProvider =
    StateNotifierProvider<TajweedNamesController, TajweedNames>(
      (ref) => TajweedNamesController(() => ref.read(localDatabaseProvider)),
    );

class TajweedNamesController extends StateNotifier<TajweedNames> {
  TajweedNamesController(this._database) : super(TajweedNames.simple) {
    unawaited(_restore());
  }

  static const _key = 'tajweed:names';
  final LocalDatabase Function() _database;
  var _chosen = false;

  Future<void> _restore() async {
    try {
      final saved = await _database().readDeviceState(_key);
      if (mounted && !_chosen && saved?['names'] == TajweedNames.terms.name) {
        state = TajweedNames.terms;
      }
    } on Object {
      // Without the saved choice the rules keep their plain names.
    }
  }

  Future<void> choose(TajweedNames names) async {
    _chosen = true;
    state = names;
    try {
      await _database().writeDeviceState(_key, {'names': names.name});
    } on Object {
      // The choice still holds until the app closes.
    }
  }
}

/// «Простые / Термины»: how chips and cards name the rules.
class TajweedNamesSwitch extends ConsumerWidget {
  const TajweedNamesSwitch({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    return Semantics(
      container: true,
      label: l10n.tajweedNamesLabel,
      child: SegmentedButton<TajweedNames>(
        key: const ValueKey('tajweed-names'),
        showSelectedIcon: false,
        style: const ButtonStyle(
          visualDensity: VisualDensity.compact,
          tapTargetSize: MaterialTapTargetSize.padded,
        ),
        segments: <ButtonSegment<TajweedNames>>[
          ButtonSegment(
            value: TajweedNames.simple,
            label: Text(l10n.tajweedNamesSimple),
          ),
          ButtonSegment(
            value: TajweedNames.terms,
            label: Text(l10n.tajweedNamesTerms),
          ),
        ],
        selected: {ref.watch(tajweedNamesProvider)},
        onSelectionChanged: (value) =>
            ref.read(tajweedNamesProvider.notifier).choose(value.single),
      ),
    );
  }
}

IconData tajweedFamilyIcon(String? family) => switch (family) {
  'madd' => Icons.trending_flat_rounded,
  'nasal' => Icons.air_rounded,
  'qalqalah' => Icons.graphic_eq_rounded,
  'silent' => Icons.volume_off_rounded,
  _ => Icons.auto_stories_outlined,
};

/// A family's icon on a disc of [color]: a rule's own colour on its card, the
/// family's colour in a legend.
class TajweedFamilyBadge extends StatelessWidget {
  const TajweedFamilyBadge({
    required this.family,
    required this.color,
    super.key,
  });

  final String? family;
  final Color color;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: Container(
      width: 24,
      height: 24,
      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
      child: Icon(
        tajweedFamilyIcon(family),
        size: 16,
        color: color.computeLuminance() > .55 ? Colors.black : Colors.white,
      ),
    ),
  );
}

/// How long a lengthening is held: six dots, filled for the counts it always
/// takes and half-filled for the counts it may take (4–5, or 2, 4, 6).
class TajweedCountDots extends StatelessWidget {
  const TajweedCountDots({
    required this.counts,
    required this.color,
    super.key,
  });

  static const _total = 6;
  final List<int> counts;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final label = tajweedCountsLabel(counts);
    final outline = Theme.of(context).colorScheme.outline;
    return Semantics(
      label: context.l10n.tajweedCounts(label),
      child: ExcludeSemantics(
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            for (var index = 1; index <= _total; index++)
              Container(
                width: 9,
                height: 9,
                margin: const EdgeInsetsDirectional.only(end: 3),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: index <= counts.first
                      ? color
                      : index <= counts.last
                      ? color.withValues(alpha: .35)
                      : null,
                  border: Border.all(
                    color: index <= counts.last ? color : outline,
                  ),
                ),
              ),
            const SizedBox(width: 3),
            Text(label, style: Theme.of(context).textTheme.labelLarge),
          ],
        ),
      ),
    );
  }
}

/// One rule for a beginner, tinted with the rule's colour in the Mushaf: its
/// family, how to read in plain words, the term in small print, and the
/// reason, folded until asked for.
class TajweedRuleCard extends ConsumerStatefulWidget {
  const TajweedRuleCard({
    required this.reference,
    required this.code,
    required this.whyTitle,
    this.variant,
    this.letters,
    this.children = const [],
    super.key,
  });

  final TajweedReference reference;
  final String code;
  final String? variant;

  /// «Почему здесь» of a word, «Когда действует» of a rule.
  final String whyTitle;

  /// The word with the rule's letters coloured, shown with the reason.
  final InlineSpan? letters;

  /// What follows the reason: the places of a rule.
  final List<Widget> children;

  @override
  ConsumerState<TajweedRuleCard> createState() => _TajweedRuleCardState();
}

class _TajweedRuleCardState extends ConsumerState<TajweedRuleCard> {
  var _open = false;

  @override
  Widget build(BuildContext context) {
    final rule = widget.reference.rule(widget.code)!;
    final texts = rule.variant(widget.variant) ?? rule;
    final family = widget.reference.family(rule.family);
    final locale = Localizations.localeOf(context).languageCode;
    final names = ref.watch(tajweedNamesProvider);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final dark = theme.brightness == Brightness.dark;

    final simpleHow = tajweedText(texts.simpleHow, locale);
    final how = tajweedText(texts.how, locale);
    final term = tajweedRuleLabel(
      rule,
      widget.variant,
      locale,
      TajweedNames.terms,
    );
    final arabic = locale == 'ar' && rule.arabicName == term
        ? null
        : rule.arabicName;
    final headline = theme.textTheme.titleMedium?.copyWith(
      fontSize: 19,
      height: 1.3,
      fontWeight: FontWeight.w600,
    );
    final body = theme.textTheme.bodyMedium;
    final small = body?.copyWith(color: scheme.onSurfaceVariant);
    final howLine = simpleHow.isEmpty ? how : simpleHow;
    final termLine = Text.rich(
      TextSpan(
        children: <InlineSpan>[
          TextSpan(text: term),
          if (arabic != null) ...<InlineSpan>[
            const TextSpan(text: ' · '),
            TextSpan(text: arabic, style: _arabicInline),
          ],
        ],
      ),
      key: ValueKey('tajweed-term-${widget.code}'),
      style: names == TajweedNames.terms ? headline : small,
    );
    final howText = _mixed(
      howLine,
      key: ValueKey('tajweed-how-${widget.code}'),
      style: names == TajweedNames.terms
          ? body?.copyWith(fontSize: 16)
          : headline,
    );

    return Container(
      key: ValueKey('tajweed-card-${widget.code}'),
      padding: const EdgeInsetsDirectional.fromSTEB(14, 12, 14, 4),
      decoration: BoxDecoration(
        color: Color.alphaBlend(
          rule.color.withValues(alpha: dark ? .16 : .10),
          scheme.surface,
        ),
        border: Border.all(color: rule.color.withValues(alpha: .5)),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            children: <Widget>[
              TajweedFamilyBadge(family: rule.family, color: rule.color),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  family == null
                      ? ''
                      : tajweedText(family.name, locale).toUpperCase(),
                  key: ValueKey('tajweed-family-${widget.code}'),
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: scheme.onSurfaceVariant,
                    letterSpacing: .6,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              if (rule.counts.isNotEmpty)
                TajweedCountDots(counts: rule.counts, color: rule.color),
            ],
          ),
          const SizedBox(height: 10),
          // Plain names put the reading first; terms put the term first.
          if (names == TajweedNames.terms) termLine else howText,
          const SizedBox(height: 4),
          if (names == TajweedNames.terms) howText else termLine,
          const SizedBox(height: 4),
          InkWell(
            key: ValueKey('tajweed-more-${widget.code}'),
            borderRadius: BorderRadius.circular(8),
            onTap: () => setState(() => _open = !_open),
            child: Semantics(
              button: true,
              expanded: _open,
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 44),
                child: Row(
                  children: <Widget>[
                    Expanded(
                      child: Text(
                        widget.whyTitle,
                        style: theme.textTheme.titleSmall,
                      ),
                    ),
                    AnimatedRotation(
                      turns: _open ? .5 : 0,
                      duration: const Duration(milliseconds: 150),
                      child: const Icon(Icons.expand_more_rounded),
                    ),
                  ],
                ),
              ),
            ),
          ),
          if (_open) ...<Widget>[
            if (widget.letters case final letters?)
              Text.rich(
                letters,
                key: ValueKey('tajweed-why-${widget.code}'),
                textDirection: TextDirection.rtl,
                style: tajweedArabicStyle(context, 30),
              ),
            _mixed(tajweedText(texts.why, locale), style: body),
            if (simpleHow.isNotEmpty) ...<Widget>[
              const SizedBox(height: 12),
              tajweedLabel(context, context.l10n.tajweedHowDetail),
              _mixed(how, style: body),
            ],
            ...widget.children,
            const SizedBox(height: 10),
          ],
        ],
      ),
    );
  }
}

const _arabicInline = TextStyle(fontFamily: IqroTheme.arabicFontFamily);

final _arabicRun = RegExp(
  r'[\u0600-\u06ff\u0750-\u077f\u08a0-\u08ff]+'
  r'(?:[\s/]+[\u0600-\u06ff\u0750-\u077f\u08a0-\u08ff]+)*',
);

Widget _mixed(String text, {TextStyle? style, Key? key}) =>
    tajweedMixedText(text, style: style, key: key);

List<InlineSpan> _mixedSpans(String text) {
  final spans = <InlineSpan>[];
  var index = 0;
  for (final match in _arabicRun.allMatches(text)) {
    if (match.start > index) {
      spans.add(TextSpan(text: text.substring(index, match.start)));
    }
    spans.add(TextSpan(text: match[0], style: _arabicInline));
    index = match.end;
  }
  if (index < text.length) spans.add(TextSpan(text: text.substring(index)));
  return spans;
}

/// A text of the interface whose quoted Arabic letters and examples are set
/// in the Quran font, and nothing else: digits and punctuation keep the
/// interface font. The rule cards of the Mushaf and the plain lines of the
/// tajweed course; [prefix] is a label before the text.
Widget tajweedMixedText(
  String text, {
  TextStyle? style,
  Key? key,
  InlineSpan? prefix,
  TextAlign? textAlign,
}) {
  final spans = _mixedSpans(text);
  if (prefix == null && spans.length <= 1 && !_arabicRun.hasMatch(text)) {
    return Text(text, key: key, style: style, textAlign: textAlign);
  }
  return Text.rich(
    TextSpan(children: <InlineSpan>[?prefix, ...spans]),
    key: key,
    style: style,
    textAlign: textAlign,
  );
}

Widget tajweedLabel(BuildContext context, String text) => Padding(
  padding: const EdgeInsets.only(bottom: 4),
  child: Text(text, style: Theme.of(context).textTheme.titleSmall),
);

/// Explanations quote letters and Uthmani marks such as ۥ.
TextStyle? tajweedBodyStyle(BuildContext context) => Theme.of(context)
    .textTheme
    .bodyMedium
    ?.copyWith(fontFamilyFallback: const [IqroTheme.arabicFontFamily]);

TextStyle tajweedArabicStyle(BuildContext context, double size) => TextStyle(
  fontFamily: IqroTheme.arabicFontFamily,
  fontSize: size,
  height: 1.7,
  color: IqroTheme.arabicInk(context),
);

class TajweedRuleDot extends StatelessWidget {
  const TajweedRuleDot(this.color, {super.key});
  final Color color;

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: 12,
    child: DecoratedBox(
      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
    ),
  );
}
