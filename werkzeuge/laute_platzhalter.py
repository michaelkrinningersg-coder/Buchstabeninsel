"""Vorlaeufige Laute fuer das Fernrohr: ruhiges Stueck einer Aufnahme mit PSOLA auf Laenge ziehen.

Nur Platzhalter, bis die selbst gesprochenen Laute da sind (die liegen dann lokal in user://laute und haben Vorrang).
Aufruf: python3 laute_platzhalter.py <aufnahmen> <repo>
"""
import sys, subprocess, numpy as np, parselmouth, soundfile as sf
from parselmouth.praat import call
AUF, REPO = sys.argv[1], sys.argv[2]
HELL = 1.14                                    # wie bei der Drachenstimme
# Laut: (Datei, Anfang, Ende, Laenge in s, Tonhoehe Anfang, Ende)
LAUTE = dict(a=("sprache/l_a_4.wav", 1.70, 2.33, 1.05, 236, 205), o=("abc/z3_5.wav", 3.04, 3.30, 1.05, 228, 200), m=("abc/z3_5.wav", 1.12, 1.52, 1.25, 230, 206))
for name, (datei, a, b, lang, f1, f2) in LAUTE.items():
    s = parselmouth.Sound(f"{AUF}/{datei}").extract_part(a, b); sr = int(s.sampling_frequency); y = s.values[0]; T = len(y)/sr
    k = int(.02*sr); h = np.sqrt(np.convolve(y**2, np.hanning(2*k)/np.hanning(2*k).sum(), "same")); y = y/np.maximum(h, h.max()*.15)*.1   # gleich laut
    ziel = lang*HELL; o = y
    for rest in (2, 1):                                    # Praat dehnt hoechstens 3fach, daher in zwei Schritten
        s = parselmouth.Sound(o, sr); T = len(o)/sr; man = call(s, "To Manipulation", .005, 120, 500)
        dt = call("Create DurationTier", "d", 0, T); call(dt, "Add point", 0, (ziel/T)**(1/rest)); pt = call("Create PitchTier", "p", 0, T)
        for x in np.linspace(0, 1, 60): call(pt, "Add point", x*T, (f1+(f2-f1)*x**1.5)*(1+.006*np.sin(2*np.pi*(4.1*x*ziel))+.004*np.sin(2*np.pi*2.3*x*ziel+1)))
        call([man, pt], "Replace pitch tier"); call([man, dt], "Replace duration tier"); o = call(man, "Get resynthesis (overlap-add)").values[0]
    n = len(o); x = np.arange(n)/sr
    if name == "m":                                        # geschlossener Mund: Hoehen daempfen, sonst klingt es nach u
        F = np.fft.rfft(o); f = np.fft.rfftfreq(n, 1/sr); o = np.fft.irfft(F*10**(-.6*np.clip((f-900)/900, 0, 1)), n)
    o = o*np.clip(x/.07, 0, 1)**.7*np.clip((n/sr-x)/.22, 0, 1)**1.2; o = o/np.sqrt(np.mean(o**2))*(.11 if name == "m" else .13)
    sf.write("s.wav", np.concatenate([np.zeros(int(.02*sr)), np.clip(o, -.97, .97), np.zeros(int(.05*sr))]), sr)
    subprocess.run(["ffmpeg","-loglevel","error","-y","-i","s.wav","-af",f"asetrate={int(sr*HELL)},aresample=44100,highpass=f=80","-ar","44100","-c:a","libvorbis","-q:a","5",f"{REPO}/toene/sprache/laut_{name}.ogg"], check=True)
