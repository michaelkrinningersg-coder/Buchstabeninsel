"""Vorlaeufige Laute E, N, T, R, F, P (laut_) und die gehaltenen Laute fuer die Rutsche (halt_e, halt_n, halt_r, halt_f).

Nur Platzhalter, bis die selbst gesprochenen Laute da sind. E und N werden aus Woertern gedehnt, T und P sind der Luftstoss am
Wortanfang, F ist gefaerbtes Rauschen, R eine im Takt der Zunge unterbrochene Stimme. 
Aufruf: python3 laute_gruppe2.py <repo> n=nase,.015,.075 t=tisch,.02,.10 p=pirat,.01,.095 en=silbe_en,.05,.15
"""
import subprocess, sys, librosa, numpy as np, parselmouth, soundfile as sf
from parselmouth.praat import call
R = sys.argv[1] + "/toene/sprache/"; F0 = 226.0*1.14; SR = 44100; rng = np.random.default_rng(7)
E = {k: v for k, v in (z.split("=") for z in sys.argv[2:])}               # Laut=Datei,von,bis (s); en: nur halt_en, das kurze e fuer die Silbe EN


def schreiben(y, name, q="5"):
    sf.write("s.wav", np.clip(y, -.97, .97), SR); subprocess.run(["ffmpeg", "-loglevel", "error", "-y", "-i", "s.wav", "-af", "highpass=f=80", "-ar", "44100", "-c:a", "libvorbis", "-q:a", q, R+name+".ogg"], check=True)


def gleich(y, st=1.0):
    k = int(.03*SR); h = np.sqrt(np.convolve(y**2, np.hanning(2*k)/np.hanning(2*k).sum(), "same")); return y*(np.maximum(h, h.max()*.08)/h.max())**-st


def filtern(y, kurve):
    F = np.fft.rfft(y); f = np.fft.rfftfreq(len(y), 1/SR); return np.fft.irfft(F*kurve(f), len(y))


def laden(wort): return librosa.load(R+(wort if "_" in wort else "wort_"+wort)+".ogg", sr=SR)[0].astype(np.float64)


def stehend(wort, a, b, dauer=2.6):
    """Kurzes Stueck eines gesprochenen Lauts: Obertoene messen und als ruhigen langen Ton neu erzeugen."""
    y = laden(wort); s = y[int(a*SR):int(b*SR)]
    f = parselmouth.Sound(s, SR).to_pitch_ac(time_step=.004, pitch_floor=170, pitch_ceiling=450).selected_array["frequency"]; f0 = float(np.median(f[f > 0]))
    x = np.arange(len(s))/SR; w = s*np.hanning(len(s)); t = np.arange(int(dauer*SR))/SR
    lang = lambda g: np.interp(t, np.arange(0, dauer+1/g, 1/g), rng.normal(0, 1, len(np.arange(0, dauer+1/g, 1/g)))); ph = 2*np.pi*np.cumsum(F0*(1+.004*lang(5)+.002*lang(20)))/SR; o = np.zeros(len(t))
    fr = np.array([k*f0 for k in range(1, int(8000/f0))]); am = np.array([abs(np.sum(w*np.exp(-2j*np.pi*q*x))) for q in fr])
    for k in range(1, int(8000/F0)): o += np.interp(k*F0, fr, am)*(1+.10*lang(5))*np.cos(k*ph+rng.uniform(0, 6))
    print(wort, "f0", round(f0)); return o/np.sqrt(np.mean(o**2))


def ablegen(y, name, pegel):
    y = gleich(y)[int(.12*SR):-int(.12*SR)]; ue = int(.3*SR); p = int(SR/F0); v = max(range(0, 2*p), key=lambda d: float(np.dot(y[len(y)-ue-d:len(y)-d], y[:ue]))); y = y[:len(y)-v]
    w = np.sin(np.linspace(0, np.pi/2, ue))**2; k = y[ue:].copy(); k[-ue:] = y[-ue:]*(1-w)+y[:ue]*w; k = k/np.sqrt(np.mean(k**2))*pegel; schreiben(k, "halt_"+name)
    if len(name) > 1: return                              # nur zum Rutschen, z. B. halt_en
    l = k[:int(1.2*SR)]; x = np.arange(len(l))/SR; schreiben(np.concatenate([np.zeros(int(.02*SR)), l*np.clip(x/.07, 0, 1)*np.clip((len(l)/SR-x)/.26, 0, 1), np.zeros(int(.05*SR))]), "laut_"+name)


