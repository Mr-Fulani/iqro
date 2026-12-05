final _notLetters = RegExp('[^ء-ي]');

/// [text] as bare letters, so the Mushaf's spelling and a recogniser's meet:
/// no vowel or pause marks, one alif, no hamza seats, ta marbuta as ha. An
/// alif the Mushaf writes small (ٰ) is read, and a recogniser writes it in
/// full: «سَمَٰوَٰتٍ» is «سماوات». Over alif maqsura it is the alif already
/// there; over a waw that has no vowel it is read in the waw's place, as in
/// «ٱلصَّلَوٰةَ».
String normalizeArabic(String text) => text
    .replaceAll('ىٰ', 'ى')
    .replaceAll('وٰ', 'ا')
    .replaceAll('ٰ', 'ا')
    .replaceAll(RegExp('[آأإٱ]'), 'ا')
    .replaceAll('ؤ', 'و')
    .replaceAll(RegExp('[ئى]'), 'ي')
    .replaceAll('ة', 'ه')
    .replaceAll(RegExp('[ءـ]'), '')
    .replaceAll(_notLetters, '');

/// Whether a heard word may be the written one: the Mushaf drops alifs a
/// recogniser writes, and a recogniser mishears a letter.
bool similarArabic(String heard, String written) {
  if (heard == written) return true;
  final longest = heard.length > written.length ? heard.length : written.length;
  final allowed = longest <= 2
      ? 0
      : longest <= 6
      ? 1
      : 2;
  if (allowed == 0 || (heard.length - written.length).abs() > allowed) {
    return false;
  }
  return _distance(heard, written) <= allowed;
}

int _distance(String a, String b) {
  var previous = List<int>.generate(b.length + 1, (index) => index);
  for (var i = 0; i < a.length; i++) {
    final current = <int>[i + 1];
    for (var j = 0; j < b.length; j++) {
      final cost = a.codeUnitAt(i) == b.codeUnitAt(j) ? 0 : 1;
      current.add(
        [
          previous[j] + cost,
          previous[j + 1] + 1,
          current[j] + 1,
        ].reduce((x, y) => x < y ? x : y),
      );
    }
    previous = current;
  }
  return previous.last;
}

/// The letters some surahs open with (الٓمٓ, الٓر, كٓهيعٓصٓ…), as their
/// bare letters: each is read by its name, «alif lam ra».
const _openingLetters = <String>{
  'الم', 'المص', 'الر', 'المر', 'كهيعص', 'طه', 'طسم', 'طس', 'يس', 'ص', //
  'حم', 'عسق', 'ق', 'ن',
};

/// The names a letter is read by, as bare letters: a recogniser writes
/// «راء» or «را», and so on.
const _letterNames = <String, String>{
  'ا': 'الف', 'ل': 'لام', 'م': 'ميم', 'ص': 'صاد', 'ر': 'را', 'ك': 'كاف', //
  'ه': 'ها', 'ي': 'يا', 'ع': 'عين', 'ط': 'طا', 'س': 'سين', 'ح': 'حا',
  'ق': 'قاف', 'ن': 'نون',
};

/// A vowel, a tanwin, a shadda or a sukun: the opening letters have none.
final _vowelled = RegExp('[\u064B-\u0652\u0670]');

/// The names [word] is read by, letter by letter, when it is the letters a
/// surah opens with; else null. «أَلَمْ» has the letters of «الٓمٓ» but its
/// vowels too: it is a word.
List<String>? openingLetterNames(String word) {
  final letters = normalizeArabic(word);
  if (!_openingLetters.contains(letters) || _vowelled.hasMatch(word)) {
    return null;
  }
  return [for (final letter in letters.split('')) _letterNames[letter]!];
}

/// What a transcript did to the place: the index of the last word read
/// rightly, when the place moved on to it, and how many words heard since
/// are not the one expected.
typedef RecitationHearing = ({int? reached, int misses});

