import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:iqro_mobile/features/quran/recitation_model/follow_core.dart';
import 'package:iqro_mobile/features/quran/recitation_model/pipeline.dart';

/// Two ayahs of four and two words, three sounds each, all different.
List<ExpectedAyah> _ayahs() => <ExpectedAyah>[
  ExpectedAyah(
    Uint8List.fromList(<int>[1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12]),
    <(int, int)>[(0, 3), (3, 6), (6, 9), (9, 12)],
    <(int, int, int, int, int)>[],
  ),
  ExpectedAyah(Uint8List.fromList(<int>[13, 14, 15, 16, 17, 18]), <(int, int)>[
    (0, 3),
    (3, 6),
  ], <(int, int, int, int, int)>[]),
];

/// What the model would give for these sounds said one after another:
/// each on one frame, four frames of silence after it.
Float32List _frames(List<int> sounds) {
  final lp = Float32List(sounds.length * 5 * recitationClasses)
    ..fillRange(0, sounds.length * 5 * recitationClasses, -20);
  for (var t = 0; t < sounds.length * 5; t++) {
    lp[t * recitationClasses + (t % 5 == 0 ? sounds[t ~/ 5] : 0)] = -.01;
  }
  return lp;
}

/// Feeds [sounds] to a follower ten frames at a time, as the app does: the
/// last 130 frames each step.
List<String> _follow(
  RecitationFollowCore core,
  List<int> sounds, [
  List<FollowWhy>? whys,
  List<FollowHeld>? held,
]) {
  final lp = _frames(sounds);
  final total = sounds.length * 5;
  final seen = <String>[];
  for (var end = 10; end <= total + 40; end += 10) {
    final to = end > total ? total : end;
    final from = to > 130 ? to - 130 : 0;
    final window = Float32List.sublistView(
      lp,
      from * recitationClasses,
      to * recitationClasses,
    );
    for (final event in core.step(window, to - from, from)) {
      if (event is FollowMiss) whys?.add(event.why);
      if (event is FollowHeld) held?.add(event);
      seen.add(switch (event) {
        FollowPlace(:final word) => 'on $word',
        FollowMiss(:final word) => 'miss $word',
        FollowHeld(:final place, :final fromFrame, :final toFrame) =>
          'held ${place.kind} on ${place.word} for ${toFrame - fromFrame}',
      });
    }
  }
  return seen;
}

