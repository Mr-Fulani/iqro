import 'dart:math' as math;
import 'dart:typed_data';

import 'follow_core.dart';
import 'mel.dart';
import 'model_session.dart';

/// What the model follower tells the screen: the place is [word] of
/// the passage; red when it was left out or read wrongly.
class ModelPlace {
  ModelPlace(
    this.word, {
    required this.wrong,
    this.why = FollowWhy.unknown,
    this.expected = 0,
    this.heard = 0,
  });
  final int word;
  final bool wrong;

  /// With [wrong]: why ([FollowMiss]).
  final FollowWhy why;
  final int expected;
  final int heard;
}

/// One step, for the harness's measurements: the sound heard when it began
/// (seconds since the microphone was on), what the model and the rest took.
typedef ModelStepTiming = ({double heard, int modelMs, int restMs});

/// Microphone sound in, places out: each step puts the last
/// [windowFrames] of sound through the model and the follower.
class RecitationPipeline {
  RecitationPipeline({
    required this.session,
    required Float32List melFilters,
    required this.ayahs,
  }) : _mel = StreamingMel(melFilters),
       core = RecitationFollowCore(RecitationPassage(ayahs));

  /// Mel frames (100 a second) of sound a step looks at, and of silence
  /// put after them: the model hears the last word sooner with it
  /// (docs/recitation-on-device-spike).
  static const windowFrames = 260;
  static const tailFrames = 40;

  /// The least new sound worth a step.
  static const minStepSamples = 1600;

  final RecitationModelSession session;
  final List<ExpectedAyah> ayahs;
  final StreamingMel _mel;
  final RecitationFollowCore core;
  var _stepped = 0;

  /// The model's frames of the last [historyFrames], each as the latest
  /// step heard it: a word may be longer than one step's sound (a madd of
  /// six counts), and the follower reads all of it.
  static const historyFrames = 500;
  static const edgeFrames = 25;
  final _history = Float32List(historyFrames * recitationClasses);
  var _historyFirst = 0;
  var _historyEnd = 0;
  ModelStepTiming? lastTiming;

  /// How loud each hundredth of a second of the last half minute was
  /// (the mean square of its samples), the newest last.
  static const _loudnessKept = 3000;
  final _loudness = Float32List(_loudnessKept);
  var _loudnessCount = 0;
  var _square = 0.0;
  var _squared = 0;

  void add(Int16List pcm) {
    _mel.add(pcm);
    for (final sample in pcm) {
      _square += sample * sample;
      _squared += 1;
      if (_squared == 160) {
        _loudness[_loudnessCount % _loudnessKept] = _square / 160;
        _loudnessCount += 1;
        _square = 0;
        _squared = 0;
      }
    }
  }

  void _hush(Float32List lp, int first, int end) =>
      hushSilence(lp, first, end, _loudness, _loudnessCount);

  bool get due => _mel.samples - _stepped >= minStepSamples;

  /// How many samples had been heard when the last step was taken: a
  /// build for finding a fault writes it down, and the harness takes its
  /// steps at the same places.
  int get stepped => _stepped;

  void moveTo(int word) => core.moveTo(word);

