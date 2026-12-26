"""Woerter fuer die Fasstrommel in Silben zerlegen: Ba - na - ne.

Die Lautgrenzen kommen aus einer erzwungenen Ausrichtung (wav2vec2) auf die bekannte Lautfolge. Jede Silbe wird aus dem
natuerlich gesprochenen Wort geschnitten, mit PSOLA (Praat) etwas gedehnt und bekommt einen eigenen kleinen Bogen in der
Tonhoehe. So klingt es wie Silbenklatschen und nicht wie ein zerhacktes Wort.
Aufruf: python3 trommel_silben.py <repo> [wort ...]    (schreibt toene/sprache/takt_<wort>_<nr>.ogg und daten/takt.json)
"""
import json, os, shutil, subprocess, sys, numpy as np, librosa, parselmouth, soundfile as sf, torch, torchaudio
from parselmouth.praat import call
import phon                                      # Phonemerkennung facebook/wav2vec2-lv-60-espeak-cv-ft
REPO = sys.argv[1]; R = f"{REPO}/toene/sprache/"; HELL = 1.14
# Lautfolge je Wort, | trennt Silben. Ein doppelt gesprochener Mitlaut (Af-fe) gehoert zu beiden Silben: +
W = {"affe": "a f|+ə", "ente": "ɛ n|t ə", "igel": "iː|ɡ ə l", "loewe": "l øː|v ə", "sonne": "z ɔ n|+ə", "katze": "k a t|s ə", "apfel": "a p|f ə l",
     "banane": "b a|n aː|n ə", "melone": "m e|l oː|n ə", "ameise": "a|m a ɪ|z ə", "ananas": "a|n a|n a s", "motorrad": "m oː|t o|r a t",
     "omnibus": "ɔ m|n i|b ʊ s", "schmetterling": "ʃ m ɛ t|+ɐ|l ɪ ŋ", "mama": "m a|m a", "muschel": "m ʊ|ʃ ə l", "ampel": "a m|p ə l",
     "lama": "l aː|m a", "leiter": "l a ɪ|t ɐ", "lampe": "l a m|p ə", "insel": "ɪ n|z ə l", "seife": "z a ɪ|f ə", "sofa": "z oː|f a", "salat": "z a|l aː t",
     "saege": "z ɛː|ɡ ə", "iglu": "iː ɡ|l u", "imker": "ɪ m|k ɐ", "libelle": "l i|b ɛ l|+ə", "maus": "m a ʊ s", "hund": "h ʊ n t", "kuh": "k uː", "fisch": "f ɪ ʃ",
     "mond": "m oː n t", "baum": "b a ʊ m", "boot": "b oː t", "krebs": "k r eː p s", "oma": "oː|m a", "limo": "l iː|m o", "lila": "l iː|l a",
     "lolli": "l ɔ l|+i", "lasso": "l a s|+o", "salami": "z a|l aː|m i",
     "nase": "n aː|z ə", "papa": "p a|p a", "opa": "oː|p a", "tasse": "t a s|+ə", "pirat": "p i|r aː t", "pizza": "p ɪ t|s a", "tomate": "t o|m aː|t ə",
     "roboter": "r o|b ɔ|t ɐ",      # geprueft und zu undeutlich: palme esel tiger feder fahrrad nashorn nadel rucksack elefant rakete telefon erdbeere papagei
     "uhu": "uː|h uː", "ufo": "uː|f oː", "unterhose": "ʊ n|t ɐ|h oː|z ə", "dino": "d iː|n oː", "delfin": "d ɛ l|f iː n", "drache": "d r a|x ə", "dose": "d oː|z ə",
     "daumen": "d a ʊ|m ə n", "hase": "h aː|z ə", "hose": "h oː|z ə", "koffer": "k ɔ f|+ɐ", "kamel": "k a|m eː l", "kuchen": "k uː|x ə n", "krone": "k r oː|n ə",
     "wolke": "v ɔ l|k ə", "wuerfel": "v y|f ə l", "biene": "b iː|n ə", "gabel": "ɡ aː|b ə l", "giraffe": "ɡ i|r a f|+ə", "gitarre": "ɡ i|t a r|+ə", "gurke": "ɡ ʊ ɾ|k ə",
     "jacke": "j a k|+ə", "jojo": "j oː|j oː", "zebra": "ts eː|b r a", "zitrone": "ts i|t r oː|n ə", "schere": "ʃ eː|r ə", "schlange": "ʃ l a ŋ|+ə", "schnecke": "ʃ n ɛ k|+ə",
     "eimer": "a ɪ|m ɐ", "eidechse": "a ɪ|d ɛ k|s ə", "auto": "a ʊ|t oː", "auge": "a ʊ|ɡ ə", "aufzug": "a ʊ f|ts uː k", "vogel": "f oː|ɡ ə l", "vase": "v aː|z ə",
     "vulkan": "v ʊ l|k aː n", "computer": "k ɔ m|p j uː|t ɐ", "qualle": "k v a l|+ə",
     # geprueft und zu undeutlich: zitrone schere eidechse vogel vase vulkan qualle
     **dict.fromkeys(("zahn", "zelt", "zug", "schaf", "schiff", "schuh", "schwein", "eis", "clown", "yak"), "a"),
     **dict.fromkeys(("nest", "nuss", "tisch", "ring", "frosch", "fuchs", "pilz", "uhr", "haus", "hut", "herz", "wal", "wurm", "wolf", "ball", "baer", "buch", "geist"), "a")}
