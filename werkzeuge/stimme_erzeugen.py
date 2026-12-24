"""Hoerproben und spaeter alle Ansagen des Drachen erzeugen (offline, Chatterbox Multilingual, MIT-Lizenz).

Einrichtung: pip install piper-tts chatterbox-tts faster-whisper librosa soundfile "setuptools<81"
Vorlagen der Stimmen: kuenstliche Piper-Stimmen (de_DE-eva_k, kerstin, ramona, thorsten) unter piper/ref_<name>.wav.
Jeder Satz wird mit Whisper gegengehoert und bei Fehlern neu erzeugt. Je Stimme ein eigener Aufruf, sonst reicht der Speicher nicht:
    python3 stimme_erzeugen.py A_quirlig
"""
import torch, time, numpy as np, soundfile as sf, librosa, json, re
from faster_whisper import WhisperModel
torch.set_num_threads(2)
from chatterbox.mtl_tts import ChatterboxMultilingualTTS
m = ChatterboxMultilingualTTS.from_pretrained(device="cpu")
wm = WhisperModel("small", device="cpu", compute_type="int8")
SAETZE = ["Hallo! Ich bin der kleine Drache.", "Oh je, der Sturm hat unser Piratenschiff kaputt gemacht!",
          "Hilfst du mir, alle Teile wiederzufinden?"]
VAR = {"A_quirlig": ("eva_k-x_low", 4.0, .85, .35), "B_quirlig": ("kerstin-medium", 3.5, .8, .35),
       "C_warm": ("ramona-low", 1.0, .5, .5), "D_warm": ("thorsten-high", 2.0, .5, .5)}
norm = lambda s: re.sub(r"[^a-zäöüß ]", "", s.lower()).split()
def fehler(a, b):
    import difflib; return 1 - difflib.SequenceMatcher(None, norm(a), norm(b)).ratio()
import sys, gc
for name, (ref, halb, ex, cfg) in VAR.items():
    if name not in sys.argv[1:]: continue
    y, sr = librosa.load(f"piper/ref_de_DE-{ref}.wav", sr=None)
    y = librosa.effects.pitch_shift(y, sr=sr, n_steps=halb)
    sf.write(f"ref_{name}.wav", y, sr)
    teile = []
    for i, s in enumerate(SAETZE):
        best = None
        for versuch in range(3):
            torch.manual_seed(11 * versuch + i)
            t = time.time()
            w = m.generate(s, language_id="de", audio_prompt_path=f"ref_{name}.wav", exaggeration=ex, cfg_weight=cfg).squeeze(0).numpy()
            w, _ = librosa.effects.trim(w, top_db=38)
            w16 = librosa.resample(w, orig_sr=m.sr, target_sr=16000)
            txt = " ".join(x.text for x in wm.transcribe(w16.astype(np.float32), language="de")[0])
            gc.collect(); f = fehler(s, txt)
            print(name, i, versuch, f"{f:.2f}", f"{len(w)/m.sr:.1f}s", f"{time.time()-t:.0f}s", txt, flush=True)
            if best is None or f < best[0]: best = (f, w)
            if f < .12: break
        teile += [best[1] / np.abs(best[1]).max() * .8, np.zeros(int(m.sr * .28))]
    sf.write(f"probe_{name}.wav", np.concatenate(teile[:-1]), m.sr)
print("ALLES FERTIG", flush=True)