  List<ModelPlace> step() {
    final events = <ModelPlace>[];
    final watch = Stopwatch()..start();
    _stepped = _mel.samples;
    final to = _mel.samples ~/ 160 ~/ 2 * 2;
    final from = math.max(0, to - windowFrames);
    if (to - from < 20) return events;
    final lp = session.run(
      _mel.window(from, to, tail: tailFrames),
      to - from + tailFrames,
    );
    final modelMs = watch.elapsedMilliseconds;
    if (lp == null) return events;
    final first = from ~/ 2;
    final end = first + (to - from) ~/ 2;
    _hush(lp, first, end);
    // What slid out of the history's reach is dropped; the new frames
    // replace what an earlier step heard of them.
    final newFirst = end > historyFrames ? end - historyFrames : 0;
    if (newFirst > _historyFirst && _historyEnd > newFirst) {
      _history.setRange(
        0,
        (_historyEnd - newFirst) * recitationClasses,
        _history,
        (newFirst - _historyFirst) * recitationClasses,
      );
    }
    _historyFirst = newFirst;
    // The first frames of a step's sound have nothing before them for the
    // model to go by: what an earlier step heard of them stands.
    final edge = first > 0 && _historyEnd > first + edgeFrames ? edgeFrames : 0;
    _history.setRange(
      (first + edge - newFirst) * recitationClasses,
      (end - newFirst) * recitationClasses,
      lp,
      edge * recitationClasses,
    );
    _historyEnd = end;
    final found = core.step(
      Float32List.sublistView(
        _history,
        0,
        (end - newFirst) * recitationClasses,
      ),
      end - newFirst,
      newFirst,
      voice: voiceStops
          ? voicedFrames(newFirst, end, _loudness, _loudnessCount)
          : null,
    );
    for (final event in found) {
      switch (event) {
        case FollowPlace(:final word):
          events.add(ModelPlace(word, wrong: false));
        case FollowMiss(:final word, :final why, :final expected, :final heard):
          events.add(
            ModelPlace(
              word,
              wrong: true,
              why: why,
              expected: expected,
              heard: heard,
            ),
          );
        case FollowHeld(
          :final place,
          :final fromFrame,
          :final toFrame,
          :final sinceFrame,
          :final pace,
        ):
          onHeld?.call(place, fromFrame, toFrame);
          // A letter with a shaddah said once and a natural madd read
          // short are told by two things at once: the counts the model
          // writes, and how long the sound was held by the reader's own
          // pace. Of a right one read fast the model writes one count now
          // and then, and it is as long as it is to be all the same.
          // While the pace is not known, nothing is said of it.
          if ((place.kind == 3 || place.kind == 4) &&
              !heldShortByPace(
                place.kind,
                sinceFrame < 0 ? -1 : toFrame - sinceFrame,
                pace,
              )) {
            continue;
          }
          if (_heldShort(place, fromFrame, toFrame)) {
            // Held far too short: the word is to be read again, and what
            // this step heard after it does not count.
            core.sayAgain(place.word);
            events.add(
              ModelPlace(
                place.word,
                wrong: true,
                why: switch (place.kind) {
                  2 || 4 => FollowWhy.madd,
                  3 => FollowWhy.shaddah,
                  5 => FollowWhy.izhar,
                  _ => FollowWhy.ghunnah,
                },
                // Which letter was not doubled, which long vowel not held.
                expected: place.kind == 3 || place.kind == 4 ? place.sound : 0,
              ),
            );
            lastTiming = (
              heard: _stepped / 16000,
              modelMs: modelMs,
              restMs: watch.elapsedMilliseconds - modelMs,
            );
            return events;
          }
      }
    }
    lastTiming = (
      heard: _stepped / 16000,
      modelMs: modelMs,
      restMs: watch.elapsedMilliseconds - modelMs,
    );
    return events;
  }