/// Checks a recitation against [words], word by word, for a reader who
/// tests himself: the place moves on only to the word expected next. A word
/// left out or said as another is not stepped over: the place waits at it,
/// and [RecitationHearing.misses] counts the words heard instead. A reader
/// may say the last word again, any number of times, or go back and read
/// from two words in a row that came before: the place goes back with him,
/// to the nearest such two. One word from before, with no more heard yet,
/// is neither: the next word tells. To start elsewhere he is put there with
/// [moveTo].
///
/// With [lossy] (Apple's recognition, iPhone): Apple leaves out a word now
/// and then, or writes another in its place, though it was read, and
/// writes the letters a surah opens with (الٓر) as it likes. One word not
/// heard, or heard as another, is stepped over when the reader's next words
/// are the ones after it; the opening letters are taken by their names, and
/// what is written in their place is no mistake while reading goes on.
/// Google's recognition on Android keeps the words: it is checked as before.
///
/// A recogniser reports a phrase as it grows and may rewrite its last
/// words, so each transcript is read again from where its phrase began.
class RecitationMatcher {
  RecitationMatcher(List<String> words, {this.lossy = false}) {
    for (final (index, word) in words.indexed) {
      final letters = normalizeArabic(word);
      // A sign that stands alone is not read aloud.
      if (letters.isEmpty) continue;
      _words.add(letters);
      _indexes.add(index);
      _names.add(lossy ? openingLetterNames(word) : null);
    }
  }

  final _words = <String>[];
  final _indexes = <int>[];

  /// The recogniser loses words a reader read (Apple's).
  final bool lossy;

  /// The names of the letters of the words a surah opens with; null for
  /// other words.
  final _names = <List<String>?>[];

  /// The word expected next, among the words that have letters.
  var _next = 0;

  /// Where the place was when the phrase now heard began, and how many of
  /// its first words were heard before the place was put elsewhere.
  var _phraseStart = 0;
  var _phraseSkip = 0;
  var _phrase = const <String>[];

  /// The word heard where the word waited on was expected, as the
  /// recogniser wrote it; null while nothing was heard in its place.
  String? get heardInstead => _heardInstead;
  String? _heardInstead;

  /// Nothing has been read rightly since the start or [moveTo]: the
  /// isti'adha and the basmala a reader says before the first word are no
  /// mistake then.
  var _fresh = true;

  static final _opening = <String>{
    for (final word
        in 'أعوذ بالله من الشيطان الرجيم بسم الله الرحمن الرحيم'.split(' '))
      normalizeArabic(word),
  };

  /// The index of the word expected next; null past the last one.
  int? get expected => _next < _indexes.length ? _indexes[_next] : null;

  /// Puts the place at the word at [index] of the list given: it is the
  /// one expected next.
  void moveTo(int index) {
    final at = _indexes.indexWhere((item) => item >= index);
    _next = at < 0 ? _words.length : at;
    _phraseStart = _next;
    _phraseSkip = _phrase.length;
    _fresh = true;
    _heardInstead = null;
  }

  RecitationHearing hear(String transcript) {
    final written = transcript
        .split(RegExp(r'\s+'))
        .where((word) => normalizeArabic(word).isNotEmpty)
        .toList();
    final heard = written.map(normalizeArabic).toList();
    // A new phrase: after a pause the recogniser starts its text again.
    if (heard.isEmpty ||
        _phrase.isEmpty ||
        heard.first != _phrase.first ||
        heard.length < _phrase.length - 1) {
      _phraseStart = _next;
      _phraseSkip = 0;
    }
    _phrase = heard;
    if (heard.length <= _phraseSkip) return (reached: null, misses: 0);
    final words = heard.sublist(_phraseSkip);

    var walk = _walk(words, _phraseStart, opening: _fresh);
    // Nothing of the phrase is the word expected, and it begins with two
    // words in a row from before: the reader went back to read again.
    if (walk.at == _phraseStart && words.length >= 2) {
      for (var back = _phraseStart - 1; back >= 0; back--) {
        if (back + 1 < _words.length &&
            similarArabic(words[0], _words[back]) &&
            similarArabic(words[1], _words[back + 1])) {
          _phraseStart = back;
          _next = back;
          walk = _walk(words, back, opening: false);
          break;
        }
      }
    }
    if (walk.at > _phraseStart) _fresh = false;
    // Back to words read before: the place goes there.
    final moved = walk.at > _next || (walk.back && walk.at < _next);
    if (moved) _next = walk.at;
    if (walk.misses == 0) {
      _heardInstead = null;
    } else if (walk.at >= _next) {
      _heardInstead = written[_phraseSkip + walk.missedFrom];
    }
    if (moved) return (reached: _indexes[_next - 1], misses: walk.misses);
    // A text rewritten shorter says nothing new of the word waited for.
    return (reached: null, misses: walk.at < _next ? 0 : walk.misses);
  }

  /// Words before the place a reader may go back to without a mistake, as
  /// after a stop he begins again a few words before it.
  static const _backWords = 10;

