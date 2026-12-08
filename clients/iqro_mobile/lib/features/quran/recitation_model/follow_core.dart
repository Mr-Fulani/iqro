import 'dart:math' as math;
import 'dart:typed_data';

/// The trial follower of the recitation check that listens with a model on
/// the phone (docs/recitation-on-device-spike): the words are known, so
/// they are not recognised; the model's sound probabilities, 50 frames a
/// second, are aligned with the sounds a correct reading has.

/// Symbols the model writes, the CTC blank first.
const recitationClasses = 43;

/// Frames of the model in a second.
const recitationFrameRate = 50;

/// One ayah of the table of expected sounds
/// (tool/recitation_model/build_table.py).
class ExpectedAyah {
  ExpectedAyah(
    this.sounds,
    this.spans,
    this.units, [
    this.loose = const {},
    this.added = const {},
  ]);

  /// Class of each sound, 1..42, as a correct reading has them: a long
  /// vowel once per count.
  final Uint8List sounds;

  /// Per word, where its sounds begin and end in [sounds].
  final List<(int, int)> spans;

  /// The places remarked on: kind (0 ghunnah, 1 idgham with ghunnah,
  /// 2 madd muttasil, 3 a letter with a shaddah, 4 a natural madd, 5 a
  /// clear nun before a throat letter), start, end, word, counts
  /// expected.
  final List<(int, int, int, int, int)> units;

  /// The sounds of [sounds] that need not be heard: those a word has only
  /// when the reader stops on it, only when the reading goes on from it,
  /// or only when it is begun after a stop. A reader may stop on any
  /// word.
  final Set<int> loose;

  /// Those of [loose] that the ayah read through does not have: the
  /// sounds of a stop (the "h" a ta marbuta is stopped on, the echo of a
  /// qalqalah) and of a word begun anew after one.
  final Set<int> added;

  static ExpectedAyah? fromJson(Object? json, List<String> symbols) {
    if (json is! List) return null;
    final text = json[0] as String;
    final flat = (json[1] as List).cast<int>();
    final unit = (json[2] as List).cast<int>();
    return ExpectedAyah(
      Uint8List.fromList(<int>[
        for (final rune in text.runes)
          symbols.indexOf(String.fromCharCode(rune)) + 1,
      ]),
      <(int, int)>[
        for (var i = 0; i < flat.length; i += 2) (flat[i], flat[i + 1]),
      ],
      <(int, int, int, int, int)>[
        for (var i = 0; i < unit.length; i += 5)
          (unit[i], unit[i + 1], unit[i + 2], unit[i + 3], unit[i + 4]),
      ],
      json.length > 3 ? (json[3] as List).cast<int>().toSet() : const {},
      json.length > 4 ? (json[4] as List).cast<int>().toSet() : const {},
    );
  }
}

/// The sounds of the ayahs to be read, in order, with a run of one sound
/// (a long vowel's counts, a held nasal) written once: how long it is held
/// is not what the follower asks.
class RecitationPassage {
  RecitationPassage(List<ExpectedAyah> ayahs) {
    final sounds = <int>[];
    for (final (number, ayah) in ayahs.indexed) {
      final firstWord = wordStart.length;
      // Where each sound of the ayah as written is in [sounds].
      final at = List<int>.filled(ayah.sounds.length, 0);
      for (final (start, end) in ayah.spans) {
        wordStart.add(sounds.length);
        for (var i = start; i < end; i++) {
          if (i == start || ayah.sounds[i] != ayah.sounds[i - 1]) {
            sounds.add(ayah.sounds[i]);
            wordOf.add(wordStart.length - 1);
            optional.add(ayah.loose.contains(i));
            own.add(!ayah.added.contains(i));
            doubled.add(false);
          } else {
            doubled.last = true;
            if (!ayah.loose.contains(i)) optional.last = false;
            if (!ayah.added.contains(i)) own.last = true;
          }
          at[i] = sounds.length - 1;
        }
        wordEnd.add(sounds.length);
        ayahOf.add(number);
      }
      for (final (kind, start, end, word, golden)
          in <(int, int, int, int, int)>[...ayah.units, ..._ownPlaces(ayah)]) {
        if (end <= start || end > at.length) continue;
        final unit = (
          kind: kind,
          first: at[start],
          last: at[end - 1],
          sound: ayah.sounds[start],
          golden: golden,
          word: firstWord + word,
        );
        (unitsOf[wordOf[unit.last]] ??= <TajweedPlace>[]).add(unit);
      }
    }
    this.sounds = Uint8List.fromList(sounds);
  }

  /// The places read off the sounds themselves, as [ExpectedAyah.units]
  /// has the table's: a letter written twice (3, a shaddah) and a long
  /// vowel of two counts (4, a natural madd). Only inside a word, and
  /// where every sound is always said: a stop changes the others. Not a
  /// letter the word begins with: it is doubled by the word before
  /// («هُدًى لِّلْمُتَّقِينَ»), and said once when the word is begun after a
  /// stop. Nor a long «u» before a «w» or a long «i» before a «y»
  /// («ءَامَنُوا۟ وَعَمِلُوا۟»): the two are one sound going on, and where
  /// the vowel ends cannot be told.
  static Iterable<(int, int, int, int, int)> _ownPlaces(
    ExpectedAyah ayah,
  ) sync* {
    final sounds = ayah.sounds;
    for (final (word, (start, end)) in ayah.spans.indexed) {
      var i = start;
      while (i < end) {
        var j = i + 1;
        while (j < end && sounds[j] == sounds[i]) {
          j += 1;
        }
        final sound = sounds[i];
        final kind = sound >= 1 && sound <= 28
            ? 3
            : sound >= 29 && sound <= 31
            ? 4
            : 0;
        // The sound after it: the next one, or the next that is always
        // said.
        var after = j;
        while (after < sounds.length && ayah.loose.contains(after)) {
          after += 1;
        }
        final glide = const <int, int>{31: 27, 30: 28}[sound];
        final goesOn =
            glide != null &&
            ((j < sounds.length && sounds[j] == glide) ||
                (after < sounds.length && sounds[after] == glide));
        if (kind != 0 &&
            j - i == 2 &&
            i > start &&
            !goesOn &&
            !ayah.loose.contains(i) &&
            !ayah.loose.contains(i + 1) &&
            !ayah.units.any((unit) => unit.$2 < j && unit.$3 > i)) {
          yield (kind, i, j, word, 2);
        }
        i = j;
      }
    }
  }

  late final Uint8List sounds;
  final wordStart = <int>[];
  final wordEnd = <int>[];
  final wordOf = <int>[];
  final ayahOf = <int>[];

  /// Per sound: it need not be heard ([ExpectedAyah.loose]).
  final optional = <bool>[];

  /// Per sound: the ayah read through has it ([ExpectedAyah.added] does
  /// not list it).
  final own = <bool>[];

  /// Per sound: it is written more than once, a letter doubled or a
  /// sound held.
  final doubled = <bool>[];

  /// The places whose tajweed is looked at, by the word their last sound
  /// is in.
  final unitsOf = <int, List<TajweedPlace>>{};

  int get words => wordStart.length;
  bool silent(int word) => wordEnd[word] == wordStart[word];
}

/// A place of one of the three rules the trial remarks on: its kind (as
/// in [ExpectedAyah.units]), the sounds of the passage it runs over, the
/// sound held, how many counts a right reading has, and the word it is
/// shown on.
typedef TajweedPlace = ({
  int kind,
  int first,
  int last,
  int sound,
  int golden,
  int word,
});

/// What a step of the follower found.
sealed class FollowEvent {}

/// The reader is on [word], or has read it: it is written as read.
class FollowPlace extends FollowEvent {
  FollowPlace(this.word);
  final int word;
}

/// [word] was left out or said as another: it is written in red and waited on.
class FollowMiss extends FollowEvent {
  FollowMiss(
    this.word, {
    this.why = FollowWhy.unknown,
    this.expected = 0,
    this.heard = 0,
  });
  final int word;

  /// Why, as far as the follower can say; [FollowWhy.unknown] when it
  /// cannot: a reason made up is worse than none.
  final FollowWhy why;

  /// With [FollowWhy.another]: the sound written and the sound heard in
  /// its place (classes of the model).
  final int expected;
  final int heard;
}

/// Why a word is waited on in red.
enum FollowWhy {
  /// What was said is not the word: no more can be said of it.
  unknown,

  /// The reader went on with a later word.
  skipped,

  /// Another letter or short vowel was heard for sure in a sound's place.
  another,

  /// A ghunnah all but left out; a madd held half as long as it is to be.
  ghunnah,
  madd,

  /// A letter with a shaddah said once; a nun held where it is said
  /// clearly and short (izhar).
  shaddah,
  izhar,

  /// A sound of the word left out; a letter put in that it does not have.
  omitted,
  added,
}

