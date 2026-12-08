import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:iqro_mobile/features/quran/recitation_model/follow_core.dart';
import 'package:iqro_mobile/features/quran/recitation_model/pipeline.dart';

/// The ending of a word read on: «ٱلْفِتْيَةُ» (18:10) read «al-fityahu», the
/// «h» of a stop with the vowel of reading on, was let by (the owner's
/// reading, 07.12.2026). Read at a measured pace, the model writes nothing
/// for two tenths of a second and more between two sounds; that was taken
/// for a stop on the word, and a word stopped on is not asked for the
/// ending it has when read on. A stop is silence: the voice does not sound.

const _ta = 3;
const _ha = 26;
const _damma = 33;

late final ExpectedAyah _ayah;

/// The sounds of 18:10 as read on, word by word.
List<List<int>> _words() => <List<int>>[
  for (final (start, end) in _ayah.spans)
    <int>[
      for (var i = start; i < end; i++)
        // What only a stop has, or a word begun after one, is not said.
        if (!_ayah.added.contains(i)) _ayah.sounds[i],
    ],
];

/// What the follower makes of [words]: each sound on one frame, [gap]
/// frames after it on which the model writes nothing while the voice
/// sounds (a vowel held, a letter drawn out), and after each of the words
/// [stops] a second of silence.
({List<FollowMiss> misses, int next}) _follow(
  List<List<int>> words, {
  int gap = 14,
  Set<int> stops = const {},
  bool voiceKnown = true,
}) {
  final tops = <int>[];
  final voice = <int>[];
  for (final (word, sounds) in words.indexed) {
    for (final sound in sounds) {
      tops.add(sound);
      voice.add(1);
      for (var i = 0; i < gap; i++) {
        tops.add(0);
        voice.add(1);
      }
    }
    if (stops.contains(word)) {
      for (var i = 0; i < 50; i++) {
        tops.add(0);
        voice.add(0);
      }
    }
  }
  for (var i = 0; i < 60; i++) {
    tops.add(0);
    voice.add(0);
  }
  final lp = Float32List(tops.length * recitationClasses)
    ..fillRange(0, tops.length * recitationClasses, -20);
  for (final (t, top) in tops.indexed) {
    lp[t * recitationClasses + top] = -.01;
  }
  final core = RecitationFollowCore(RecitationPassage(<ExpectedAyah>[_ayah]));
  final misses = <FollowMiss>[];
  for (var end = 10; end < tops.length + 10; end += 10) {
    final to = end > tops.length ? tops.length : end;
    final from = to > 450 ? to - 450 : 0;
    misses.addAll(
      core
          .step(
            Float32List.sublistView(
              lp,
              from * recitationClasses,
              to * recitationClasses,
            ),
            to - from,
            from,
            voice: voiceKnown
                ? Uint8List.fromList(voice.sublist(from, to))
                : null,
          )
          .whereType<FollowMiss>(),
    );
  }
  return (misses: misses, next: core.next);
}

