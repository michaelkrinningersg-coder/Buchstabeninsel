"""Schiff zum Zusammenbauen: aus dem Wrack und demselben Schiff mit allen Teilen (gleiche Lage, KI-Bearbeitung) entstehen
  schiff_wrack.png   Zustand am Anfang            schiff_ohne_mast.png  Wrack ohne alten Mast, sobald das Segel haengt
  schiff_voll.png    alle Teile angebaut          schiff_karte.png      welche Flaeche zu welchem Teil gehoert
  teil_<name>.png    einzelnes Teil zum Ziehen    daten/schiff.json     Groesse, Lage und Umriss je Teil
Aufruf: python3 schiff_teile.py <rohordner> <repo>
"""
import cv2, json, sys, numpy as np
ROH, REPO = sys.argv[1], sys.argv[2]
X0, Y0, X1, Y1, F = 620, 60, 2140, 1500, .8            # Ausschnitt der Vorlage und Verkleinerung
A = cv2.imread(f"{ROH}/schiff_wrack.png"); B = cv2.imread(f"{ROH}/schiff_voll.png")
if B.shape[1] == 2720: B = cv2.copyMakeBorder(B, 0, 0, 5, 5, cv2.BORDER_REPLICATE)
A, B = A[Y0:Y1, X0:X1], B[Y0:Y1, X0:X1]; H, W = A.shape[:2]
# Baureihenfolge: Name, Flaeche im Schiff, Flaeche des einzelnen Teils (None = Unterschied zum Wrack in der Flaeche)
R = lambda a, b, c, d: [(a, b), (c, b), (c, d), (a, d)]
TEILE = [
    ("steuerrad", [(115, 805), (165, 752), (335, 790), (337, 726), (474, 726), (476, 815), (645, 880), (660, 985), (580, 980), (556, 928), (345, 890), (260, 872)], R(337, 730, 470, 886)),
    ("strickleiter", R(648, 1076, 754, 1286), None),
    ("bullaugen", [(604, 968), (770, 955), (985, 962), (994, 1062), (862, 1088), (660, 1100), (596, 1000)], "kreise"),
    ("segel", [(492, 140), (740, 140), (782, 130), (1064, 280), (1056, 840), (980, 896), (960, 950), (780, 980), (640, 988), (500, 904), (572, 820), (605, 540), (492, 465)],
     [(500, 236), (715, 160), (820, 160), (1012, 310), (1012, 342), (985, 345), (1050, 600), (990, 850), (930, 805), (800, 790), (640, 812), (575, 850), (560, 820), (625, 700), (600, 480), (540, 290)]),
    ("flagge", R(740, 0, 982, 157), R(740, 0, 982, 157)),
    ("rettungsring", R(340, 888, 514, 1152), None),
    ("anker", R(1104, 912, 1249, 1200), None),
    ("laterne", R(40, 620, 173, 801), R(40, 620, 176, 800)),
    ("fock", [(972, 318), (1052, 420), (1468, 700), (1468, 804), (1240, 880), (1140, 820), (1010, 950), (958, 938), (1046, 780), (1052, 650), (1046, 540), (1016, 425)],
     [(1040, 430), (1060, 430), (1420, 760), (1370, 775), (1240, 745), (1110, 775), (1085, 780), (1085, 740)]),
    ("glocke", [(1062, 832), (1128, 832), (1146, 948), (1048, 948)], R(1052, 834, 1132, 940)),
    ("wimpel", [(148, 796), (180, 720), (560, 370), (613, 370), (620, 480), (560, 560), (320, 800)], [(160, 790), (170, 745), (560, 372), (600, 384), (600, 480), (560, 530), (260, 775)]),
    ("drachenkopf", [(1252, 836), (1414, 820), (1414, 1052), (1240, 1052)], [(1238, 1040), (1262, 900), (1285, 880), (1300, 830), (1414, 830), (1414, 960), (1300, 1052)]),
]
GROSS = dict(steuerrad=2.0, strickleiter=1.7, bullaugen=1.6, flagge=1.5, rettungsring=1.7, anker=1.6, laterne=1.8, glocke=2.4, drachenkopf=1.6, wimpel=1.0, segel=1.0, fock=1.0)