/// A word taken as read has a place whose tajweed may be looked at: its
/// held sound lies between these frames.
class FollowHeld extends FollowEvent {
  FollowHeld(
    this.place,
    this.fromFrame,
    this.toFrame, {
    int? sinceFrame,
    this.pace = 0,
  }) : sinceFrame = sinceFrame ?? fromFrame;
  final TajweedPlace place;
  final int fromFrame;
  final int toFrame;

  /// For a letter with a shaddah or a natural madd: where the short vowel
  /// before it began. A madd is that vowel held, a doubled letter is held
  /// after it, and how long is counted from there, by [pace]. -1 when
  /// there is no such vowel in the word (the word begins with the letter,
  /// or a long vowel is before it). [fromFrame] for any other place.
  final int sinceFrame;

  /// The reader's own pace: how many frames a short vowel of his takes
  /// (the median of the last ones read); 0 while too few were heard.
  final double pace;
}

// The long vowel each short one is written as when it is held: َ ا, ُ ۥ, ِ ۦ.
const _heldAs = <int, int>{32: 29, 33: 31, 34: 30};
const _floor = -10.0; // the most a sound that does not fit costs
const _otherSound = -6.0; // a frame of speech that is not the text
const _skipPrice = -10.0; // going on with a later word
const _maxSkip = 14; // words that may be left out at once
const _ahead = 70; // sounds of the text looked at ahead of the place
// A sound of the ayah read through that a stop leaves unsaid: not free, or
// a word with a letter left out would sooner pass for read than for left
// out.
const _unsaidPrice = -10.0;
const _maxLoose = 7; // sounds in a row that need not be heard
const _overFrames = 50; // frames after which a word is over, whatever follows
const _suffixFrames =
    30; // frames after a word in which a letter put on to it is looked for
const _settle = 10; // frames a word has been over before it is final
const _stallSounds = 10; // sounds of other speech that are a mistake
const _skipSounds = 3; // sounds of a later word that are a word left out
const _alikeSounds = 5; // … of one that begins as the word expected
const _backSounds = 6; // … that may be words read again
const _backWords = 10; // words before the place a reader may go back to
// Sounds of the one word read again that takes the place back from a word
// in red.
const _longWordBack = 8;
// Beginning again from a word said before: less than a sound passed over
// costs, so a word said twice is that, not a word with sounds put in.
const _againPrice = -8.0;
// … and, of words that are the same, from the nearest: each word further
// back costs this much more.
const _furtherBack = -.5;
// By how much a word read again must fit better than a word left out or
// said as another does, to be taken for that by itself: more than leaving
// a word out costs.
const _clearlyBetter = 15.0;
const _pauseFrames = 10; // frames of silence that are a stop
// Frames with nothing written by the model that are a stop though the
// voice sounds on them: a room as loud as the reader has no silence.
const _blankFrames = 25;
const _qalqalah = 38; // ڇ
const _nun = 25;
const _ikhfa = 39; // ں
const _iqlab = 40; // ۾
const _longWord = 9; // sounds of a word that may have two unfit
const _goodSound = -4.0;
const _absentSound = -12.0; // a sound the model does not hear at all
// A short vowel the model hears a trace of where it is written (more than
// 3 in 10000) was not said as another: of a kasra before an 'ayn it now and
// then writes a fatha, for sure, and the kasra a hundred times fainter
// ("farji'i", 67:3). Of a vowel that was changed it hears no trace
// (docs/recitation-on-device-spike/out/19_vowel_trace.txt).
const _tracedVowel = -8.0;

/// The throat letters (ء ح خ ع غ ه): the model loses one of them in a right
/// reading too ("nihim", "wa'ala"), so one not heard is not a letter left
/// out.
const _throat = <int>{1, 6, 7, 18, 19, 26};
const _sureSound = -.36; // log .7: the model is sure of what it hears
const _never = -1e30;

class _Path {
  _Path(
    this.lo,
    this.frame,
    this.best,
    this.other,
    this.skips,
    this.endOther,
    this.again,
    this.score,
  );

  /// First sound of the slice, in the passage.
  final int lo;

  /// Per sound of the slice: the frame it was first on the path, -1 if
  /// never; and the best log-probability it had there.
  final Int32List frame;
  final Float64List best;

  /// Per word start in the slice (passage word index → frames of other
  /// speech before it).
  final Map<int, List<int>> other;

  /// Words gone over: (word before which the path stood, word it went on
  /// with, frame).
  final List<(int, int, int)> skips;

  /// The word before which the path ends in other speech, or null.
  final int? endOther;

  /// The frame the reader last began again from an earlier word on, when
  /// the path may do so; null when it does not.
  final int? again;

  /// How well the path fits what was heard: the more, the better.
  final double score;
}

/// Follows a reader through a [RecitationPassage], strictly: the place
/// moves on only to the word expected next.
class RecitationFollowCore {
  RecitationFollowCore(this.passage) {
    _passSilent();
  }

  final RecitationPassage passage;

  /// A throat letter of a word not heard at all is a mistake by itself,
  /// as any other letter is (for the harness: a right reading is stopped
  /// more with it).
  static var strictLetters = false;

  /// For the harness: the last letter of a word read on, not said, is a
  /// mistake by itself (as it was not before 07.12.2026).
  static var strictEndings = true;

  /// For the harness: the letter of a stop with a vowel after it is a
  /// mistake (as it was not before 08.12.2026).
  static var stopVowel = true;

  /// For the harness: the two rules, each by itself.
  static var checkOmitted = true;
  static var checkAdded = true;

  /// For the harness: a word begun after a stop is not asked for the
  /// ghunnah of the nun or mim merged into its first letter.
  static var stopFreesMerged = true;

  /// For the harness: what each step's path was.
  void Function(String)? trace;

  /// The word expected next; [RecitationPassage.words] past the last.
  var next = 0;

  /// Sounds of the passage that are final, and the frame after the last.
  var _sound = 0;
  var _frame = 0;

  /// The last sound heard of the word before [_sound], when the sounds
  /// after it in that word need not be heard and were not: the reading
  /// goes on from it.
  int? _heard;
  var _heardBefore = -1;
  var _now = 0;

  /// Sounds of the word being read that did not fit, among the final ones.
  var _bad = 0;

  /// See [step].
  Uint8List? _voice;

  /// The word expected, taken as read but for the letter it ends with
  /// when read on, which is still waited for; and [_frame] as it was
  /// then: a word begun anew is not that word.
  (int, int)? _taken;

  /// A place of the word read last whose sound is that word's last (the
  /// long vowel of «قَالُوا»), and the frame it began on: how long it was
  /// held is known only when the next word begins. The model writes the
  /// second count of a long vowel some frames after the first, and a word
  /// is final before that.
  (TajweedPlace, int, int)? _open;

  /// How many frames each of the last short vowels read took, from where
  /// it began to the letter after it: the reader's pace is their median.
  final _vowelFrames = <int>[];
  static const _paceVowels = 40;
  static const _paceKnown = 8;

  /// See [FollowHeld.pace].
  double get pace {
    if (_vowelFrames.length < _paceKnown) return 0;
    final sorted = <int>[..._vowelFrames]..sort();
    final middle = sorted.length ~/ 2;
    return sorted.length.isOdd
        ? sorted[middle].toDouble()
        : (sorted[middle - 1] + sorted[middle]) / 2;
  }

  void _notePace(_Path path, int start, int end) {
    for (var i = start; i + 1 < end; i++) {
      final sound = passage.sounds[i];
      final after = passage.sounds[i + 1];
      if (sound < 32 || sound > 34 || after < 1 || after > 28) continue;
      final from = path.frame[i - path.lo];
      final to = path.frame[i + 1 - path.lo];
      if (from < 0 || to <= from || to - from > 50) continue;
      _vowelFrames.add(to - from);
      if (_vowelFrames.length > _paceVowels) _vowelFrames.removeAt(0);
    }
  }

  /// Nothing read rightly since the start or [moveTo]: what is said
  /// before the first word (isti'adha, basmala) is no mistake.
  var fresh = true;
  var wrong = false;
  int? _shown;

  /// For the harness: where the follower stands.
  String get debugState =>
      'next=$next sound=$_sound frame=$_frame bad=$_bad fresh=$fresh wrong=$wrong';

  void _passSilent() {
    while (next < passage.words && passage.silent(next)) {
      next += 1;
    }
    if (next < passage.words && _sound < passage.wordStart[next]) {
      _sound = passage.wordStart[next];
    }
  }

  /// Reading starts from [word].
  void moveTo(int word) {
    next = word.clamp(0, passage.words);
    _sound = next < passage.words
        ? passage.wordStart[next]
        : passage.sounds.length;
    _frame = _now;
    _heard = null;
    _open = null;
    _bad = 0;
    fresh = true;
    wrong = false;
    _shown = null;
    _passSilent();
  }

