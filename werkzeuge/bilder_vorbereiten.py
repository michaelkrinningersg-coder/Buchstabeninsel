"""Macht aus den Rohbildern spielfertige Bilder: zuschneiden, Gewichtskarten, Bewegungsmasken.

Aufruf: python3 bilder_vorbereiten.py <rohordner> <zielordner>
"""
import sys, json
from pathlib import Path
import cv2
import numpy as np

ROH, ZIEL = Path(sys.argv[1]), Path(sys.argv[2])
ZIEL.mkdir(parents=True, exist_ok=True)


def lesen(name):
    b = cv2.imread(str(ROH / name), cv2.IMREAD_UNCHANGED)
    assert b is not None, name
    if b.shape[2] == 4:
        # lose Kruemel aus dem Freistellen entfernen
        n, lab, st, _ = cv2.connectedComponentsWithStats((b[..., 3] > 6).astype(np.uint8))
        klein = np.isin(lab, [i for i in range(1, n) if st[i, 4] < 1500])
        b[..., 3][klein | (b[..., 3] <= 6)] = 0
    return b


def farbrand(b, runden=6):
    """Farbe unter durchsichtige Randpixel ziehen, damit beim Skalieren kein heller Saum entsteht."""
    rgb, a = b[..., :3].copy(), b[..., 3]
    bekannt = (a > 200).astype(np.uint8)
    kern = np.ones((3, 3), np.uint8)
    for _ in range(runden):
        neu = cv2.dilate(bekannt, kern)
        gew = cv2.blur(bekannt.astype(np.float32), (3, 3))
        sumf = cv2.blur(rgb.astype(np.float32) * bekannt[..., None], (3, 3))
        ziel = (neu > 0) & (bekannt == 0)
        rgb[ziel] = (sumf[ziel] / gew[ziel][:, None]).clip(0, 255).astype(np.uint8)
        bekannt = neu
    return np.dstack([rgb, a])


def vieleck(form, punkte, s, versatz=(0, 0)):
    m = np.zeros(form, np.uint8)
    p = (np.array(punkte, np.float32) * s - np.array(versatz, np.float32)).astype(np.int32)
    cv2.fillPoly(m, [p], 255)
    return m.astype(np.float32) / 255


