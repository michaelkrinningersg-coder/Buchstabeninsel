"""Vorlaeufige Laute U, D, H, K, W, B, G (laut_) und die gehaltenen Laute halt_u, halt_un, halt_w.

Nur Platzhalter, bis die selbst gesprochenen Laute da sind. Baut auf den Funktionen aus laute_gruppe2.py auf.
Aufruf: python3 laute_gruppe3.py <repo> u=silbe_mu,.16,.30 un=silbe_un,.03,.12 w=silbe_wa,.025,.075 d=dino,0,.11 k=koffer,0,.09 b=biene,0,.11 g=gabel,0,.11
"""
import os, sys
exec(open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "laute_gruppe2.py")).read().split("for z, q in E.items():")[0])
for z, q in E.items():
    wort, a, b = q.split(","); a, b = float(a), float(b)
    if z in ("d", "k", "b", "g"):                                            # Verschlusslaut: Luftstoss, bei d, b, g mit einem Hauch Stimme
        y = laden(wort); s = y[int(a*SR):int(b*SR)].copy(); r = int(.002*SR); s[:r] *= np.linspace(0, 1, r); r = int((.03 if z == "k" else .055)*SR); s[-r:] *= np.linspace(1, 0, r)**1.6
        s = s/np.abs(s).max()*.55; schreiben(np.concatenate([np.zeros(int(.03*SR)), s, np.zeros(int(.12*SR))]), "laut_"+z)
    else:
        o = stehend(wort, a, b)
        if z == "w":                                                         # Stimme plus leises Reiben zwischen Zaehnen und Lippe
            n = rng.normal(0, 1, len(o)); n = filtern(n, lambda f: np.clip((f-1200)/1500, 0, 1)*np.exp(-np.clip(f-7000, 0, None)/2500)); t = np.arange(len(o))/SR
            o = filtern(o, lambda f: 10**(-.6*np.clip((f-500)/900, 0, 1.6))); o = o/np.sqrt(np.mean(o**2))+n/np.sqrt(np.mean(n**2))*.32*(.7+.3*np.sin(2*np.pi*F0*t))
        ablegen(o, z, .12)
n = int(.55*SR); t = np.arange(n)/n                                          # H: nur Hauchen, Klangfarbe eines offenen Mundes
h = filtern(rng.normal(0, 1, n), lambda f: (np.exp(-((f-1000)/420)**2)+.7*np.exp(-((f-1900)/500)**2)+.35*np.exp(-((f-3600)/900)**2)+.05)*np.clip(f/500, 0, 1)*np.exp(-np.clip(f-6500, 0, None)/1500))
h = h/np.sqrt(np.mean(h**2))*.10*np.clip(t/.12, 0, 1)*np.clip((1-t)/.6, 0, 1)**1.3; schreiben(np.concatenate([np.zeros(int(.03*SR)), h, np.zeros(int(.08*SR))]), "laut_h")