  /// Sounds of a word that may not fit while it still counts as read:
  /// one, which is what the model mishears of a right reading.
  /// [word], taken as read, is to be read again (a ghunnah or a madd of
  /// it was held far too short): the place goes back to wait on it.
  void sayAgain(int word) {
    next = word;
    _sound = passage.wordStart[word];
    _frame = _now;
    _heard = null;
    _open = null;
    _bad = 0;
    fresh = false;
    wrong = true;
    _shown = null;
  }

  static int _allowedBad(int sounds) => sounds >= _longWord
      ? 2
      : sounds >= 3
      ? 1
      : 0;

  /// [lp]: log-probabilities of [frames] frames, the first being frame
  /// [first] since the microphone was turned on.
  ///
  /// [voice], when it is known: per frame, whether the reader's voice
  /// sounds on it. The model writes nothing on a frame of a vowel that is
  /// held, as it writes nothing on one of silence; whether a word was
  /// stopped on, for the letter it ends with only when read on, is told
  /// by the voice (see `endingLetter` below).
  List<FollowEvent> step(
    Float32List lp,
    int frames,
    int first, {
    Uint8List? voice,
  }) {
    _voice = voice;
    final events = <FollowEvent>[];
    _now = first + frames;
    if (next >= passage.words) return events;
    if (_frame < first) _frame = first;
    final from = _frame - first;
    final count = frames - from;
    if (count < 2) return events;
    final midWord = _sound > passage.wordStart[next];
    final soundBefore = _sound;
    // From the sound said last: more counts of it are no other speech.
    final path = _align(
      lp,
      from,
      count,
      _sound == 0
          ? 0
          : _heardBefore == _sound && _heard != null
          ? _heard!
          : _sound - 1,
      prior: _sound > 0,
      boundary: !midWord,
      skip: !fresh && !midWord,
    );
    final last = count - 1;
    trace?.call(
      'now=$_now from=$from count=$count lo=${path.lo} '
      'frames=${path.frame.take(14).toList()} '
      'best=${path.best.take(14).map((v) => v < -99 ? '-' : v.toStringAsFixed(1)).toList()} '
      'skips=${path.skips} endOther=${path.endOther} '
      'other=${path.other.map((k, v) => MapEntry(k, v.length))}',
    );
    var word = next;
    var skipped = false;
    if (path.skips.isNotEmpty) {
      final (_, to, _) = path.skips.first;
      if (path.skips.first.$1 == next) {
        skipped = true;
        word = to;
      }
    }
    if (skipped) {
      // The reader went on with a later word: enough of it to be sure.
      // A later word that begins as the one expected does ("yunfiquna",
      // and the "yu'minuna" after it) takes more: for a moment in the
      // middle of a word the model may hear that one.
      final alike =
          passage.wordEnd[next] - passage.wordStart[next] >= 2 &&
          passage.wordEnd[word] - passage.wordStart[word] >= 2 &&
          passage.sounds[passage.wordStart[next]] ==
              passage.sounds[passage.wordStart[word]] &&
          passage.sounds[passage.wordStart[next] + 1] ==
              passage.sounds[passage.wordStart[word] + 1];
      final start = passage.wordStart[word] - path.lo;
      var sure = 0;
      for (
        var i = start;
        i < passage.wordEnd[word] - path.lo && i < path.frame.length;
        i++
      ) {
        // Not the newest frames: the model may yet hear them otherwise.
        if (path.frame[i] >= 0 &&
            path.frame[i] <= last - _settle &&
            path.best[i] >= _goodSound) {
          sure += 1;
        }
      }
      if (sure >=
          math.min(
            alike ? _alikeSounds : _skipSounds,
            passage.wordEnd[word] - passage.wordStart[word],
          )) {
        // Unless the words before, read again, are what is heard: a long
        // word said again has sounds of a later word in it, here and
        // there.
        if (_stall(
              lp,
              from,
              <int>[0, last],
              first,
              events,
              mistake: false,
              beats: path.score,
            ) !=
            null) {
          return events;
        }
        _miss(events, why: FollowWhy.skipped);
        _dropTo(first + from + _lastFrame(path) + 1);
      }
      return events;
    }
    // The frame of the last sound heard of the word before, in this step.
    var previousFrame = -1;
    while (word < passage.words) {
      if (passage.silent(word)) {
        word += 1;
        continue;
      }
      final start = passage.wordStart[word];
      final end = passage.wordEnd[word];
      if (end - path.lo > path.frame.length) break;
      final begin = word == next ? _sound : start;
      final before = word == next ? _bad : 0;
      var said = 0;
      var bad = before;
      var lastFrame = -1;
      // Sounds that need not be heard and were not: said with the next
      // one that was, or with the word's end.
      var passed = 0;
      int? heard;
      var firstFrame = -1;
      for (var i = begin; i <= end; i++) {
        if (i == end) {
          said += passed;
          break;
        }
        final at = path.frame[i - path.lo];
        if (at < 0) {
          if (!passage.optional[i]) break;
          passed += 1;
          continue;
        }
        said += passed + 1;
        passed = 0;
        heard = i;
        if (firstFrame < 0) firstFrame = at;
        lastFrame = at;
      }
      // How the word's ends are to sound: as a stop has them only where
      // the reader did stop. A word read on from, or on to, has the
      // sounds of reading on, and another short vowel there is a mistake
      // as anywhere.
      final whole = begin + said >= end;
      final joinedBefore =
          whole &&
          !fresh &&
          begin == start &&
          firstFrame >= 0 &&
          !_silent(lp, from, word == next ? -1 : previousFrame, firstFrame);
      // Null while it cannot be told yet: the word's last sound is still
      // held, or the silence after it is short so far.
      // The next word begun; more of this word itself is not it.
      final nextSounds = heard == null
          ? const <int>{}
          : (<int>{
              for (var i = end; i < end + 3 && i < passage.sounds.length; i++)
                passage.sounds[i],
            }..removeAll(<int>[
              for (var i = heard; i < end; i++) passage.sounds[i],
            ]));
      final stopped = whole && lastFrame >= 0 && heard != null
          ? _stoppedAfter(lp, from, lastFrame, last, nextSounds)
          : null;
      final joinedAfter = stopped == false;
      // The letter the word ends with when it is read on and does not
      // have when it is stopped on (the «t» of a ta marbuta, the «n» of a
      // tanwin). For it alone a stop is told by the voice, where the
      // voice is known: read at a measured pace, the model writes nothing
      // for two tenths of a second between two sounds, and a word taken
      // for stopped on there was not asked for it («al-fityahu» passed for
      // «al-fityatu»). The rest of the ending goes by the model's frames
      // as before: what it hears of a last vowel is less sure.
      var endingLetter = false;
      // That letter, and the letter the word has in its place when it is
      // stopped on (the «h» of a ta marbuta).
      int? letterAt;
      var stopLetter = 0;
      for (var i = end - 1; i >= start && passage.optional[i]; i--) {
        final sound = passage.sounds[i];
        if (sound < 1 || sound > 28) continue;
        if (!passage.own[i]) {
          stopLetter = sound;
        } else if (!_throat.contains(sound)) {
          endingLetter = true;
          letterAt ??= i;
        }
      }
      final byVoice = strictEndings && endingLetter && _voice != null;
      final silent = !byVoice
          ? stopped
          : whole && lastFrame >= 0 && heard != null
          ? _stoppedAfter(lp, from, lastFrame, last, nextSounds, byVoice: true)
          : null;
      final letterAsked = byVoice && silent == false;
      trace?.call(
        'word=$word whole=$whole heard=$heard first=$firstFrame '
        'last=$lastFrame of $last stopped=$stopped ending=$endingLetter '
        'byVoice=$byVoice silent=$silent sounds=${<String>[for (var i = start; i < end; i++) '${passage.sounds[i]}${passage.optional[i] ? 'o' : ''}${passage.own[i] ? '' : 'a'}@${i - path.lo < path.frame.length ? path.frame[i - path.lo] : -9}:${i - path.lo < path.best.length && path.best[i - path.lo] > -99 ? path.best[i - path.lo].toStringAsFixed(1) : '-'}']} '
        'tops=${<String>[for (var t = lastFrame < 0 ? last + 1 : lastFrame; t <= last; t++) '${_top(lp, from + t)}${_voiced(from + t) ? 'v' : ''}'].join(' ')}',
      );
      // Final only once it is known, where it matters: the word has an
      // ending that a stop changes. Not for long: other speech after the
      // word is neither a stop nor the next word. (Up to a second for the
      // letter above: a stop is told at once by its silence, and what is
      // waited for is the next sound of a reader who goes on slowly.)
      var waiting = false;
      if (stopped == null && lastFrame > last - 2 * _settle) {
        for (var i = end - 1; i >= start && !waiting; i--) {
          if (!passage.optional[i]) break;
          waiting = passage.own[i];
        }
      }
      // Waited on for that letter alone: but for it, the word is final.
      final letterWait =
          !waiting &&
          byVoice &&
          silent == null &&
          lastFrame > last - _overFrames;
      // Where the sounds begin that a stop on the word leaves unsaid.
      var tail = end;
      while (tail > start && passage.optional[tail - 1]) {
        tail -= 1;
      }
      var tailBad = 0;
      // A letter of the word that is not heard at all: a letter or a
      // syllable left out ("tijarahum" for "tijaratuhum"), which no word
      // may have, however long. A throat letter only with the sound next
      // to it unfit too, or with [strictLetters].
      int? omitted;
      var unfitBefore = false;
      for (var i = begin; i < begin + said; i++) {
        final sound = passage.sounds[i];
        final letter = sound >= 1 && sound <= 28;
        final strict =
            _asReadOn(i, start, end, joinedBefore, joinedAfter) ||
            (letter && _asReadOn(i, start, end, false, letterAsked));
        var unfit = false;
        if (path.frame[i - path.lo] < 0) {
          // Passed over: unsaid, where reading on has it.
          unfit = strict && !_lastVowel(i);
          // A letter the word ends with when it is read on («al-fityatu»),
          // not said, and the reader did not stop: left out, or said as
          // the letter of the stop with the vowel of reading on
          // («al-fityahu»). One such sound was let by as any sound of a
          // word is that the model does not hear.
          if (unfit && strictEndings && letter && !_throat.contains(sound)) {
            omitted ??= i;
          }
        } else if (_unfit(path, i, strict: strict)) {
          unfit = true;
          if (letter &&
              path.best[i - path.lo] < _absentSound &&
              (strictLetters || !_throat.contains(sound))) {
            omitted ??= i;
          }
        }
        if (unfit) {
          bad += 1;
          if (i >= tail) tailBad += 1;
          if (unfitBefore && i > begin) {
            // The letter of the two is not heard at all: a letter heard
            // faintly is the model's doing in a fast or a drawn reading.
            final at = letter ? i : i - 1;
            final sound = passage.sounds[at];
            final frame = path.frame[at - path.lo];
            if (sound >= 1 &&
                sound <= 28 &&
                (frame < 0 || path.best[at - path.lo] < _absentSound)) {
              omitted ??= at;
            }
          }
        }
        unfitBefore = unfit;
      }
      // A letter the text does not have, heard for sure inside the word
      // or right after it ("tijaratuhumuna").
      if (!checkOmitted) omitted = null;
      // Heard for sure after the frames the word was laid on: the word
      // was laid too early, on sounds like its own, and nothing is left
      // out.
      if (omitted != null && lastFrame >= 0) {
        final letter = passage.sounds[omitted];
        for (var t = lastFrame + 1; t <= last; t++) {
          if (_top(lp, from + t) == letter &&
              lp[(from + t) * recitationClasses + letter] >= _sureSound) {
            omitted = null;
            break;
          }
        }
      }
      var extra = checkAdded && whole && lastFrame >= 0 && firstFrame >= 0
          ? _added(
              path,
              lp,
              from,
              begin,
              end,
              firstFrame,
              lastFrame,
              last,
              // What is put on to the end of the word before is heard
              // before this one begins.
              after: fresh || begin != start
                  ? null
                  : word == next
                  ? 0
                  : previousFrame + 1,
            )
          : null;
      // The word said twice has twice its letters, and none put in.
      if (extra != null &&
          _saidAgain(lp, from + firstFrame, lastFrame - firstFrame + 1, word)) {
        extra = null;
      }
      final frameBefore = previousFrame;
      if (lastFrame >= 0) previousFrame = lastFrame;
      // The first word after silence has no word before it to vouch for
      // it: its first sound must be there.
      final allowed =
          fresh && said > 0 && path.best[begin - path.lo] < _goodSound
          ? -1
          : _allowedBad(end - start);
      if (begin + said < end) {
        // On this word now, if what is heard of it fits.
        if ((begin > start || said - (bad - before) >= 2) &&
            bad <= (said >= 5 ? math.min(1, allowed) : 0)) {
          _place(word, events, whole: false);
        }
        break;
      }
      // Another letter or short vowel heard for sure in a sound's place,
      // or more than one sound that does not fit: said as another.
      int? otherAt;
      int? otherHeard;
      for (var i = begin; i < end && otherHeard == null; i++) {
        otherHeard = _saidAsAnother(
          path,
          i,
          lp,
          from,
          strict:
              _asReadOn(i, start, end, joinedBefore, joinedAfter) ||
              (passage.sounds[i] <= 28 &&
                  _asReadOn(i, start, end, false, letterAsked)),
        );
        if (otherHeard != null) otherAt = i;
      }
      // The letter of a stop with a vowel after it: «al-fityahu». A word
      // is stopped on with that letter and silence, or read on with the
      // other and its vowel; a vowel right after the letter of the stop
      // is neither. (The model writes what the text has, the «tu», of a
      // reader who says «hu», and then his «hu» after it: the word had
      // all its sounds, and what came after it was speech before the
      // next word.)
      var stopVowelNew = false;
      if (otherHeard == null &&
          stopVowel &&
          strictEndings &&
          whole &&
          word == next &&
          letterAt != null &&
          stopLetter != 0 &&
          tail > begin &&
          path.frame[tail - 1 - path.lo] >= 0) {
        var stopAt = -1;
        for (var t = path.frame[tail - 1 - path.lo] + 1; t <= last; t++) {
          final top = _top(lp, from + t);
          if (top == 0 ||
              lp[(from + t) * recitationClasses + top] < _sureSound) {
            continue;
          }
          if (top == stopLetter) {
            stopAt = t;
          } else if (stopAt >= 0 && top >= 29 && top <= 34) {
            // (Not after a stop, however short: that is the next word
            // begun, with its first letter not heard.)
            if (t - stopAt < _pauseFrames) {
              // Not while it is new: of a reader who did stop the model
              // writes a vowel after that letter for a moment and takes
              // it back («قُوَّةً», 30:54). The word waits till it is known.
              if (t <= last - 2 * _settle) {
                otherAt = letterAt;
                otherHeard = stopLetter;
              } else {
                stopVowelNew = true;
              }
            }
            break;
          } else {
            stopAt = -1;
          }
        }
      }
      // A qalqalah that is not there at all: the echo a letter of "qutb
      // jad" has when it stands with no vowel. Not at the end of an ayah,
      // where it is there only if the reader stops.
      if (otherHeard == null) {
        final ayahEnds =
            word + 1 >= passage.words ||
            passage.ayahOf[word + 1] != passage.ayahOf[word];
        for (var i = begin; i < end; i++) {
          if (passage.sounds[i] != _qalqalah || passage.optional[i]) continue;
          if (ayahEnds && i + 1 == end) continue;
          final at = path.frame[i - path.lo];
          if (at >= 0 && path.best[i - path.lo] < _absentSound) {
            otherAt = i;
            otherHeard = 0;
            break;
          }
        }
      }
      // A word taken as read but for its last letter: while it waits for
      // that letter, the model hears the frames of the word again, and
      // now and then otherwise. What it was taken with stands; only its
      // ending is still looked at.
      final taken = _taken == (word, _frame);
      if (taken) {
        if (omitted != null && omitted < tail) omitted = null;
        if (otherAt != null && otherAt < tail) {
          otherAt = null;
          otherHeard = null;
        }
        extra = null;
        bad = tailBad;
      }
      final other = otherHeard != null;
      final asAnother =
          other ||
          omitted != null ||
          extra != null ||
          bad > _allowedBad(end - start);
      if (asAnother || (!taken && bad > allowed)) {
        // Sounds that do not fit are no mistake while the word may still
        // be going on: read slowly, the model hears the middle of a word
        // wrongly for a while and puts it right as more of it comes.
        // (Another letter heard for sure is one at once: waiting for it
        // too lets a changed vowel by now and then.)
        if (word == next &&
            lastFrame <= last - _settle &&
            (other || _over(path, lp, from, end, lastFrame, last))) {
          trace?.call(
            'rejected word=$word other=$other bad=$bad '
            'omitted=$omitted extra=$extra',
          );
          // Unless the words before, read again, are what is heard, and
          // fit it better than this word does with its wrong sounds: a
          // word read again has sounds of the next one in it, its vowels
          // if no more.
          if (!fresh &&
              _stall(
                    lp,
                    from,
                    <int>[0, last],
                    first,
                    events,
                    mistake: false,
                    beats: path.score,
                  ) !=
                  null) {
            return events;
          }
          _sound = start;
          _bad = 0;
          // Even as the first word read, when it is this word that was
          // said: a long word that began as written and has at least
          // half of its sounds ("alif lam ra" for "alif lam mim"). What
          // is said before the first word begins otherwise.
          if (asAnother) {
            var began = end - start >= 6 && bad * 2 <= end - start;
            for (var i = start; began && i < start + 3; i++) {
              began = !_unfit(path, i);
            }
            _miss(
              events,
              first: began,
              why: other
                  ? FollowWhy.another
                  : omitted != null
                  ? FollowWhy.omitted
                  : extra != null
                  ? FollowWhy.added
                  : FollowWhy.unknown,
              expected: other
                  ? passage.sounds[otherAt!]
                  : omitted != null
                  ? passage.sounds[omitted]
                  : 0,
              heard: otherHeard ?? extra ?? 0,
            );
          }
          _dropTo(first + from + lastFrame + 1);
        }
        break;
      }
      _place(word, events, whole: true);
      // Taken as read but for its last letter: how it was read is looked
      // at now, as it is heard now, and not again when the letter comes.
      final takenBefore = _taken == (word, _frame);
      if (word == next &&
          lastFrame <= last - _settle &&
          letterWait &&
          !takenBefore) {
        _taken = (word, _frame);
        _notePace(path, begin, end);
        _judge(
          word,
          begin,
          path,
          lp,
          first + from,
          from,
          last,
          firstFrame,
          lastFrame,
          frameBefore,
          events,
        );
      }
      if (word != next ||
          lastFrame > last - _settle ||
          waiting ||
          letterWait ||
          stopVowelNew) {
        // Not final yet; the words after it are looked at all the same.
        word += 1;
        continue;
      }
      // Final: the place moves past it.
      if (!takenBefore) {
        _notePace(path, begin, end);
        _judge(
          word,
          begin,
          path,
          lp,
          first + from,
          from,
          last,
          firstFrame,
          lastFrame,
          frameBefore,
          events,
        );
      }
      next = word + 1;
      _sound = end;
      _heard = heard;
      _heardBefore = end;
      _frame = first + from + lastFrame + 1;
      _bad = 0;
      fresh = false;
      _passSilent();
      word = next;
    }
    if (next >= passage.words) return events;
    // Speech that is none of the text, where the next word should be.
    final stalled = path.endOther;
    if (stalled != null && stalled == next) {
      final other = path.other[next] ?? const <int>[];
      final sounds = _soundsIn(lp, from, other);
      if (sounds >= _backSounds && !fresh) {
        // From ten sounds on it may be a mistake; fewer are enough to be
        // words read again. A word waited on in red is gone back from as
        // any is (the owner, 08.12.2026: a reader who begins the ayah
        // again and sees nothing move takes the check for hung); it is
        // waited on again when the reader comes to it.
        _stall(lp, from, other, first, events, mistake: sounds >= _stallSounds);
      } else if (sounds >= _stallSounds) {
        // Before anything was read: what is said moves nothing.
        _dropTo(first + from + other.last - 4);
      }
    } else if (midWord &&
        _sound == soundBefore &&
        path.frame[_sound - path.lo] < 0 &&
        _soundsIn(lp, from, <int>[for (var t = 0; t < count; t++) t]) >=
            _stallSounds) {
      // The word was begun and something else followed.
      _sound = passage.wordStart[next];
      _bad = 0;
      _miss(events);
      _dropTo(_now - 4);
    }
    return events;
  }

