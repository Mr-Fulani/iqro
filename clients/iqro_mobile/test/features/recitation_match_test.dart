import 'package:flutter_test/flutter_test.dart';
import 'package:iqro_mobile/features/quran/recitation_follow.dart';
import 'package:iqro_mobile/features/quran/recitation_match.dart';

/// Al-Fatiha as the Mushaf writes it.
final _fatiha =
    'بِسْمِ ٱللَّهِ ٱلرَّحْمَٰنِ ٱلرَّحِيمِ '
            'ٱلْحَمْدُ لِلَّهِ رَبِّ ٱلْعَٰلَمِينَ '
            'ٱلرَّحْمَٰنِ ٱلرَّحِيمِ '
            'مَٰلِكِ يَوْمِ ٱلدِّينِ '
            'إِيَّاكَ نَعْبُدُ وَإِيَّاكَ نَسْتَعِينُ '
            'ٱهْدِنَا ٱلصِّرَٰطَ ٱلْمُسْتَقِيمَ '
            'صِرَٰطَ ٱلَّذِينَ أَنْعَمْتَ عَلَيْهِمْ غَيْرِ ٱلْمَغْضُوبِ عَلَيْهِمْ وَلَا ٱلضَّآلِّينَ'
        .split(' ');

/// The start of 2:255.
final _kursi =
    'ٱللَّهُ لَآ إِلَٰهَ إِلَّا هُوَ ٱلْحَىُّ ٱلْقَيُّومُ ۚ لَا تَأْخُذُهُۥ سِنَةٌۭ وَلَا نَوْمٌۭ ۚ '
            'لَّهُۥ مَا فِى ٱلسَّمَٰوَٰتِ وَمَا فِى ٱلْأَرْضِ ۗ مَن ذَا ٱلَّذِى يَشْفَعُ عِندَهُۥٓ إِلَّا بِإِذْنِهِۦ'
        .split(' ');

/// 67:3 as the Mushaf writes it.
final _mulk3 =
    'ٱلَّذِى خَلَقَ سَبْعَ سَمَٰوَٰتٍۢ طِبَاقًۭا ۖ مَّا تَرَىٰ فِى خَلْقِ ٱلرَّحْمَٰنِ مِن تَفَٰوُتٍۢ ۖ '
            'فَٱرْجِعِ ٱلْبَصَرَ هَلْ تَرَىٰ مِن فُطُورٍۢ'
        .split(' ');

