import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';

import 'mushaf_paper.dart';
import 'recitation_follow.dart';

/// What a note of the recitation check is about: a word read wrongly, which
/// is waited on in red; or the listening itself (it listens, it does not
/// hear, it cannot).
enum RecitationNoteKind { mistake, hint }

/// What the recitation check tells the reader while the microphone is on.
@immutable
class RecitationNote {
  const RecitationNote(
    this.text, {
    required this.kind,
    required this.icon,
    required this.stays,
  });

  final String text;
  final RecitationNoteKind kind;
  final IconData icon;

  /// Up for as long as it is true: the word is waited on, the listening
  /// cannot go on. Any other note goes by itself after [recitationNoteTime].
  final bool stays;

  @override
  bool operator ==(Object other) =>
      other is RecitationNote &&
      other.text == text &&
      other.kind == kind &&
      other.icon == icon &&
      other.stays == stays;

  @override
  int get hashCode => Object.hash(text, kind, icon, stays);
}

/// How long a note that does not stay is up.
const recitationNoteTime = Duration(seconds: 6);

/// The card's distance from the edge of the text it floats over, and the
/// room kept clear over and under the line being read.
const _edge = 12.0;
const _clear = 8.0;

/// A note of the recitation check, floating over the text: a card the text
/// shows through, at the bottom, or at the top while the line being read
/// is at the bottom. It fades in when there is a note and out when there is
/// none, or by itself if the note does not stay; it takes no taps, which go
/// to the text under it. Fills its parent, the text's own box.
class RecitationNoteCard extends StatefulWidget {
  const RecitationNoteCard({required this.note, this.line, super.key});

  final RecitationNote? note;

  /// The box of the word being read, in this widget's own box: its line is
  /// not covered.
  final ValueListenable<Rect?>? line;

  @override
  State<RecitationNoteCard> createState() => _RecitationNoteCardState();
}

class _RecitationNoteCardState extends State<RecitationNoteCard>
    with SingleTickerProviderStateMixin {
  late final _show = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 220),
    reverseDuration: const Duration(milliseconds: 180),
  );

  /// The note on the card: the last one, while the card goes.
  RecitationNote? _shown;
  Timer? _away;

  /// At the top: the line being read is where the card would be.
  var _top = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _tell();
    });
  }

  @override
  void didUpdateWidget(covariant RecitationNoteCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.note != oldWidget.note) _tell();
  }

  void _tell() {
    final note = widget.note;
    _away?.cancel();
    if (note == null) {
      _go();
      return;
    }
    setState(() {
      // A new note is at the bottom, if the line being read lets it.
      _top = false;
      _shown = note;
    });
    if (MediaQuery.disableAnimationsOf(context)) {
      _show.value = 1;
    } else {
      unawaited(_show.forward());
    }
    if (!note.stays) _away = Timer(recitationNoteTime, _go);
    // Android reads a live region out as it changes; iOS has none.
    if (defaultTargetPlatform == TargetPlatform.iOS) {
      unawaited(
        SemanticsService.sendAnnouncement(
          View.of(context),
          note.text,
          Directionality.of(context),
        ),
      );
    }
  }

  void _go() {
    if (!mounted) return;
    if (MediaQuery.disableAnimationsOf(context)) {
      _show.value = 0;
    } else {
      unawaited(_show.reverse());
    }
  }

  @override
  void dispose() {
    _away?.cancel();
    _show.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _show,
    builder: (context, _) {
      final note = _shown;
      if (note == null || _show.isDismissed) return const SizedBox.shrink();
      final at = Curves.easeOutCubic.transform(_show.value);
      return IgnorePointer(
        child: CustomSingleChildLayout(
          delegate: _NotePlace(this),
          // A long note in a very large system font on a small screen is
          // made smaller as a whole, when nothing else fits it: never cut.
          child: LayoutBuilder(
            builder: (context, constraints) => FittedBox(
              fit: BoxFit.scaleDown,
              child: ConstrainedBox(
                constraints: BoxConstraints(maxWidth: constraints.maxWidth),
                child: Opacity(
                  opacity: at,
                  // In from its own edge, a little.
                  child: Transform.translate(
                    offset: Offset(0, (1 - at) * (_top ? -10 : 10)),
                    child: _NoteBox(note: note),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    },
  );
}

/// Puts the card at the bottom of the text, or at the top while the line
/// being read is under it there. It moves only when it must: not with
/// every word.
class _NotePlace extends SingleChildLayoutDelegate {
  _NotePlace(this.state) : super(relayout: state.widget.line);

  final _RecitationNoteCardState state;

  @override
  BoxConstraints getConstraintsForChild(BoxConstraints constraints) =>
      BoxConstraints(
        maxWidth: math.max(0, math.min(constraints.maxWidth - 32, 560)),
        maxHeight: math.max(0, constraints.maxHeight - 2 * _edge),
      );

  @override
  Offset getPositionForChild(Size size, Size childSize) {
    final x = (size.width - childSize.width) / 2;
    final top = Rect.fromLTWH(x, _edge, childSize.width, childSize.height);
    final bottom = top.shift(
      Offset(0, size.height - 2 * _edge - childSize.height),
    );
    if (state.widget.line?.value case final line?) {
      double over(Rect card) => math.max(
        0,
        math.min(card.bottom, line.bottom + _clear) -
            math.max(card.top, line.top - _clear),
      );
      final here = over(state._top ? top : bottom);
      // To the other edge only if the line is clearer of it there.
      if (here > 0 && over(state._top ? bottom : top) < here) {
        state._top = !state._top;
      }
    }
    return (state._top ? top : bottom).topLeft;
  }

  @override
  bool shouldRelayout(_NotePlace oldDelegate) => true;
}

class _NoteBox extends StatelessWidget {
  const _NoteBox({required this.note});

  final RecitationNote note;

  @override
  Widget build(BuildContext context) {
    final mistake = note.kind == RecitationNoteKind.mistake;
    // The colours of the plate under the word: red for a word read wrongly,
    // the app's gold for the rest. Ink on a light card, as the text is ink
    // on paper in a dark theme too.
    final accent = mistake ? recitationWrong : const Color(0xFF8A6417);
    final arabic = Localizations.maybeLocaleOf(context)?.languageCode == 'ar';
    return Semantics(
      container: true,
      liveRegion: true,
      child: DecoratedBox(
        key: const ValueKey('recitation-note'),
        decoration: BoxDecoration(
          // The text under the card shows through it, faintly.
          color: (mistake ? const Color(0xFFFDEBE8) : const Color(0xFFFBF2DD))
              .withValues(alpha: .88),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: (mistake ? recitationWrong : recitationPlateEdge).withValues(
              alpha: .6,
            ),
            width: 1.5,
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 12, 16, 12),
          // A very large system font still leaves the text under the card
          // room on the screen.
          child: MediaQuery.withClampedTextScaling(
            maxScaleFactor: 1.6,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Icon(note.icon, size: 28, color: accent),
                const SizedBox(width: 12),
                Flexible(
                  child: Text(
                    note.text,
                    key: const ValueKey('recitation-note-text'),
                    style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                      color: mushafInkColor,
                      // Arabic letters are smaller at the same size.
                      fontSize: arabic ? 21 : 17,
                      height: arabic ? 1.45 : 1.3,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