  /// A letter put in: inside the word, more letters heard for sure than
  /// the word can have (which letters they are is not asked: the model
  /// takes one letter for another like it now and then); or a letter
  /// heard for sure right after the word before, ahead of this one, that
  /// is neither a sound of the two words before said again nor this
  /// word's. That letter, or null.
  int? _added(
    _Path path,
    Float32List lp,
    int from,
    int begin,
    int end,
    int firstFrame,
    int lastFrame,
    int last, {
    int? after,
  }) {
    // A nun and a mim, hidden or not, are one sound to this: which of them
    // is heard is the rules' doing.
    int family(int sound) =>
        sound == 24 || sound == _nun || sound == _ikhfa || sound == _iqlab
        ? _nun
        : sound;
    bool sure(int t, int top) =>
        lp[(from + t) * recitationClasses + top] >= _sureSound;

    // Inside the word: letters heard, one after another; the same letter
    // again with no vowel between is that letter held or doubled.
    var room = 0;
    for (var i = begin; i < end; i++) {
      final sound = passage.sounds[i];
      if ((sound >= 1 && sound <= 28) || sound == _ikhfa || sound == _iqlab) {
        // A doubled letter is written twice by the model, and the second
        // of the two now and then as a letter like it.
        room += passage.doubled[i] ? 2 : 1;
      }
    }
    var letters = 0;
    // The last letter of the word before, still sounding as this one
    // begins (a nun hidden for four counts), is not a letter of this one.
    var lastLetter = 0;
    for (var i = begin - 1; i >= 0 && i >= begin - 3; i--) {
      final sound = passage.sounds[i];
      if (sound <= 28 || sound == _ikhfa || sound == _iqlab) {
        lastLetter = family(sound);
        break;
      }
    }
    int? beyond;
    var previous = 0;
    for (var t = firstFrame; t <= lastFrame; t++) {
      final top = _top(lp, from + t);
      if (top == previous) continue;
      previous = top;
      if (top == 0 || !sure(t, top)) continue;
      if (top >= 29 && top <= 34) {
        lastLetter = 0; // a vowel: the next letter is another one
        continue;
      }
      final letter = top <= 28 || top == _ikhfa || top == _iqlab;
      if (!letter || family(top) == lastLetter) continue;
      lastLetter = family(top);
      letters += 1;
      if (letters > room) beyond ??= top;
    }
    if (beyond != null) return beyond;

    // Before the word, right after the one before it.
    if (after == null || after >= firstFrame) return null;
    final known = <int>{
      for (var i = begin > 0 ? begin - 1 : begin; i < end; i++)
        family(passage.sounds[i]),
    };
    var back = passage.wordOf[begin];
    for (var words = 0; back > 0 && words < 2; words++) {
      back -= 1;
      for (var i = passage.wordStart[back]; i < passage.wordEnd[back]; i++) {
        known.add(family(passage.sounds[i]));
      }
    }
    // Not the last sounds of the word before themselves, which are still
    // on these frames (and may be written as a letter like them).
    var start = after;
    for (var i = begin - 1; i >= path.lo && i >= begin - 3; i--) {
      final at = path.frame[i - path.lo];
      if (at >= 0 && at + 3 > start) start = at + 3;
    }
    previous = 0;
    for (var t = start; t < firstFrame && t <= after + _suffixFrames; t++) {
      final top = _top(lp, from + t);
      if (top == previous) continue;
      previous = top;
      if (top < 1 || top > 28 || !sure(t, top)) continue;
      if (!known.contains(family(top))) return top;
    }
    return null;
  }

