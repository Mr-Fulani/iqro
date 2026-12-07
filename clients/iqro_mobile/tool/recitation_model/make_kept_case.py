"""A case for harness.dart from what a fault-finding build of the app kept (--dart-define=RECITATION_KEEP_SOUND=true;
Android/data/<package>/files/recitation.pcm and recitation.txt): the reader's own sound, the word he began from, and
the places the phone took its steps at, so that the follower on the computer is given the sound as the phone's was.

  python make_kept_case.py recitation.pcm recitation.txt <expected.json> <output folder> [name]
  dart run tool/recitation_model/harness.dart … <output folder> -v -vv
"""
import json, os, re, sys, wave
pcm, notes, table, out = sys.argv[1:5]
name = sys.argv[5] if len(sys.argv) > 5 else 'kept'
os.makedirs(out, exist_ok=True)
lines = open(notes, errors='replace').read().splitlines()
m = re.match(r'surah (\d+), ayahs (\d+)-(\d+), from word (\d+)', lines[0])
surah, first, last, start = map(int, m.groups())
t = json.load(open(table))['surahs'][str(surah)]
steps = [int(l[5:]) for l in lines if l.startswith('step ')]
moves = [[int(m[1]), int(m[2])] for m in (re.match(r'(\d+) ms: moved to word (\d+)', l) for l in lines) if m]
with wave.open(f'{out}/{name}.wav', 'wb') as w:
    w.setnchannels(1); w.setsampwidth(2); w.setframerate(16000); w.writeframes(open(pcm, 'rb').read())
words = sum(len(t[a - 1][1]) // 2 for a in range(first, last + 1))
json.dump(dict(kind='clean', surah=surah, ayahs=list(range(first, last + 1)), starts=[0] * words, miss=None,
               steps=steps, moves=moves, **({'from': start} if start else {})), open(f'{out}/{name}.json', 'w'))
print(surah, f'{first}-{last}', 'from word', start, len(steps), 'steps')