void main() {
  group('normalizeArabic', () {
    test('drops the marks and joins the forms of a letter', () {
      expect(normalizeArabic('ٱلرَّحْمَٰنِ'), 'الرحمان');
      expect(normalizeArabic('إِيَّاكَ'), 'اياك');
      expect(normalizeArabic('ٱلصَّلَوٰةَ'), 'الصلاه');
      expect(normalizeArabic('سَمَٰوَٰتٍۢ'), 'سماوات');
      expect(normalizeArabic('عَلَىٰ'), 'علي');
      expect(normalizeArabic('شَىْءٍ'), 'شي');
      expect(normalizeArabic('ٱلضَّآلِّينَ'), 'الضالين');
      expect(normalizeArabic('ۚ'), '');
    });

    test('a recogniser\'s spelling is close to the Mushaf\'s', () {
      expect(
        similarArabic('العالمين', normalizeArabic('ٱلْعَٰلَمِينَ')),
        isTrue,
      );
      expect(similarArabic('مالك', normalizeArabic('مَٰلِكِ')), isTrue);
      expect(similarArabic('الصراط', normalizeArabic('ٱلصِّرَٰطَ')), isTrue);
      expect(similarArabic('من', 'ما'), isFalse);
      expect(similarArabic('نعبد', 'نستعين'), isFalse);
    });
  });

  group('RecitationMatcher', () {
    test('follows a phrase that grows word by word', () {
      final matcher = RecitationMatcher(_fatiha);
      expect(matcher.expected, 0);
      expect(matcher.hear('بسم'), (reached: 0, misses: 0));
      expect(matcher.hear('بسم الله'), (reached: 1, misses: 0));
      expect(matcher.hear('بسم الله الرحمن'), (reached: 2, misses: 0));
      expect(matcher.hear('بسم الله الرحمن الرحيم'), (reached: 3, misses: 0));
      expect(matcher.expected, 4);
    });

    test(
      'the same phrase again, or its last word rewritten, moves nothing',
      () {
        final matcher = RecitationMatcher(_fatiha);
        expect(matcher.hear('بسم الله الرحمن').reached, 2);
        expect(matcher.hear('بسم الله الرحمن'), (reached: null, misses: 0));
        // The recogniser thinks again of a word it gave.
        expect(matcher.hear('بسم الله'), (reached: null, misses: 0));
        expect(matcher.hear('بسم الله الرحمن الرحيم').reached, 3);
      },
    );

    test('many words at once move on to the last of them', () {
      final matcher = RecitationMatcher(_fatiha);
      expect(
        matcher.hear(
          'بسم الله الرحمن الرحيم الحمد لله رب العالمين الرحمن الرحيم',
        ),
        (reached: 9, misses: 0),
      );
    });

    test('after a pause a new phrase carries on from the place', () {
      final matcher = RecitationMatcher(_fatiha);
      expect(matcher.hear('بسم الله الرحمن').reached, 2);
      expect(matcher.hear(''), (reached: null, misses: 0));
      // «ٱلرَّحِيمِ» is two letters from «ٱلرَّحْمَٰنِ», the word before it.
      expect(matcher.hear('الرحيم'), (reached: 3, misses: 0));
      expect(matcher.hear('الرحيم الحمد لله').reached, 5);
    });

    test('a word left out is not stepped over', () {
      final matcher = RecitationMatcher(_fatiha);
      expect(matcher.hear('بسم الله').reached, 1);
      // «ٱلرَّحْمَٰنِ» left out.
      expect(matcher.hear('بسم الله الرحيم'), (reached: null, misses: 1));
      expect(matcher.hear('بسم الله الرحيم الحمد'), (reached: null, misses: 2));
      expect(matcher.expected, 2);
      // Read rightly, from the word left out: on it goes.
      expect(matcher.hear(''), (reached: null, misses: 0));
      expect(matcher.hear('الرحمن'), (reached: 2, misses: 0));
      expect(matcher.hear('الرحمن الرحيم').reached, 3);
    });

    test('words from lines ahead do not carry the place there', () {
      final matcher = RecitationMatcher(_fatiha);
      expect(matcher.hear('بسم الله').reached, 1);
      expect(matcher.hear(''), (reached: null, misses: 0));
      expect(matcher.hear('غير المغضوب عليهم ولا الضالين'), (
        reached: null,
        misses: 5,
      ));
      expect(matcher.expected, 2);
    });

    test('another word in place of the one expected is a miss; a word '
        'too many is not', () {
      final matcher = RecitationMatcher(_fatiha)..moveTo(4);
      expect(matcher.hear('الحمد').reached, 4);
      expect(matcher.hear('الحمد كتاب'), (reached: null, misses: 1));
      // «لِلَّهِ» comes after all: the word between was one too many.
      expect(matcher.hear('الحمد كتاب لله'), (reached: 5, misses: 0));
      expect(matcher.hear('الحمد كتاب لله نور'), (reached: null, misses: 1));
      expect(matcher.hear('الحمد كتاب لله نور العالمين'), (
        reached: null,
        misses: 2,
      ));
      expect(matcher.expected, 6);
    });

    test('the isti\'adha and the basmala before the first word are no '
        'mistake; other words are', () {
      final matcher = RecitationMatcher(_fatiha)..moveTo(4);
      expect(
        matcher.hear('اعوذ بالله من الشيطان الرجيم بسم الله الرحمن الرحيم'),
        (reached: null, misses: 0),
      );
      expect(
        matcher
            .hear('اعوذ بالله من الشيطان الرجيم بسم الله الرحمن الرحيم الحمد')
            .reached,
        4,
      );
      // The recogniser missed the first word: the reader is told, not left
      // to read on unheard.
      final other = RecitationMatcher(_fatiha);
      expect(other.hear('الله الرحمن'), (reached: null, misses: 0));
      expect(other.hear('الله الرحمن الحمد'), (reached: null, misses: 1));
      expect(other.hear('الله الرحمن الحمد لله'), (reached: null, misses: 2));
      expect(other.expected, 0);
      expect(other.hear(''), (reached: null, misses: 0));
      expect(other.hear('بسم الله').reached, 1);
    });

    test('the last word may be said again', () {
      final matcher = RecitationMatcher(_fatiha);
      expect(matcher.hear('بسم الله').reached, 1);
      expect(matcher.hear('بسم الله الله'), (reached: null, misses: 0));
      expect(matcher.hear(''), (reached: null, misses: 0));
      expect(matcher.hear('الله'), (reached: null, misses: 0));
      expect(matcher.hear('الله الرحمن'), (reached: 2, misses: 0));
    });

    test('a reader goes back with two words in a row from before', () {
      final matcher = RecitationMatcher(_fatiha);
      expect(matcher.hear('بسم الله الرحمن الرحيم الحمد لله').reached, 5);
      expect(matcher.hear(''), (reached: null, misses: 0));
      // One word from before is not enough to go back, nor a mistake yet.
      expect(matcher.hear('الرحمن'), (reached: null, misses: 0));
      expect(matcher.hear('الرحمن الرحيم'), (reached: 3, misses: 0));
      expect(matcher.hear('الرحمن الرحيم الحمد').reached, 4);
    });

    test('moveTo starts elsewhere, and the phrase heard so far is left', () {
      final matcher = RecitationMatcher(_fatiha);
      expect(matcher.hear('بسم الله').reached, 1);
      matcher.moveTo(13);
      expect(matcher.expected, 13);
      expect(matcher.hear('بسم الله'), (reached: null, misses: 0));
      expect(matcher.hear('بسم الله اياك'), (reached: 13, misses: 0));
      expect(matcher.hear('بسم الله اياك نعبد').reached, 14);
    });

    test('a misheard spelling is still the word', () {
      final matcher = RecitationMatcher(_fatiha)..moveTo(7);
      // «ٱلْعَٰلَمِينَ», «مَٰلِكِ» with the alifs a recogniser writes.
      expect(matcher.hear('العالمين الرحمن الرحيم مالك يوم الدين').reached, 12);
    });

    test('pause signs are not words, a word written as two is one', () {
      final matcher = RecitationMatcher(_kursi);
      expect(matcher.hear('الله لا اله الا هو الحي القيوم').reached, 6);
      // The sign after «ٱلْقَيُّومُ» is at 7.
      expect(matcher.expected, 8);
      expect(
        matcher.hear('الله لا اله الا هو الحي القيوم لا تاخذه').reached,
        9,
      );
      expect(matcher.hear(''), (reached: null, misses: 0));
      expect(matcher.hear('سنة ولا نوم').reached, 12);
      expect(matcher.hear(''), (reached: null, misses: 0));
      expect(matcher.hear('له ما في السماوات وما في الارض').reached, 20);
      expect(matcher.hear(''), (reached: null, misses: 0));
      // «بِإِذْنِهِۦ» heard as «ب اذنه».
      expect(matcher.hear('من ذا الذي يشفع عنده الا ب اذنه').reached, 28);
    });

    test('an alif the Mushaf writes small is an alif: 67:3', () {
      final matcher = RecitationMatcher(_mulk3);
      expect(matcher.hear('الذي خلق سبع').reached, 2);
      // «سَمَٰوَٰتٍ» with both of its alifs, as Apple writes it.
      expect(matcher.hear('الذي خلق سبع سماوات'), (reached: 3, misses: 0));
      expect(
        matcher.hear('الذي خلق سبع سماوات طباقا ما ترى في خلق الرحمن').reached,
        10,
      );
    });

    test('the next word, misheard by a letter, does not stand in for the '
        'word before it', () {
      // Screenshot 2: «طِبَاقًا» heard as «أباقا» after «سماوات».
      final matcher = RecitationMatcher(_mulk3)..moveTo(3);
      expect(matcher.hear('سماوات أباقا'), (reached: 4, misses: 0));
      expect(matcher.heardInstead, isNull);
    });

    test('words with a small alif are heard with it or without it', () {
      for (final (written, heard) in [
        ('ٱلرَّحْمَٰنِ', ['الرحمن', 'الرحمان']),
        ('ذَٰلِكَ', ['ذلك', 'ذالك']),
        ('هَٰذَا', ['هذا', 'هاذا']),
        ('ٱلسَّمَٰوَٰتِ', ['السماوات', 'السموات']),
        ('سَمَٰوَٰتٍ', ['سماوات', 'سموات']),
        ('ٱلصَّلَوٰةَ', ['الصلاة', 'الصلوة']),
        ('عَلَىٰ', ['على']),
        ('إِلَٰهَ', ['إله', 'إلاه']),
      ]) {
        for (final word in heard) {
          final matcher = RecitationMatcher([written, 'كتاب']);
          expect(matcher.hear(word).reached, 0, reason: '$word for $written');
        }
      }
    });

    test('a small alif does not let another word through', () {
      for (final (written, heard) in [
        ('سَمَٰوَٰتٍ', 'سبع'),
        ('سَمَٰوَٰتٍ', 'سوات'),
        ('ذَٰلِكَ', 'تلك'),
        ('هَٰذَا', 'هذه'),
        ('ٱلرَّحْمَٰنِ', 'الرحيم'),
      ]) {
        final matcher = RecitationMatcher([written, 'كتاب']);
        expect(matcher.hear(heard).reached, isNull, reason: heard);
      }
    });

    test('a miss names the word heard in place of the one waited on', () {
      final matcher = RecitationMatcher(_mulk3)..moveTo(3);
      // «سَمَٰوَٰتٍ» left out, the words after it read.
      expect(matcher.hear('طباقا ما ترى'), (reached: null, misses: 3));
      expect(matcher.heardInstead, 'طباقا');
      expect(matcher.hear(''), (reached: null, misses: 0));
      expect(matcher.hear('سماوات').reached, 3);
      expect(matcher.heardInstead, isNull);
    });

    group('a reader who stops and begins again a few words back', () {
      // Read to «طِبَاقًا» (4), a stop; begun again two or more words back.
      // One word from before moves nothing and is no mistake while it is
      // the last heard; two in a row take the place back.
      test('in a new phrase, as the recogniser starts its text again', () {
        final matcher = RecitationMatcher(_mulk3);
        expect(matcher.hear('الذي خلق سبع سماوات طباقا').reached, 4);
        expect(matcher.hear(''), (reached: null, misses: 0));
        expect(matcher.hear('سبع'), (reached: null, misses: 0));
        expect(matcher.hear('سبع سماوات'), (reached: 3, misses: 0));
        expect(matcher.hear('سبع سماوات طباقا'), (reached: 4, misses: 0));
        expect(matcher.hear('سبع سماوات طباقا ما').reached, 6);
      });

      test('in the same phrase, as Apple goes on with its text', () {
        final matcher = RecitationMatcher(_mulk3);
        const read = 'الذي خلق سبع سماوات طباقا';
        expect(matcher.hear(read).reached, 4);
        expect(matcher.hear('$read سبع'), (reached: null, misses: 0));
        expect(matcher.hear('$read سبع سماوات'), (reached: 3, misses: 0));
        expect(matcher.hear('$read سبع سماوات طباقا'), (reached: 4, misses: 0));
        expect(matcher.hear('$read سبع سماوات طباقا ما ترى').reached, 7);
      });

      test('from the start of the ayah, five words back', () {
        final matcher = RecitationMatcher(_mulk3);
        const read = 'الذي خلق سبع سماوات طباقا';
        expect(matcher.hear(read).reached, 4);
        expect(matcher.hear('$read الذي خلق'), (reached: 1, misses: 0));
        expect(matcher.hear('$read $read'), (reached: 4, misses: 0));
        expect(matcher.hear('$read $read ما').reached, 6);
      });

      test('words from before out of order are a mistake', () {
        final matcher = RecitationMatcher(_mulk3);
        const read = 'الذي خلق سبع سماوات طباقا';
        expect(matcher.hear(read).reached, 4);
        expect(matcher.hear('$read سبع الذي'), (reached: null, misses: 2));
        expect(matcher.expected, 6);
      });

      test('a word said three times, then the next: w1 w2 w3 w3 w3 w4', () {
        final matcher = RecitationMatcher(_mulk3);
        expect(matcher.hear('الذي خلق سبع').reached, 2);
        expect(matcher.hear('الذي خلق سبع سبع'), (reached: null, misses: 0));
        expect(matcher.hear('الذي خلق سبع سبع سبع'), (
          reached: null,
          misses: 0,
        ));
        expect(matcher.expected, 3);
        expect(matcher.hear('الذي خلق سبع سبع سبع سماوات'), (
          reached: 3,
          misses: 0,
        ));
      });

      test('three words back, then on: w1 w2 w3 w4 | w2 w3 w4 w5', () {
        final matcher = RecitationMatcher(_mulk3);
        const read = 'الذي خلق سبع سماوات';
        expect(matcher.hear(read).reached, 3);
        expect(matcher.hear('$read خلق'), (reached: null, misses: 0));
        // The place is on the second of the words read again.
        expect(matcher.hear('$read خلق سبع'), (reached: 2, misses: 0));
        expect(matcher.hear('$read خلق سبع سماوات'), (reached: 3, misses: 0));
        expect(matcher.hear('$read خلق سبع سماوات طباقا'), (
          reached: 4,
          misses: 0,
        ));
      });

      test('of two places with the same words, the nearer is gone back '
          'to', () {
        // «ٱلرَّحْمَٰنِ ٱلرَّحِيمِ» is at 2–3 and at 8–9; read to «يَوْمِ» (11).
        final matcher = RecitationMatcher(_fatiha);
        const read =
            'بسم الله الرحمن الرحيم الحمد لله رب العالمين الرحمن الرحيم '
            'مالك يوم';
        expect(matcher.hear(read).reached, 11);
        expect(matcher.hear('$read الرحمن الرحيم'), (reached: 9, misses: 0));
        expect(matcher.hear('$read الرحمن الرحيم مالك يوم الدين'), (
          reached: 12,
          misses: 0,
        ));
      });

      test('a short word that stands twice does not take the place back '
          'by itself', () {
        // «فِى» is at 16 and at 19 of 2:255; read to «ٱلْأَرْضِ» (20).
        final matcher = RecitationMatcher(_kursi)..moveTo(14);
        const read = 'له ما في السماوات وما في الارض';
        expect(matcher.hear(read).reached, 20);
        expect(matcher.hear('$read في'), (reached: null, misses: 0));
        expect(matcher.expected, 22);
        // The next word of the text after it: the place goes on.
        expect(matcher.hear('$read في من').reached, 22);
        expect(matcher.hear('$read في من ذا').reached, 23);
      });

      test('one word from before and then another word is a mistake', () {
        final matcher = RecitationMatcher(_mulk3);
        const read = 'الذي خلق سبع سماوات طباقا';
        expect(matcher.hear(read).reached, 4);
        expect(matcher.hear('$read خلق'), (reached: null, misses: 0));
        expect(matcher.hear('$read خلق كتاب'), (reached: null, misses: 2));
        expect(matcher.expected, 6);
      });

      test('a word waited on in red is read after the reader goes back: '
          'the place moves on from it', () {
        final matcher = RecitationMatcher(_mulk3);
        expect(matcher.hear('الذي خلق سبع').reached, 2);
        // «سَمَٰوَٰتٍ» left out: waited on.
        expect(matcher.hear('الذي خلق سبع طباقا ما'), (
          reached: null,
          misses: 2,
        ));
        expect(matcher.expected, 3);
        expect(matcher.hear(''), (reached: null, misses: 0));
        expect(matcher.hear('خلق سبع'), (reached: 2, misses: 0));
        expect(matcher.hear('خلق سبع سماوات'), (reached: 3, misses: 0));
        expect(matcher.hear('خلق سبع سماوات طباقا').reached, 4);
        // Left out again on the way, it is a mistake again.
        final again = RecitationMatcher(_mulk3);
        expect(again.hear('الذي خلق سبع').reached, 2);
        expect(again.hear('الذي خلق سبع طباقا ما').misses, 2);
        expect(again.hear(''), (reached: null, misses: 0));
        expect(again.hear('خلق سبع طباقا ما'), (reached: 2, misses: 2));
        expect(again.expected, 3);
      });

      test('a word left out on the way back is a mistake', () {
        final matcher = RecitationMatcher(_mulk3);
        const read = 'الذي خلق سبع سماوات طباقا';
        expect(matcher.hear(read).reached, 4);
        // Back to «خَلَقَ», «سَمَٰوَٰتٍ» left out: it is waited on.
        expect(matcher.hear('$read خلق سبع'), (reached: 2, misses: 0));
        expect(matcher.hear('$read خلق سبع طباقا ما'), (
          reached: null,
          misses: 2,
        ));
        expect(matcher.expected, 3);
      });
    });
  });
  // 11:1–3 as the screen has them (the basmala stands above the surah).
  group('Hud 11:1–3 on an iPhone (Apple\'s recognition, lossy), 01.12.2026', () {
    final hud =
        'الٓر كِتَٰبٌ أُحْكِمَتْ ءَايَٰتُهُۥ ثُمَّ فُصِّلَتْ مِن لَّدُنْ حَكِيمٍ خَبِيرٍ '
                'أَلَّا تَعْبُدُوٓا۟ إِلَّا ٱللَّهَ ۚ إِنَّنِى لَكُم مِّنْهُ نَذِيرٌ وَبَشِيرٌ '
                'وَأَنِ ٱسْتَغْفِرُوا۟ رَبَّكُمْ ثُمَّ تُوبُوٓا۟ إِلَيْهِ يُمَتِّعْكُم مَّتَٰعًا حَسَنًا '
                'إِلَىٰٓ أَجَلٍ مُّسَمًّى'
            .split(' ');
    // Places in [hud]: 0 الٓر, 2 أُحْكِمَتْ, 7 لَّدُنْ, 8 حَكِيمٍ, 9 خَبِيرٍ,
    // 14 the pause sign, 20 وَأَنِ, 23 ثُمَّ, 24 تُوبُوٓا۟, 25 إِلَيْهِ,
    // 26 يُمَتِّعْكُم, 27 مَّتَٰعًا, 28 حَسَنًا, 30 أَجَلٍ.

    test('the opening letters, heard as «علي», then the next word', () {
      final matcher = RecitationMatcher(hud, lossy: true);
      expect(matcher.hear('بسم الله الرحمن الرحيم علي'), (
        reached: null,
        misses: 0,
      ));
      expect(matcher.heardInstead, isNull);
      expect(matcher.hear('بسم الله الرحمن الرحيم علي كتاب'), (
        reached: 1,
        misses: 0,
      ));
    });

    test('the opening letters by their names', () {
      for (final names in ['ألف لام راء', 'الف لام را', 'الر']) {
        final matcher = RecitationMatcher(hud, lossy: true);
        expect(matcher.hear(names), (reached: 0, misses: 0), reason: names);
        expect(matcher.hear('$names كتاب').reached, 1, reason: names);
      }
    });

    test('the opening letters do not take any words at all', () {
      final matcher = RecitationMatcher(hud, lossy: true);
      expect(
        matcher.hear('قال نور شمس قمر نجم سماء ماء ارض').misses,
        greaterThanOrEqualTo(recitationMissesAtOnce),
      );
      expect(matcher.expected, 0);
    });

    test('«أُحْكِمَتْ» heard as «ماك», the reader reading on', () {
      final matcher = RecitationMatcher(hud, lossy: true);
      expect(matcher.hear('الر كتاب').reached, 1);
      expect(matcher.hear('الر كتاب ماك'), (reached: null, misses: 1));
      // One word on is not enough to tell: the miss waits, not two.
      expect(matcher.hear('الر كتاب ماك ءاياته'), (reached: null, misses: 1));
      expect(matcher.hear('الر كتاب ماك ءاياته ثم'), (reached: 4, misses: 0));
      expect(matcher.heardInstead, isNull);
    });

    test('«لَّدُنْ» not heard: «حكيم» is the next word', () {
      final matcher = RecitationMatcher(hud, lossy: true);
      expect(matcher.hear('الر كتاب احكمت اياته ثم فصلت من').reached, 6);
      expect(matcher.hear('الر كتاب احكمت اياته ثم فصلت من حكيم'), (
        reached: 8,
        misses: 0,
      ));
      expect(
        matcher.hear('الر كتاب احكمت اياته ثم فصلت من حكيم خبير').reached,
        9,
      );
    });

    test('«تُوبُوٓا۟» not heard: «إليه» is the next word', () {
      final matcher = RecitationMatcher(hud, lossy: true)..moveTo(20);
      expect(matcher.hear('وان استغفروا ربكم ثم').reached, 23);
      expect(matcher.hear('وان استغفروا ربكم ثم إليه'), (
        reached: 25,
        misses: 0,
      ));
    });

    test('«مَّتَٰعًا» not heard: «حسنا» is the next word', () {
      final matcher = RecitationMatcher(hud, lossy: true)..moveTo(20);
      expect(
        matcher.hear('وان استغفروا ربكم ثم توبوا اليه يمتعكم').reached,
        26,
      );
      expect(matcher.hear('يمتعكم حسنا'), (reached: 28, misses: 0));
      expect(matcher.hear('يمتعكم حسنا الى اجل').reached, 30);
    });

    test('a word left out before a word of two letters waits for the '
        'word after that', () {
      final matcher = RecitationMatcher(hud, lossy: true);
      expect(matcher.hear('الر كتاب احكمت اياته ثم').reached, 4);
      // «فُصِّلَتْ» not heard; «مِن» is short and heard often.
      expect(matcher.hear('الر كتاب احكمت اياته ثم من'), (
        reached: null,
        misses: 0,
      ));
      expect(matcher.hear('الر كتاب احكمت اياته ثم من لدن').reached, 7);
    });

    test('without lossy (Android, Google) a word left out is waited on, as '
        'before', () {
      final matcher = RecitationMatcher(hud);
      expect(matcher.hear('الر كتاب احكمت اياته ثم فصلت من').reached, 6);
      expect(matcher.hear('الر كتاب احكمت اياته ثم فصلت من حكيم'), (
        reached: null,
        misses: 1,
      ));
      expect(matcher.expected, 7);
    });
  });

  group('openingLetterNames', () {
    test('the opening letters of a surah, by name', () {
      expect(openingLetterNames('الٓر'), ['الف', 'لام', 'را']);
      expect(openingLetterNames('الٓمٓ'), ['الف', 'لام', 'ميم']);
      expect(openingLetterNames('كٓهيعٓصٓ'), ['كاف', 'ها', 'يا', 'عين', 'صاد']);
      expect(openingLetterNames('طه'), ['طا', 'ها']);
      expect(openingLetterNames('نٓ'), ['نون']);
    });

    test('a word with the same letters and its vowels is a word', () {
      expect(openingLetterNames('أَلَمْ'), isNull);
      expect(openingLetterNames('كِتَٰبٌ'), isNull);
    });
  });
}
