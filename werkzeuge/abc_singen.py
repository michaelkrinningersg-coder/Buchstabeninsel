"""ABC-Lied aus einzeln gesprochenen Buchstaben zusammensetzen.

gesungen:   jeder Buchstabe wird mit PSOLA (Praat) auf Tonhoehe und Notenlaenge gezogen
gesprochen: die Buchstaben bleiben unveraendert gesprochen und sitzen im Takt, die Melodie spielen die Instrumente
Melodie: alte Volksweise („Ah! vous dirai-je, maman“, 18. Jh., gemeinfrei). Jeder Buchstabe hat eine eigene Note.
Aufruf: python3 abc_singen.py <aufnahmen> <repo> [gesungen|gesprochen] [vergleichsordner]
"""
import sys, json, subprocess
import os
import numpy as np, soundfile as sf, pyworld as pw, parselmouth
from parselmouth.praat import call
AUF, REPO = sys.argv[1], sys.argv[2]
ART = sys.argv[3] if len(sys.argv) > 3 else "gesungen"        # gesungen | gesprochen
ZIEL = sys.argv[4] if len(sys.argv) > 4 else None             # nur zum Vergleichen: wav in diesen Ordner statt ins Repo
FP = 5.0                       # Vocoder-Raster in ms
FORMANT = 1.14                 # Drachenstimme: etwas kleiner und heller als die Vorlage
SR = 24000
# Ausschnitte (Datei, Anfang, Ende in s), mit Phonemerkennung geprueft
STUECK = {}
def zeile(datei, zeichen, zeiten):
    for z, (a, b) in zip(zeichen, zeiten): STUECK[z] = (datei, a, b)
zeile("z1_5", "ABCDEFG", [(0,.86),(1.12,1.74),(1.90,2.46),(2.70,3.31),(3.38,3.94),(3.95,4.42),(4.58,5.10)])
zeile("z2_21", "HIJK", [(0,.46),(.76,1.20),(1.38,2.06),(2.38,2.88)])
zeile("z3_5", "LMNOP", [(0,.47),(.86,1.50),(1.68,2.25),(2.66,3.30),(3.88,4.40)])
zeile("z4_21", "QRSTUVW", [(0,.50),(.70,1.23),(1.50,2.0),(1.93,2.41),(2.60,3.10),(3.28,3.88),(4.02,4.58)])
zeile("z5_8", ["X","Y","Z","juchhe"], [(0,.52),(.94,1.70),(1.78,2.30),(2.44,3.08)])
TEILE = json.loads(open(f"{AUF}/silbengrenzen.json").read())   # Y -> 3 Silben, juchhe -> 2 Silben
TIEFER = 2**(-3/12)             # A-Dur statt C-Dur: naeher an der Sprechlage, dadurch wird die Stimme viel weniger verbogen
N = {k: f*TIEFER for k, f in dict(C=261.63, D=293.66, E=329.63, F=349.23, G=392.0, A=440.0).items()}
MEL = ["CCGGAAG", "FFEEDDC", "GGFFEED", "GGFFEED", "CCGGAAG", "FFEEDDC"]
AKK = ["CCFC", "FCGC", "CFCG", "CFCG", "CCFC", "FCGC"]
TEXT = list("ABCDEFG") + list("HIJKLMN") + list("OPQRSTU") + ["V","W","X","Y1","Y2","Y3","Z"] + [""]*7 + [""]*5 + ["juch","he"]


def laden(z):
    if z[:1] == "Y" and len(z) == 2: d, a, b = STUECK["Y"][0], *TEILE["Y"][int(z[1])-1]
    elif z in ("juch", "he"): d, a, b = STUECK["juchhe"][0], *TEILE["juchhe"][0 if z == "juch" else 1]
    else: d, a, b = STUECK[z]
    y, sr = sf.read(f"{AUF}/{d}.wav"); assert sr == SR
    y = y[int(a*sr):int(b*sr)].astype(np.float64); r = int(.008*sr)
    y[:r] *= np.linspace(0, 1, r); y[-r:] *= np.linspace(1, 0, r)
    k = int(.005*sr); e = np.array([np.sqrt((y[i:i+k]**2).mean()) for i in range(0, len(y)-k, k)])
    an = np.where(e > e.max()*.05)[0]; y = y[max(an[0]-2, 0)*k:(an[-1]+3)*k]
    return y / np.sqrt(np.mean(y[np.abs(y) > np.abs(y).max()*.1]**2)) * .1