def frei(b, mind=60):
    g = b.min(2).astype(np.float32); grund = 253.; w = cv2.morphologyEx((g > grund-9).astype(np.uint8), cv2.MORPH_OPEN, np.ones((3, 3), np.uint8))
    n, lab, st, _ = cv2.connectedComponentsWithStats(w, connectivity=4); r = set(np.unique(np.concatenate([lab[0], lab[-1], lab[:, 0], lab[:, -1]])))
    weg = np.isin(lab, [i for i in range(1, n) if st[i, 4] > mind or i in r]).astype(np.uint8); nah = cv2.dilate(weg, np.ones((5, 5), np.uint8))
    a = np.ones(g.shape, np.float32); t = np.clip((grund-g)/70, 0, 1); a[nah > 0] = t[nah > 0]; a[weg > 0] = 0; f = b.astype(np.float32); m = (a > .02) & (a < 1)
    f[m] = np.clip((f[m]-(1-a[m])[:, None]*grund)/a[m][:, None], 0, 255); return np.dstack([f, a*255]).round().astype(np.uint8)


def flaeche(p):
    m = np.zeros((H, W), np.uint8); cv2.fillPoly(m, [np.array(p, np.int32)], 255); return m


def ausschnitt(name):
    """Freigestellte Einzelteile: am Raster abgelesene Formen (4fach gezeichnet, damit die Kanten weich sind)."""
    k = 4; m = np.zeros((H*k, W*k), np.uint8); P = lambda *p: np.array(p, np.float32)*k
    def viel(*p, f=255): cv2.fillPoly(m, [P(*p).astype(np.int32)], f, cv2.LINE_AA)
    def linie(d, *p, f=255): cv2.polylines(m, [P(*p).astype(np.int32)], False, f, int(d*k), cv2.LINE_AA)
    def rund(x, y, r, f=255, r2=None): cv2.ellipse(m, (int(x*k), int(y*k)), (int(r*k), int((r2 or r)*k)), 0, 0, 360, f, -1, cv2.LINE_AA)
    if name == "steuerrad":
        rund(398, 807, 47); rund(398, 807, 34, 0)
        for a, b in (((398, 745), (398, 806)), ((354, 766), (443, 849)), ((443, 762), (355, 848)), ((341, 807), (459, 807))): linie(7, a, b)
        for q in ((398, 746), (355, 767), (443, 763), (443, 848), (355, 847), (344, 807), (456, 807)): rund(*q, 6.5)
        rund(398, 807, 17); viel((385, 815), (410, 815), (416, 879), (425, 880), (424, 886), (370, 886), (370, 880), (376, 878))
    elif name == "strickleiter":
        linie(8, (676, 1091), (679, 1140), (677, 1200), (671, 1240), (669, 1265)); linie(8, (718, 1091), (724, 1140), (723, 1200), (719, 1240), (717, 1265))
        for a, b, c, d in ((673, 1140, 728, 1141), (673, 1170, 726, 1169), (670, 1200, 726, 1198), (667, 1228, 724, 1227), (664, 1256, 723, 1254)): linie(8.5, (a, b), ((a+c)/2, (b+d)/2+2), (c, d))
    elif name == "rettungsring":
        rund(425, 1040, 62.5, r2=66); rund(425, 1040, 32.5, 0, r2=34); linie(8, (428, 902), (426, 950)); linie(4.5, (425, 950), (402, 982)); linie(4.5, (427, 950), (447, 980))
    elif name == "anker":
        linie(6.5, (1134, 931), (1157, 931), (1165, 940), (1168, 1015), (1169, 1044)); rund(1168, 1018, 6, r2=8); rund(1169, 1052, 14); rund(1170, 1052, 7, 0); linie(6.5, (1169, 1036), (1169, 1046)); linie(9, (1169, 1066), (1169, 1085))
        linie(9, (1147, 1081), (1192, 1079)); rund(1147, 1081, 6); rund(1192, 1079, 6); viel((1163, 1080), (1177, 1080), (1181, 1150), (1176, 1172), (1162, 1168), (1161, 1150))
        viel((1122, 1114), (1141, 1133), (1132, 1134), (1143, 1146), (1160, 1152), (1186, 1151), (1204, 1143), (1212, 1131), (1201, 1130), (1218, 1107), (1224, 1138), (1218, 1136), (1206, 1153), (1186, 1170), (1171, 1183), (1150, 1170), (1132, 1156), (1124, 1141), (1118, 1144))
    elif name == "laterne":
        rund(131, 656, 8.5, r2=9.5); rund(131, 657, 4, 0); viel((123, 666), (140, 666), (142, 671), (150, 678), (161, 686), (170, 692), (162, 698), (160, 747), (163, 752), (153, 757), (147, 763), (148, 769), (145, 773), (149, 800), (136, 800), (133, 773), (128, 768), (128, 762), (118, 757), (111, 750), (116, 746), (104, 699), (96, 696), (98, 691), (108, 686), (118, 675))
    elif name == "glocke":
        rund(1093, 850, 10.5); rund(1093, 849, 4, 0); viel((1087, 858), (1100, 858), (1108, 863), (1114, 878), (1117, 900), (1122, 909), (1129, 918), (1126, 922), (1100, 928), (1099, 936), (1093, 940), (1086, 936), (1086, 927), (1064, 923), (1058, 918), (1068, 907), (1073, 880), (1078, 865))
    elif name == "drachenkopf":
        viel((1307, 841), (1311, 853), (1329, 866), (1332, 846), (1339, 861), (1343, 863), (1347, 848), (1351, 847), (1351, 865), (1360, 872), (1362, 884), (1380, 884), (1391, 890), (1391, 905), (1384, 918), (1375, 921), (1372, 932), (1360, 939), (1351, 933), (1341, 928),
             (1328, 933), (1321, 947), (1318, 970), (1310, 995), (1290, 1015), (1262, 1029), (1250, 1012), (1251, 985), (1257, 970), (1258, 950), (1266, 935), (1271, 925), (1282, 922), (1280, 911), (1289, 904), (1277, 888), (1295, 886), (1288, 866), (1308, 871), (1302, 855), (1303, 843))
    return cv2.resize(m, (W, H), interpolation=cv2.INTER_AREA)


