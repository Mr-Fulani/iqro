"""Recitations for harness.dart of a reader who says a word again or stops and begins again a few words back,
spoken by the Mac's Arabic voice (no recordings needed): Al-Fatiha read clean, with a word said three times, begun
again two and three words back, back over the end of an ayah to words that stand twice («ٱلرَّحْمَٰنِ ٱلرَّحِيمِ»),
and with a word left out, alone and after going back. A voice is not a reciter: what matters is that the clean
reading and the ones begun again have no mistake, and that the word left out is the one in red.

  python make_restart_cases.py <output folder>
  dart run tool/recitation_model/harness.dart <libonnxruntime.dylib> assets/recitation_model/model-int8.onnx \
      assets/recitation_model <output folder> -v

Expected (05.12.2026, voice Majed): no mistake in clean, repeat, repeat-long, back3, back2-twice, back-ayah;
skip: a mistake on word 6 («رَبِّ»); back-then-skip: a mistake on word 8 («ٱلرَّحْمَٰنِ» of ayah 3).
red-then-back (08.12.2026): a mistake on word 6, then the place goes back to word 4 and the reading goes on to
the end with no other mistake (before, the place stayed on word 6 in red).
"""
import json, os, subprocess, sys, tempfile, wave

out = sys.argv[1]
os.makedirs(out, exist_ok=True)
B = 'بِسْمِ اللَّهِ الرَّحْمَنِ الرَّحِيمِ'
A2 = 'الْحَمْدُ لِلَّهِ رَبِّ الْعَالَمِينَ'
A3 = 'الرَّحْمَنِ الرَّحِيمِ'
A4 = 'مَالِكِ يَوْمِ الدِّينِ'
A5 = 'إِيَّاكَ نَعْبُدُ وَإِيَّاكَ نَسْتَعِينُ'
cases = {
    'clean': [B, A2, A3, A4, A5],
    'repeat': [B, 'الْحَمْدُ لِلَّهِ رَبِّ', 'رَبِّ', 'رَبِّ', 'الْعَالَمِينَ', A3, A4, A5],
    'repeat-long': [B, A2, 'الْعَالَمِينَ', 'الْعَالَمِينَ', A3, A4, A5],
    'back3': [B, A2, 'لِلَّهِ رَبِّ الْعَالَمِينَ', A3, A4, A5],
    'back2-twice': [B, A2, 'رَبِّ الْعَالَمِينَ', 'رَبِّ الْعَالَمِينَ', A3, A4, A5],
    'back-ayah': [B, A2, A3, 'مَالِكِ يَوْمِ', A3, A4, A5],
    'skip': [B, 'الْحَمْدُ لِلَّهِ', 'الْعَالَمِينَ', A3, A4],
    'back-then-skip': [B, A2, A3, 'رَبِّ الْعَالَمِينَ', 'الرَّحِيمِ', A4],
    # A word left out (the place waits on «رَبِّ» in red), then the ayah begun again and read through.
    'red-then-back': [B, 'الْحَمْدُ لِلَّهِ', 'الْعَالَمِينَ', A2, A3, A4, A5],
}
spoken = {}


def speak(text):
    if text not in spoken:
        with tempfile.TemporaryDirectory() as tmp:
            subprocess.run(['say', '-v', 'Majed', '-r', '130', '-o', f'{tmp}/p.aiff', text], check=True)
            subprocess.run(['afconvert', '-f', 'WAVE', '-d', 'LEI16@16000', '-c', '1', f'{tmp}/p.aiff', f'{tmp}/p.wav'], check=True)
            with wave.open(f'{tmp}/p.wav') as w:
                spoken[text] = w.readframes(w.getnframes())
    return spoken[text]


gap = b'\0\0' * 4800  # .3 s between the phrases
for name, parts in cases.items():
    with wave.open(f'{out}/{name}.wav', 'wb') as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(16000)
        w.writeframes(gap + gap.join(speak(part) for part in parts))
    json.dump(dict(kind='clean', surah=1, ayahs=list(range(1, 8)), starts=[0] * 29, miss=None), open(f'{out}/{name}.json', 'w'))