def figur(name, quelle, varianten, knochen, zielkante, rampe, info):
    """knochen: Liste (name, vieleck in 1000er-Koordinaten, weichheit[, oberteil]). Reihenfolge = Knochen 2..7.

    Mit oberteil (z. B. Unterarm am Arm) teilt das Vieleck nur die Flaeche des Oberteils auf."""
    b = lesen(quelle)
    s = b.shape[0] / 1000
    ys, xs = np.where(b[..., 3] > 12)
    rand = 24
    x0, x1 = max(xs.min() - rand, 0), min(xs.max() + rand, b.shape[1])
    y0, y1 = max(ys.min() - rand, 0), min(ys.max() + rand, b.shape[0])
    f = zielkante / (y1 - y0)
    gr = (round((x1 - x0) * f), zielkante)

    def ablegen(bild, datei):
        aus = cv2.resize(farbrand(bild)[y0:y1, x0:x1], gr, interpolation=cv2.INTER_AREA)
        cv2.imwrite(str(ZIEL / datei), aus)

    if info.get("vorher"):
        b = info["vorher"](b, s)
    ablegen(b, f"{name}.png")
    for vn, vq in varianten.items():
        ablegen(lesen(vq), f"{name}_{vn}.png")

    # Gewichte: 0 = Boden (steht fest), 1 = Rumpf, 2..7 = Teile
    h, w = b.shape[:2]
    yy = np.arange(h, dtype=np.float32)[:, None].repeat(w, 1) / s
    rumpf = np.clip((rampe[0] - yy) / (rampe[0] - rampe[1]), 0, 1)
    rumpf = rumpf * rumpf * (3 - 2 * rumpf)
    teile = []
    for eintrag in knochen:
        form, weich = eintrag[1], eintrag[2]
        m = form(b.shape[:2], s) if callable(form) else vieleck(b.shape[:2], form, s)
        k = int(weich * s) | 1
        teile.append(cv2.GaussianBlur(m, (k * 2 + 1, k * 2 + 1), weich * s / 2))
    # spaetere Knochen (z. B. Unterarm) haben Vorrang vor frueheren (Oberarm)
    namen = [k[0] for k in knochen]
    unter = {i: namen.index(k[3]) for i, k in enumerate(knochen) if len(k) > 3}
    rest = np.ones((h, w), np.float32)
    gew = [None] * 8
    for i in range(len(teile) - 1, -1, -1):
        if i in unter:
            continue
        ganz = teile[i] * rest
        rest = rest * (1 - teile[i])
        for u, o in unter.items():
            if o == i:
                gew[u + 2] = ganz * teile[u]
                ganz = ganz * (1 - teile[u])
        gew[i + 2] = ganz
    for i in range(8):
        if gew[i] is None:
            gew[i] = np.zeros((h, w), np.float32)
    gew[1], gew[0] = rest * rumpf, rest * (1 - rumpf)
    klein = (max(gr[0] // 2, 1), max(gr[1] // 2, 1))
    kan = [cv2.resize(g[y0:y1, x0:x1], klein, interpolation=cv2.INTER_AREA) for g in gew]
    for n, idx in (("a", (0, 1, 2, 3)), ("b", (4, 5, 6, 7))):
        # nur RGB nutzen: Alpha wuerde beim Import veraendert. Knochen 0 ergibt sich als Rest.
        pass
    # drei RGB-Karten: (1,2,3) (4,5,6) (7,-,-)
    for n, idx in (("a", (1, 2, 3)), ("b", (4, 5, 6)), ("c", (7, None, None))):
        lage = [np.zeros(klein[::-1], np.float32) if i is None else kan[i] for i in idx]
        cv2.imwrite(str(ZIEL / f"{name}_gewicht_{n}.png"), (np.dstack(lage[::-1]) * 255).round().astype(np.uint8))
    umr = lambda p: [round((p[0] * s - x0) * f, 1), round((p[1] * s - y0) * f, 1)]
    return {"groesse": list(gr), "punkte": {k: umr(v) for k, v in info["punkte"].items()},
            "massstab": round(s * f, 5)}


def roboter_ohne_augen(b, s):
    """Gemalte Augen entfernen, das Spiel zeichnet bewegliche Augen darueber."""
    b = b.copy()
    schirm = vieleck(b.shape[:2], [(352, 275), (540, 272), (585, 330), (560, 428), (420, 415), (345, 375)], s) > 0
    hell = b[..., :3].max(2) > 95
    m = np.zeros(b.shape[:2], np.uint8)
    for (cx, cy, rx, ry) in ((392, 336, 33, 41), (516, 357, 43, 45)):
        cv2.ellipse(m, (int(cx * s), int(cy * s)), (int(rx * s), int(ry * s)), 0, 0, 360, 255, -1)
    m[~schirm] = 0
    glatt = cv2.inpaint(b[..., :3], m, 7, cv2.INPAINT_TELEA)
    glatt = cv2.GaussianBlur(glatt, (0, 0), 6)
    korn = np.random.default_rng(3).normal(0, 2.2, b.shape[:2])[..., None]
    weich = cv2.GaussianBlur(m.astype(np.float32) / 255, (0, 0), 2)[..., None]
    b[..., :3] = (b[..., :3] * (1 - weich) + (glatt + korn) * weich).clip(0, 255).astype(np.uint8)
    return b


def dinge(quelle, namen, kante, reihen=2, zu=25):
    b = lesen(quelle)
    a = (b[..., 3] > 40).astype(np.uint8)
    a = cv2.morphologyEx(a, cv2.MORPH_CLOSE, np.ones((zu, zu), np.uint8))
    n, lab, st, mitte = cv2.connectedComponentsWithStats(a)
    gross = sorted([i for i in range(1, n) if st[i, 4] > 9000], key=lambda i: -st[i, 4])[:len(namen)]
    gross.sort(key=lambda i: (reihen == 2 and mitte[i][1] > b.shape[0] / 2, mitte[i][0]))
    assert len(gross) == len(namen), len(gross)
    aus = {}
    for i, name in zip(gross, namen):
        x, y, w, h = st[i, :4]
        r = 8
        x0, y0, x1, y1 = max(x - r, 0), max(y - r, 0), min(x + w + r, b.shape[1]), min(y + h + r, b.shape[0])
        teil = b[y0:y1, x0:x1].copy()
        teil[lab[y0:y1, x0:x1] != i, 3] = 0
        f = min(1.0, kante / max(teil.shape[:2]))
        teil = cv2.resize(farbrand(teil), None, fx=f, fy=f, interpolation=cv2.INTER_AREA)
        cv2.imwrite(str(ZIEL / f"{name}.png"), teil)
        aus[name] = [teil.shape[1], teil.shape[0]]
    return aus


def strand():
    b = cv2.resize(lesen("bg.png")[..., :3], (2160, 1220), interpolation=cv2.INTER_AREA)
    cv2.imwrite(str(ZIEL / "strand.png"), b)
    s = 2160 / 1200
    form = b.shape[:2]
    hsv = cv2.cvtColor(b, cv2.COLOR_BGR2HSV)
    H, S, V = cv2.split(hsv)
    grob = vieleck(form, [(526, 345), (560, 322), (690, 312), (800, 305), (985, 296), (915, 318), (1000, 342),
                          (1200, 352), (1200, 445), (1065, 443), (880, 440), (760, 412), (640, 385), (545, 362)], s)
    blau = ((H > 78) & (H < 112) & (S > 45)).astype(np.uint8)
    schaum = ((V > 205) & (S < 70)).astype(np.uint8)
    meer = ((blau | schaum) * (grob > 0)).astype(np.uint8)
    meer = cv2.morphologyEx(meer, cv2.MORPH_CLOSE, np.ones((13, 13), np.uint8))
    meer = cv2.morphologyEx(meer, cv2.MORPH_OPEN, np.ones((7, 7), np.uint8)).astype(np.float32)
    fall = vieleck(form, [(655, 210), (688, 214), (706, 300), (672, 300), (660, 255)], s)
    laub = ((H > 25) & (H < 80) & (S > 40)).astype(np.float32)
    laub *= np.clip(vieleck(form, [(45, 150), (400, 170), (400, 320), (130, 345), (0, 340), (0, 200)], s)
                    + vieleck(form, [(985, 140), (1200, 120), (1200, 285), (985, 290)], s)
                    + vieleck(form, [(1055, 340), (1200, 340), (1200, 510), (1000, 500), (1060, 440)], s)
                    + vieleck(form, [(0, 310), (190, 330), (190, 500), (0, 445)], s), 0, 1)
    # Uferstreifen: breite weiche Zone entlang der Wasserkante
    kante = np.zeros(form, np.uint8)
    ufer = [(527, 342), (560, 358), (640, 382), (700, 396), (760, 411), (820, 424), (880, 434), (960, 440), (1060, 442)]
    cv2.polylines(kante, [(np.array(ufer) * s).astype(np.int32)], False, 255, int(16 * s))
    kante = kante.astype(np.float32) / 255
    g = lambda m, r: cv2.GaussianBlur(m, (0, 0), r)
    cv2.imwrite(str(ZIEL / "strand_maske.png"),
                (np.dstack([g(laub, 5), g(fall, 5), g(meer, 6)]) * 255).astype(np.uint8))
    cv2.imwrite(str(ZIEL / "strand_ufer.png"), (g(kante, 12) * 255).clip(0, 255).astype(np.uint8))


def kleinkram():
    """Schatten, Muenze und Teilchen."""
    def weich(w, h, farbe, staerke, schaerfe):
        yy, xx = np.mgrid[0:h, 0:w].astype(np.float32)
        r = np.hypot((xx - w / 2 + .5) / (w / 2), (yy - h / 2 + .5) / (h / 2))
        a = np.clip(1 - r, 0, 1) ** schaerfe * staerke
        return np.dstack([np.full((h, w), c, np.uint8) for c in farbe] + [(a * 255).astype(np.uint8)])
    cv2.imwrite(str(ZIEL / "schatten.png"), weich(360, 200, (38, 62, 96), .62, .8))
    cv2.imwrite(str(ZIEL / "tupfen.png"), weich(64, 64, (255, 255, 255), 1, 1.3))
    cv2.imwrite(str(ZIEL / "schein.png"), weich(512, 512, (255, 255, 255), 1, .9))
    k = 512                                            # heller Blick durchs Glas: Himmel oben, Wiese unten
    yy, xx = np.mgrid[0:k, 0:k].astype(np.float32); r = np.hypot(xx - k/2, yy - k/2)
    t = np.clip((yy / k - .5) / .35, 0, 1)[..., None]
    glas = np.array([240, 226, 196], np.float32) * (1 - t) + np.array([168, 214, 196], np.float32) * t
    glas = glas * (1 - .22 * np.clip(r / (k/2) - .55, 0, 1))[..., None]
    glas += cv2.GaussianBlur(np.random.default_rng(5).normal(0, 40, (k, k)), (0, 0), 9)[..., None]
    cv2.imwrite(str(ZIEL / "linse.png"), np.dstack([glas.clip(0, 255), np.clip(k/2 - r, 0, 1) * 255]).astype(np.uint8))
    n = 192
    m = np.zeros((n, n, 4), np.uint8)
    for r, f in ((92, (24, 96, 150)), (86, (60, 176, 236)), (68, (40, 140, 205)), (63, (92, 206, 250))):
        cv2.circle(m, (n // 2, n // 2), r, (*f, 255), -1, cv2.LINE_AA)
    cv2.ellipse(m, (74, 66), (30, 14), -40, 0, 360, (190, 240, 255, 255), -1, cv2.LINE_AA)
    korn = cv2.GaussianBlur(np.random.default_rng(1).normal(0, 26, (n, n)), (0, 0), 3)[..., None]
    m[..., :3] = (m[..., :3] + korn).clip(0, 255).astype(np.uint8)
    cv2.imwrite(str(ZIEL / "muenze.png"), cv2.resize(m, (96, 96), interpolation=cv2.INTER_AREA))
    st = np.zeros((256, 256), np.uint8)
    p = [(128 + (120 if i % 2 == 0 else 34) * np.cos(np.pi * i / 4 - np.pi / 2),
          128 + (120 if i % 2 == 0 else 34) * np.sin(np.pi * i / 4 - np.pi / 2)) for i in range(8)]
    cv2.fillPoly(st, [np.array(p, np.int32)], 255, cv2.LINE_AA)
    st = cv2.resize(cv2.GaussianBlur(st, (0, 0), 3), (64, 64), interpolation=cv2.INTER_AREA)
    cv2.imwrite(str(ZIEL / "stern.png"), np.dstack([np.full((64, 64), 255, np.uint8)] * 3 + [st]))


def rutsche():
    """Rutsche in zwei Lagen: ganzes Bild und vordere Wange, dazwischen rutscht der Pinguin.

    Punkte sind an einem Hilfsraster abgelesen; roh = Punkt * 4/3 + (120, 130)."""
    b = farbrand(lesen("rutsche.png"))
    wange = [(586, 212), (620, 212), (680, 222), (740, 248), (800, 285), (860, 330), (920, 385), (980, 445), (1040, 512),
             (1100, 580), (1160, 642), (1220, 695), (1262, 725), (1340, 765), (1420, 795), (1500, 820), (1580, 838), (1618, 848),
             (1636, 870), (1636, 925), (1600, 934), (1450, 902), (1350, 862), (1275, 822), (1200, 767), (1120, 702), (1030, 612),
             (940, 512), (880, 447), (800, 387), (750, 357), (700, 332), (620, 312), (586, 292)]
    weg = [(660, 238), (720, 246), (790, 268), (860, 302), (920, 348), (985, 405), (1040, 455), (1090, 505), (1135, 555), (1190, 605),
           (1250, 652), (1310, 692), (1385, 735), (1465, 772), (1545, 802), (1640, 830), (1740, 855)]
    x0, y0, x1, y1 = 150, 140, 2580, 1400
    f = 1300 / (x1 - x0)
    roh = lambda p: np.array(p, np.float32) * 4 / 3 + (120, 130)
    m = np.zeros(b.shape[:2], np.uint8)
    cv2.fillPoly(m, [(roh(wange) * 8).astype(np.int32)], 255, cv2.LINE_AA, 3)
    vorn = b.copy()
    vorn[..., 3] = (vorn[..., 3].astype(np.float32) * m / 255).astype(np.uint8)
    gr = (1300, round((y1 - y0) * f))
    for name, bild in (("rutsche", b), ("rutsche_vorn", vorn)):
        cv2.imwrite(str(ZIEL / f"{name}.png"), cv2.resize(bild[y0:y1, x0:x1], gr, interpolation=cv2.INTER_AREA))
    return {"groesse": list(gr), "weg": [[round(float(v), 1) for v in (roh(q) - (x0, y0)) * f] for q in weg]}


if __name__ == "__main__":
    daten = {}
    strand()
    kopf_d = [(340, 100), (740, 100), (740, 452), (600, 458), (520, 462), (440, 470), (405, 440), (392, 400), (350, 350)]
    daten["drache"] = figur("drache", "drache.png", {"zu": "drache_zu.png", "auf": "drache_auf.png"}, [
        ("kopf", kopf_d, 26),
        ("arm_r", [(606, 466), (660, 478), (720, 515), (820, 510), (820, 720), (735, 700), (692, 650), (658, 604), (640, 575), (620, 535)], 24),
        ("arm_l", [(285, 570), (345, 565), (405, 515), (470, 505), (478, 560), (440, 620), (400, 655), (340, 675), (285, 650)], 22),
        ("fluegel", [(140, 490), (330, 340), (356, 360), (384, 398), (424, 462), (430, 505), (388, 556), (330, 578), (230, 575), (140, 525)], 12),
        ("schwanz", [(140, 570), (215, 590), (300, 640), (352, 668), (352, 800), (250, 755), (140, 660)], 26),
        ("schwanzspitze", [(140, 570), (215, 590), (258, 630), (225, 735), (140, 660)], 34),
    ], 1040, (835, 640), {"punkte": {
        "boden": (510, 850), "rumpf": (505, 800), "kopf": (515, 462), "arm_r": (616, 526), "arm_l": (452, 520),
        "fluegel": (418, 502), "schwanz": (352, 725), "schwanzspitze": (240, 680), "maul": (690, 415),
        "lid_oben": (500, 235), "lid_unten": (500, 330), "trennung": (500, 345)}})
    daten["roboter"] = figur("roboter", "robo.png", {}, [
        ("kopf", [(290, 100), (720, 100), (720, 478), (540, 484), (455, 474), (290, 440)], 7),
        ("antenne", [(538, 110), (630, 110), (630, 200), (574, 212), (538, 204)], 5),
        ("arm_l", [(385, 488), (396, 500), (377, 530), (370, 560), (365, 590), (362, 612), (363, 640), (356, 668),
                   (352, 725), (340, 745), (250, 775), (255, 640), (308, 570), (332, 545), (332, 500), (358, 484)], 3),
        ("unterarm_l", [(200, 520), (300, 565), (326, 580), (360, 604), (400, 640), (400, 800), (200, 800)], 5, "arm_l"),
        ("arm_r", [(592, 525), (600, 514), (625, 500), (662, 510), (684, 560), (720, 598), (740, 640), (740, 785),
                   (622, 785), (629, 700), (630, 620), (626, 596), (620, 588), (600, 575), (590, 550)], 3),
        ("unterarm_r", [(600, 632), (640, 612), (682, 598), (760, 570), (800, 800), (600, 800)], 5, "arm_r"),
    ], 960, (795, 742), {"vorher": roboter_ohne_augen, "punkte": {
        "boden": (490, 830), "rumpf": (490, 770), "kopf": (495, 488), "antenne": (552, 208), "arm_l": (366, 532),
        "unterarm_l": (343, 592), "arm_r": (625, 546), "unterarm_r": (660, 606), "auge_l": (392, 336), "auge_r": (516, 357)}})
    daten["pinguin"] = figur("pinguin", "ping.png", {"zu": "ping_zu.png"}, [
        ("kopf", [(290, 90), (700, 90), (690, 270), (672, 402), (590, 418), (440, 442), (335, 424), (290, 360)], 20),
        ("knoten", [(676, 262), (720, 235), (840, 245), (840, 300), (790, 415), (700, 402), (680, 340)], 7),
        ("arm_l", [(90, 320), (190, 320), (250, 395), (322, 412), (312, 500), (288, 566), (190, 566), (90, 420)], 22),
        ("arm_r", [(604, 448), (690, 436), (790, 500), (890, 580), (875, 630), (755, 618), (690, 580), (628, 512)], 10),
        ("tasche", [(492, 500), (565, 498), (600, 565), (700, 572), (712, 740), (530, 765), (505, 660)], 8),
    ], 840, (838, 750), {"punkte": {
        "boden": (480, 862), "rumpf": (480, 815), "kopf": (510, 432), "knoten": (684, 298), "arm_l": (322, 482),
        "arm_r": (612, 484), "tasche": (560, 590), "lid_oben": (450, 258), "lid_unten": (450, 356), "trennung": (450, 396)}})
    kleinkram()
    daten["dinge"] = dinge("dinge.png", ["truhe_zu", "truhe_offen", "papagei", "krebs", "fass", "muschel_zu"], 520)
    if (ROH / "dinge2.png").exists():
        daten["dinge"] |= dinge("dinge2.png", ["papagei_hoch", "papagei_runter", "delfin", "affe", "muschel_offen", "kokosnuss"], 560)
    if (ROH / "palmen.png").exists():
        daten["dinge"] |= dinge("palmen.png", ["palme_links", "palme_rechts"], 1300)
    if (ROH / "knoepfe.png").exists():
        daten["dinge"] |= dinge("knoepfe.png", ["knopf_noten", "knopf_schildkroete", "knopf_hase", "knopf_zurueck", "knopf_start", "tafel"], 640)
    for blatt, worte in (("worte1", "maus mond melone affe ameise apfel"), ("worte2", "ananas anker otter ofen ohr orange"),
                         ("worte3", "kuh ente fisch hund baum sonne"), ("worte4", "loewe igel boot schmetterling katze banane")):
        if (ROH / f"{blatt}.png").exists():
            daten["dinge"] |= dinge(f"{blatt}.png", ["w_" + w for w in worte.split()], 420)
    for neu, alt in (("w_muschel", "muschel_zu"), ("w_krebs", "krebs")):
        cv2.imwrite(str(ZIEL / f"{neu}.png"), cv2.imread(str(ZIEL / f"{alt}.png"), cv2.IMREAD_UNCHANGED))
    if (ROH / "rohr.png").exists():
        daten["dinge"] |= dinge("rohr.png", ["fernrohr", "messingring", "schild", "knopf_lautsprecher"], 820, reihen=1)
        cv2.imwrite(str(ZIEL / "huegel.png"), cv2.resize(lesen("huegel.png")[..., :3], (1920, 1084), interpolation=cv2.INTER_AREA))
    if (ROH / "rutsche.png").exists():
        daten["rutsche"] = rutsche()
        daten["dinge"] |= dinge("worte5.png", ["w_mama", "w_motorrad", "w_ampel", "w_bus_alt"], 420, reihen=1)
        (ZIEL / "w_bus_alt.png").unlink(); daten["dinge"].pop("w_bus_alt")
        daten["dinge"] |= dinge("bus.png", ["w_omnibus"], 420, reihen=1) | dinge("klotz.png", ["klotz"], 460, reihen=1)
        cv2.imwrite(str(ZIEL / "bucht.png"), cv2.resize(lesen("bucht.png")[..., :3], (1920, 1084), interpolation=cv2.INTER_AREA))
    if (ROH / "trommel.png").exists():
        daten["dinge"] |= dinge("trommel.png", ["trommel", "stein", "inselchen"], 620, reihen=1)
        cv2.imwrite(str(ZIEL / "lagune.png"), cv2.resize(lesen("lagune.png")[..., :3], (1920, 1084), interpolation=cv2.INTER_AREA))
        daten["dinge"] |= dinge("worte6.png", ["w_lampe", "w_leiter", "w_lama", "w_insel", "w_iglu", "w_imker"], 420)
        daten["dinge"] |= dinge("worte7.png", ["w_saege", "w_seife", "w_salat", "w_sofa", "w_lokomotive", "w_libelle"], 420)
    if (ROH / "worte8.png").exists():
        daten["dinge"] |= dinge("worte8.png", ["w_oma", "w_lolli", "w_limo", "w_salami", "w_lila", "w_lasso"], 420)
    if (ROH / "worte9.png").exists():                     # zweite Buchstabengruppe: E, N, T, R, F, P
        for blatt, worte in (("worte9", "esel elefant erdbeere nase nest nuss"), ("worte10", "nashorn nadel tomate tiger tasse telefon"),
                             ("worte11", "tisch rakete regenbogen ring rucksack frosch"), ("worte12", "fuchs feder fahrrad pilz palme pizza")):
            daten["dinge"] |= dinge(f"{blatt}.png", ["w_" + w for w in worte.split()], 420)
        daten["dinge"] |= dinge("worte13.png", ["w_papa", "w_opa", "w_pirat"], 420, reihen=1)
        for w in ("papagei", "pinguin", "roboter"):
            a = cv2.imread(str(ZIEL / f"{w}.png"), -1)
            if w == "roboter":                            # im Spiel malt der Shader die Augen, hier gehoeren sie ins Bild
                g = a[..., :3].copy()
                for x, y in ((160.6, 284.2), (318.8, 310.9)):
                    m = (int(x * 16), int(y * 16))
                    cv2.circle(g, m, 44 * 16, (244, 250, 252), -1, cv2.LINE_AA, 4); cv2.circle(g, (m[0] + 100, m[1] + 60), 21 * 16, (40, 34, 30), -1, cv2.LINE_AA, 4)
                    cv2.circle(g, (m[0] + 190, m[1] - 60), 8 * 16, (255, 255, 255), -1, cv2.LINE_AA, 4)
                a[..., :3] = g
            f = 420 / max(a.shape[:2]); a = cv2.resize(farbrand(a), None, fx=f, fy=f, interpolation=cv2.INTER_AREA)
            cv2.imwrite(str(ZIEL / f"w_{w}.png"), a); daten["dinge"]["w_" + w] = [a.shape[1], a.shape[0]]
    if (ROH / "worte14.png").exists():                    # dritte Buchstabengruppe: U, D, H, K, W, B, G
        for blatt, worte in (("worte14", "uhr uhu ufo unterhose dino dose"), ("worte15", "daumen hase haus hose hut herz"),
                             ("worte16", "koffer kamel kuchen krone wal wolke"), ("worte17", "wolf wurm wuerfel ball baer biene"),
                             ("worte18", "buch gabel gurke geist giraffe gitarre")):
            daten["dinge"] |= dinge(f"{blatt}.png", ["w_" + w for w in worte.split()], 420)
        for w in ("drache", "delfin"):
            a = cv2.imread(str(ZIEL / f"{w}.png"), -1); f = 420 / max(a.shape[:2]); a = cv2.resize(farbrand(a), None, fx=f, fy=f, interpolation=cv2.INTER_AREA)
            cv2.imwrite(str(ZIEL / f"w_{w}.png"), a); daten["dinge"]["w_" + w] = [a.shape[1], a.shape[0]]
    if (ZIEL / "klotz.png").exists():                     # breite Kloetze fuer EI, AU und SCH: nur die Mitte des Holzes strecken
        a = cv2.imread(str(ZIEL / "klotz.png"), -1); h, w = a.shape[:2]; r = int(w * .30)
        for n, f in ((2, 1.36), (3, 1.86)):
            b = np.hstack([a[:, :r], cv2.resize(a[:, r:-r], (int(w * f) - 2 * r, h), interpolation=cv2.INTER_CUBIC), a[:, -r:]])
            cv2.imwrite(str(ZIEL / f"klotz_{n}.png"), b); daten["dinge"][f"klotz_{n}"] = [b.shape[1], b.shape[0]]
    if (ROH / "worte19.png").exists():                    # vierte Buchstabengruppe: J, Z, SCH, EI, AU und die seltenen V, X, Y, C, Q
        for blatt, worte in (("worte19", "jacke jojo joghurt zebra zahn zitrone"), ("worte20", "zug zelt schaf schuh schere schlange"),
                             ("worte21", "eis eimer eidechse eichhoernchen auto auge"), ("worte22", "vogel vase vulkan xylophon yak clown"),
                             ("worte23", "aubergine computer qualle quadrat schnecke schwein")):
            daten["dinge"] |= dinge(f"{blatt}.png", ["w_" + w for w in worte.split()], 420, zu=75 if blatt == "worte22" else 25)   # Schlaegel zum Xylophon
        a = cv2.imread(str(ZIEL / "w_schlange.png"), -1)     # die lose Schwanzspitze unter der Schlange weglassen
        n, lab, st, _ = cv2.connectedComponentsWithStats((a[..., 3] > 40).astype(np.uint8)); gross = cv2.dilate((lab == 1 + int(np.argmax(st[1:, 4]))).astype(np.uint8), np.ones((3, 3), np.uint8))
        a[gross == 0, 3] = 0; h = int(np.where(a[..., 3].max(1) > 0)[0].max()) + 4; a = a[:h]; cv2.imwrite(str(ZIEL / "w_schlange.png"), a); daten["dinge"]["w_schlange"] = [a.shape[1], a.shape[0]]
        daten["dinge"] |= dinge("segler.png", ["w_schiff"], 420, reihen=1) | dinge("aufzug.png", ["w_aufzug"], 420, reihen=1)
        (ZIEL / "w_aubergine.png").unlink(); daten["dinge"].pop("w_aubergine")      # faengt mit „o“ an, taugt nicht fuer AU
    if (ROH / "post.png").exists():
        daten["dinge"] |= dinge("post.png", ["album", "flaschenpost", "brief"], 1000, reihen=1)
        # der Brief wird breiter gebraucht: nur die Mitte zwischen den beiden Rollen strecken
        a = cv2.imread(str(ZIEL / "brief.png"), -1); f = 470 / a.shape[0]
        a = cv2.resize(a, None, fx=f, fy=f, interpolation=cv2.INTER_AREA); r = int(a.shape[1] * .21)
        a = np.hstack([a[:, :r], cv2.resize(a[:, r:-r], (1100 - 2 * r, 470), interpolation=cv2.INTER_CUBIC), a[:, -r:]])
        cv2.imwrite(str(ZIEL / "brief.png"), a); daten["dinge"]["brief"] = [a.shape[1], a.shape[0]]
        cv2.imwrite(str(ZIEL / "kajuete.png"), cv2.resize(lesen("kajuete.png")[..., :3], (1920, 1084), interpolation=cv2.INTER_AREA))
    if (ROH / "sand.png").exists():
        daten["dinge"] |= dinge("stock.png", ["stock"], 620, reihen=1)
        cv2.imwrite(str(ZIEL / "sand.png"), cv2.resize(lesen("sand.png")[..., :3], (1920, 1084), interpolation=cv2.INTER_AREA))
    if (ROH / "brett.png").exists():
        daten["dinge"] |= dinge("brett.png", ["brett", "hammer"], 1400)
        cv2.imwrite(str(ZIEL / "buch.png"), cv2.resize(lesen("buch.png")[..., :3], (1920, 1084), interpolation=cv2.INTER_AREA))
    b = lesen("schiff.png")
    ys, xs = np.where(b[..., 3] > 20)
    t = farbrand(b[ys.min():ys.max() + 1, xs.min():xs.max() + 1])
    t = cv2.resize(t, None, fx=1240 / t.shape[1], fy=1240 / t.shape[1], interpolation=cv2.INTER_AREA)
    cv2.imwrite(str(ZIEL / "schiff.png"), t)
    daten["dinge"]["schiff"] = [t.shape[1], t.shape[0]]
    (ZIEL / "figuren.json").write_text(json.dumps(daten, indent=1, ensure_ascii=False))
    print(json.dumps(daten))