  /// The word whose sounds end at [end] of the passage, the last of them
  /// on frame [lastFrame], is over: the reader went silent after it, the
  /// next word has begun, or a second has gone by.
  bool _over(
    _Path path,
    Float32List lp,
    int from,
    int end,
    int lastFrame,
    int last,
  ) {
    if (lastFrame <= last - _overFrames) return true;
    var silent = 0;
    for (var t = lastFrame + 1; t <= last; t++) {
      // What the microphone's silence is written as (hushSilence).
      final row = (from + t) * recitationClasses;
      silent = lp[row] == 0 && lp[row + 1] == -20 ? silent + 1 : 0;
      if (silent >= _settle) return true;
    }
    var begun = 0;
    for (var i = end; i - path.lo < path.frame.length && i < end + 6; i++) {
      if (path.frame[i - path.lo] > lastFrame &&
          path.best[i - path.lo] >= _goodSound) {
        begun += 1;
      }
    }
    return begun >= 2;
  }

  /// The sound at [i] of the passage was not heard where the path has it.
  /// A short vowel before its long one is let off when the long one is
  /// there: the model often writes the two as the long vowel alone.
  bool _unfit(_Path path, int i, {bool strict = false}) {
    if (path.best[i - path.lo] >= _goodSound) return false;
    // Nor is a sound that is said only with a stop, or only without one,
    // unless the reader did not stop ([strict]).
    if (passage.optional[i] && !strict) return false;
    // A word's last short vowel is not said when the reader stops on it.
    if (_lastVowel(i)) return false;
    const long = <int, int>{32: 29, 34: 30, 33: 31}; // َ ا, ِ ۦ, ُ ۥ
    final after = long[passage.sounds[i]];
    return after == null ||
        i + 1 >= passage.sounds.length ||
        passage.sounds[i + 1] != after ||
        i + 1 - path.lo >= path.best.length ||
        path.best[i + 1 - path.lo] < _goodSound;
  }

  /// The sound at [i] is the last short vowel its word has when read on.
  bool _lastVowel(int i) {
    final sound = passage.sounds[i];
    if (sound < 32 || sound > 34) return false;
    final end = passage.wordEnd[passage.wordOf[i]];
    for (var k = i + 1; k < end; k++) {
      if (passage.own[k]) return false;
    }
    return true;
  }

