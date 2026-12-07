"""Recitations for harness.dart with one place read short, in the sound itself: of a right recitation, a letter
with a shaddah (rule 3) is cut to a quarter of its length, or the long vowel of a natural madd (rule 4) to a tenth,
which leaves the short vowel it goes on from. Where the places are is what the follower itself found
(harness.dart --held), so no model is needed here. One place a recitation, of a word in its second half: the
rules go by the reader's pace, which is known after some words; kind "cut".

  dart run tool/recitation_model/harness.dart … <cases of whole surahs> --held > held.txt
  python make_place_cuts.py <those cases> <rule: 3 or 4> <output folder> held.txt [more runs]
"""
import json, os, sys, wave
import numpy as np

src, rule, out = sys.argv[1], int(sys.argv[2]), sys.argv[3]
os.makedirs(out, exist_ok=True)
FADE = 80
done = set()
for run in sys.argv[4:]:
    for line in open(run, errors='replace'):
        if not line.startswith('HELD '): continue
        _, name, kind, word, a0, a1 = line.split()
        name = name[:-5]
        meta = json.load(open(f'{src}/{name}.json'))
        word, a0, a1 = int(word), float(a0), float(a1)
        if int(kind) != rule or name in done or word < len(meta['starts']) // 2 or a1 - a0 < .12: continue
        with wave.open(f'{src}/{name}.wav') as w:
            x = np.frombuffer(w.readframes(w.getnframes()), '<i2').astype(np.float32)
        keep = (a1 - a0) * (.25 if rule == 3 else .1)
        a, b = max(FADE, int((a0 + keep / 2) * 16000)), min(len(x) - FADE, int((a1 - keep / 2) * 16000))
        if b - a < FADE: continue
        r = np.linspace(0, 1, FADE, dtype=np.float32)
        y = np.concatenate([x[:a - FADE], x[a - FADE:a] * (1 - r) + x[b:b + FADE] * r, x[b + FADE:]])
        done.add(name)
        with wave.open(f'{out}/cut{rule}-{name[6:]}.wav', 'wb') as w:
            w.setnchannels(1); w.setsampwidth(2); w.setframerate(16000)
            w.writeframes(np.clip(y, -32768, 32767).astype('<i2').tobytes())
        json.dump(dict(meta, kind='cut', rule=rule, word=word, was=round(a1 - a0, 2)), open(f'{out}/cut{rule}-{name[6:]}.json', 'w'))
print(len(done), 'recitations cut')