for z, q in E.items():
    wort, a, b = q.split(","); a, b = float(a), float(b)
    if z in "tp":                                                          # nur der Luftstoss, vor der Stimme aufhoeren
        y = laden(wort); s = y[int(a*SR):int(b*SR)].copy(); r = int(.002*SR); s[:r] *= np.linspace(0, 1, r); r = int(.03*SR); s[-r:] *= np.linspace(1, 0, r)
        s = s/np.abs(s).max()*.55; schreiben(np.concatenate([np.zeros(int(.03*SR)), s, np.zeros(int(.12*SR))]), "laut_"+z)
    else:
        o = stehend(wort, a, b)
        if z == "n": o = filtern(o, lambda f: 10**(-.45*np.clip((f-1100)/900, 0, 1.4)))
        ablegen(o, z, .11 if z == "n" else .12)
n = int(2.6*SR); t = np.arange(n)/SR
# E wie in Esel: aus Woertern gedehnt klingt es bei hoher Stimme wie I, deshalb mit den Klangfarben des langen e aufgebaut
o = np.zeros(n); ph = 2*np.pi*np.cumsum(F0*(1+.004*np.interp(t, np.arange(0, 3, .2), rng.normal(0, 1, 15))))/SR
for k in range(1, 32):
    q = k*F0; o += (1/(1+((q-547)/130)**2)+.22/(1+((q-2679)/190)**2)+.12/(1+((q-3760)/260)**2)+.004)*np.cos(k*ph+rng.uniform(0, 6))
ablegen(o/np.sqrt(np.mean(o**2)), "e", .12)
r = rng.normal(0, 1, n); f = filtern(r, lambda f: np.clip((f-900)/1600, 0, 1)*np.exp(-np.clip(f-8500, 0, None)/2500)*(1+.7*np.exp(-((f-7200)/2200)**2))); ablegen(f/np.sqrt(np.mean(f**2)), "f", .07)
# R: Stimme mit den Klangfarben eines offenen Zaepfchen-r, 24-mal je Sekunde vom Zaepfchen unterbrochen
ph = 2*np.pi*np.cumsum(F0*(1+.004*np.interp(t, np.arange(0, 3, .2), rng.normal(0, 1, 15))))/SR; o = np.zeros(n)
for k in range(1, 28):
    q = k*F0; o += (1/(1+((q-560)/170)**2)+.55/(1+((q-1250)/200)**2)+.18/(1+((q-2700)/320)**2)+.01)/k**.35*np.cos(k*ph+rng.uniform(0, 6))
ns = filtern(rng.normal(0, 1, n), lambda f: np.exp(-((f-1350)/520)**2)+.25*np.exp(-((f-3000)/700)**2)); takt = .5+.5*np.sin(2*np.pi*(24*t+.15*np.sin(2*np.pi*1.7*t)))
o = o/np.sqrt(np.mean(o**2))*(.30+.70*takt**.7)+ns/np.sqrt(np.mean(ns**2))*.55*(1-.55*takt); y = o[int(.1*SR):]; ue = int(.25*SR)
# Schleife genau auf ganze Zungenschlaege legen, nicht glattbuegeln
ablegen_r = y[:int(2.0*SR)]; per = int(SR/24); L = (len(ablegen_r)-ue)//per*per; w = np.sin(np.linspace(0, np.pi/2, ue))**2; k = ablegen_r[ue:ue+L].copy(); k[-ue:] = ablegen_r[L:L+ue]*(1-w)+ablegen_r[:ue]*w
k = k/np.sqrt(np.mean(k**2))*.11; schreiben(k, "halt_r"); l = k[:int(1.0*SR)]; x = np.arange(len(l))/SR; schreiben(np.concatenate([np.zeros(int(.02*SR)), l*np.clip(x/.05, 0, 1)*np.clip((len(l)/SR-x)/.22, 0, 1), np.zeros(int(.05*SR))]), "laut_r")
# langsam_fa und langsam_fe aus silben_bauen.py: gedehntes Rauschen summt, deshalb das gleichmaessige f davorsetzen
for s in ("fa", "fe"):
    f = librosa.load(R+"halt_f.ogg", sr=SR)[0][:int(.82*SR)]; z = librosa.load(R+f"zug_{s}.ogg", sr=SR)[0]; k = int(.01*SR); e = [np.sqrt((z[i:i+k]**2).mean()) for i in range(0, len(z)-k, k)]
    z = z[next(i for i, v in enumerate(e) if v > max(e)*.35)*k-int(.02*SR):]; ue = int(.05*SR); f = f*np.clip(np.arange(len(f))/(.08*SR), 0, 1); w = np.linspace(0, 1, ue)
    schreiben(np.concatenate([np.zeros(int(.02*SR)), f[:-ue], f[-ue:]*(1-w)+z[:ue]*w, z[ue:]]), "langsam_"+s)
