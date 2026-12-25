"""Runde Holzknoepfe mit neuen Zeichen aus den gemalten Knoepfen ableiten.

Die leere Scheibe entsteht aus dem Startknopf: das Dreieck wird mit dem Papier des Notenknopfs gefuellt, der Rest mit Inpainting.
Die Zeichen bekommen den Pinselton des Dreiecks. Aufruf: python3 knoepfe.py <repo>/bilder
"""
import sys, cv2, numpy as np
Z = sys.argv[1]
a = cv2.imread(f"{Z}/knopf_start.png", -1); h, w = a.shape[:2]; n = cv2.resize(cv2.imread(f"{Z}/knopf_noten.png", -1), (w, h), interpolation=cv2.INTER_AREA)


def dunkel(b):
    m = ((b[..., :3].astype(int).sum(2) < 420) & (cv2.circle(np.zeros((h, w), np.uint8), (w//2-2, h//2-10), 222, 1, -1) > 0)).astype(np.uint8)
    return cv2.dilate(cv2.morphologyEx(m, cv2.MORPH_CLOSE, np.ones((25, 25), np.uint8)), np.ones((17, 17), np.uint8))


ma, mn = dunkel(a), dunkel(n)
leer = a.copy(); f = (ma > 0) & (mn == 0); leer[f] = n[f]
rgb = cv2.inpaint(leer[..., :3], (ma & mn) * 255, 9, cv2.INPAINT_TELEA); weich = cv2.GaussianBlur((ma*255).astype(np.uint8), (0, 0), 7)[..., None]/255.
rgb = rgb*(1-weich)+cv2.GaussianBlur(rgb, (0, 0), 5)*weich; leer[..., :3] = rgb.astype(np.uint8)
k = a[230:390, 230:330, :3]; k = np.hstack([k, k[:, ::-1]]); k = np.vstack([k, k[::-1]]); farbe = np.tile(k, (3, 4, 1))[:h, :w]   # gespiegelt gekachelt, ohne Naht
M = (w//2-2, h//2-8); S = 4


def knopf(name, zeichnen):
    m = np.zeros((h*S, w*S), np.uint8)
    zeichnen(m, lambda x, y: (int((M[0]+x)*S), int((M[1]+y)*S)))
    m = cv2.GaussianBlur(cv2.resize(m, (w, h), interpolation=cv2.INTER_AREA), (0, 0), .8)[..., None]/255.
    b = leer.copy(); b[..., :3] = (b[..., :3]*(1-m)+farbe*m).astype(np.uint8); cv2.imwrite(f"{Z}/knopf_{name}.png", b)


def strich(m, pts, d, wert=255):
    for p, q in zip(pts, pts[1:]): cv2.line(m, p, q, wert, int(d*S), cv2.LINE_AA)
    for p in pts: cv2.circle(m, p, int(d*S/2), wert, -1, cv2.LINE_AA)


def mikrofon(m, p):
    strich(m, [p(0, -92), p(0, 0)], 92)
    cv2.ellipse(m, p(0, 0), (82*S, 82*S), 0, 0, 180, 255, 20*S, cv2.LINE_AA); strich(m, [p(-82, -26), p(-82, 0)], 20); strich(m, [p(82, -26), p(82, 0)], 20)
    strich(m, [p(0, 88), p(0, 128)], 20); strich(m, [p(-48, 134), p(48, 134)], 22)


def korb(m, p):
    strich(m, [p(-92, -84), p(92, -84)], 24); strich(m, [p(-28, -112), p(28, -112)], 20)
    cv2.fillPoly(m, [np.array([p(-76, -56), p(76, -56), p(60, 118), p(-60, 118)])], 255, cv2.LINE_AA)
    for x in (-32, 0, 32): strich(m, [p(x, -26), p(x*.86, 88)], 12, 0)


knopf("mikrofon", mikrofon)
knopf("haken", lambda m, p: strich(m, [p(-92, 8), p(-28, 76), p(100, -76)], 40))
knopf("korb", korb)
knopf("stopp", lambda m, p: strich(m, [p(-58, -58), p(58, -58), p(58, 58), p(-58, 58), p(-58, -58), p(58, 58), p(-58, 58), p(58, -58), p(0, 0)], 52) or cv2.rectangle(m, p(-66, -66), p(66, 66), 255, -1))
