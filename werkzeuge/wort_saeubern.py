"""Reste von „heisst“ vor einem ausgeschnittenen Wort entfernen: Zischen, dann Pause, dann erst das Wort.

Sucht den lauten Teil des Worts und geht rueckwaerts bis zur letzten Stille davor. Aufruf: python3 wort_saeubern.py <repo> wort ...
"""
import subprocess, sys, librosa, numpy as np, soundfile as sf
R = sys.argv[1] + "/toene/sprache/wort_"
for w in sys.argv[2:]:
    y, sr = librosa.load(R + w + ".ogg", sr=None); k = int(.01*sr)
    e = 20*np.log10(np.array([np.sqrt((y[i:i+k]**2).mean()) for i in range(0, len(y)-k, k)]) + 1e-6); m = e.max()
    laut = next(i for i in range(len(e)-3) if (e[i:i+3] > m-16).all()); i = laut
    while i > 0 and not (e[max(i-3, 0):i] < m-40).all(): i -= 1        # 30 ms Stille gefunden
    a = max(i-1, 0)*k
    if a < 2*k: continue
    o = np.concatenate([np.zeros(int(.02*sr)), y[a:]]); r = int(.004*sr); o[int(.02*sr):int(.02*sr)+r] *= np.linspace(0, 1, r); sf.write("s.wav", o, sr)
    subprocess.run(["ffmpeg", "-loglevel", "error", "-y", "-i", "s.wav", "-c:a", "libvorbis", "-q:a", "6", R + w + ".ogg"], check=True); print(w, "vorn", round(a/sr, 2), "s weg, bleibt", round(len(o)/sr, 2))