def analyse(y):
    """Stimmhaften Kern der Silbe finden: Vokaleinsatz v, Ende b (in s)."""
    f0, t = pw.harvest(y, SR, f0_floor=110, f0_ceil=500, frame_period=FP)
    e = np.array([np.sqrt((y[max(int((i*FP-4)/1000*SR),0):int((i*FP+4)/1000*SR)+1]**2).mean()) for i in range(len(f0))])
    st = f0 > 0; lauf, best = 0, (0, 0)
    for i in range(len(st)+1):
        if i < len(st) and (st[i] or (i+1 < len(st) and st[i+1]) or (i+2 < len(st) and st[i+2] and i and st[i-1])): lauf += 1
        else:
            if lauf > best[1]-best[0]: best = (i-lauf, i)
            lauf = 0
    a, b = best; kern = np.where(e[a:b] > e[a:b].max()*.35)[0]
    return (a+kern[0])*FP/1000, b*FP/1000


ZUF = np.random.default_rng(12)


def singen(z, f, dauer, vorher, cache={}):
    """Eine Note. Alles wird um FORMANT laenger und tiefer erzeugt und dann schneller abgespielt: kleine, helle Stimme."""
    if z not in cache: y = laden(z); cache[z] = (y, *analyse(y))
    y, v, b = cache[z]; T = len(y)/SR
    ansatz = min(v, .13); schluss = min(T-b, .16)
    y = y[int((v-ansatz)*SR):int((b+schluss)*SR)]; b = b-v+ansatz; v = ansatz; T = len(y)/SR
    D = dauer*FORMANT
    kern = max(D-schluss, .09); fest = min(.05, (b-v)/3); faktor = max((kern-fest)/(b-v-fest), .3)
    snd = parselmouth.Sound(y, SR); man = call(snd, "To Manipulation", .005, 110, 500)
    dt = call("Create DurationTier", "d", 0, T)
    for t_, x in ((0, 1), (v+fest, 1), (v+fest+.001, faktor), (b-.001, faktor), (b, 1)): call(dt, "Add point", min(max(t_, 0), T), x)
    pt = call("Create PitchTier", "p", 0, T); ziel = f/FORMANT
    phase, drift = ZUF.uniform(0, 6.28), ZUF.uniform(-1, 1, 3)
    for t_ in np.arange(0, T, .005):
        aus = (t_-v) if t_ < v+fest else fest+(t_-v-fest)*faktor if t_ < b else fest+(b-v-fest)*faktor+(t_-b)
        aus /= FORMANT; h = -.7*np.exp(-max(aus, 0)/.035)                                    # kurz von unten anschleifen
        h += .10*(drift[0]*np.sin(2*np.pi*1.3*aus+phase)+drift[1]*np.sin(2*np.pi*2.9*aus))    # kein Mensch haelt exakt
        if dauer > .6: h += .30*np.clip((aus-.32)/.3, 0, 1)*np.sin(2*np.pi*5.3*aus+phase)
        h -= .35*np.clip((aus-(dauer-.09))/.09, 0, 1)
        call(pt, "Add point", t_, ziel*2**(h/12))
    call([man, pt], "Replace pitch tier"); call([man, dt], "Replace duration tier")
    o = call(man, "Get resynthesis (overlap-add)").values[0]
    o = np.interp(np.arange(0, len(o)-1, FORMANT), np.arange(len(o)), o)
    h = np.ones(len(o)); r = int(.035*SR); h[-r:] = np.linspace(1, 0, r); r = int(.006*SR); h[:r] = np.linspace(0, 1, r); o = o*h
    return o/np.sqrt(np.mean(o[np.abs(o) > np.abs(o).max()*.1]**2))*.11, ansatz/FORMANT


def sprechen(z, platz):
    """Buchstabe unveraendert, nur hell wie der Drache. Zu lange werden leicht gestrafft."""
    y = laden(z); v, b = analyse(y); T = len(y)/SR/FORMANT
    if T > platz:
        s = parselmouth.Sound(y, SR); y = call(s, "Lengthen (overlap-add)", 110, 500, max(platz/T, .6)).values[0]; v *= platz/T
    o = np.interp(np.arange(0, len(y)-1, FORMANT), np.arange(len(y)), y)
    return o/np.sqrt(np.mean(o[np.abs(o) > np.abs(o).max()*.1]**2))*.12, min(v, .13)/FORMANT


def floete(f, d):
    x = np.arange(int(d*SR))/SR; h = 1+.004*np.sin(2*np.pi*5*x)*np.clip(x/.3, 0, 1); ph = 2*np.pi*f*np.cumsum(h)/SR
    return (np.sin(ph)+.18*np.sin(2*ph)+.06*np.sin(3*ph))*np.clip(x/.05, 0, 1)*np.clip((d-x)/.09, 0, 1)


def zupf(f, d, hell=.5):
    x = np.arange(int(d*SR))/SR
    return sum(np.sin(2*np.pi*f*k*x)*np.exp(-x*(2.6+k*1.7))*hell**(k-1)/k for k in range(1, 7))*np.clip(x/.003, 0, 1)
def marimba(f, d=.7):
    x = np.arange(int(d*SR))/SR
    return (np.sin(2*np.pi*f*x)*np.exp(-x*6)+.3*np.sin(2*np.pi*f*3.93*x)*np.exp(-x*22))*np.clip(x/.002, 0, 1)