  /// The sound at [i] of the word from [start] to [end] is one that
  /// reading on has and a stop does not, at an end of the word the reader
  /// did not stop at: it is asked for as any sound is.
  bool _asReadOn(
    int i,
    int start,
    int end,
    bool joinedBefore,
    bool joinedAfter,
  ) {
    if (!passage.optional[i] || !passage.own[i]) return false;
    if (joinedAfter) {
      var trailing = true;
      for (var k = i + 1; k < end && trailing; k++) {
        trailing = passage.optional[k];
      }
      if (trailing) return true;
    }
    if (joinedBefore) {
      var leading = true;
      for (var k = start; k < i && leading; k++) {
        leading = passage.optional[k];
      }
      if (leading) return true;
    }
    return false;
  }

  /// Whether the reader was silent for a moment between the frames [after]
  /// and [before] of the path: a stop.
  bool _silent(Float32List lp, int from, int after, int before) {
    var run = 0;
    for (var t = after + 1; t < before; t++) {
      run = _top(lp, from + t) == 0 ? run + 1 : 0;
      if (run >= _pauseFrames) return true;
    }
    return false;
  }

  /// The reader's voice sounds on the frame [t] of this step's frames,
  /// though the model writes nothing on it: a vowel held, a letter drawn
  /// out. False where it does not, and where it is not known.
  bool _voiced(int t) {
    final voiced = _voice;
    return voiced != null && t < voiced.length && voiced[t] != 0;
  }

  /// Whether the reader stopped after a word whose last sound heard was
  /// first on frame [after]: silence for a moment. False when one of
  /// [next], the sounds the next word begins with, comes before any such
  /// silence; null when neither has come by the frame [last]. Silence is
  /// frames the model writes nothing on; with [byVoice], only those the
  /// voice does not sound on either, or more of them ([_blankFrames]).
  bool? _stoppedAfter(
    Float32List lp,
    int from,
    int after,
    int last,
    Set<int> next, {
    bool byVoice = false,
  }) {
    var run = 0;
    var quiet = 0;
    for (var t = after + 1; t <= last; t++) {
      final top = _top(lp, from + t);
      if (top == 0) {
        run += 1;
        quiet = byVoice && _voiced(from + t) ? 0 : quiet + 1;
        if (quiet >= _pauseFrames || run >= _blankFrames) return true;
      } else if (next.contains(top)) {
        return false;
      } else {
        run = 0;
        quiet = 0;
      }
    }
    return null;
  }

  /// What the model hears most on a frame; 0 is nothing.
  int _top(Float32List lp, int frame) {
    final row = frame * recitationClasses;
    var top = 0;
    for (var c = 1; c < recitationClasses; c++) {
      if (lp[row + c] > lp[row + top]) top = c;
    }
    return top;
  }

  /// The place the word before ended with was held until this word began,
  /// on [firstFrame] of the frames from [first].
  void _closeOpen(int first, int firstFrame, List<FollowEvent> events) {
    if (_open case (final place, final began, final since)?) {
      _open = null;
      if (firstFrame >= 0 && first + firstFrame > began) {
        events.add(
          FollowHeld(
            place,
            began,
            first + firstFrame,
            sinceFrame: since,
            pace: pace,
          ),
        );
      }
    }
  }

  /// What may be said of how a word just taken as read was read: where
  /// its ghunnah or madd was held, a sound that was not the text's.
  /// [frameBefore]: the frame of the last sound heard of the word before,
  /// -1 when this step's frames begin after it.
  void _judge(
    int word,
    int begin,
    _Path path,
    Float32List lp,
    int first,
    int from,
    int last,
    int firstFrame,
    int lastFrame,
    int frameBefore,
    List<FollowEvent> events,
  ) {
    final end = passage.wordEnd[word];
    _closeOpen(first, firstFrame, events);
    for (final unit in passage.unitsOf[word] ?? const <TajweedPlace>[]) {
      // From where its sound begins (the frames before this step's path
      // are those of the word before) to the next sound.
      var start = 0;
      if (unit.first >= path.lo && path.frame[unit.first - path.lo] >= 0) {
        start = path.frame[unit.first - path.lo];
      }
      final stop = unit.last + 1 < end
          ? path.frame[unit.last + 1 - path.lo]
          : math.min(last, lastFrame + _settle);
      // A nun or a mim merged into the word's first letter is held only
      // when the reading goes on into the word: after a stop the word is
      // begun with the letter said once ("tibaqa", then "ma"), and that
      // is no ghunnah left out.
      if (stopFreesMerged &&
          unit.kind <= 1 &&
          unit.first == passage.wordStart[word] &&
          (fresh || _silent(lp, from, frameBefore, stop))) {
        continue;
      }
      // The short vowel before a doubled letter or a long vowel, where it
      // was heard.
      int? since;
      if (unit.kind == 3 || unit.kind == 4) {
        final before = unit.first - 1;
        final vowel = before >= path.lo && before >= passage.wordStart[word]
            ? passage.sounds[before]
            : 0;
        since =
            vowel >= 32 &&
                vowel <= 34 &&
                (unit.kind == 3 || _heldAs[vowel] == unit.sound) &&
                path.frame[before - path.lo] >= 0 &&
                path.frame[before - path.lo] <= start
            ? first + path.frame[before - path.lo]
            : -1;
      }
      // A letter doubled or a long vowel that the word ends with: not yet.
      if (since != null && unit.last + 1 == end) {
        if (unit.first >= path.lo && path.frame[unit.first - path.lo] >= 0) {
          _open = (unit, first + start, since);
        }
        continue;
      }
      if (stop > start) {
        events.add(
          FollowHeld(
            unit,
            first + start,
            first + stop,
            sinceFrame: since,
            pace: pace,
          ),
        );
      }
    }
  }

  /// The sound at [i] was said as another: where the path has it the
  /// model is sure of a different letter or short vowel, one that is not
  /// a neighbour of it in the word (a neighbour there means only that
  /// the sound was not heard). That sound, or null.
  int? _saidAsAnother(
    _Path path,
    int i,
    Float32List lp,
    int from, {
    bool strict = false,
  }) {
    final expected = passage.sounds[i];
    final letter = expected >= 1 && expected <= 28;
    final vowel = expected >= 32 && expected <= 34;
    // The nun that is hidden (ikhfa) or turned into a mim (iqlab).
    final hidden = expected == _ikhfa || expected == _iqlab;
    // A letter must not be heard at all where it is written (the model
    // half-hears a right one often enough), nor the hidden nun; of a
    // short vowel no more than a trace.
    if (!(letter || vowel || hidden) ||
        (passage.optional[i] && !strict) ||
        path.best[i - path.lo] >= (vowel ? _tracedVowel : _absentSound)) {
      return null;
    }
    final at = path.frame[i - path.lo];
    // Passed over (a sound that need not be heard, asked for because the
    // word was read on): there is no frame of it to look at. (The frame
    // before the path's first was looked at, and before the very first
    // frame there is none: the follower stopped with a range error.)
    if (at < 0) return null;
    final row = (from + at) * recitationClasses;
    var top = 1;
    for (var c = 2; c < recitationClasses; c++) {
      if (lp[row + c] > lp[row + top]) top = c;
    }
    // A letter for a letter, a short vowel for a short vowel; for the
    // hidden nun a plain one, said clearly where it is to be hidden.
    final same = hidden
        ? top == _nun
        : letter
        ? top <= 28
        : top >= 32 && top <= 34;
    if (!same || top == expected || lp[row + top] < _sureSound) return null;
    // A nun read as a mim or a mim as a nun is the rules' doing.
    if ((expected == 24 && top == 23) || (expected == 23 && top == 24)) {
      return null;
    }
    for (var k = i - 2; k <= i + 2; k++) {
      if (k == i || k < path.lo || k - path.lo >= path.frame.length) continue;
      final frame = path.frame[k - path.lo];
      if (passage.sounds[k] == top && frame >= 0 && (frame - at).abs() <= 2) {
        return null;
      }
    }
    return top;
  }

  int _lastFrame(_Path path) {
    var last = 0;
    for (final frame in path.frame) {
      if (frame > last) last = frame;
    }
    return last;
  }

  void _dropTo(int frame) {
    if (frame > _frame) _frame = frame;
  }

  /// [word] is the place. One waited for in red is read only when
  /// all of it has been heard ([whole]): its first sounds may be those of
  /// another word.
  void _place(int word, List<FollowEvent> events, {required bool whole}) {
    if (word == next && whole) wrong = false;
    if (wrong || _shown == word) return;
    _shown = word;
    events.add(FollowPlace(word));
  }

  void _miss(
    List<FollowEvent> events, {
    bool first = false,
    FollowWhy why = FollowWhy.unknown,
    int expected = 0,
    int heard = 0,
  }) {
    if (wrong || (fresh && !first)) return;
    wrong = true;
    _open = null;
    _shown = null;
    events.add(FollowMiss(next, why: why, expected: expected, heard: heard));
  }