void main() {
  test('a right reading moves the place word by word', () {
    final core = RecitationFollowCore(RecitationPassage(_ayahs()));
    final seen = _follow(core, <int>[
      for (var s = 1; s <= 18; s++) s,
      0, 0, 0, //
    ]);
    expect(seen.where((e) => e.startsWith('on')).toList(), <String>[
      'on 0', 'on 1', 'on 2', 'on 3', 'on 4', 'on 5', //
    ]);
    expect(seen.where((e) => e.startsWith('miss')), isEmpty);
    expect(core.next, 6);
  });

  test('a word left out is a mistake, and the place waits on it', () {
    final core = RecitationFollowCore(RecitationPassage(_ayahs()));
    final seen = _follow(core, <int>[1, 2, 3, 7, 8, 9, 10, 11, 12]);
    expect(seen, contains('miss 1'));
    expect(core.next, 1);
    expect(core.wrong, isTrue);
    // Read after all: the place moves on from it.
    final after = RecitationFollowCore(RecitationPassage(_ayahs()));
    final again = _follow(after, <int>[
      1, 2, 3, 7, 8, 9, 40, 40, 40, 40, 40, 4, 5, 6, 7, 8, 9, 0, 0, 0, //
    ]);
    expect(again, contains('miss 1'));
    expect(after.next, greaterThanOrEqualTo(3));
    expect(after.wrong, isFalse);
  });

  test('other words in place of the next one are a mistake', () {
    final core = RecitationFollowCore(RecitationPassage(_ayahs()));
    final seen = _follow(core, <int>[
      1, 2, 3, 30, 31, 32, 33, 34, 35, 36, 37, 38, 39, 40, 41, //
    ]);
    expect(seen, contains('miss 1'));
    expect(core.next, 1);
  });

  test('what is said before the first word is no mistake', () {
    final core = RecitationFollowCore(RecitationPassage(_ayahs()));
    final seen = _follow(core, <int>[
      30, 31, 32, 33, 34, 35, 36, 37, 38, 39, 40, 41, 1, 2, 3, 4, 5, 6, //
    ]);
    expect(seen.where((e) => e.startsWith('miss')), isEmpty);
    expect(core.next, greaterThanOrEqualTo(1));
  });

  test('the last word said again is no mistake', () {
    final core = RecitationFollowCore(RecitationPassage(_ayahs()));
    final seen = _follow(core, <int>[
      1, 2, 3, 4, 5, 6, 0, 0, 0, 4, 5, 6, 4, 5, 6, 4, 5, 6, 7, 8, 9, //
    ]);
    expect(seen.where((e) => e.startsWith('miss')), isEmpty);
    expect(core.next, greaterThanOrEqualTo(2));
  });

  test('two words read again take the place back', () {
    final core = RecitationFollowCore(RecitationPassage(_ayahs()));
    _follow(core, <int>[
      1, 2, 3, 4, 5, 6, 7, 8, 9, 0, 0, 0, 0, 1, 2, 3, 4, 5, 6, 0, 0, 0, //
    ]);
    expect(core.wrong, isFalse);
    expect(core.next, 2);
  });

  test('after a stop, begun again a few words back: no mistake', () {
    // Read to the end of the first ayah, a stop, then from its first,
    // second or third word on into the next ayah.
    for (final from in <int>[0, 1, 2]) {
      final core = RecitationFollowCore(RecitationPassage(_ayahs()));
      final seen = _follow(core, <int>[
        for (var s = 1; s <= 12; s++) s,
        0, 0, 0, 0, 0, 0, //
        for (var s = from * 3 + 1; s <= 18; s++) s,
        0, 0, 0, //
      ]);
      expect(seen.where((e) => e.startsWith('miss')), isEmpty, reason: '$from');
      expect(core.wrong, isFalse, reason: '$from');
      expect(core.next, 6, reason: '$from');
    }
  });

  test('a held sound is one sound to the follower', () {
    final passage = RecitationPassage(<ExpectedAyah>[
      ExpectedAyah(
        Uint8List.fromList(<int>[1, 2, 2, 2, 2, 3, 4, 5]),
        <(int, int)>[(0, 6), (6, 8)],
        <(int, int, int, int, int)>[],
      ),
    ]);
    expect(passage.sounds, <int>[1, 2, 3, 4, 5]);
    final core = RecitationFollowCore(passage);
    final seen = _follow(core, <int>[1, 2, 2, 2, 2, 2, 2, 3, 4, 5, 0, 0, 0]);
    expect(seen.where((e) => e.startsWith('miss')), isEmpty);
    expect(core.next, 2);
  });

  test('a word read has its held sound pointed out, with how long', () {
    // The second word has a nun held for four counts.
    final ayah = ExpectedAyah(
      Uint8List.fromList(<int>[1, 2, 3, 4, 24, 24, 24, 24, 5, 6, 7, 8]),
      <(int, int)>[(0, 3), (3, 9), (9, 12)],
      <(int, int, int, int, int)>[(0, 4, 8, 1, 4)],
    );
    final full = RecitationFollowCore(RecitationPassage(<ExpectedAyah>[ayah]));
    final seen = _follow(full, <int>[
      1, 2, 3, 4, 24, 24, 24, 24, 5, 6, 7, 8, 0, 0, 0, //
    ]);
    // From the nun's first frame to the sound after it: four counts.
    expect(seen, contains('held 0 on 1 for 20'));
    final short = RecitationFollowCore(RecitationPassage(<ExpectedAyah>[ayah]));
    final less = _follow(short, <int>[1, 2, 3, 4, 24, 5, 6, 7, 8, 0, 0, 0]);
    expect(less, contains('held 0 on 1 for 5'));
  });

  group('a letter with a shaddah and a natural madd', () {
    // The second word: a letter written twice (2 2), a long vowel of two
    // counts (29 29), and a long vowel of four, which is another madd.
    ExpectedAyah ayah({Set<int> loose = const {}}) => ExpectedAyah(
      Uint8List.fromList(<int>[
        1,
        32,
        3,
        4,
        32,
        2,
        2,
        32,
        29,
        29,
        5,
        33,
        31,
        31,
        31,
        31,
        6,
        7,
        32,
        8, //
      ]),
      <(int, int)>[(0, 3), (3, 17), (17, 20)],
      <(int, int, int, int, int)>[],
      loose,
    );

    test('are places of the text itself: the letter and the vowel, two '
        'counts each, on their word', () {
      final places = RecitationPassage(<ExpectedAyah>[ayah()]).unitsOf[1]!;
      expect(
        <(int, int, int)>[for (final p in places) (p.kind, p.sound, p.golden)],
        <(int, int, int)>[(3, 2, 2), (4, 29, 2)],
      );
      expect(places.every((p) => p.word == 1), isTrue);
    });

    test('are not where a stop changes the sound: it need not be heard', () {
      final passage = RecitationPassage(<ExpectedAyah>[
        ayah(loose: <int>{6, 9}),
      ]);
      expect(passage.unitsOf[1], isNull);
    });

    test('are not where the table has a place of its own (a ghunnah)', () {
      final passage = RecitationPassage(<ExpectedAyah>[
        ExpectedAyah(
          Uint8List.fromList(<int>[1, 32, 24, 24, 32, 3]),
          <(int, int)>[(0, 6)],
          <(int, int, int, int, int)>[(0, 2, 4, 0, 2)],
        ),
      ]);
      expect(<int>[for (final p in passage.unitsOf[0]!) p.kind], <int>[0]);
    });

    test('are not a letter the word begins with: the word before doubles '
        'it, and a word begun after a stop has it once', () {
      final passage = RecitationPassage(<ExpectedAyah>[
        ExpectedAyah(
          Uint8List.fromList(<int>[1, 32, 3, 23, 23, 34, 4, 32, 5]),
          <(int, int)>[(0, 3), (3, 9)],
          <(int, int, int, int, int)>[],
        ),
      ]);
      expect(passage.unitsOf, isEmpty);
    });

    test('are not a long u before a w, nor a long i before a y: one sound '
        'going on, and where the vowel ends cannot be told', () {
      final passage = RecitationPassage(<ExpectedAyah>[
        ExpectedAyah(
          Uint8List.fromList(<int>[
            1, 33, 31, 31, 27, 32, 2, 34, 30, 30, 28, 32, 3, 34, 30, 30, 4, //
          ]),
          <(int, int)>[(0, 4), (4, 10), (10, 17)],
          <(int, int, int, int, int)>[],
        ),
      ]);
      expect(passage.unitsOf.keys, <int>[2]);
      expect(passage.unitsOf[2]!.single.sound, 30);
    });

    test('a word read has them pointed out to be looked at', () {
      final core = RecitationFollowCore(
        RecitationPassage(<ExpectedAyah>[ayah()]),
      );
      final seen = _follow(core, <int>[
        1,
        32,
        3,
        4,
        32,
        2,
        2,
        32,
        29,
        29,
        5,
        33,
        31,
        31,
        31,
        31,
        6,
        7,
        32,
        8, //
        0, 0, 0,
      ]);
      expect(seen.where((e) => e.startsWith('miss')), isEmpty);
      expect(seen.where((e) => e.startsWith('held 3 on 1')), hasLength(1));
      expect(seen.where((e) => e.startsWith('held 4 on 1')), hasLength(1));
    });

    test('a long vowel the word ends with is looked at when the next word '
        'begins: the model writes its second count after the word is '
        'taken as read', () {
      // «qaluu» and a word after it.
      final passage = RecitationPassage(<ExpectedAyah>[
        ExpectedAyah(
          Uint8List.fromList(<int>[21, 32, 23, 33, 31, 31, 3, 32, 4, 32, 5]),
          <(int, int)>[(0, 6), (6, 11)],
          <(int, int, int, int, int)>[],
        ),
      ]);
      final core = RecitationFollowCore(passage);
      final held = <FollowHeld>[];
      // Only the first word, then silence: nothing is said of its madd.
      _follow(core, <int>[21, 32, 23, 33, 31, 31, 0, 0, 0, 0], null, held);
      expect(core.next, 1);
      expect(held, isEmpty);
      final again = RecitationFollowCore(passage);
      _follow(
        again,
        <int>[
          21, 32, 23, 33, 31, 31, 3, 32, 4, 32, 5, 0, 0, 0, //
        ],
        null,
        held,
      );
      final madd = held.single;
      expect(madd.place.kind, 4);
      expect(madd.place.word, 0);
      // From the long vowel to the next word's first sound: two counts;
      // from the damma before it, three sounds of five frames each.
      expect(madd.toFrame - madd.fromFrame, 10);
      expect(madd.toFrame - madd.sinceFrame, 15);
    });

    test('with no short vowel before it in the word, a doubled letter has '
        'nothing to be measured from', () {
      final core = RecitationFollowCore(
        RecitationPassage(<ExpectedAyah>[
          ExpectedAyah(
            Uint8List.fromList(<int>[1, 32, 29, 29, 29, 29, 2, 2, 34, 3]),
            <(int, int)>[(0, 10)],
            <(int, int, int, int, int)>[],
          ),
        ]),
      );
      final held = <FollowHeld>[];
      _follow(
        core,
        <int>[
          1, 32, 29, 29, 29, 29, 2, 2, 34, 3, 0, 0, 0, //
        ],
        null,
        held,
      );
      expect(held.single.place.kind, 3);
      expect(held.single.sinceFrame, -1);
    });

    test('the reader\'s pace is the median of his short vowels, and is not '
        'known before eight of them', () {
      // Words of a letter and a short vowel, three times each.
      final sounds = <int>[
        for (var w = 0; w < 6; w++) ...<int>[1 + w, 32, 7 + w, 33, 13 + w, 34],
      ];
      final core = RecitationFollowCore(
        RecitationPassage(<ExpectedAyah>[
          ExpectedAyah(Uint8List.fromList(sounds), <(int, int)>[
            for (var w = 0; w < 6; w++) (w * 6, w * 6 + 6),
          ], <(int, int, int, int, int)>[]),
        ]),
      );
      expect(core.pace, 0);
      _follow(core, <int>[...sounds.take(18), 0, 0, 0]);
      // Two vowels a word have a letter after them: six so far.
      expect(core.pace, 0);
      _follow(core, <int>[...sounds, 0, 0, 0]);
      expect(core.pace, 5);
    });

    test('held short by the pace: no longer than one and a half short '
        'vowels; never while the pace or the vowel before is not known', () {
      expect(RecitationPipeline.heldShortByPace(4, 10, 8), isTrue);
      expect(RecitationPipeline.heldShortByPace(4, 12, 8), isTrue);
      expect(RecitationPipeline.heldShortByPace(4, 13, 8), isFalse);
      expect(RecitationPipeline.heldShortByPace(4, 16, 8), isFalse);
      expect(RecitationPipeline.heldShortByPace(3, 12, 8), isTrue);
      expect(RecitationPipeline.heldShortByPace(3, 17, 8), isFalse);
      // A fast reader's madd is short in frames and long by his pace.
      expect(RecitationPipeline.heldShortByPace(4, 10, 5), isFalse);
      expect(RecitationPipeline.heldShortByPace(4, 10, 0), isFalse);
      expect(RecitationPipeline.heldShortByPace(3, -1, 8), isFalse);
    });

    test('counts are read as the model writes them: a sound once for each '
        'time it begins', () {
      Float32List lp(List<int> tops, {double sure = -.01}) {
        final out = Float32List(tops.length * recitationClasses)
          ..fillRange(0, tops.length * recitationClasses, -20);
        for (final (t, top) in tops.indexed) {
          out[t * recitationClasses + top] = sure;
        }
        return out;
      }

      int? counts(List<int> tops, {double sure = -.01}) =>
          RecitationPipeline.countsOf(
            lp(tops, sure: sure),
            2,
            0,
            tops.length,
            tops.length,
          );
      expect(counts(<int>[1, 2, 0, 2, 0, 3]), 2);
      expect(counts(<int>[1, 2, 2, 2, 0, 3]), 1);
      expect(counts(<int>[1, 0, 0, 3]), 0);
      // Unsure of what it hears, the model is not gone by.
      expect(counts(<int>[1, 2, 0, 3], sure: -2), isNull);
    });

    test('a letter with a shaddah said once is a mistake, one not heard is '
        'not; a natural madd of one count or none is; a clear nun of '
        'three is', () {
      expect(RecitationPipeline.wrongCounts(3, 1), isTrue);
      expect(RecitationPipeline.wrongCounts(3, 0), isFalse);
      expect(RecitationPipeline.wrongCounts(3, 2), isFalse);
      expect(RecitationPipeline.wrongCounts(4, 0), isTrue);
      expect(RecitationPipeline.wrongCounts(4, 1), isTrue);
      expect(RecitationPipeline.wrongCounts(4, 2), isFalse);
      expect(RecitationPipeline.wrongCounts(5, 2), isFalse);
      expect(RecitationPipeline.wrongCounts(5, 3), isTrue);
    });
  });

  test('another letter in a word stops the place on it', () {
    final core = RecitationFollowCore(RecitationPassage(_ayahs()));
    // The second word's 5 is said as 20, a letter that is not near it.
    final seen = _follow(core, <int>[1, 2, 3, 4, 20, 6, 7, 8, 9, 0, 0, 0]);
    expect(seen, contains('miss 1'));
    expect(core.next, 1);
    // Read rightly after that, the place goes on.
    final again = RecitationFollowCore(RecitationPassage(_ayahs()));
    _follow(again, <int>[
      1, 2, 3, 4, 20, 6, 0, 0, 0, 0, 4, 5, 6, 7, 8, 9, 0, 0, 0, //
    ]);
    expect(again.wrong, isFalse);
    expect(again.next, 3);
  });

  test('a long first word said with another letter is a mistake too', () {
    // As "alif lam ra" for "alif lam mim": one long word, most of it right.
    final passage = RecitationPassage(<ExpectedAyah>[
      ExpectedAyah(
        Uint8List.fromList(<int>[1, 2, 3, 4, 5, 6, 7, 8, 9]),
        <(int, int)>[(0, 6), (6, 9)],
        <(int, int, int, int, int)>[],
      ),
    ]);
    final core = RecitationFollowCore(passage);
    final seen = _follow(core, <int>[1, 2, 3, 20, 5, 6, 7, 8, 9, 0, 0, 0]);
    expect(seen, contains('miss 0'));
    expect(core.next, 0);
  });

  test('a word to be read again is waited on', () {
    final core = RecitationFollowCore(RecitationPassage(_ayahs()));
    _follow(core, <int>[1, 2, 3, 4, 5, 6, 0, 0, 0]);
    expect(core.next, 2);
    core.sayAgain(1);
    expect(core.next, 1);
    expect(core.wrong, isTrue);
  });

  test('a later word that begins as the word expected is no word left out '
      'until five of its sounds are heard', () {
    // The second word and the fourth begin with the same two sounds.
    RecitationFollowCore core() => RecitationFollowCore(
      RecitationPassage(<ExpectedAyah>[
        ExpectedAyah(
          Uint8List.fromList(<int>[
            1, 2, 3, //
            4, 5, 6, 7, 8, 9, //
            10, 11, 12, //
            4, 5, 20, 21, 22, 23,
          ]),
          <(int, int)>[(0, 3), (3, 9), (9, 12), (12, 18)],
          <(int, int, int, int, int)>[],
        ),
      ]),
    );
    // Four sounds that the fourth word has: the model may have misheard
    // the second, which the reader is still on.
    expect(
      _follow(core(), <int>[1, 2, 3, 4, 5, 20, 21, 0, 0, 0]),
      isNot(contains('miss 1')),
    );
    // All of the fourth: the second and the third were left out.
    expect(
      _follow(core(), <int>[1, 2, 3, 4, 5, 20, 21, 22, 23, 0, 0, 0]),
      contains('miss 1'),
    );
    // A later word that begins otherwise is one after three sounds.
    expect(
      _follow(core(), <int>[1, 2, 3, 10, 11, 12, 0, 0, 0]),
      contains('miss 1'),
    );
  });

  group('a reader who begins again', () {
    // Words as long as the text's: six sounds each, and a short word of
    // two that stands twice, as «مِن» and «وَ» do.
    const long = <List<int>>[
      <int>[2, 3, 4, 5, 8, 9],
      <int>[10, 11, 12, 13, 14, 15],
      <int>[16, 17, 20, 21, 22, 23],
      <int>[24, 25, 27, 28, 2, 10],
      <int>[3, 11, 4, 12, 5, 13],
      <int>[8, 14, 9, 15, 16, 20],
      <int>[21, 2, 22, 3, 23, 4],
    ];
    const short = <int>[6, 7];
    final twice = <List<int>>[
      long[0], short, long[1], short, long[2], long[3], long[4], //
    ];
    RecitationFollowCore core(List<List<int>> words) {
      final sounds = <int>[];
      final spans = <(int, int)>[];
      for (final word in words) {
        spans.add((sounds.length, sounds.length + word.length));
        sounds.addAll(word);
      }
      return RecitationFollowCore(
        RecitationPassage(<ExpectedAyah>[
          ExpectedAyah(
            Uint8List.fromList(sounds),
            spans,
            <(int, int, int, int, int)>[],
          ),
        ]),
      );
    }

    // The words at [order] said one after another; -n is n counts of
    // silence.
    List<int> said(List<List<int>> words, List<int> order) => <int>[
      for (final at in order)
        if (at < 0) ...List<int>.filled(-at, 0) else ...words[at],
      0, 0, 0, //
    ];

    test('a word said three times, then the next: w1 w2 w3 w3 w3 w4. No '
        'mistake on the next word, and the place is on the word said', () {
      for (final pause in <int>[0, 3]) {
        final follower = core(long);
        final seen = _follow(
          follower,
          said(long, <int>[
            0, 1, 2, //
            if (pause > 0) -pause, 2,
            if (pause > 0) -pause, 2,
            if (pause > 0) -pause, 3, 4,
          ]),
        );
        expect(seen, <String>[
          'on 0', 'on 1', 'on 2', 'on 2', 'on 2', 'on 3', 'on 4', //
        ], reason: 'pause $pause');
        expect(follower.next, 5);
      }
    });

    test('a long word said again and again is no word left out, though '
        'sounds of a later word are in it', () {
      final words = <List<int>>[
        long[0],
        <int>[...long[1], ...long[2]],
        <int>[...long[3], ...long[4]],
        long[5],
        long[6],
      ];
      final follower = core(words);
      final seen = _follow(follower, said(words, <int>[0, 1, 1, 1, 2, 3]));
      expect(seen.where((e) => e.startsWith('miss')), isEmpty);
      expect(follower.next, 4);
    });

    test('a short word said again has twice its letters, and none put '
        'in', () {
      final follower = core(twice);
      final seen = _follow(follower, said(twice, <int>[0, 1, 1, 1, 2, 3, 3]));
      expect(seen.where((e) => e.startsWith('miss')), isEmpty);
      expect(follower.next, 4);
    });

    test('three words back, then on: w1 w2 w3 w4 | w2 w3 w4 w5. The place '
        'goes back to the word begun from and follows from there', () {
      for (final pause in <int>[0, 4]) {
        final follower = core(long);
        final seen = _follow(
          follower,
          said(long, <int>[0, 1, 2, 3, if (pause > 0) -pause, 1, 2, 3, 4, 5]),
        );
        expect(seen, <String>[
          'on 0', 'on 1', 'on 2', 'on 3', //
          'on 1', 'on 2', 'on 3', 'on 4', 'on 5',
        ], reason: 'pause $pause');
        expect(follower.next, 6);
      }
    });

    test('begun again twice over, and from the start of the ayah', () {
      final follower = core(long);
      final seen = _follow(
        follower,
        said(long, <int>[0, 1, 2, 3, -4, 2, 3, -4, 2, 3, 4, -4, 0, 1, 2, 3, 4]),
      );
      expect(seen.where((e) => e.startsWith('miss')), isEmpty);
      expect(seen.sublist(4), <String>[
        'on 2', 'on 3', 'on 2', 'on 3', 'on 4', //
        'on 0', 'on 1', 'on 2', 'on 3', 'on 4',
      ]);
      expect(follower.next, 5);
    });

    test('of two places with the same short word, the one the next word '
        'tells is gone back to; the short word alone moves nothing', () {
      // Read to the fifth word; begun again from the second short word.
      final near = core(twice);
      final nearSeen = _follow(
        near,
        said(twice, <int>[0, 1, 2, 3, 4, -4, 3, 4, 5, 6]),
      );
      expect(nearSeen.where((e) => e.startsWith('miss')), isEmpty);
      expect(nearSeen.sublist(5), <String>['on 4', 'on 5', 'on 6']);
      expect(near.next, 7);
      // From the first.
      final far = core(twice);
      final farSeen = _follow(
        far,
        said(twice, <int>[0, 1, 2, 3, 4, -4, 1, 2, 3, 4, 5, 6]),
      );
      expect(farSeen.where((e) => e.startsWith('miss')), isEmpty);
      expect(farSeen.sublist(5), <String>[
        'on 2', 'on 3', 'on 4', 'on 5', 'on 6', //
      ]);
      // The short word by itself, then on with the text: the place did
      // not go back to either of its two.
      final alone = core(twice);
      final aloneSeen = _follow(
        alone,
        said(twice, <int>[0, 1, 2, 3, 4, -4, 1, 5, 6]),
      );
      expect(aloneSeen, <String>[
        'on 0', 'on 1', 'on 2', 'on 3', 'on 4', 'on 5', 'on 6', //
      ]);
    });

    test('a word left out after going back is a mistake on that word', () {
      final follower = core(long);
      final whys = <FollowWhy>[];
      final seen = _follow(
        follower,
        said(long, <int>[0, 1, 2, 3, -4, 1, 3, 4, 5]),
        whys,
      );
      expect(seen.sublist(4), <String>['on 1', 'miss 2']);
      expect(whys, <FollowWhy>[FollowWhy.skipped]);
      expect(follower.next, 2);
    });

    test('from a word in red the reader may go back as from any: two words '
        'read again take the place back with him, and the word is read when '
        'he comes to it', () {
      final follower = core(long);
      // The third word left out; then from the first word on.
      final seen = _follow(
        follower,
        said(long, <int>[0, 1, 3, 4, -4, 0, 1, 2, 3, 4]),
      );
      expect(seen.sublist(0, 3), <String>['on 0', 'on 1', 'miss 2']);
      expect(seen.where((event) => event.startsWith('miss')), <String>[
        'miss 2',
      ]);
      expect(seen.sublist(seen.length - 3), <String>['on 2', 'on 3', 'on 4']);
      expect(follower.wrong, isFalse);
    });

    test('one word read again before it is not enough to go back from a '
        'word in red (a reader going on says a word now and then that stands '
        'before it too); the word is read when he says it', () {
      final follower = core(long);
      final seen = _follow(
        follower,
        said(long, <int>[0, 1, 3, 4, -4, 1, 2, 3, 4]),
      );
      expect(seen, <String>['on 0', 'on 1', 'miss 2', 'on 2', 'on 3', 'on 4']);
      expect(follower.wrong, isFalse);
    });

    test('left out again on the way, the word is a mistake again: going '
        'back does not let it by', () {
      final again = core(long);
      final whys = <FollowWhy>[];
      final seenAgain = _follow(
        again,
        said(long, <int>[0, 1, 3, 4, -4, 0, 1, 3, 4]),
        whys,
      );
      expect(seenAgain.where((event) => event.startsWith('miss')), <String>[
        'miss 2',
        'miss 2',
      ]);
      expect(whys, <FollowWhy>[FollowWhy.skipped, FollowWhy.skipped]);
      expect(again.wrong, isTrue);
      expect(again.next, 2);
    });

    test('a word in red tried again, or the word after it read on, is no '
        'going back though the same words stand earlier', () {
      // Words 0 and 1 stand again as words 3 and 4.
      final twice = <List<int>>[long[0], long[1], long[2], long[0], long[1]];
      final passage = RecitationPassage(<ExpectedAyah>[
        ExpectedAyah(
          Uint8List.fromList(<int>[for (final word in twice) ...word]),
          <(int, int)>[
            for (
              var w = 0, at = 0;
              w < twice.length;
              at += twice[w].length, w++
            )
              (at, at + twice[w].length),
          ],
          <(int, int, int, int, int)>[],
        ),
      ]);
      // Word 3 said with another letter (in red), then word 4 read on.
      final wrongWord = <int>[...long[0]]..[1] = 28;
      final follower = RecitationFollowCore(passage);
      final seen = _follow(follower, <int>[
        ...long[0], ...long[1], ...long[2], ...wrongWord, ...long[1], //
        0, 0, 0, 0,
      ]);
      expect(seen.where((event) => event.startsWith('miss')), <String>[
        'miss 3',
      ]);
      expect(seen.last, 'miss 3');
      expect(follower.next, 3);
      expect(follower.wrong, isTrue);
    });

    test('begun again from the start of the ayah with a word in red far '
        'on: the place goes back to the start', () {
      final follower = core(long);
      final seen = _follow(
        follower,
        said(long, <int>[0, 1, 2, 4, 5, -4, 0, 1, 2, 3, 4]),
      );
      expect(seen.where((event) => event.startsWith('miss')), <String>[
        'miss 3',
      ]);
      expect(seen.last, 'on 4');
      expect(follower.wrong, isFalse);
    });

    test('speech that is none of the words before is a mistake still', () {
      final follower = core(long);
      final seen = _follow(follower, <int>[
        ...long[0], ...long[1], //
        30, 31, 36, 37, 30, 31, 36, 37, 30, 31, 36, 37, 0, 0, 0,
      ]);
      expect(seen, contains('miss 2'));
      expect(follower.next, 2);
    });
  });

  group('silence', () {
    // Ten seconds: the reader's voice, then nothing.
    Float32List loudness() => Float32List(3000)
      ..fillRange(0, 500, 1e6)
      ..fillRange(500, 1000, 10);
    Float32List sounds(int frames) {
      final lp = Float32List(frames * recitationClasses)
        ..fillRange(0, frames * recitationClasses, -20);
      for (var t = 0; t < frames; t++) {
        lp[t * recitationClasses + 5] = -.01;
      }
      return lp;
    }

    test('what the model makes up in the middle of a silence is written '
        'over', () {
      final lp = sounds(500);
      hushSilence(lp, 0, 500, loudness(), 1000);
      bool silent(int frame) => lp[frame * recitationClasses] == 0;
      // While the reader speaks, and three tenths of a second after.
      expect(silent(100), isFalse);
      expect(silent(260), isFalse);
      // Deep in the silence, to its very end.
      expect(silent(300), isTrue);
      expect(silent(499), isTrue);
      expect(lp[300 * recitationClasses + 5], -20);
    });

    test('a room as loud as the voice is left as the model hears it', () {
      final lp = sounds(500);
      final noisy = Float32List(3000)
        ..fillRange(0, 500, 1e6)
        ..fillRange(500, 1000, 5e4);
      hushSilence(lp, 0, 500, noisy, 1000);
      expect(lp[400 * recitationClasses], -20);
    });

    test('nothing is written over before the voice is known', () {
      final lp = sounds(100);
      hushSilence(lp, 0, 100, Float32List(3000), 200);
      expect(lp[50 * recitationClasses], -20);
    });
  });

  test('a short vowel held, as a slow reader holds it, is the same sound: '
      'the model writes its long vowel, which the text does not have', () {
    // "bihim" (ب ِ ه ِ م) read "bi-i-hi-im"; a later word begins "fi-i".
    final follower = RecitationFollowCore(
      RecitationPassage(<ExpectedAyah>[
        ExpectedAyah(
          Uint8List.fromList(<int>[
            1, 3, 5, //
            2, 34, 26, 34, 24, //
            10, 11, 12, //
            20, 34, 30, 13,
          ]),
          <(int, int)>[(0, 3), (3, 8), (8, 11), (11, 15)],
          <(int, int, int, int, int)>[],
        ),
      ]),
    );
    final seen = _follow(follower, <int>[
      1, 3, 5, 2, 34, 30, 30, 26, 34, 30, 24, 10, 11, 12, //
      20, 34, 30, 13, 0, 0, 0,
    ]);
    expect(seen.where((e) => e.startsWith('miss')), isEmpty);
    expect(follower.next, 4);
  });

  group('a long word', () {
    // A word of three sounds, one of ten ("tughyanihim" has eleven), one
    // of three.
    RecitationFollowCore core() => RecitationFollowCore(
      RecitationPassage(<ExpectedAyah>[
        ExpectedAyah(
          Uint8List.fromList(<int>[
            1, 2, 3, //
            4, 5, 6, 7, 8, 9, 10, 11, 12, 13, //
            14, 15, 16,
          ]),
          <(int, int)>[(0, 3), (3, 13), (13, 16)],
          <(int, int, int, int, int)>[],
        ),
      ]),
    );

    test('may have two sounds the model does not hear: read fast, a '
        'throat letter at its beginning and a short vowel near its end '
        'are often lost', () {
      final follower = RecitationFollowCore(
        RecitationPassage(<ExpectedAyah>[
          ExpectedAyah(
            Uint8List.fromList(<int>[
              1, 2, 3, //
              26, 5, 6, 7, 8, 9, 10, 11, 33, 13, //
              14, 15, 16,
            ]),
            <(int, int)>[(0, 3), (3, 13), (13, 16)],
            <(int, int, int, int, int)>[],
          ),
        ]),
      );
      final seen = _follow(follower, <int>[
        1, 2, 3, 5, 6, 7, 8, 9, 10, 11, 13, 14, 15, 16, 0, 0, 0, //
      ]);
      expect(seen, <String>['on 0', 'on 1', 'on 2']);
      expect(follower.next, 3);
    });

    test('with three such sounds is a mistake', () {
      final follower = core();
      final seen = _follow(follower, <int>[
        1, 2, 3, 5, 6, 8, 9, 10, 11, 13, 14, 15, 16, 0, 0, 0, //
      ]);
      expect(seen, contains('miss 1'));
    });

    test('with a syllable left out, two sounds side by side, is a '
        'mistake: "tijaratuhum" read "tijarahum"', () {
      final follower = core();
      final whys = <FollowWhy>[];
      final seen = _follow(follower, <int>[
        1, 2, 3, 4, 5, 6, 7, 10, 11, 12, 13, 14, 15, 16, 0, 0, 0, //
      ], whys);
      expect(seen, contains('miss 1'));
      expect(whys, contains(FollowWhy.omitted));
      expect(follower.next, 1);
    });

    test('with a letter the text does not have said inside it is a '
        'mistake', () {
      final follower = core();
      final whys = <FollowWhy>[];
      final seen = _follow(follower, <int>[
        1, 2, 3, 4, 5, 6, 7, 20, 8, 9, 10, 11, 12, 13, 14, 15, 16, 0, 0, 0, //
      ], whys);
      expect(seen, contains('miss 1'));
      expect(whys, contains(FollowWhy.added));
    });

    // A word of eleven sounds with vowels, [letter] between two of them.
    RecitationFollowCore vowels(int letter) => RecitationFollowCore(
      RecitationPassage(<ExpectedAyah>[
        ExpectedAyah(
          Uint8List.fromList(<int>[
            1, 2, 3, //
            12, 32, 3, 34, letter, 34, 24, 33, 10, 32, 2, //
            14, 15, 16,
          ]),
          <(int, int)>[(0, 3), (3, 14), (14, 17)],
          <(int, int, int, int, int)>[],
        ),
      ]),
    );
    const without = <int>[
      1, 2, 3, 12, 32, 3, 34, 34, 24, 33, 10, 32, 2, 14, 15, 16, 0, 0, 0, //
    ];

    test('with one letter not heard at all is a mistake, the sounds on '
        'either side of it heard: the vowel left of a syllable left out is '
        'heard as both of two alike', () {
      final follower = vowels(25);
      final whys = <FollowWhy>[];
      final seen = _follow(follower, without, whys);
      expect(seen, contains('miss 1'));
      expect(whys, contains(FollowWhy.omitted));
    });

    test('with a throat letter not heard is read: the model loses one of '
        'those in a right reading too', () {
      final follower = vowels(26);
      expect(_follow(follower, without), <String>['on 0', 'on 1', 'on 2']);
    });

    test('a short word still has one at most', () {
      final follower = RecitationFollowCore(
        RecitationPassage(<ExpectedAyah>[
          ExpectedAyah(
            Uint8List.fromList(<int>[
              1, 2, 3, //
              4, 5, 6, 7, 8, 9, 10, 11, //
              14, 15, 16,
            ]),
            <(int, int)>[(0, 3), (3, 11), (11, 14)],
            <(int, int, int, int, int)>[],
          ),
        ]),
      );
      final seen = _follow(follower, <int>[
        1, 2, 3, 5, 6, 7, 8, 9, 11, 14, 15, 16, 0, 0, 0, //
      ]);
      expect(seen, contains('miss 1'));
    });
  });

  group('a word may be stopped on', () {
    // Three words. The second ends in 7 8 when the reading goes on and in
    // 30 when it is stopped on; the third begins with 31 only after a stop.
    RecitationFollowCore core() => RecitationFollowCore(
      RecitationPassage(<ExpectedAyah>[
        ExpectedAyah(
          Uint8List.fromList(<int>[
            1, 2, 3, //
            4, 5, 6, 7, 8, 30, //
            31, 9, 10, 11, 12,
          ]),
          <(int, int)>[(0, 3), (3, 9), (9, 14)],
          <(int, int, int, int, int)>[],
          <int>{6, 7, 8, 9},
          // The sounds of the stop and of the new beginning.
          <int>{8, 9},
        ),
      ]),
    );

    test('read on, it has the sounds of reading on', () {
      final follower = core();
      final seen = _follow(follower, <int>[
        1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 0, 0, 0, //
      ]);
      expect(seen, <String>['on 0', 'on 1', 'on 2']);
      expect(follower.next, 3);
    });

    test('stopped on, it has the sounds of the stop, and the next word '
        'those of a beginning', () {
      final follower = core();
      final seen = _follow(follower, <int>[
        1, 2, 3, 4, 5, 6, 30, 0, 0, 0, 0, 0, 0, //
        31, 9, 10, 11, 12, 0, 0, 0,
      ]);
      expect(seen, <String>['on 0', 'on 1', 'on 2']);
      expect(follower.next, 3);
    });

    test('with neither ending said it is read all the same: the reader '
        'stopped on its last letter', () {
      final follower = core();
      final seen = _follow(follower, <int>[
        1, 2, 3, 4, 5, 6, 0, 0, 0, 0, 9, 10, 11, 12, 0, 0, 0, //
      ]);
      expect(seen, <String>['on 0', 'on 1', 'on 2']);
    });

    test('a word with a letter left out is not the stopped word: the '
        'sounds of reading on that a stop leaves unsaid are not free', () {
      // The third word is said without its 10 and its 11; the fourth
      // follows at once.
      final follower = RecitationFollowCore(
        RecitationPassage(<ExpectedAyah>[
          ExpectedAyah(
            Uint8List.fromList(<int>[
              1, 2, 3, //
              4, 5, 6, //
              9, 10, 11, 12, //
              13, 14, 15,
            ]),
            <(int, int)>[(0, 3), (3, 6), (6, 10), (10, 13)],
            <(int, int, int, int, int)>[],
            <int>{9},
          ),
        ]),
      );
      final seen = _follow(follower, <int>[
        1, 2, 3, 4, 5, 6, 9, 13, 14, 15, 0, 0, 0, //
      ]);
      expect(seen, contains('miss 2'));
    });

    test('read on with another sound for its ending, it is a mistake: '
        'only a stop changes an ending', () {
      final follower = core();
      // 20 where reading on has 7, and the third word follows at once.
      final seen = _follow(follower, <int>[
        1, 2, 3, 4, 5, 6, 20, 8, 9, 10, 11, 12, 0, 0, 0, //
      ]);
      expect(seen, contains('miss 1'));
      expect(follower.next, 1);
    });

    test('read on without its ending, it is a mistake', () {
      final follower = core();
      final seen = _follow(follower, <int>[
        1, 2, 3, 4, 5, 6, 9, 10, 11, 12, 0, 0, 0, //
      ]);
      expect(seen, contains('miss 1'));
    });

    test('a letter the text does not have, put on to the word before a '
        'stop, is a mistake all the same: a stop adds only its own sounds', () {
      final follower = core();
      final seen = _follow(follower, <int>[
        1, 2, 3, 4, 5, 6, 20, 0, 0, 0, 0, 9, 10, 11, 12, //
        // (A second of nothing: the last word is over.)
        0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0,
      ]);
      expect(seen, contains('miss 2'));
    });

    test('a sound that is always said is still asked for', () {
      final follower = core();
      final seen = _follow(follower, <int>[
        1, 2, 3, 4, 20, 21, 30, 0, 0, 0, 0, 0, 0, //
        31, 9, 10, 11, 12, 0, 0, 0,
      ]);
      expect(seen, contains('miss 1'));
      expect(follower.next, 1);
    });
  });
}
