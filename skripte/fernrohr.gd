class_name Fernrohr
extends Node2D
## Fernrohr-Spiel: Welches der drei Bilder faengt mit dem gesuchten Laut an?
## Ablauf einer Aufgabe: Bilder zeigen und benennen -> Frage mit Laut -> antippen.
## Hilfe statt Fehler: 1. Wort und Laut wiederholen, 2. ein falsches Bild verblasst, 3. gemeinsam loesen.

const ZIELE := {
	"M": ["maus", "mond", "muschel", "melone"],
	"A": ["affe", "ameise", "apfel", "ananas", "anker"],
	"O": ["otter", "ofen", "ohr", "orange"],
	"L": ["loewe", "lampe", "leiter", "lama"],
	"I": ["igel", "insel", "iglu", "imker"],
	"S": ["sonne", "saege", "seife", "salat", "sofa"],
	"E": ["esel", "elefant", "ente", "erdbeere"],
	"N": ["nase", "nest", "nuss", "nashorn", "nadel"],
	"T": ["tomate", "tiger", "tasse", "telefon", "tisch"],
	"R": ["rakete", "roboter", "ring", "regenbogen", "rucksack"],
	"F": ["fisch", "frosch", "fuchs", "feder", "fahrrad"],
	"P": ["pinguin", "papagei", "pilz", "palme", "pizza"],
	"U": ["uhu", "uhr", "ufo", "unterhose"],
	"D": ["drache", "dino", "delfin", "dose", "daumen"],
	"H": ["hund", "hase", "haus", "hose", "hut", "herz"],
	"K": ["katze", "kuh", "krebs", "kamel", "koffer", "kuchen", "krone"],
	"W": ["wal", "wolke", "wolf", "wurm", "wuerfel"],
	"B": ["baum", "boot", "ball", "baer", "biene", "buch", "banane"],
	"G": ["gabel", "gurke", "geist", "giraffe", "gitarre"],
	"J": ["jacke", "jojo", "joghurt"],
	"Z": ["zebra", "zahn", "zitrone", "zelt", "zug"],
	"SCH": ["schaf", "schiff", "schuh", "schere", "schlange", "schnecke", "schwein", "schmetterling"],
	"EI": ["eis", "eimer", "eidechse", "eichhoernchen"],
	"AU": ["auto", "auge", "aufzug"],
}
## Nicht als falsches Bild zeigen, weil ein Kind sie anders nennen koennte: Nest als Ei, Rucksack als Tasche, Uhu als Eule, Ufo als Raumschiff,
## Wurm als Regenwurm, Wal als Fisch, Daumen als Hand, Ente als Kueken, Tasse als Kaffee, Hase als Kaninchen, Palme als Baum, Biene als Wespe,
## Kuchen als Torte, Baer als Teddy, Schiff als Boot, Zug als Lok oder Eisenbahn, Schaf als Lamm, Jacke als Mantel, Auto als Wagen.
## Nicht nebeneinander, weil sie fuer Anfaenger zu aehnlich klingen: ganze Buchstabengruppen in FERN (S, Z und SCH; A, EI und AU; I und J).
const FERN := {"S": ["Z", "SCH"], "Z": ["S", "SCH", "T"], "SCH": ["S", "Z"], "T": ["Z"], "A": ["EI", "AU"], "EI": ["A", "AU"], "AU": ["A", "EI", "O"],
	"O": ["AU"], "E": ["EI"], "I": ["J"], "J": ["I"]}
const NICHT := {
	"S": ["schmetterling"], "E": ["nest", "uhu", "zug"], "T": ["rucksack", "ente", "koffer", "kuchen", "baer"], "R": ["fahrrad", "ufo", "wurm", "jacke"],
	"M": ["imker", "jacke"], "P": ["frosch", "joghurt"], "F": ["wal", "daumen", "schwein", "aufzug"], "H": ["daumen", "unterhose", "wolf", "wolke", "eichhoernchen"],
	"K": ["ente", "tasse", "frosch", "hase", "dose", "eidechse"], "W": ["uhr", "biene", "auto", "schnecke"], "B": ["palme", "dose", "schiff"],
	"L": ["zug", "schaf"], "G": ["eidechse"], "SCH": ["boot"], "EI": ["nest", "zug", "saege"], "Z": ["fahrrad"],
}
const REIHEN := [8, 8, 8]                    # Buchstabengruppen, eine je Zeile
const AUFGABEN := 6
const PLAETZE := [Vector2(520, 742), Vector2(955, 742), Vector2(1390, 742)]
const WAHL_ORT := Vector2(960, 800)
const WAHL_ABSTAND := Vector2(170, 158)
const LOB := ["p_genau", "p_super", "p_toll"]

