"""Silben fuer die Rutsche: normal gesprochen, langsam gezogen und als Endlos-Laut zum Halten.

Aus „Zusammen heisst das: Ma! Ja, Ma.“ wird die Silbe ausgeschnitten und mit PSOLA (Praat) gedehnt. So bleibt der echte
Uebergang zwischen den Lauten erhalten; zwei einzeln gesprochene Laute klingen aneinandergehaengt nicht wie eine Silbe.
  silbe_ma   normal          langsam_ma  „mmmaaa“          zug_ma  kurzes m, langes a (setzt beim Zusammenstossen ein)
  halt_m     „mmm“ in Schleife, solange gerutscht wird     z_ma    „Zusammen heisst das: Ma!“
Aufruf: python3 silben_bauen.py <aufnahmen> <repo>
"""
import subprocess, sys, numpy as np, parselmouth, soundfile as sf
from parselmouth.praat import call
AUF, REPO = sys.argv[1], sys.argv[2]
HELL, F0 = 1.14, 226.0
# Silbe: (Datei, Anfang, Grenze zwischen den Lauten, Ende, Satzende), in s
SCHNITT = {k: v for k, v in (z.split("=") for z in open(f"{AUF}/schnitt.txt").read().split())}


def ablegen(y, sr, name, pegel=.13, ausklang=.05):
    r = int(.006*sr); y = y.copy(); y[:r] *= np.linspace(0, 1, r); r = int(ausklang*sr); y[-r:] *= np.linspace(1, 0, r)
    y = np.clip(y/np.sqrt(np.mean(y[np.abs(y) > np.abs(y).max()*.1]**2))*pegel, -.97, .97)
    schreiben(np.concatenate([np.zeros(int(.02*sr)), y, np.zeros(int(.05*sr))]), sr, name)


def schreiben(y, sr, name):
    sf.write("s.wav", y, sr)
    subprocess.run(["ffmpeg", "-loglevel", "error", "-y", "-i", "s.wav", "-af", f"asetrate={int(sr*HELL)},aresample=44100,highpass=f=80", "-ar", "44100",
                    "-c:a", "libvorbis", "-q:a", "5", f"{REPO}/toene/sprache/{name}.ogg"], check=True)


def dehnen(y, sr, g, l1, l2, melodie):
    """Teil vor der Grenze g auf l1, Teil danach auf l2 Sekunden. +-30 ms um die Grenze bleiben unberuehrt."""
    for rest in (3, 2, 1):
        s = parselmouth.Sound(y, sr); T = len(y)/sr; ruhe = min(.03, g*.4, (T-g)*.3); a, b = g-ruhe, g+ruhe
        f = [float(np.clip((ziel-ruhe)/max(da, .02), .2, 400)**(1/rest)) for ziel, da in ((l1, a), (l2, T-b))]; f = [min(x, 2.95) for x in f]
        man = call(s, "To Manipulation", .005, 120, 500); dt = call("Create DurationTier", "d", 0, T); pt = call("Create PitchTier", "p", 0, T)
        for t, x in ((0, f[0]), (a, f[0]), (a+.001, 1), (b, 1), (b+.001, f[1]), (T, f[1])): call(dt, "Add point", t, x)
        for t in np.linspace(0, T, 80): call(pt, "Add point", t, melodie((t/g if t < g else 1+(t-g)/(T-g))))
        call([man, pt], "Replace pitch tier"); call([man, dt], "Replace duration tier"); y = call(man, "Get resynthesis (overlap-add)").values[0]; g = a*f[0]+2*ruhe-ruhe
    return y, g


def ausgleichen(y, sr, staerke=.6):
    k = int(.03*sr); h = np.sqrt(np.convolve(y**2, np.hanning(2*k)/np.hanning(2*k).sum(), "same")); return y*(np.maximum(h, h.max()*.08)/h.max())**-staerke


def melodie(u): return F0 if u <= 1 else F0*(1+.09*np.sin(np.pi*min((u-1)/.6, 1)))*(1-.16*max(u-1.45, 0)/.55)


for silbe, werte in SCHNITT.items():
    datei, a, g, b, satz = werte.split(","); a, g, b, satz = map(float, (a, g, b, satz)); y, sr = sf.read(f"{AUF}/{datei}.wav"); s = y[int(a*sr):int(b*sr)]
    ablegen(s, sr, "silbe_"+silbe); ablegen(y[:int(satz*sr)], sr, "z_"+silbe)
    l, gl = dehnen(ausgleichen(s, sr), sr, g-a, .85*HELL, .95*HELL, melodie); ablegen(l, sr, "langsam_"+silbe, ausklang=.2)
    z, gz = dehnen(ausgleichen(s, sr), sr, g-a, .12*HELL, 1.0*HELL, melodie); ablegen(z, sr, "zug_"+silbe, ausklang=.22)
    print(silbe, "langsam", round(len(l)/sr/HELL, 2), "Grenze", round(gl/sr/HELL if gl > 9 else gl/HELL, 2), "zug", round(len(z)/sr/HELL, 2))
for name, (datei, a, b) in dict(a=("../sprache/l_a_4", 1.70, 2.33), o=("../abc/z3_5", 3.04, 3.30), m=("../abc/z3_5", 1.12, 1.52)).items():
    y, sr = sf.read(f"{AUF}/{datei}.wav"); y = ausgleichen(y[int(a*sr):int(b*sr)], sr, 1.0)
    for rest in (2, 1):
        T = len(y)/sr; man = call(parselmouth.Sound(y, sr), "To Manipulation", .005, 120, 500); dt = call("Create DurationTier", "d", 0, T); call(dt, "Add point", 0, (2.6/T)**(1/rest))
        pt = call("Create PitchTier", "p", 0, T)
        for x in np.linspace(0, 1, 90): call(pt, "Add point", x*T, F0*(1+.005*np.sin(2*np.pi*2*x*2)+.004*np.sin(2*np.pi*3*x*2+1)))
        call([man, pt], "Replace pitch tier"); call([man, dt], "Replace duration tier"); y = call(man, "Get resynthesis (overlap-add)").values[0]
    if name == "m":
        F = np.fft.rfft(y); f = np.fft.rfftfreq(len(y), 1/sr); y = np.fft.irfft(F*10**(-.6*np.clip((f-900)/900, 0, 1)), len(y))
    y = ausgleichen(y, sr, 1.0)[int(.15*sr):int(-.15*sr)]; ue = int(.35*sr)      # Ende in den Anfang ueberblenden
    # Phasenlage suchen, damit beim Ueberblenden nichts ausloescht
    p = int(sr/F0); v = max(range(0, 2*p), key=lambda d: float(np.dot(y[len(y)-ue-d:len(y)-d], y[:ue]))); y = y[:len(y)-v]
    w = np.sin(np.linspace(0, np.pi/2, ue))**2; k = y[ue:].copy(); k[-ue:] = y[-ue:]*(1-w)+y[:ue]*w
    k = k/np.sqrt(np.mean(k**2))*(.11 if name == "m" else .12); schreiben(np.clip(k, -.97, .97), sr, "halt_"+name)
    if name == "m":                                            # ersetzt den schwaecheren Platzhalter aus laute_platzhalter.py
        l = k[:int(1.2*HELL*sr)]; x = np.arange(len(l))/sr; schreiben(np.concatenate([np.zeros(int(.02*sr)), l*np.clip(x/.08, 0, 1)*np.clip((len(l)/sr-x)/.28, 0, 1), np.zeros(int(.05*sr))]), sr, "laut_m")
    print("halt", name, round(len(k)/sr/HELL, 2))