  /// Sounds the model hears in these frames, whatever they are.
  int _soundsIn(Float32List lp, int from, List<int> frames) {
    var sounds = 0;
    var previous = 0;
    for (final t in frames) {
      final row = (from + t) * recitationClasses;
      var top = 0;
      for (var c = 1; c < recitationClasses; c++) {
        if (lp[row + c] > lp[row + top]) top = c;
      }
      if (top != 0 && top != previous && lp[row + top] > -.7) sounds += 1;
      previous = top;
    }
    return sounds;
  }

  /// The [count] frames from [from] are [word] begun more than once, the
  /// last time read whole, and nothing else: a reader who says a word
  /// again, or stumbles on it and begins it again.
  bool _saidAgain(Float32List lp, int from, int count, int word) {
    final start = passage.wordStart[word];
    final end = passage.wordEnd[word];
    final all = _align(
      lp,
      from,
      count,
      start,
      prior: false,
      boundary: true,
      skip: false,
      again: true,
      until: word + 1,
    );
    final since = all.again;
    if (since == null || all.other.isNotEmpty) return false;
    final path = _align(
      lp,
      from + since,
      count - since,
      start,
      prior: false,
      boundary: true,
      skip: false,
      until: word + 1,
    );
    for (var i = start; i < end; i++) {
      if (path.frame[i - path.lo] < 0
          ? !passage.optional[i]
          : _unfit(path, i)) {
        return false;
      }
    }
    return true;
  }

  /// The words [from]..[to] stand again, the same, within [_backWords]
  /// words after [next].
  bool _standsAhead(int from, int to) {
    final length = to - from + 1;
    for (var at = next + 1; at <= next + _backWords; at++) {
      if (at + length > passage.words) break;
      var same = true;
      for (var k = 0; k < length && same; k++) {
        same = _sameSounds(from + k, at + k);
      }
      if (same) return true;
    }
    return false;
  }

  /// The words [a] and [b] have the same sounds that are always said.
  bool _sameSounds(int a, int b) {
    if (b >= passage.words) return false;
    List<int> sounds(int word) => <int>[
      for (var i = passage.wordStart[word]; i < passage.wordEnd[word]; i++)
        if (!passage.optional[i]) passage.sounds[i],
    ];
    final first = sounds(a);
    final second = sounds(b);
    if (first.length != second.length || first.isEmpty) return false;
    for (var i = 0; i < first.length; i++) {
      if (first[i] != second[i]) return false;
    }
    return true;
  }

  /// Other speech where the next word should be: words read before, said
  /// again (no mistake), or a mistake. A reader who stops begins again a
  /// few words back, and may do so more than once: what he read last tells
  /// where he is. Six sounds of words read again in a row take the place
  /// back to after them; fewer do so only when they end with the last
  /// word read, as a short word («مِن», «وَ») stands in many places. He may
  /// go back as far as [_backWords] words: to the start of most ayahs,
  /// and not so far that the same words are met again and again.
  /// Whether the place went back; null when the words before fit what is
  /// heard no better than [beats], and nothing was done.
  bool? _stall(
    Float32List lp,
    int from,
    List<int> other,
    int first,
    List<FollowEvent> events, {
    required bool mistake,
    double? beats,
  }) {
    var back = next;
    var words = 0;
    while (back > 0 && words < _backWords) {
      back -= 1;
      if (!passage.silent(back)) words += 1;
    }
    final begin = other.first;
    final count = other.last - begin + 1;
    final drop = first + from + other.last - 4;
    if (passage.wordStart[back] >= passage.wordStart[next]) {
      if (beats != null) return null;
      if (mistake) {
        _miss(events);
        _dropTo(drop);
      }
      return false;
    }
    // All of it, with every time the reader began again; then what he
    // read since the last time, by itself.
    final all = _align(
      lp,
      from + begin,
      count,
      passage.wordStart[back],
      prior: false,
      boundary: true,
      skip: false,
      anyStart: true,
      again: true,
      until: next,
    );
    if (beats != null && all.score <= beats) return null;
    final since = all.again ?? 0;
    final path = since == 0
        ? all
        : _align(
            lp,
            from + begin + since,
            count - since,
            passage.wordStart[back],
            prior: false,
            boundary: true,
            skip: false,
            anyStart: true,
            until: next,
          );
    // The last word read before the place.
    var before = next - 1;
    while (before > back && passage.silent(before)) {
      before -= 1;
    }
    int? firstRead;
    int? lastRead;
    // Sounds of the words read again.
    var sounds = 0;
    // A word begun and not yet read whole: the first after the words
    // read again, or the only one.
    int? going;
    for (var word = back; word < next; word++) {
      if (passage.silent(word)) continue;
      final start = passage.wordStart[word];
      final end = passage.wordEnd[word];
      var bad = 0;
      var done = true;
      var said = 0;
      for (var i = start; i < end; i++) {
        if (path.frame[i - path.lo] < 0) {
          if (passage.optional[i]) continue;
          done = false;
          break;
        }
        said += 1;
        if (_unfit(path, i)) bad += 1;
      }
      // A short word has no sound to spare.
      final read =
          done &&
          bad <=
              math.max(0, _allowedBad(end - start) - (end - start < 4 ? 1 : 0));
      if (read) {
        firstRead ??= word;
        lastRead = word;
        sounds += said;
        going = null;
        continue;
      }
      if (said >= 2 && bad == 0) going = word;
      if (firstRead != null) break;
    }
    // Six sounds of words read again, in a row: «وَمَا» alone is in too
    // many places. One word by itself only when a word left out or said
    // as another does not fit nearly as well ([beats]): of two places
    // that have the same word, the one ahead is then as likely as the one
    // behind.
    final sure =
        firstRead != null &&
        sounds >= _backSounds &&
        (lastRead! > firstRead ||
            beats == null ||
            all.score > beats + _clearlyBetter);
    // A word in red said again is that word tried again, and the word
    // after it is the reader going on, though the same words stand earlier
    // too («ٱلرَّحْمَٰنِ ٱلرَّحِيمِ» of the third ayah of al-Fatiha and of the
    // first): no going back begins with a word like them.
    if (wrong &&
        firstRead != null &&
        (_sameSounds(firstRead, next) ||
            _sameSounds(firstRead, next + 1) ||
            _sameSounds(firstRead, next + 2))) {
      return beats != null ? null : false;
    }
    // And from a word in red it takes two words read again, or one long
    // word ([_longWordBack] sounds) that fits what is heard clearly better
    // than the word in red does (of a fast reader going on, the model now
    // and then takes «ٱللَّهِ» for that, al-Fatiha read half as fast again): a
    // reader who goes on reading, past the word, says a word now and then
    // that stands before it too (al-Baqarah 2:3 into 2:4, a fit no better
    // than the word's), and the place would go back to that one. One who
    // reads a few words back from it («فَقَالُوا۟ رَبَّنَآ» before «لَّدُنكَ»,
    // 18:10) says each of them clearly; and the second of them the model
    // may take for a later word like it («مِن», 18:10 has it twice), so
    // waiting for two would keep him waiting (the owner, 08.12.2026: the
    // place stood half a minute while he read).
    if (wrong &&
        firstRead != null &&
        lastRead == firstRead &&
        (beats == null ||
            all.score <= beats + _clearlyBetter ||
            sounds < _longWordBack)) {
      return beats != null ? null : false;
    }
    // Nor when the words read again stand after the word in red too, not
    // far on: a reader who went on past it may be reading those («ٱلرَّحْمَٰنِ
    // ٱلرَّحِيمِ» of al-Fatiha 1:3, which 1:1 has before its second ayah).
    if (wrong && firstRead != null && _standsAhead(firstRead, lastRead!)) {
      return beats != null ? null : false;
    }
    if (firstRead != null && (sure || lastRead == before)) {
      // On from after the words read again: the frames after them are the
      // next word's.
      var frame = 0;
      for (
        var i = passage.wordStart[lastRead!];
        i < passage.wordEnd[lastRead];
        i++
      ) {
        frame = math.max(frame, path.frame[i - path.lo]);
      }
      next = lastRead + 1;
      _sound = passage.wordEnd[lastRead];
      _heard = null;
      _open = null;
      _bad = 0;
      _passSilent();
      _frame = first + from + begin + since + frame + 1;
      // The word that was waited on in red is the next word again when
      // the reader comes to it, and a mistake again if it is read so.
      if (wrong) {
        wrong = false;
        _shown = null;
      }
      if (sure || _shown != lastRead) {
        _shown = lastRead;
        events.add(FollowPlace(lastRead));
      }
      return true;
    }
    if (beats != null) {
      // Not yet words read again, and may be: the last word begun again,
      // or a word from before with the next one begun after it.
      return (firstRead == null ? going == before : going != null)
          ? false
          : null;
    }
    // Speech that is none of the words before, as far as it goes.
    final strange = _soundsIn(lp, from + begin, <int>[
      for (final frames in all.other.values) ...frames,
    ]);
    if (mistake && strange >= _backSounds) {
      _miss(events);
      _dropTo(drop);
    }
    return false;
  }