var drache: Drache
var roboter: Roboter
var pinguin: Pinguin
var rohr: Ding
var schild: Ding
var schild_text: Label
var zurueck: Ding
var lautsprecher: Ding
var linsen: Array[Linse] = []
var wahl: Array[Linse] = []         # Buchstaben zur Auswahl
var muscheln: Array[Ding] = []
var phase := "start"              # start, wahl, zeigen, frage, geloest
var ziel := ""
var aufgabe := 0
var richtig := 0                  # Platz des richtigen Bilds
var hilfen := 0
var _folge: Array = []
var _warten := 0.0
var _erinnert := 0


func _ready() -> void:
	_buehne()
	Klang.dauerschleife("meer", -22.0)
	_wahl.call_deferred(true)
	for a in OS.get_cmdline_user_args():
		if a == "--film-fernrohr":
			add_child(load("res://werkzeuge/film_fernrohr.gd").new())
		if a.begins_with("--probe-fernrohr="):
			var probe: Node = load("res://werkzeuge/probe_fernrohr.gd").new()
			probe.set("ordner", a.trim_prefix("--probe-fernrohr="))
			add_child(probe)


func _buehne() -> void:
	var h := Sprite2D.new()
	h.centered = false
	h.texture = load("res://bilder/huegel.png")
	h.scale = Vector2.ONE * 1920.0 / h.texture.get_width()
	h.position.y = -2
	add_child(h)
	drache = Drache.new()
	drache.position = Vector2(345, 560)
	drache.scale = Vector2.ONE * 0.8
	add_child(drache)
	schild = Ding.neu("schild", Vector2(628, 540), 300.0)
	add_child(schild)
	schild_text = Label.new()
	schild_text.size = Vector2(240, 270)
	schild_text.pivot_offset = schild_text.size * 0.5
	schild_text.position = Vector2(628 - 122, 540 - 319)
	schild_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	schild_text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var s := LabelSettings.new()
	s.font = load("res://schrift/Andika-Bold.ttf")
	s.font_size = 158
	s.font_color = Color(0.32, 0.16, 0.07)
	s.outline_size = 10
	s.outline_color = Color(1.0, 0.93, 0.78, 0.55)
	schild_text.label_settings = s
	add_child(schild_text)
	rohr = Ding.neu("fernrohr", Vector2(1010, 560), 390.0)
	add_child(rohr)
	pinguin = Pinguin.new()
	pinguin.position = Vector2(150, 1010)
	add_child(pinguin)
	roboter = Roboter.new()
	roboter.position = Vector2(1770, 965)
	roboter.scale = Vector2.ONE * 0.95
	add_child(roboter)
	for i in 3:
		var l := Linse.new()
		l.position = PLAETZE[i]
		add_child(l)
		linsen.append(l)
	for i in ZIELE.size():
		var l := Linse.new()
		l.groesse = 0.385
		l.position = WAHL_ORT + WAHL_ABSTAND * raster(i, REIHEN)
		add_child(l)
		wahl.append(l)
	for i in AUFGABEN:
		var m := Ding.neu("muschel_zu", Vector2(955 + (i - 2.5) * 92.0, 1056), 62.0, false)
		add_child(m)
		muscheln.append(m)
	_muscheln_leeren()
	zurueck = Ding.neu("knopf_zurueck", Vector2(112, 182), 150.0, false)
	zurueck.aktion = _zurueck
	add_child(zurueck)
	lautsprecher = Ding.neu("knopf_lautsprecher", Vector2(1808, 182), 150.0, false)
	lautsprecher.aktion = _wiederholen
	add_child(lautsprecher)


## Platz des i-ten Buchstabens in zentrierten Zeilen, in Spalten und Zeilen von der Mitte aus.
static func raster(i: int, reihen: Array) -> Vector2:
	var zeile := 0
	while i >= reihen[zeile]:
		i -= reihen[zeile]
		zeile += 1
	return Vector2(i - (reihen[zeile] - 1) * 0.5, zeile - (reihen.size() - 1) * 0.5)


func _muscheln_leeren() -> void:
	for m in muscheln:
		m.modulate = Color(0.95, 0.95, 0.95, 0.42)