def lied(name, schlag, vor=4):
    ende = (vor+48+4)*schlag+3.2; spur, sing = np.zeros(int(ende*SR)), np.zeros(int(ende*SR))
    def rein(ziel, y, t, p=1.0):
        i = max(int(t*SR), 0); y = y[:len(ziel)-i]; ziel[i:i+len(y)] += y*p
    zufall = np.random.default_rng(2)
    noten, idx, vorher = [], 0, None
    for li, zeile_ in enumerate(MEL):
        for ni, c in enumerate(zeile_):
            t = (vor+li*8+ni)*schlag; lang = (2 if ni == 6 else 1)*schlag; z = TEXT[idx]; idx += 1
            rein(spur, marimba(N[c]*2), t, .05 if z and ART == "gesungen" else .13)
            if ART == "gesprochen": rein(spur, floete(N[c]*2, lang*.92), t, .035)
            if z and ART == "gesprochen":
                if z in ("Y2", "Y3", "he"): continue
                y, an = sprechen(dict(Y1="Y", juch="juchhe").get(z, z), dict(Y1=2.7, juch=1.9).get(z, 1.9 if ni == 6 else .98)*schlag); rein(sing, y, t-an)
                if z != "juch": noten.append(dict(t=round(t, 3), zeichen=z[0]))
            elif z:
                y, an = singen(z, N[c], lang*(.86 if ni == 6 else .93), vorher); rein(sing, y, t-an); vorher = N[c]
                if z not in ("Y2", "Y3", "juch", "he"): noten.append(dict(t=round(t, 3), zeichen=z[0]))
            else: vorher = None
            if li == 4 and ni == 0: noten.append(dict(t=round(t, 3), zeichen=""))
    D = dict(C=(130.81, 261.63, 329.63, 392.0), F=(87.31*2, 261.63, 349.23, 440.0), G=(98.0*2, 246.94, 293.66, 392.0))
    folge = "CG" + "".join(AKK)
    for i, a in enumerate(folge):
        t = i*2*schlag; d = [f*TIEFER for f in D[a]]
        rein(spur, zupf(d[0], 1.6, .35), t, .16)
        for k in d[1:]: rein(spur, zupf(k, 1.2), t+schlag+zufall.uniform(0, .008)+d.index(k)*.012, .055)
        if schlag < .6:
            for k in (.5, 1.5): rein(spur, zupf(d[2], .5), t+k*schlag, .04)
    for i in range(int(vor), vor+48):                                       # leises Rasseln
        x = zufall.normal(0, 1, int(.05*SR))*np.exp(-np.arange(int(.05*SR))/SR*70); rein(spur, np.diff(x, prepend=0), (i+.5)*schlag, .012)
    s = (vor+48)*schlag
    for k, f in enumerate((261.63, 329.63, 392.0, 523.25)): rein(spur, zupf(f*TIEFER, 2.2), s+k*.05, .09)
    y, sr = sf.read(f"{AUF}/ende_3.wav"); y = y/np.abs(y).max()*.42
    h = np.interp(np.arange(0, len(y), FORMANT), np.arange(len(y)), y); rein(sing, h, s+.55)
    if ZIEL: sf.write(f"{ZIEL}/sing_{name}_{ART}.wav", sing/np.abs(sing).max()*.8, SR)
    # kleiner Raum fuer den Gesang
    hall = np.zeros(int(.5*SR)); hall[0] = 1
    for d_, p in ((.023, .16), (.037, .12), (.053, .09), (.079, .06), (.113, .04)): hall[int(d_*SR)] += p
    sing2 = np.convolve(sing, hall)[:len(sing)]
    mix = spur+sing2; mix = np.tanh(mix/np.abs(mix).max()*1.25)*.8
    if ZIEL:
        sf.write(f"{ZIEL}/abc_{name}_{ART}.wav", mix, SR); json.dump(noten, open(f"{ZIEL}/abc_{name}_{ART}.json", "w")); print(name, ART, f"{ende:.1f}s"); return
    sf.write("mix.wav", mix, SR)
    subprocess.run(["ffmpeg","-loglevel","error","-y","-i","mix.wav","-ar","44100","-c:a","libvorbis","-q:a","5",f"{REPO}/toene/abc_{name}.ogg"], check=True)
    k = SR//30; e = np.array([np.sqrt((sing[i:i+k]**2).mean()) for i in range(0, len(sing)-k, k)]); e = np.clip(e/np.percentile(e[e > e.max()*.1], 70), 0, 1)
    json.dump(dict(schlag=schlag, dauer=round(ende, 2), mund_fps=30, noten=noten, mund=[round(float(x), 2) for x in e]), open(f"{REPO}/daten/abc_{name}.json", "w"))
    print(name, f"{ende:.1f}s", len(noten), "Noten")


lied("langsam", .74); lied("schnell", .41)