  /// The best path of [count] frames from [from] over the text from sound
  /// [lo]; it may end anywhere. Before each word there may be speech that
  /// is not the text; with [skip], words may be left out; with [anyStart]
  /// the path begins with any word; with [again], the reader may break off
  /// anywhere and begin again from the word he is in or one before it.
  _Path _align(
    Float32List lp,
    int from,
    int count,
    int lo, {
    required bool prior,
    required bool boundary,
    required bool skip,
    bool anyStart = false,
    bool again = false,
    int? until,
  }) {
    final sounds = passage.sounds;
    var hi = math.min(sounds.length, lo + _ahead);
    if (until != null) {
      hi = until < passage.words ? passage.wordStart[until] : sounds.length;
    } else if (hi < sounds.length) {
      hi = passage.wordEnd[passage.wordOf[hi - 1]];
    }
    final length = hi - lo;
    // Words that begin in the slice.
    final starts = <int>[]; // word → its first sound, within the slice
    final wordIds = <int>[];
    for (
      var word = passage.wordOf[lo];
      word < passage.words && passage.wordStart[word] < hi;
      word++
    ) {
      // (After a sound said before, that sound's word has begun; so has
      // the word the path is to go on in the middle of.)
      if (passage.wordStart[word] < (prior ? lo + 1 : lo)) continue;
      if (!boundary && passage.wordStart[word] == lo) continue;
      if (passage.silent(word)) continue;
      starts.add(passage.wordStart[word] - lo);
      wordIds.add(word);
    }
    final lattice = 2 * length + 1;
    final states = lattice + starts.length;
    var score = Float64List(states)..fillRange(0, states, _never);
    var nextScore = Float64List(states);
    final back = Int16List(count * states);
    if (prior) {
      score[1] = 0;
      score[2] = 0;
    }
    if (anyStart) {
      for (var j = 0; j < starts.length; j++) {
        score[lattice + j] = (starts.length - 1 - j) * _furtherBack;
      }
    } else if (boundary && starts.isNotEmpty) {
      score[lattice] = 0;
    }
    final entry = Int32List(length)..fillRange(0, length, -1);
    // The word each sound is in, among [starts]; -1 before the first.
    final wordAt = Int32List(length)..fillRange(0, length, -1);
    for (var j = 0; j < starts.length; j++) {
      entry[starts[j]] = j;
      final end = j + 1 < starts.length ? starts[j + 1] : length;
      for (var i = starts[j]; i < end; i++) {
        wordAt[i] = j;
      }
    }
    final optional = passage.optional;
    // Per sound: the best state of the sounds after it, to begin again from.
    final later = Int32List(again ? length + 1 : 0);
    for (var t = 0; t < count; t++) {
      final row = (from + t) * recitationClasses;
      if (again) {
        later[length] = 0;
        var state = -1;
        for (var i = length - 1; i >= 0; i--) {
          later[i] = state;
          for (final s in <int>[2 * i + 1, 2 * i + 2]) {
            if (state < 0 || score[s] > score[state]) state = s;
          }
        }
      }
      // A frame on which the model hears a sound, however unsure of it,
      // is no silence: passing over it costs what a wrong sound does.
      // What the model writes on the frame; 0 is nothing.
      var top = 0;
      for (var c = 1; c < recitationClasses; c++) {
        if (lp[row + c] > lp[row + top]) top = c;
      }
      final heard = top != 0;
      final blank = heard ? _floor : math.max(lp[row], _floor);
      final at = t * states;
      nextScore[0] = score[0] + blank;
      back[at] = 0;
      for (var i = 0; i < length; i++) {
        final symbol = 2 * i + 1;
        final after = symbol + 1;
        // The sound: held, begun after silence, after the sound before
        // it, or said again (one more count).
        var best = score[symbol];
        var source = symbol;
        if (score[symbol - 1] > best) {
          best = score[symbol - 1];
          source = symbol - 1;
        }
        if (i > 0 &&
            sounds[lo + i] != sounds[lo + i - 1] &&
            score[symbol - 2] > best) {
          best = score[symbol - 2];
          source = symbol - 2;
        }
        if (score[after] > best) {
          best = score[after];
          source = after;
        }
        final j = entry[i];
        if (j >= 0) {
          if (score[lattice + j] > best) {
            best = score[lattice + j];
            source = lattice + j;
          }
          if (skip) {
            for (var k = j - 1; k >= 0 && j - k <= _maxSkip; k--) {
              final jump = score[lattice + k] + _skipPrice;
              if (jump > best) {
                best = jump;
                source = lattice + k;
              }
            }
          }
          if (again && later[i] >= 0) {
            final begun =
                score[later[i]] +
                _againPrice +
                (starts.length - 1 - j) * _furtherBack;
            if (begun > best) {
              best = begun;
              source = later[i];
            }
          }
        }
        // Past sounds that need not be heard, for nothing: from the sound
        // before them, or from before the word they begin.
        var price = 0.0;
        for (var k = i - 1; k >= 0 && i - k <= _maxLoose; k--) {
          if (!optional[lo + k]) break;
          if (passage.own[lo + k]) price += _unsaidPrice;
          final first = entry[k];
          if (first >= 0 && score[lattice + first] + price > best) {
            best = score[lattice + first] + price;
            source = lattice + first;
          }
          if (k == 0) break;
          final before = 2 * (k - 1) + 1;
          if (sounds[lo + i] != sounds[lo + k - 1] &&
              score[before] + price > best) {
            best = score[before] + price;
            source = before;
          }
          if (score[before + 1] + price > best) {
            best = score[before + 1] + price;
            source = before + 1;
          }
        }
        // A short vowel held is written by the model as its long one
        // ("bi-i-him" read slowly): more of the same sound, not speech
        // that the text does not have.
        // Not where the text has that long vowel after it: there it is
        // the long vowel's own sound, whose length is looked at.
        var said = lp[row + sounds[lo + i]];
        final held = _heldAs[sounds[lo + i]];
        // And only on a frame where the long vowel is what the model
        // writes: a guess at one, on a nasal that is held, is not it.
        // Nor a sound that need not be said at all (the vowel a word is
        // begun with after a stop): it would take the long vowels of the
        // word before for its own.
        if (held != null &&
            top == held &&
            !optional[lo + i] &&
            (lo + i + 1 >= sounds.length || sounds[lo + i + 1] != held)) {
          said = lp[row + held];
        }
        nextScore[symbol] = best + math.max(said, _floor);
        back[at + symbol] = source;
        if (score[after] >= score[symbol]) {
          nextScore[after] = score[after] + blank;
          back[at + after] = after;
        } else {
          nextScore[after] = score[symbol] + blank;
          back[at + after] = symbol;
        }
      }
      final other = heard ? _otherSound : math.max(lp[row], _otherSound);
      for (var j = 0; j < starts.length; j++) {
        final state = lattice + j;
        var best = score[state];
        var source = state;
        // After the word before it, whose last sounds need not all be
        // heard.
        var price = 0.0;
        for (var e = starts[j] - 1; e >= 0 && starts[j] - e <= _maxLoose; e--) {
          final end = 2 * e + 1;
          if (score[end] + price > best) {
            best = score[end] + price;
            source = end;
          }
          if (score[end + 1] + price > best) {
            best = score[end + 1] + price;
            source = end + 1;
          }
          if (!optional[lo + e]) break;
          if (passage.own[lo + e]) price += _unsaidPrice;
        }
        nextScore[state] = best + other;
        back[at + state] = source;
      }
      final swap = score;
      score = nextScore;
      nextScore = swap;
    }
    var state = 0;
    for (var s = 1; s < states; s++) {
      if (score[s] > score[state]) state = s;
    }
    final frame = Int32List(length)..fillRange(0, length, -1);
    final best = Float64List(length)..fillRange(0, length, _never);
    final other = <int, List<int>>{};
    final skips = <(int, int, int)>[];
    final endOther = state >= lattice ? wordIds[state - lattice] : null;
    final fit = score[state];
    int? began;
    for (var t = count - 1; t >= 0; t--) {
      if (state >= lattice) {
        (other[wordIds[state - lattice]] ??= <int>[]).add(t);
      } else if (state.isOdd) {
        final i = state ~/ 2;
        frame[i] = t;
        final value = lp[(from + t) * recitationClasses + sounds[lo + i]];
        if (value > best[i]) best[i] = value;
      }
      final source = back[t * states + state];
      // Only beginning again goes from a later sound to a word's first.
      if (state < lattice && source < lattice && source > state + 1) {
        began ??= t;
      }
      if (source >= lattice && state < lattice) {
        final to = wordAt[state ~/ 2];
        if (to != source - lattice) {
          skips.add((wordIds[source - lattice], wordIds[to], t));
        }
      }
      state = source;
    }
    for (final frames in other.values) {
      frames.sort();
    }
    return _Path(
      lo,
      frame,
      best,
      other,
      skips.reversed.toList(),
      endOther,
      began,
      fit,
    );
  }
}