func _process(delta: float) -> void:
	drache.mund(Sprecher.mund() if Sprecher.spricht() else 0.0)
	if phase == "frage" and not Sprecher.spricht():
		_warten += delta
		if _warten > 9.0 and _erinnert < 2:
			_warten = 0.0
			_erinnert += 1
			_frage()


# --- Buchstabe waehlen ------------------------------------------------------

func _wahl(erstes_mal: bool) -> void:
	phase = "wahl"
	schild_text.text = ""
	for m in muscheln:
		m.modulate.a = 0.0
	var z := ZIELE.keys()
	for i in z.size():
		wahl[i].zeige_buchstabe(z[i])
		wahl[i].auf()
		wahl[i].strahlen(Stand.laut(z[i]).runden > 0)
		await get_tree().create_timer(0.03).timeout
	if phase == "wahl":
		await Sprecher.sage((["p_start", 0.25] if erstes_mal else []) + ["p_waehle"])


func _starten(z: String) -> void:
	phase = "start"
	ziel = z
	aufgabe = 0
	_folge = []
	while _folge.size() < AUFGABEN:
		var w: Array = ZIELE[z].duplicate()
		w.shuffle()
		if not _folge.is_empty() and w[0] == _folge.back():
			w.reverse()
		_folge.append_array(w)
	for l in wahl:
		if l.wort == z:
			l.jubeln()
	schild_text.label_settings.font_size = [158, 132, 96][mini(z.length(), 3) - 1]
	schild_text.text = z
	_schild_huepft()
	await Sprecher.sage([_laut(z), 0.3])
	for l in wahl:
		l.zu()
	_muscheln_leeren()
	await get_tree().create_timer(0.3).timeout
	if phase == "start":
		_neue_aufgabe()


func _laut(z: String) -> String:
	return "laut_" + z.to_lower()