def saum(b):                                        # Farbe unter die durchsichtigen Randpunkte ziehen
    rgb, a = b[..., :3].copy(), b[..., 3]; k = (a > 200).astype(np.uint8)
    for _ in range(8):
        n = cv2.dilate(k, np.ones((3, 3), np.uint8)); g = cv2.blur(k.astype(np.float32), (3, 3)); s = cv2.blur(rgb.astype(np.float32)*k[..., None], (3, 3)); z = (n > 0) & (k == 0); rgb[z] = (s[z]/g[z][:, None]).clip(0, 255); k = n
    return np.dstack([rgb, a])


def ablegen(b, name): cv2.imwrite(f"{REPO}/bilder/{name}.png", cv2.resize(saum(b), None, fx=F, fy=F, interpolation=cv2.INTER_AREA))


fa, fb = frei(A), frei(B)


def voll(b, p):                                     # helles Segeltuch innerhalb der Form ist nicht Hintergrund
    m = cv2.min(b[..., 3], flaeche(p)); g = cv2.morphologyEx(m, cv2.MORPH_CLOSE, cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (45, 45))); g = cv2.min(g, flaeche(p)); z = np.maximum(b[..., 3], cv2.GaussianBlur(cv2.erode(g, np.ones((3, 3), np.uint8)), (0, 0), 1)); neu = z > b[..., 3]; b[neu, :3] = B[neu]; b[..., 3] = z
