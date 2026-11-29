import 'package:flutter_test/flutter_test.dart';
import 'package:iqro_mobile/core/share/content_share.dart';
import 'package:iqro_mobile/features/quran/ayah_share.dart';
import 'package:iqro_mobile/features/quran/quran_models.dart';
import 'package:iqro_mobile/features/quran/word_range.dart';

// The basmala written before the first ayah of most surahs is not part of
// that ayah: shown or shared on its own, the ayah goes without it. In
// al-Fatiha the basmala is the first ayah, and at-Tawba has none.
const _basmala = 'بِسْمِ ٱللَّهِ ٱلرَّحْمَٰنِ ٱلرَّحِيمِ';
const _alAla = 'سَبِّحِ ٱسْمَ رَبِّكَ ٱلْأَعْلَى';
const _alif = 'الٓمٓ';
const _tawba = 'بَرَآءَةٌ مِّنَ ٱللَّهِ وَرَسُولِهِۦٓ';

QuranAyah _ayah(int surah, int number, String text) => QuranAyah(
  id: '$surah:$number',
  surahNumber: surah,
  number: number,
  textUthmani: text,
  pages: const [1],
);

ContentShare _share(int surah, int ayah, String arabic) => ayahContentShare(
  locale: 'ru',
  surahName: 'Сура',
  surah: surah,
  ayah: ayah,
  arabic: arabic,
  translation: 'Смысл',
  readInIqro: 'Читать в IQRO',
);

void main() {
  test('the first ayah of a surah is shown without the basmala', () {
    expect(ayahDisplayText(87, 1, '$_basmala $_alAla'), _alAla);
    expect(ayahDisplayText(2, 1, '$_basmala $_alif'), _alif);
    expect(_ayah(87, 1, '$_basmala $_alAla').displayText, _alAla);
  });

  test('al-Fatiha keeps the basmala as its first ayah; at-Tawba has none', () {
    expect(ayahDisplayText(1, 1, _basmala), _basmala);
    expect(ayahDisplayText(9, 1, _tawba), _tawba);
    // Only the first ayah is touched.
    expect(ayahDisplayText(87, 2, _alAla), _alAla);
  });

  test('the words of the first ayah keep their positions', () {
    expect(ayahWords(_ayah(87, 1, '$_basmala $_alAla')), [
      'سَبِّحِ',
      'ٱسْمَ',
      'رَبِّكَ',
      'ٱلْأَعْلَى',
    ]);
    expect(ayahWords(_ayah(1, 1, _basmala)), hasLength(4));
  });

  test('sharing the first ayah: the picture and the message have no '
      'basmala', () {
    for (final (surah, text, expected) in [
      (87, '$_basmala $_alAla', _alAla),
      (2, '$_basmala $_alif', _alif),
      (1, _basmala, _basmala),
      (9, _tawba, _tawba),
    ]) {
      final share = _share(surah, 1, text);
      expect(share.arabic, expected, reason: '$surah:1');
      final drawn = ShareCardText(
        share,
      ).arabicWords.map((word) => word.toPlainText()).join(' ');
      expect(drawn, startsWith(expected), reason: '$surah:1');
      final message = contentShareText(share);
      expect(message, contains(expected), reason: '$surah:1');
      if (surah != 1) {
        expect(message, isNot(contains(_basmala)), reason: '$surah:1');
      }
    }
  });

  test('selected words of the first ayah never bring the basmala', () {
    final share = wordRangeContentShare(
      locale: 'ru',
      surahName: 'Аль-Аля',
      range: QuranWordRange.between(
        const QuranWord(87, 1, 1),
        const QuranWord(87, 1, 4),
      )!,
      ayahs: [_ayah(87, 1, '$_basmala $_alAla')],
      readInIqro: 'Читать в IQRO',
      partOf: (reference, {required several}) => 'из $reference',
    );
    expect(share.arabic, _alAla);
    expect(contentShareText(share), isNot(contains(_basmala)));
  });
}