func _schild_huepft() -> void:
	var tw := create_tween()
	tw.tween_property(schild_text, "scale", Vector2.ONE * 1.25, 0.14).set_trans(Tween.TRANS_SINE)
	tw.tween_property(schild_text, "scale", Vector2.ONE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


# --- Aufgabe ----------------------------------------------------------------

func _neue_aufgabe() -> void:
	phase = "zeigen"
	hilfen = 0
	_erinnert = 0
	_warten = 0.0
	richtig = randi() % 3
	var falsch: Array = []
	for z in ZIELE:
		if z != ziel and not z in FERN.get(ziel, []):
			falsch.append_array(ZIELE[z])
	falsch = falsch.filter(func(w: String) -> bool: return not w in NICHT.get(ziel, []))
	falsch.shuffle()
	for i in 3:
		linsen[i].zeige_bild(_folge[aufgabe] if i == richtig else falsch.pop_back())
	var nr := aufgabe
	for i in 3:
		_rohr_drehen([-0.09, 0.0, 0.09][i])
		linsen[i].auf()
		await get_tree().create_timer(0.3).timeout
		if phase != "zeigen" or nr != aufgabe:
			return
		linsen[i].huepfen()
		if not await Sprecher.sage(["wort_" + linsen[i].wort, 0.22]) or phase != "zeigen":
			return
	_rohr_drehen(0.0)
	_frage()


func _rohr_drehen(w: float) -> void:
	create_tween().tween_property(rohr.bild, "rotation", w, 0.3).set_trans(Tween.TRANS_SINE)


func _frage() -> void:
	phase = "frage"
	_warten = 0.0
	_schild_huepft()
	Sprecher.sage(["p_frage", 0.06, _laut(ziel)])


func _wiederholen() -> void:
	lautsprecher.federn(0.08)
	match phase:
		"wahl":
			Sprecher.sage(["p_waehle"])
		"frage":
			var teile: Array = []
			for l in linsen:
				if not l.gedimmt:
					teile.append_array(["wort_" + l.wort, 0.15])
			_huepfen_beim_wort()
			if await Sprecher.sage(teile) and phase == "frage":
				_frage()


## Das Bild, dessen Wort gerade gesprochen wird, huepft.
func _huepfen_beim_wort() -> void:
	if Sprecher.faengt_an.is_connected(_wort_zeigen):
		return
	Sprecher.faengt_an.connect(_wort_zeigen)
	await get_tree().create_timer(6.0).timeout
	if Sprecher.faengt_an.is_connected(_wort_zeigen):
		Sprecher.faengt_an.disconnect(_wort_zeigen)


func _wort_zeigen(teil: String) -> void:
	for l in linsen:
		if teil == "wort_" + l.wort:
			l.huepfen()


func antwort(i: int) -> void:
	if linsen[i].gedimmt:
		return
	if i == richtig:
		_geloest()
	else:
		_helfen(i)


func _geloest() -> void:
	phase = "geloest"
	Stand.geloest(ziel, hilfen)
	var l := linsen[richtig]
	Stand.sammeln(l.wort)
	for k in 3:
		linsen[k].strahlen(k == richtig)
		if k != richtig:
			linsen[k].dimmen()
	l.jubeln()
	l.huepfen()
	Klang.spiele("glitzer", -5.0)
	Teilchen.einmal(self, l.position, "sterne")
	var m := muscheln[aufgabe]
	create_tween().tween_property(m, "modulate", Color(1.25, 1.05, 0.5, 1.0), 0.3)
	m.federn(0.25)
	roboter.staunen()
	pinguin.staunen()
	await Sprecher.sage([LOB.pick_random(), 0.15])
	_schild_huepft()
	await Sprecher.sage([_laut(ziel), 0.12])
	l.huepfen()
	await Sprecher.sage(["wort_" + l.wort, 0.45])
	for k in linsen:
		k.zu()
	await get_tree().create_timer(0.35).timeout
	aufgabe += 1
	if aufgabe < AUFGABEN:
		_neue_aufgabe()
	else:
		_runde_fertig()


func _helfen(i: int) -> void:
	hilfen += 1
	phase = "frage"
	_warten = 0.0
	var l := linsen[i]
	l.schuetteln()
	l.huepfen()
	var stand := aufgabe
	if hilfen == 1:
		# das angetippte Wort hoeren und mit dem Laut vergleichen
		if await Sprecher.sage(["wort_" + l.wort, 0.3, "p_nochmal", 0.1, _laut(ziel)]) and stand == aufgabe:
			_schild_huepft()
	elif hilfen == 2:
		l.dimmen()
		var r := linsen[richtig]
		if await Sprecher.sage(["wort_" + l.wort, 0.3, _laut(ziel), 0.25]) and stand == aufgabe:
			r.huepfen()
			Sprecher.sage(["wort_" + r.wort])
	else:
		l.dimmen()
		var r := linsen[richtig]
		r.strahlen(true)
		if await Sprecher.sage(["p_zusammen", 0.15, _laut(ziel), 0.1]) and stand == aufgabe:
			r.huepfen()
			Sprecher.sage(["wort_" + r.wort, 0.3, "p_tipp"])


func _runde_fertig() -> void:
	Stand.runde(ziel)
	phase = "geloest"
	Klang.spiele("regenbogen")
	for i in 5:
		Teilchen.einmal(self, Vector2(400 + i * 280, 420 + (i % 2) * 120), "sterne")
	for i in muscheln.size():
		get_tree().create_timer(i * 0.1).timeout.connect(muscheln[i].federn.bind(0.3))
	roboter.antippen()
	pinguin.antippen()
	drache.staunen()
	await Sprecher.sage(["p_geschafft", 0.8])
	if phase == "ende":
		return
	if Stand.teil_verdienen():
		Stand.weiter = "res://szenen/fernrohr.tscn"
		phase = "ende"
		get_tree().change_scene_to_file("res://szenen/werft.tscn")
		return
	_wahl(false)


# --- Bedienung --------------------------------------------------------------

func _zurueck() -> void:
	Sprecher.still()
	phase = "ende"
	Klang.spiele("plopp", -4.0)
	await zurueck.federn().finished
	get_tree().change_scene_to_file("res://szenen/strand.tscn")


func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventScreenTouch and e.pressed:
		tippen(get_canvas_transform().affine_inverse() * e.position)
	elif e is InputEventKey and e.pressed and e.keycode == KEY_ESCAPE:
		_zurueck()


func tippen(p: Vector2) -> void:
	Tippring.zeigen(self, p)
	roboter.schau_hin(p)
	for d in [zurueck, lautsprecher]:
		if d.getroffen(p):
			d.antippen()
			return
	if phase == "wahl":
		for l in wahl:
			if l.getroffen(p):
				_starten(l.wort)
				return
	for i in 3:
		if linsen[i].getroffen(p):
			if phase == "frage" or (phase == "zeigen" and linsen[2].scale.x > 0.6):
				antwort(i)
			return
	if drache.getroffen(p) or schild.getroffen(p):
		if phase == "frage":
			_frage()
		return
	for f in [pinguin, roboter]:
		if f.getroffen(p):
			f.antippen()
			return
