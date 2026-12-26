"""Silben fuer die Rutsche: normal gesprochen, langsam gezogen und als Endlos-Laut zum Halten.

Aus „Zusammen heisst das: Ma! Ja, Ma.“ wird die Silbe ausgeschnitten und mit PSOLA (Praat) gedehnt. So bleibt der echte
Uebergang zwischen den Lauten erhalten; zwei einzeln gesprochene Laute klingen aneinandergehaengt nicht wie eine Silbe.
  silbe_ma   normal          langsam_ma  „mmmaaa“          zug_ma  kurzes m, langes a (setzt beim Zusammenstossen ein)
  halt_m     „mmm“ in Schleife, solange gerutscht wird     z_ma    „Zusammen heisst das: Ma!“
Aufruf: python3 silben_bauen.py <aufnahmen> <repo> [nur-silben]      (halt_ und laut_ fuer E, N, R, F: laute_gruppe2.py)
"""
import subprocess, sys, numpy as np, parselmouth, soundfile as sf
from parselmouth.praat import call
AUF, REPO = sys.argv[1], sys.argv[2]
HELL, F0 = 1.14, 226.0
# schnitt.txt: silbe=Datei,Anfang,Grenze zwischen den Lauten,Ende,Satzende[,Datei des Satzes], in s
# Statt einer Satzdatei auch „z:Datei:Ende“ und „f:Datei:Ende“: Satzanfang aus einer anderen Aufnahme, danach diese Silbe
# (fuer Silben, die nur mitten in einem Wort deutlich klingen, z. B. RO aus „mein Roboter“).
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


def aneinander(y, sr, ziel=.2):
    """Sehr kurze Stuecke (z. B. 60 ms l) phasenrichtig aneinandersetzen, bis genug Material zum Dehnen da ist."""
    s = y.copy(); ue = int(len(s)*.35); w = np.sin(np.linspace(0, np.pi/2, ue))**2
    while len(y) < ziel*sr:
        v = max(range(0, min(int(sr/170), len(s)-2*ue)), key=lambda d: float(np.dot(y[-ue:], s[d:d+ue])/(np.linalg.norm(s[d:d+ue])+1e-9)))
        y = np.concatenate([y[:-ue], y[-ue:]*(1-w)+s[v:v+ue]*w, s[v+ue:]])
    return y


def stehend(y, sr, dauer):
    """Aus wenigen Schwingungen einen ruhig stehenden Laut machen: Obertoene messen und mit kleinen Schwankungen neu erzeugen."""
    f = parselmouth.Sound(y, sr).to_pitch_ac(time_step=.004, pitch_floor=150, pitch_ceiling=400).selected_array["frequency"]; f0 = float(np.median(f[f > 0])) if (f > 0).any() else 210.
    n = int(int(len(y)/sr*f0)*sr/f0); s = y[:n]*np.hanning(n); x = np.arange(n)/sr; zeit = np.arange(int(dauer*sr))/sr; r = np.random.default_rng(5)
    lang = lambda g: np.interp(zeit, np.arange(0, dauer+1/g, 1/g), r.normal(0, 1, len(np.arange(0, dauer+1/g, 1/g))))
    ph = 2*np.pi*np.cumsum(F0*(1+.004*lang(6)+.0025*lang(22)))/sr; o = np.zeros(len(zeit))
    for k in range(1, int(7500/F0)):
        c = np.sum(s*np.exp(-2j*np.pi*k*f0*x)); o += np.abs(c)*(1+.10*lang(5))*np.cos(k*ph+np.angle(c))
    return o


def melodie(u): return F0 if u <= 1 else F0*(1+.09*np.sin(np.pi*min((u-1)/.6, 1)))*(1-.16*max(u-1.45, 0)/.55)


for silbe, werte in SCHNITT.items():
    if werte.count(",") == 2:                              # nur Datei,Anfang,Ende: einzelne Silbe fuer Trommel und Flaschenpost (AU, TO, EI ...)
        datei, a, b = werte.split(","); y, sr = sf.read(f"{AUF}/{datei}.wav"); ablegen(y[int(float(a)*sr):int(float(b)*sr)], sr, "silbe_"+silbe); continue
    datei, a, g, b, satz, *extra = werte.split(","); a, g, b, satz = map(float, (a, g, b, satz)); y, sr = sf.read(f"{AUF}/{datei}.wav"); s = y[int(a*sr):int(b*sr)]
    normal = s if b-a > .26 else dehnen(ausgleichen(s, sr, .3), sr, g-a, max(g-a, .08), .30, melodie)[0]
    ablegen(normal, sr, "silbe_"+silbe)
    laut = lambda q: q/np.sqrt(np.mean(q[np.abs(q) > np.abs(q).max()*.1]**2))*.12
    for x in extra:
        if ":" not in x: ablegen(sf.read(f"{AUF}/{x}.wav")[0][:int(satz*sr)], sr, "z_"+silbe); continue
        art, d, bis = x.split(":"); vorn = laut(sf.read(f"{AUF}/{d}.wav")[0][:int(float(bis)*sr)]); r = int(.02*sr); vorn[-r:] *= np.linspace(1, 0, r)
        n = laut(normal); r = int(.006*sr); n[:r] *= np.linspace(0, 1, r); ablegen(np.concatenate([vorn, np.zeros(int((.24 if art == "z" else .05)*sr)), n]), sr, f"{art}_{silbe}")
    if not extra: ablegen(y[:int(satz*sr)], sr, "z_"+silbe)
    l, gl = dehnen(ausgleichen(s, sr), sr, g-a, .85*HELL, .95*HELL, melodie); ablegen(l, sr, "langsam_"+silbe, ausklang=.2)
    z, gz = dehnen(ausgleichen(s, sr), sr, g-a, .12*HELL, 1.0*HELL, melodie); ablegen(z, sr, "zug_"+silbe, ausklang=.22)
    print(silbe, "langsam", round(len(l)/sr/HELL, 2), "Grenze", round(gl/sr/HELL if gl > 9 else gl/HELL, 2), "zug", round(len(z)/sr/HELL, 2))