void main() {
  setUpAll(() {
    final table =
        jsonDecode(
              File('assets/recitation_model/expected.json').readAsStringSync(),
            )
            as Map<String, Object?>;
    _ayah = ExpectedAyah.fromJson(
      ((table['surahs']! as Map)['18']! as List)[9],
      (table['symbols']! as List).cast<String>(),
    )!;
  });

  test('the word is «al-fityatu» read on and «al-fityah» stopped on', () {
    final word = _words()[2];
    expect(word.sublist(word.length - 2), <int>[_ta, _damma]);
    final (start, end) = _ayah.spans[2];
    expect(_ayah.sounds[end - 1], _ha);
    expect(_ayah.added.contains(end - 1), isTrue);
    expect(start, lessThan(end));
  });

  group('read at a measured pace, the voice sounding between the sounds', () {
    test('the ayah read right is read', () {
      final seen = _follow(_words());
      expect(seen.misses, isEmpty);
      expect(seen.next, _ayah.spans.length);
    });

    test('«al-fityahu», the «h» of a stop with the vowel of reading on, is '
        'a mistake on the word', () {
      final words = _words();
      words[2][words[2].length - 2] = _ha;
      final seen = _follow(words);
      expect(seen.misses, isNotEmpty);
      expect(seen.misses.first.word, 2);
      expect(seen.next, 2);
    });

    test('«al-fitya», the last letter left out and the next word read on, '
        'is a mistake on the word', () {
      final words = _words();
      words[2] = words[2].sublist(0, words[2].length - 2);
      final seen = _follow(words);
      expect(seen.misses, isNotEmpty);
      expect(seen.misses.first.word, 2);
      expect(seen.next, 2);
    });

    test('«al-fityah» and silence, a stop on the word, is no mistake', () {
      final words = _words();
      words[2] = <int>[...words[2].sublist(0, words[2].length - 2), _ha];
      final seen = _follow(words, stops: <int>{2});
      expect(seen.misses, isEmpty);
      expect(seen.next, _ayah.spans.length);
    });

    test('«al-fitya» and silence is no mistake either: the model loses a '
        '«h» in a right reading too', () {
      final words = _words();
      words[2] = words[2].sublist(0, words[2].length - 2);
      final seen = _follow(words, stops: <int>{2});
      expect(seen.misses, isEmpty);
      expect(seen.next, _ayah.spans.length);
    });
  });

  group('the letter of a stop with a vowel after it (the owner\'s own '
      'reading, 08.12.2026: of «al-fityahu» the model writes the «tu» the '
      'text has, and then the «hu» that was said)', () {
    test('«al-fitya-tu-hu-u» is a mistake on the word: heard «h» for «t»', () {
      final words = _words();
      words[2] = <int>[...words[2], _ha, _damma, 31, 31];
      final seen = _follow(words, gap: 2);
      expect(seen.misses, isNotEmpty);
      expect(seen.misses.first.word, 2);
      expect(seen.misses.first.why, FollowWhy.another);
      expect(seen.misses.first.expected, _ta);
      expect(seen.misses.first.heard, _ha);
    });

    test('the same read at a measured pace', () {
      final words = _words();
      words[2] = <int>[...words[2], _ha, _damma, 31];
      final seen = _follow(words, gap: 6);
      expect(seen.misses, isNotEmpty);
      expect(seen.misses.first.word, 2);
      expect(seen.misses.first.heard, _ha);
    });

    test('«al-fityah», a stop, and the next word with its first letter not '
        'heard is no mistake: that vowel is the next word\'s', () {
      final words = _words();
      words[2] = <int>[...words[2].sublist(0, words[2].length - 2), _ha];
      // «ila» with its hamza lost: the model loses a throat letter often.
      words[3] = words[3].sublist(1);
      final seen = _follow(words, stops: <int>{2});
      expect(seen.misses.where((miss) => miss.word == 2), isEmpty);
    });
  });

  test('while the voice is not known, a stop is told as it was: by the '
      'frames the model writes nothing on', () {
    final words = _words();
    words[2] = <int>[...words[2].sublist(0, words[2].length - 2), _ha];
    final seen = _follow(words, stops: <int>{2}, voiceKnown: false);
    expect(seen.misses, isEmpty);
    expect(seen.next, _ayah.spans.length);
  });

  test('the first word read on with its hidden nun not heard, on the very '
      'first frames: there is no frame of that nun to look at, and none '
      'before the first (the follower stopped with a range error)', () {
    final table =
        jsonDecode(
              File('assets/recitation_model/expected.json').readAsStringSync(),
            )
            as Map<String, Object?>;
    // 2:245, «مَّن ذَا ٱلَّذِى»: the nun of «man» is hidden before the «dh».
    final ayah = ExpectedAyah.fromJson(
      ((table['surahs']! as Map)['2']! as List)[244],
      (table['symbols']! as List).cast<String>(),
    )!;
    final (start, end) = ayah.spans[0];
    expect(<int>[
      for (var i = start; i < end; i++) ayah.sounds[i],
    ], contains(39));
    // Every word with the sounds it always has, and no other.
    final tops = <int>[
      for (final (from, to) in ayah.spans.take(6))
        for (var i = from; i < to; i++)
          if (!ayah.loose.contains(i)) ...<int>[ayah.sounds[i], 0],
    ];
    final lp = Float32List(tops.length * recitationClasses)
      ..fillRange(0, tops.length * recitationClasses, -20);
    for (final (t, top) in tops.indexed) {
      lp[t * recitationClasses + top] = -.01;
    }
    final core = RecitationFollowCore(RecitationPassage(<ExpectedAyah>[ayah]));
    expect(() {
      for (var to = 4; to <= tops.length; to += 2) {
        core.step(
          Float32List.sublistView(lp, 0, to * recitationClasses),
          to,
          0,
        );
      }
    }, returnsNormally);
  });

  group('the frames the voice sounds on', () {
    Float32List loudness(List<double> hundredths) =>
        Float32List.fromList(hundredths);

    test('are not known in the first second', () {
      expect(
        voicedFrames(0, 40, loudness(List<double>.filled(80, 1000)), 80),
        isNull,
      );
    });

    test('are those within 20 dB of the voice; silence is not', () {
      // A second of voice, half a second of silence, half of voice.
      final heard = <double>[
        ...List<double>.filled(100, 4e6),
        ...List<double>.filled(50, 100),
        ...List<double>.filled(50, 4e6),
      ];
      final voiced = voicedFrames(0, 100, loudness(heard), heard.length)!;
      expect(voiced.sublist(0, 50), everyElement(1));
      expect(voiced.sublist(50, 75), everyElement(0));
      expect(voiced.sublist(75), everyElement(1));
    });

    test('a frame the loudness no longer keeps is not voiced', () {
      final ring = Float32List(200)..fillRange(0, 200, 4e6);
      // 300 hundredths heard, the last 200 kept: the first 50 frames are
      // gone.
      final voiced = voicedFrames(0, 150, ring, 300)!;
      expect(voiced.sublist(0, 50), everyElement(0));
      expect(voiced.sublist(50), everyElement(1));
    });
  });
}