voll(fb, [(560, 275), (640, 295), (965, 328), (1000, 430), (1030, 560), (1036, 650), (1012, 760), (968, 834), (930, 800), (800, 778), (640, 806), (580, 834), (622, 690), (628, 560), (600, 390)]); voll(fb, [(1052, 446), (1385, 755), (1240, 738), (1098, 768)])
l = ausschnitt("laterne"); g = flaeche(R(30, 600, 200, 772)) > 0; fb[..., 3][g] = np.where(l[g] > 0, l[g], np.where(fb[..., :3][g].min(1) > 200, 0, fb[..., 3][g])); g &= l > 128; fb[g, :3] = B[g]; g = flaeche(R(20, 590, 147, 776)) > 0; fb[..., 3][g] = l[g]
ohne = fa.copy(); ohne[:560, :, 3] = 0; karte = np.zeros((H, W), np.uint8); daten = []
unter = np.abs(A.astype(int)-B.astype(int)).max(2)
for i, (name, p, q) in enumerate(TEILE, 1):
    karte[flaeche(p) > 0] = i
    if q == "kreise":
        m = np.zeros((H, W), np.uint8)
        for c in ((727, 1050), (815, 1043), (901, 1034)): cv2.circle(m, c, 25, 255, -1, cv2.LINE_AA)
    elif name in ("steuerrad", "strickleiter", "rettungsring", "anker", "laterne", "glocke", "drachenkopf"):
        m = ausschnitt(name)
        if name in ("steuerrad", "drachenkopf"): m = cv2.min(m, fb[..., 3])
    else: m = cv2.min(flaeche(q), fb[..., 3])
    n, lab, st, _ = cv2.connectedComponentsWithStats((m > 100).astype(np.uint8)); m[np.isin(lab, [k for k in range(1, n) if st[k, 4] < 90])] = 0
    ys, xs = np.where(m > 60); x0, x1, y0, y1 = max(xs.min()-6, 0), min(xs.max()+7, W), max(ys.min()-6, 0), min(ys.max()+7, H); g = GROSS[name]
    t = np.dstack([B[y0:y1, x0:x1], m[y0:y1, x0:x1]]); t[..., :3] = np.where((fb[y0:y1, x0:x1, 3:] > 0), fb[y0:y1, x0:x1, :3], t[..., :3]); cv2.imwrite(f"{REPO}/bilder/teil_{name}.png", cv2.resize(saum(t), None, fx=min(F*g, 1.6), fy=min(F*g, 1.6), interpolation=cv2.INTER_AREA if F*g <= 1 else cv2.INTER_CUBIC))
    dick = cv2.morphologyEx((m > 60).astype(np.uint8), cv2.MORPH_CLOSE, cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (31, 31))); dick = cv2.dilate(dick, cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (15, 15)))
    um, _ = cv2.findContours(dick, cv2.RETR_EXTERNAL, cv2.CHAIN_APPROX_NONE); um = [cv2.approxPolyDP(u, 2.2, True)[:, 0] for u in um if cv2.contourArea(u) > 300]
    daten.append(dict(name=name, mitte=[round((x0+x1)/2*F, 1), round((y0+y1)/2*F, 1)], groesse=[round((x1-x0)*F, 1), round((y1-y0)*F, 1)], umriss=[[[round(float(a)*F, 1), round(float(b)*F, 1)] for a, b in u] for u in um]))
ablegen(fa, "schiff_wrack"); ablegen(ohne, "schiff_ohne_mast"); ablegen(fb, "schiff_voll")
rumpf = fb.copy(); rumpf[flaeche([(60, 798), (118, 806), (250, 856), (345, 892), (540, 930), (574, 950), (610, 1040), (650, 1088), (750, 1094), (862, 1086), (990, 1064), (1030, 1040), (1050, 966), (1240, 902), (1430, 902),
                                    (1430, 1440), (0, 1440), (0, 798)]) == 0, 3] = 0
ablegen(rumpf, "schiff_rumpf")                       # Bordwand: davor stehen die Figuren beim Auslaufen
cv2.imwrite(f"{REPO}/bilder/schiff_karte.png", cv2.resize(karte, None, fx=F, fy=F, interpolation=cv2.INTER_NEAREST)*16)
ys, xs = np.where(fa[..., 3] > 25)
json.dump(dict(breite=round(W*F), hoehe=round(H*F), rumpf=[round(v*F, 1) for v in (int(xs.min()), int(ys.min()), int(xs.max()), int(ys.max()))], teile=daten), open(f"{REPO}/daten/schiff.json", "w"))
print([(d["name"], d["groesse"], len(d["umriss"])) for d in daten])