  /// Reads [heard] from the word at [from]: where the place comes to, how
  /// many of the last heard words are not the word waited for there, the
  /// first of them, and whether the reader went back. The last word read
  /// rightly may be said again; two words in a row from the few before it
  /// take the place back to read on from them. A recogniser may write one
  /// word as two.
  ({int at, int misses, int missedFrom, bool back}) _walk(
    List<String> heard,
    int from, {
    required bool opening,
  }) {
    var at = from;
    var misses = 0;
    var missedFrom = 0;
    var back = false;
    // Of the opening letters waited on: the names heard, and the other
    // words heard while they are read.
    var named = 0;
    var unnamed = 0;
    for (var index = 0; index < heard.length; index++) {
      if (at >= _words.length) break;
      final waited = at;
      // The opening letters are short, and the name of one of them is
      // close to them («الف» to «الر»): only they are taken for them.
      if (_names[at] == null
          ? similarArabic(heard[index], _words[at])
          : heard[index] == _words[at]) {
        at += 1;
        misses = 0;
      } else if (index + 1 < heard.length &&
          similarArabic(heard[index] + heard[index + 1], _words[at])) {
        at += 1;
        index += 1;
        misses = 0;
      } else if (at > 0 && similarArabic(heard[index], _words[at - 1])) {
        // Said again.
      } else if (_backTo(heard, index, at) case final word?) {
        at = word + 2;
        index += 1;
        misses = 0;
        back = true;
      } else if (opening &&
          at == from &&
          _opening.any(
            (word) =>
                heard[index].length >= word.length &&
                similarArabic(heard[index], word),
          )) {
        // The isti'adha or the basmala, before the first word.
      } else if (lossy && misses <= 1
              ? _afterNext(heard, index, at, misses: misses)
              : null
          case final taken?) {
        // The word expected, not heard or heard as another, then the one
        // after it: the recogniser lost a word the reader read. Or the one
        // after it is the last word heard, and the next is to tell.
        if (taken > 0) {
          at += 1 + taken;
          index += taken - 1;
          misses = 0;
        }
      } else if (misses == 0 &&
          index + 1 == heard.length &&
          _before(heard[index], at)) {
        // One word from before, the last heard so far: the reader may have
        // gone back, and the next word tells. A short word («مِن», «وَ»)
        // stands in many places, so the place is not moved by one word.
      } else if (_names[at] case final names?) {
        if (named < names.length && similarArabic(heard[index], names[named])) {
          named += 1;
          if (named == names.length) at += 1;
        } else if (unnamed < names.length + 2) {
          // A letter's name the recogniser wrote as a word of its own.
          unnamed += 1;
        } else {
          if (misses == 0) missedFrom = index;
          misses += 1;
        }
      } else {
        if (misses == 0) missedFrom = index;
        misses += 1;
      }
      if (at != waited) {
        named = 0;
        unnamed = 0;
      }
    }
    return (at: at, misses: misses, missedFrom: missedFrom, back: back);
  }

  /// How many words heard, from the one at [index], are the words after
  /// the word at [at] that is waited for: one, the word after it; two, it
  /// and the word after that. Where a word was heard as another already
  /// ([misses]), or the word after is of one or two letters (مِن, فِى, لَا),
  /// heard often, it must be two. Null when they are not; 0 when the word
  /// after it is the last word heard and two are needed, so far.
  int? _afterNext(
    List<String> heard,
    int index,
    int at, {
    required int misses,
  }) {
    if (at + 1 >= _words.length ||
        !similarArabic(heard[index], _words[at + 1])) {
      return null;
    }
    if (misses == 0 && _words[at + 1].length > 2) return 1;
    if (index + 1 >= heard.length) return 0;
    return at + 2 < _words.length &&
            similarArabic(heard[index + 1], _words[at + 2])
        ? 2
        : null;
  }

  /// Whether [heard] is one of the few words before the word at [at] that
  /// a reader may go back to.
  bool _before(String heard, int at) {
    for (var word = at - 2; word >= 0 && word >= at - _backWords; word--) {
      if (similarArabic(heard, _words[word])) return true;
    }
    return false;
  }

  /// The word, of the few before the word at [at] that is waited for, that
  /// the words heard at [index] and after it begin again from: two in a
  /// row, the nearest first. The word just before is said again, not gone
  /// back to.
  int? _backTo(List<String> heard, int index, int at) {
    if (index + 1 >= heard.length) return null;
    for (var word = at - 2; word >= 0 && word >= at - _backWords; word--) {
      if (similarArabic(heard[index], _words[word]) &&
          similarArabic(heard[index + 1], _words[word + 1])) {
        return word;
      }
    }
    return null;
  }
}