# Wo die Ausrichtung danebenliegt: Grenze von Hand, oder gleich die gepruefte Silbe von der Rutsche nehmen
GRENZE = {"salami": {2: .445}}
AUS_SILBE = {"limo": ["li", "mo"], "lila": ["li", "la"], "auto": ["au", "to"], "jojo": ["jo", "jo"], "eimer": ["ei", "mer"], "zebra": ["ze", "bra"]}
VORLAUF = {**dict.fromkeys("mnl", .068), **dict.fromkeys("vzfr", .07), **dict.fromkeys("ptkbdɡs", .045)}   # so lange vor der Spitze beginnt ein Mitlaut


def grenzen(w, y):
    p = 1600; x = np.concatenate([np.zeros(p), y/np.abs(y).max()*.7, np.zeros(p)]).astype(np.float32)
    with torch.no_grad(): lp = torch.log_softmax(phon.m(phon.fe(x, sampling_rate=16000, return_tensors="pt").input_values).logits[0], -1)
    teile = W[w].split("|"); lauf = [(t.lstrip("+"), i, t.startswith("+")) for i, s in enumerate(teile) for t in s.split()]; leer = phon.v["<pad>"]
    a, s = torchaudio.functional.forced_align(lp[None], torch.tensor([[phon.v[t] for t, *_ in lauf]]), blank=leer)
    sp = torchaudio.functional.merge_tokens(a[0], s[0].exp(), blank=leer); f = len(x)/16000/a.shape[1]; g = [[0, len(y)/16000]]
    for k in range(1, len(lauf)):
        if lauf[k][1] == lauf[k-1][1]: continue
        t = sp[k].start*f-.1; vor = sp[k-1].start*f-.1
        if lauf[k][2]: g[-1][1] = vor+.06; g.append([vor-.03, len(y)/16000])         # Af|fe: das f erklingt in beiden
        else: m = max(t-VORLAUF.get(lauf[k][0], .055), vor+.02); g[-1][1] = m; g.append([m, len(y)/16000])
    for k, t in GRENZE.get(w, {}).items(): g[k-1][1] = g[k][0] = t
    return g


def silbe(y, sr, a, b, nr, n):
    s = y[int(a*sr):int(b*sr)]; T = len(s)/sr; ziel = max(T*1.25, .34 if nr < n-1 else .4)*HELL/1.14; ziel = min(ziel, T*2.4)
    snd = parselmouth.Sound(s, sr); man = call(snd, "To Manipulation", .005, 120, 500); dt = call("Create DurationTier", "d", 0, T); pt = call("Create PitchTier", "p", 0, T)
    k = min(.06, T*.3); call(dt, "Add point", 0, 1); call(dt, "Add point", k, 1); q = (ziel-k)/(T-k)
    call(dt, "Add point", k+.02, q); call(dt, "Add point", T, q)
    h = (232, 246, 226)[nr % 3] if n > 1 else 236
    if nr == n-1 and n > 1: h = 214
    for u in np.linspace(0, 1, 40): call(pt, "Add point", u*T, h*(1+.05*np.sin(np.pi*min(u/.7, 1))-.12*max(u-.55, 0)))
    call([man, pt], "Replace pitch tier"); call([man, dt], "Replace duration tier"); o = call(man, "Get resynthesis (overlap-add)").values[0]
    r = int(.012*sr); o[:r] *= np.linspace(0, 1, r); r = int(.07*sr); o[-r:] *= np.linspace(1, 0, r)**1.3
    return np.clip(o/np.sqrt(np.mean(o[np.abs(o) > np.abs(o).max()*.1]**2))*.13, -.97, .97)


takt = {}; pfad = f"{REPO}/daten/takt.json"
if os.path.exists(pfad): takt = json.load(open(pfad))
for w in sys.argv[2:] or [w for w in W if os.path.exists(R+f"wort_{w}.ogg")]:
    if w in AUS_SILBE:
        for i, s in enumerate(AUS_SILBE[w]): shutil.copy(f"{R}silbe_{s}.ogg", f"{R}takt_{w}_{i+1}.ogg")
        takt[w] = len(AUS_SILBE[w]); continue
    y0, sr = librosa.load(R+f"wort_{w}.ogg", sr=None); basis = int(sr/HELL)           # Anhebung rueckgaengig: natuerliche Lage
    g = grenzen(w, librosa.resample(y0, orig_sr=basis, target_sr=16000)); aus = []
    if len(g) == 1: takt[w] = 1; continue                                            # einsilbig: das Spiel nimmt das ganze Wort
    for i, (a, b) in enumerate(g):
        o = silbe(y0.astype(np.float64), basis, a, b, i, len(g)); sf.write("s.wav", np.concatenate([np.zeros(int(.01*basis)), o, np.zeros(int(.04*basis))]), basis)
        subprocess.run(["ffmpeg", "-loglevel", "error", "-y", "-i", "s.wav", "-af", f"asetrate={int(basis*HELL)},aresample=44100", "-ar", "44100", "-c:a", "libvorbis", "-q:a", "5",
                        f"{R}takt_{w}_{i+1}.ogg"], check=True); aus.append(phon.lesen(librosa.resample(o, orig_sr=basis, target_sr=16000)).replace(" ", ""))
    takt[w] = len(g); print("|", w, " - ".join(aus), "|", " ".join(f"{a:.2f}-{b:.2f}" for a, b in g), flush=True)
json.dump(takt, open(pfad, "w"), indent=1, sort_keys=True)