if len(sys.argv) > 3: sys.exit()
for name, (datei, a, b) in dict(a=("../sprache/l_a_4", 1.70, 2.33), o=("../abc/z3_5", 3.04, 3.30), m=("../abc/z3_5", 1.12, 1.52),
                                   l=("../neu/f_lo_21", 1.612, 1.646), i=("../neu/z_li_21", 2.07, 2.20), s=("../neu/z_so_33", 1.385, 1.48)).items():
    y, sr = sf.read(f"{AUF}/{datei}.wav")
    if name == "l": y = stehend(y[int(a*sr):int(b*sr)], sr, .9); a, b = 0, .9
    y = ausgleichen(aneinander(y[int(a*sr):int(b*sr)], sr), sr, 1.0)
    schritte = int(np.ceil(np.log(2.6/(len(y)/sr))/np.log(2.9)))          # Praat dehnt je Schritt hoechstens 3fach
    for rest in range(schritte, 0, -1):
        T = len(y)/sr; man = call(parselmouth.Sound(y, sr), "To Manipulation", .005, 120, 500); dt = call("Create DurationTier", "d", 0, T); call(dt, "Add point", 0, (2.6/T)**(1/rest))
        pt = call("Create PitchTier", "p", 0, T)
        for x in np.linspace(0, 1, 90): call(pt, "Add point", x*T, F0*(1+.005*np.sin(2*np.pi*2*x*2)+.004*np.sin(2*np.pi*3*x*2+1)))
        call([man, pt], "Replace pitch tier"); call([man, dt], "Replace duration tier"); y = call(man, "Get resynthesis (overlap-add)").values[0]
    if name == "m":
        F = np.fft.rfft(y); f = np.fft.rfftfreq(len(y), 1/sr); y = np.fft.irfft(F*10**(-.6*np.clip((f-900)/900, 0, 1)), len(y))
    if name == "s":                                            # stimmhaftes s wie in Sonne: Summen plus Zischen im Takt der Stimme
        r = np.random.default_rng(3).normal(0, 1, len(y)); F = np.fft.rfft(r); f = np.fft.rfftfreq(len(y), 1/sr)
        r = np.fft.irfft(F*np.exp(-((f-6200)/1700)**2), len(y)); r *= .65+.35*np.sin(2*np.pi*F0*np.arange(len(y))/sr)
        G = np.fft.rfft(y); y = np.fft.irfft(G*10**(-.5*np.clip((f-500)/500, 0, 1)), len(y)); y = y/np.sqrt(np.mean(y**2))+r/np.sqrt(np.mean(r**2))*1.1
    y = ausgleichen(y, sr, 1.0)[int(.15*sr):int(-.15*sr)]; ue = int(.35*sr)      # Ende in den Anfang ueberblenden
    # Phasenlage suchen, damit beim Ueberblenden nichts ausloescht
    p = int(sr/F0); v = max(range(0, 2*p), key=lambda d: float(np.dot(y[len(y)-ue-d:len(y)-d], y[:ue]))); y = y[:len(y)-v]
    w = np.sin(np.linspace(0, np.pi/2, ue))**2; k = y[ue:].copy(); k[-ue:] = y[-ue:]*(1-w)+y[:ue]*w
    k = k/np.sqrt(np.mean(k**2))*(.11 if name == "m" else .12); schreiben(np.clip(k, -.97, .97), sr, "halt_"+name)
    if name not in "ao":                                       # m ersetzt den schwaecheren Platzhalter aus laute_platzhalter.py
        l = k[:int(1.2*HELL*sr)]; x = np.arange(len(l))/sr; schreiben(np.concatenate([np.zeros(int(.02*sr)), l*np.clip(x/.08, 0, 1)*np.clip((len(l)/sr-x)/.28, 0, 1), np.zeros(int(.05*sr))]), sr, "laut_"+name)
    print("halt", name, round(len(k)/sr/HELL, 2))