  /// Whether the sound of [place] was held too short: the model hears
  /// that stretch again, with what is around it, and its counts of the
  /// sound are read as the rule engine shipped with the model reads them
  /// (a madd of half its counts or less, a ghunnah of one count or none).
  /// False when the model is unsure of a count it hears.
  bool _heldShort(TajweedPlace place, int fromFrame, int toFrame) {
    // The table's own places are many (every long vowel): their counts
    // are read from what the model has heard already.
    if (place.kind >= 3) {
      if (!enabledPlaces.contains(place.kind)) return false;
      final counts = countsOf(
        _history,
        place.sound,
        fromFrame - 3 - _historyFirst,
        toFrame + 1 - _historyFirst,
        _historyEnd - _historyFirst,
      );
      lastHeld = (place: place, counts: counts ?? -1);
      if (counts == null || !wrongCounts(place.kind, counts)) return false;
      // A clear nun is held or it is not. A letter with a shaddah and a
      // natural madd, listened to as the reader reads, are written one
      // count short now and then in a right reading, a fast one most of
      // all: the stretch is heard again by itself, as a ghunnah is, and
      // is a mistake only if it is one count short then too.
      if (place.kind == 5 || !hearAgain) return true;
    }
    const before = 50;
    const after = 25;
    final from = math.max(0, fromFrame - before) * 2;
    final to = math.min(_mel.samples ~/ 160 ~/ 2 * 2, (toFrame + after) * 2);
    if (to - from < 20) return false;
    final lp = session.run(
      _mel.window(from, to, lead: tailFrames, tail: tailFrames),
      to - from + 2 * tailFrames,
    );
    if (lp == null) return false;
    final shift = tailFrames ~/ 2 - from ~/ 2;
    final counts = countsOf(
      lp,
      place.sound,
      fromFrame - 3 + shift,
      toFrame + 1 + shift,
      lp.length ~/ recitationClasses,
    );
    if (counts == null) return false;
    lastHeld = (place: place, counts: counts);
    if (place.kind >= 3) return wrongCounts(place.kind, counts);
    // A madd muttasil of half its counts; a ghunnah all but left out (of a
    // right one the model now and then hears two counts of four).
    return counts <= place.golden - (place.kind == 2 ? 2 : 3);
  }

  /// How many times the model writes [sound] in the frames [from]..[to]
  /// of [lp], which has [frames] of them; null when it is unsure of one
  /// (less than .3).
  static int? countsOf(
    Float32List lp,
    int sound,
    int from,
    int to,
    int frames,
  ) {
    var counts = 0;
    var previous = 0;
    for (var t = math.max(0, from); t < to && t < frames; t++) {
      final row = t * recitationClasses;
      var top = 0;
      for (var c = 1; c < recitationClasses; c++) {
        if (lp[row + c] > lp[row + top]) top = c;
      }
      if (top == sound && previous != top) {
        counts += 1;
        if (lp[row + top] < -1.2) return null;
      }
      previous = top;
    }
    return counts;
  }

  static bool wrongCounts(int kind, int counts) => switch (kind) {
    // A letter with a shaddah said once (none heard is not that: the
    // letter was not heard here at all).
    3 => counts == 1,
    // A natural madd of one count, or none.
    4 => counts <= 1,
    // A clear nun held as a ghunnah is.
    _ => counts >= 3,
  };

  /// A long vowel of two counts is as long as two short ones; a short
  /// vowel is one. Held for no more than this many of the reader's short
  /// vowels, it was read short. (Of 222 natural madds of six reciters, in
  /// whole surahs, the shortest was 1.56; docs/recitation-on-device-spike,
  /// out/20_shaddah_madd.txt.)
  static var shortMadd = 1.5;

  /// A letter with a shaddah is held for a count after the vowel before
  /// it; said once, it is not. From where that vowel began to the sound
  /// after the letter, no more than this many of the reader's short
  /// vowels: the letter was not doubled.
  static var shortDoubled = 1.5;

  /// Whether a letter with a shaddah (kind 3) or a natural madd (4) was
  /// held too short by the reader's own [pace]: [frames] from where the
  /// short vowel before it began to the sound after it. Not when the pace
  /// is not known yet, or there is no such vowel ([frames] is then less
  /// than nothing).
  static bool heldShortByPace(int kind, int frames, double pace) =>
      pace > 0 &&
      frames > 0 &&
      frames <= (kind == 3 ? shortDoubled : shortMadd) * pace;

  /// For the harness: the follower is not told where the voice sounds.
  static var voiceStops = true;

  /// For the harness: a place of the table's own kinds is a mistake by
  /// what was heard as the reader read, without hearing it again.
  static var hearAgain = true;

  /// The model's frames heard so far.
  int get frames => _historyEnd;

  /// Sounds the model has heard for sure since the frame [since], in the
  /// last eight seconds at most, whatever they are: whether the reader is
  /// heard at all.
  int soundsSince(int since) => soundsHeard(
    _history,
    _historyEnd - _historyFirst,
    math.min(recitationEarFrames, math.max(0, _historyEnd - since)),
  );

