"""Erzeugt alle Geraeusche der Szene selbst (keine fremden Tondateien). Aufruf: python3 toene_erzeugen.py <zielordner>"""
import sys, subprocess, tempfile, wave
from pathlib import Path
import numpy as np

SR = 44100
ZIEL = Path(sys.argv[1]); ZIEL.mkdir(parents=True, exist_ok=True)
zufall = np.random.default_rng(7)


def t(d):
    return np.arange(int(SR * d)) / SR


def bandrausch(d, tief, hoch):
    n = int(SR * d)
    s = np.fft.rfft(zufall.normal(0, 1, n))
    f = np.fft.rfftfreq(n, 1 / SR)
    s *= np.exp(-np.clip(tief - f, 0, None) / (tief * .3 + 1)) * np.exp(-np.clip(f - hoch, 0, None) / (hoch * .35))
    x = np.fft.irfft(s, n)
    return x / np.abs(x).max()


def huell(n, an, ab):
    x = np.arange(n) / SR
    return np.clip(x / an, 0, 1) * np.exp(-np.clip(x - an, 0, None) / ab)


def holz(f, d=.7):
    x = t(d)
    return (np.sin(2 * np.pi * f * x) + .35 * np.sin(2 * np.pi * f * 3.93 * x) * np.exp(-x * 18)
            + .12 * np.sin(2 * np.pi * f * 9.2 * x) * np.exp(-x * 40)) * huell(len(x), .003, .16)


def gleit(f0, f1, d, ab=None):
    x = t(d)
    f = f0 * (f1 / f0) ** (x / d)
    return np.sin(2 * np.pi * np.cumsum(f) / SR) * np.clip(x / .008, 0, 1) * np.clip((d - x) / .04, 0, 1)


def misch(*teile):
    n = max(int(v * SR) + len(s) for v, s in teile)
    aus = np.zeros(n)
    for v, s in teile:
        i = int(v * SR); aus[i:i + len(s)] += s
    return aus


def speichern(name, x, pegel=.7):
    x = x / np.abs(x).max() * pegel
    with tempfile.NamedTemporaryFile(suffix=".wav") as f:
        with wave.open(f.name, "wb") as w:
            w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR)
            w.writeframes((x * 32767).astype("<i2").tobytes())
        subprocess.run(["ffmpeg", "-loglevel", "error", "-y", "-i", f.name, "-c:a", "libvorbis", "-q:a", "4",
                        str(ZIEL / f"{name}.ogg")], check=True)


# Schiffsglocke: unharmonische Teiltoene, die verschieden schnell verklingen
x = t(1.6)
speichern("glocke", sum(a * np.sin(2 * np.pi * 880 * k * x) * np.exp(-x * d) for k, a, d in ((1, 1, 2.6), (2.0, .55, 3.4), (2.76, .4, 5), (5.4, .18, 9), (8.9, .07, 16))) * np.clip(x / .002, 0, 1), .55)

# Fasstrommel: tiefer Bauch, kurzes Fell-Patschen, drei Tonhoehen
for i, f in enumerate((98, 116, 138), 1):
    x = t(.6)
    bauch = np.sin(2 * np.pi * np.cumsum(f * (1 + .55 * np.exp(-x * 38))) / SR) * huell(len(x), .002, .15)
    fell = np.sin(2 * np.pi * f * 2.27 * x) * huell(len(x), .002, .06) * .35 + np.sin(2 * np.pi * f * 3.6 * x) * huell(len(x), .001, .035) * .2
    speichern(f"trommel_{i}", bauch + fell + np.pad(bandrausch(.05, 300, 2600) * huell(int(SR * .05), .001, .012), (0, len(x) - int(SR * .05))) * .5, .8)

# Meer: 16 s, nahtlos (Anfang und Ende ueberblendet)
d, u = 18.0, 2.0
x = t(d)
meer = bandrausch(d, 120, 900) * (.35 + .65 * (.5 + .5 * np.sin(2 * np.pi * x / 8 - 1.2)) ** 2)
meer += .35 * bandrausch(d, 1500, 5000) * (.5 + .5 * np.sin(2 * np.pi * x / 8 - 2.0)) ** 4
k = int(u * SR); r = np.linspace(0, 1, k)
kopf = meer[:k] * np.sqrt(r) + meer[-k:] * np.sqrt(1 - r)
speichern("meer", np.concatenate([kopf, meer[k:-k]]), .32)

speichern("plopp", gleit(380, 900, .09), .5)
speichern("huepf", gleit(260, 620, .22) * huell(int(SR * .22), .004, .1), .5)
speichern("landen", bandrausch(.16, 60, 380) * huell(int(SR * .16), .003, .04), .55)
speichern("sand", bandrausch(.75, 900, 4200) * np.sin(np.pi * np.clip(t(.75) / .75, 0, 1)) ** 1.4, .35)
speichern("holz", misch((0, holz(180, .4)), (0, .5 * bandrausch(.05, 200, 1500) * huell(int(SR * .05), .001, .012))), .6)
kn = gleit(95, 150, .5) + .6 * gleit(190, 310, .5)
speichern("knarz", kn * (.5 + .5 * np.sign(np.sin(2 * np.pi * np.cumsum(np.linspace(28, 60, len(kn))) / SR))) * np.hanning(len(kn)), .28)
muenz = [(i * .055, .6 * (np.sin(2 * np.pi * f * t(.5)) + .6 * np.sin(2 * np.pi * f * 1.51 * t(.5))) * huell(int(SR * .5), .001, .09))
         for i, f in enumerate([2637, 3136, 2793, 3520, 3136, 3951])]
speichern("muenzen", misch(*muenz), .4)
speichern("glitzer", misch(*[(i * .07, holz(f, .8)) for i, f in enumerate([1047, 1319, 1568, 2093, 2637])]), .45)
speichern("piep", misch((0, gleit(700, 1100, .12)), (.14, gleit(1100, 850, .1)), (.27, gleit(900, 1500, .16))), .35)
sp = bandrausch(.9, 500, 5000) * huell(int(SR * .9), .02, .2)
speichern("platsch", misch((0, sp), (.02, .5 * gleit(500, 160, .2))), .5)
kr = [(v, (gleit(a, b, .13) + .5 * gleit(a * 2.02, b * 2.02, .13)) * (1 + .5 * np.sin(2 * np.pi * 70 * t(.13))))
      for v, a, b in ((0, 1500, 1050), (.18, 1700, 1150))]
speichern("papagei", misch(*kr), .28)
speichern("rascheln", bandrausch(.8, 1800, 7000) * (.4 + .6 * np.abs(np.sin(2 * np.pi * 7 * t(.8)))) * np.hanning(int(SR * .8)), .3)
speichern("klack", misch(*[(i * .09, holz(900, .12)) for i in range(4)]), .45)
speichern("regenbogen", misch(*[(i * .12, holz(f, 1.0)) for i, f in enumerate([523, 587, 659, 784, 880, 1047])]), .42)
for i, f in enumerate([523, 659, 784]):
    speichern(f"silbe_{i + 1}", holz(f, .8), .6)
speichern("drache", misch((0, gleit(300, 420, .12)), (.14, gleit(420, 330, .1)), (.27, gleit(340, 520, .16)), (.46, gleit(520, 400, .14))), .4)
print("fertig", len(list(ZIEL.glob("*.ogg"))))
