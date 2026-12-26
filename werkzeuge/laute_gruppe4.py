"""Vorlaeufige Laute J, Z, SCH, EI, AU sowie X (ks) und Q (kw).

Nur Platzhalter, bis die selbst gesprochenen Laute da sind. SCH ist Rauschen mit der gemessenen Klangfarbe des gesprochenen Lauts,
Z und X sind ein Luftstoss mit angehaengtem scharfem S, EI und AU werden aus einem Wort gedehnt, J ist ein I mit leisem Reiben.
Aufruf: python3 laute_gruppe4.py <repo> sch=schuh,.06,.17 s=eis,.45,.56 t=tisch,.03,.08 k=koffer,.03,.10 ei=eis,.14,.42 au=auge,.05,.25
"""
import os, sys
exec(open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "laute_gruppe2.py")).read().split("for z, q in E.items():")[0])
def stelle(z):
    wort, a, b = E[z].split(","); return laden(wort)[int(float(a)*SR):int(float(b)*SR)].copy()


def rauschen(vorbild, dauer):
    """Gleichmaessiges Rauschen mit derselben Klangfarbe wie das Vorbild."""
    n = 1024; w = np.hanning(n); p = np.mean([np.abs(np.fft.rfft(vorbild[i:i+n]*w))**2 for i in range(0, len(vorbild)-n, 256)], 0)**.5
    p = np.convolve(np.pad(p, 6, "edge"), np.hanning(13)/np.hanning(13).sum(), "valid"); f0 = np.fft.rfftfreq(n, 1/SR); m = int((dauer+.2)*SR)
    y = filtern(rng.normal(0, 1, m), lambda f: np.interp(f, f0, p)*np.clip((f-900)/900, 0, 1)); y = y[int(.1*SR):int(.1*SR)+int(dauer*SR)]; return y/np.sqrt(np.mean(y**2))


def huelle(y, ein, aus):
    t = np.arange(len(y))/SR; return y*np.clip(t/ein, 0, 1)*np.clip((len(y)/SR-t)/aus, 0, 1)


def fertig(y, name, vorn=.03, hinten=.08): schreiben(np.concatenate([np.zeros(int(vorn*SR)), y, np.zeros(int(hinten*SR))]), "laut_"+name)


fertig(huelle(rauschen(stelle("sch"), 1.15), .09, .28)*.085, "sch")
scharf = rauschen(stelle("s"), .5)
for name, stoss in (("z", "t"), ("x", "k")):
    s = stelle(stoss); s = huelle(s/np.abs(s).max()*.5, .002, .02); u = int(.012*SR); r = huelle(scharf[:int((.34 if name == "z" else .40)*SR)], .012, .16)*.075
    y = np.zeros(len(s)+len(r)-u); y[:len(s)] += s; y[len(s)-u:] += r; fertig(y, name)
k = stelle("k"); k = huelle(k/np.abs(k).max()*.5, .002, .02); w = librosa.load(R+"laut_w.ogg", sr=SR)[0].astype(np.float64); w = w[int(.09*SR):int(.42*SR)]; w = huelle(w/np.sqrt(np.mean(w**2)), .03, .12)*.10
y = np.zeros(len(k)+len(w)); y[:len(k)] += k; y[len(k):] += w; fertig(y, "q")
for z, dauer in (("ei", .95), ("au", .95)):
    s = parselmouth.Sound(stelle(z), SR); m = call(s, "To Manipulation", .005, 150, 500); d = call("Create DurationTier", "d", 0, s.duration); call(d, "Add point", 0, dauer/s.duration); call([d, m], "Replace duration tier")
    p = call(m, "Extract pitch tier"); mitte = call(p, "Get mean (points)", 0, 0); call(p, "Remove points between", 0, s.duration); call(p, "Add point", 0, mitte*1.05); call(p, "Add point", s.duration, mitte*.93); call([p, m], "Replace pitch tier")
    y = call(m, "Get resynthesis (overlap-add)").values[0]; y = gleich(y, .6); y = huelle(y/np.sqrt(np.mean(y**2)), .02, .22)*.12; fertig(y, z); print(z, "Ton", round(mitte), "Laenge", round(len(y)/SR, 2))
# J: Klangfarben des i, dazu Reiben am Gaumen im Takt der Stimme; halt_j fuer die Rutsche hat dieselbe Tonhoehe wie der Anfang von zug_ja
n = int(2.6*SR); t = np.arange(n)/SR; ph = 2*np.pi*np.cumsum(F0*(1+.004*np.interp(t, np.arange(0, 3, .2), rng.normal(0, 1, 15))))/SR; o = np.zeros(n)
for i in range(1, 30):
    q = i*F0; o += (1/(1+((q-330)/110)**2)+.10/(1+((q-2750)/220)**2)+.09/(1+((q-3500)/300)**2)+.004)*np.cos(i*ph+rng.uniform(0, 6))
r = filtern(rng.normal(0, 1, n), lambda f: np.exp(-((f-3500)/650)**2)+.35*np.exp(-((f-5600)/1200)**2)); r = r/np.sqrt(np.mean(r**2))*(.65+.35*np.cos(ph))
ablegen(o/np.sqrt(np.mean(o**2))+.34*r, "j", .11)
# SCH zum Halten: Rauschen in Schleife, leistungsgleich ueberblendet
y = rauschen(stelle("sch"), 2.6); ue = int(.3*SR); k = y[ue:].copy(); u = np.linspace(0, np.pi/2, ue); k[-ue:] = y[-ue:]*np.cos(u)+y[:ue]*np.sin(u); schreiben(k*.085, "halt_sch")