  /// For the harness: the last place looked at and the counts heard; and
  /// every place of a word taken as read, with the frames its sound is on.
  ({TajweedPlace place, int counts})? lastHeld;
  void Function(TajweedPlace place, int fromFrame, int toFrame)? onHeld;
}

/// The places of kinds 3 (a letter with a shaddah), 4 (a natural madd)
/// and 5 (a clear nun) that stop the place: each is on only if a right
/// reading is not stopped by it more often than without it
/// (docs/recitation-on-device-spike, out/16_tajweed_rules.txt and
/// out/20_shaddah_madd.txt).
Set<int> enabledPlaces = <int>{3, 4, 5};

/// The frames the line under the text goes by: eight seconds.
const recitationEarFrames = 8 * recitationFrameRate;

/// How many sounds the model writes in the last [last] of the [frames]
/// frames of [lp]: a sound begins on a frame where it is heard most and
/// the frame before had another, or none.
int soundsHeard(Float32List lp, int frames, int last) {
  var sounds = 0;
  var previous = 0;
  for (var t = frames > last ? frames - last : 0; t < frames; t++) {
    final row = t * recitationClasses;
    var top = 0;
    for (var c = 1; c < recitationClasses; c++) {
      if (lp[row + c] > lp[row + top]) top = c;
    }
    // (A room's noise is written as a sound now and then, seldom for
    // sure.)
    if (top != 0 && top != previous && lp[row + top] >= -.36) sounds += 1;
    previous = top;
  }
  return sounds;
}

/// Per frame of the model from [first] to [end]: whether the reader's
/// voice sounds on it: one of its two hundredths of a second is within
/// 20 dB of how loud the voice is (as [hushSilence] has it). Null in the
/// first second, before the voice is known (sooner than [hushSilence]
/// has it: a frame taken for voiced by mistake only makes a stop take
/// longer to be told); a frame [loudness] no longer keeps is not voiced.
Uint8List? voicedFrames(int first, int end, Float32List loudness, int count) {
  final kept = math.min(count, loudness.length);
  if (kept < 100) return null;
  final all = Float32List.sublistView(loudness, 0, kept).toList()..sort();
  final quiet = all[kept * 4 ~/ 5] / 100;
  final voiced = Uint8List(end - first);
  for (var frame = first; frame < end; frame++) {
    for (var at = frame * 2; at < frame * 2 + 2; at++) {
      if (at >= count - kept &&
          at < count &&
          loudness[at % loudness.length] >= quiet) {
        voiced[frame - first] = 1;
      }
    }
  }
  return voiced;
}

/// Writes silence over the model's frames [first]..[end] ([lp] begins
/// with frame [first]) wherever the reader said nothing: no hundredth of
/// a second within three tenths of the frame is within 20 dB of how loud
/// the reader's voice is (the loudest fifth of what [loudness] keeps, a
/// ring of the mean squares of the last [count] hundredths). After two
/// seconds of silence the model makes up sounds, and a reader who waits
/// before the next ayah would be told of a mistake. Only the middle of a
/// silence is written over: a letter said softly, or the closure of one,
/// has louder sound beside it.
void hushSilence(
  Float32List lp,
  int first,
  int end,
  Float32List loudness,
  int count,
) {
  const around = 30;
  final kept = math.min(count, loudness.length);
  if (kept < 300) return;
  final all = Float32List.sublistView(loudness, 0, kept).toList()..sort();
  final quiet = all[kept * 4 ~/ 5] / 100;
  for (var frame = first; frame < end; frame++) {
    // A frame of the model is two hundredths of a second.
    final from = math.max(count - kept, frame * 2 - around);
    final to = math.min(count, frame * 2 + 2 + around);
    if (to - from < around) continue;
    var silent = true;
    for (var at = from; at < to && silent; at++) {
      silent = loudness[at % loudness.length] < quiet;
    }
    if (!silent) continue;
    final row = (frame - first) * recitationClasses;
    lp.fillRange(row, row + recitationClasses, -20);
    lp[row] = 0;
  }
}
