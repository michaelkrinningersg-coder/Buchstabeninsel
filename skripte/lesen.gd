extends Node2D
## Flaschenpost: Im Brief steht ein Wort aus Silben. Erst schiebt das Kind die Silben zusammen und hoert sie,
## dann wird das ganze Wort einmal gesprochen. Spaeter liest es dasselbe Wort allein. Danach sucht es das passende Bild.

## Die naechste Stufe kommt dazu, wenn aus der vorigen alles einmal gelesen ist. Die letzte enthaelt auch noch unbekannte Buchstaben.
const STUFEN := [
	["mama", "lama", "oma", "limo", "sofa", "lila"],
	["lolli", "lasso", "salami", "salat"],
	["papa", "opa", "nase", "ente", "tasse"],
	["pirat", "tomate"],
	["hase", "hose", "dino", "dose"],
	["uhu", "wolke", "krone", "gabel"],
	["auto", "jojo", "eimer"],
	["seife", "leiter", "zebra"],
	["banane", "melone", "ananas", "ameise", "pizza"],
]
## Bilder, die aehnlich klingen oder anfangen: nur wer liest, findet das richtige.
const AEHNLICH := {
	"mama": ["lama", "maus", "melone"], "lama": ["mama", "lampe", "salami"], "oma": ["mama", "ofen", "omnibus"],
	"limo": ["lila", "libelle", "leiter"], "sofa": ["sonne", "seife", "salat"], "lila": ["limo", "libelle", "lama"],
	"lolli": ["lokomotive", "limo", "lila"], "lasso": ["lama", "lampe", "sofa"], "salami": ["salat", "sofa", "lama"],
	"salat": ["salami", "sofa", "seife"], "banane": ["ananas", "baum", "boot"], "melone": ["mama", "motorrad", "muschel"],
	"papa": ["palme", "pizza", "papagei"], "opa": ["oma", "papa", "ofen"], "nase": ["nashorn", "nadel", "nest"], "ente": ["esel", "elefant", "ameise"],
	"tasse": ["tisch", "tomate", "tiger"], "pirat": ["pizza", "pilz", "pinguin"], "tomate": ["telefon", "tiger", "tasse"],
	"pizza": ["pirat", "pilz", "papa"],
	"hase": ["hose", "nase", "haus"], "hose": ["hase", "dose", "hut"], "dino": ["dose", "drache", "delfin"], "dose": ["hose", "dino", "daumen"],
	"uhu": ["uhr", "ufo", "hut"], "wolke": ["wolf", "wal", "wurm"], "krone": ["kuchen", "kamel", "koffer"], "gabel": ["gurke", "geist", "nadel"],
	"auto": ["auge", "aufzug", "ameise"], "jojo": ["joghurt", "jacke", "opa"], "eimer": ["eis", "eidechse", "leiter"],
	"seife": ["salat", "sofa", "saege"], "leiter": ["lampe", "eimer", "loewe"], "zebra": ["zelt", "zitrone", "zahn"],
	"ananas": ["banane", "ameise", "affe"], "ameise": ["ananas", "apfel", "mama"],
}
const AUFGABEN := 6
const BRIEF := Vector2(960, 300)
const ZEILE := 372.0                         # Unterkante der Kloetze im Brief
const LINSEN := [Vector2(610, 772), Vector2(960, 772), Vector2(1310, 772)]
const RAND := 420.0                          # so weit duerfen die Kloetze von der Briefmitte weg
const LOB := ["p_genau", "p_super", "p_toll"]

var drache: Drache
var roboter: Roboter
var pinguin: Pinguin
var zurueck: Ding
var lautsprecher: Ding
var flasche: Ding
var brief: Sprite2D
var gruppen: Array[Silbe] = []
var linsen: Array[Linse] = []
var muscheln: Array[Ding] = []
var zeile: Silbenzeile
var phase := "start"                         # start, flasche, oeffnen, schieben, lesen, waehlen, helfen, geloest, ende
var wort := ""
var silben: Array = []
var gemeinsam := true
var aufgabe := 0
var hilfen := 0
var richtig := 0
var _folge: Array = []                       # [Wort, gemeinsam]
var _fest: Array[bool] = []                  # Luecke i ist schon geschlossen
var _gehoert := {}
var _finger := -1
var _griff := 0.0
var _weg := 0.0
var _warten := 0.0
var _erinnert := 0
var _t := 0.0


func _ready() -> void:
	_buehne()
	Klang.dauerschleife("meer", -24.0)
	_neue_runde.call_deferred(true)
	for a in OS.get_cmdline_user_args():
		if a == "--film-lesen":
			add_child(load("res://werkzeuge/film_lesen.gd").new())
		if a.begins_with("--probe-lesen="):
			var probe: Node = load("res://werkzeuge/probe_lesen.gd").new()
			probe.set("ordner", a.trim_prefix("--probe-lesen="))
			add_child(probe)


func _buehne() -> void:
	var h := Sprite2D.new()
	h.centered = false
	h.texture = load("res://bilder/kajuete.png")
	h.position.y = -2
	add_child(h)
	brief = Sprite2D.new()
	brief.texture = load("res://bilder/brief.png")
	brief.position = BRIEF
	brief.scale = Vector2.ZERO
	add_child(brief)
	drache = Drache.new()
	drache.position = Vector2(205, 1018)
	drache.scale = Vector2.ONE * 0.74
	add_child(drache)
	roboter = Roboter.new()
	roboter.position = Vector2(1745, 1000)
	roboter.scale = Vector2.ONE * 0.92
	add_child(roboter)
	pinguin = Pinguin.new()
	pinguin.position = Vector2(425, 1034)
	pinguin.scale = Vector2(-0.5, 0.5)
	add_child(pinguin)
	flasche = Ding.neu("flaschenpost", Vector2(960, 960), 400.0)
	flasche.visible = false
	add_child(flasche)
	for i in 3:
		var l := Linse.new()
		l.groesse = 0.72
		l.position = LINSEN[i]
		add_child(l)
		linsen.append(l)
	for i in AUFGABEN:
		var m := Ding.neu("muschel_zu", Vector2(960 + (i - 2.5) * 92.0, 1062), 60.0, false)
		add_child(m)
		muscheln.append(m)
	zurueck = Ding.neu("knopf_zurueck", Vector2(112, 182), 150.0, false)
	zurueck.aktion = _zurueck
	add_child(zurueck)
	lautsprecher = Ding.neu("knopf_lautsprecher", Vector2(1808, 182), 150.0, false)
	lautsprecher.aktion = _wiederholen
	add_child(lautsprecher)


# --- Ablauf -----------------------------------------------------------------

func _neue_runde(erstes_mal: bool) -> void:
	phase = "start"
	aufgabe = 0
	for m in muscheln:
		m.modulate = Color(1.15, 1.12, 1.08, 0.62)
	# drei Woerter, die am seltensten dran waren, aus den schon erreichten Stufen
	var alle := []
	for s in STUFEN:
		alle.append_array(s)
		if s.any(func(w: String) -> bool: return _gelesen(w) == 0):
			break
	alle.shuffle()
	alle.sort_custom(func(a: String, b: String) -> bool: return _gelesen(a) < _gelesen(b))
	var drei := alle.slice(0, 3)
	_folge = []
	for w in drei:
		_folge.append([w, true])
	var nochmal := drei.duplicate()
	while nochmal[0] == drei[2]:
		nochmal.shuffle()
	for w in nochmal:
		_folge.append([w, false])
	if erstes_mal:
		await get_tree().create_timer(0.4).timeout
		await Sprecher.sage(["l_start", 0.2])
	if phase == "start":
		_naechste()


func _gelesen(w: String) -> int:
	return int(Stand.eintrag("woerter", w).allein + Stand.eintrag("woerter", w).mit_hilfe)


func _naechste() -> void:
	wort = _folge[aufgabe][0]
	gemeinsam = _folge[aufgabe][1]
	silben = Wortschatz.silben(wort)
	hilfen = 0
	_erinnert = 0
	_warten = 0.0
	_finger = -1
	_gehoert.clear()
	phase = "flasche"
	flasche.visible = true
	flasche.modulate.a = 1.0
	flasche.rotation = -0.5
	flasche.position = Vector2(560, 940)
	flasche.scale = Vector2.ONE * 0.4
	Klang.spiele("huepf", -4.0)
	pinguin.staunen()
	var tw := create_tween()
	tw.tween_property(flasche, "position:x", 960.0, 0.5)
	tw.parallel().tween_property(flasche, "scale", Vector2.ONE, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(flasche, "rotation", 0.0, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if aufgabe == 3:
		await Sprecher.sage(["l_allein", 0.2])
	if phase == "flasche" and (aufgabe in [0, 3] or randf() < 0.4):
		Sprecher.sage(["l_flasche"])


func _oeffnen() -> void:
	phase = "oeffnen"
	var nr := aufgabe
	Sprecher.still()
	Klang.spiele("plopp", 0.0, 0.8)
	Teilchen.einmal(self, flasche.position + Vector2(0, -400), "sterne")
	var tw := create_tween()
	tw.tween_property(flasche, "scale", Vector2(1.14, 0.88), 0.08)
	tw.tween_property(flasche, "scale", Vector2(0.94, 1.08), 0.1)
	tw.tween_property(flasche, "modulate:a", 0.0, 0.3)
	brief.position = flasche.position + Vector2(0, -260)
	brief.scale = Vector2(0.04, 0.25)
	brief.rotation = 0.3
	Klang.spiele("rascheln", -2.0)
	var bt := create_tween()
	bt.tween_property(brief, "position", BRIEF, 0.4).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	bt.parallel().tween_property(brief, "rotation", 0.0, 0.4)
	bt.parallel().tween_property(brief, "scale", Vector2(0.09, 1.0), 0.4)
	bt.tween_property(brief, "scale:x", 1.0, 0.42).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	await bt.finished
	flasche.visible = false
	flasche.scale = Vector2.ONE
	if nr != aufgabe or phase != "oeffnen":
		return
	_kloetze_legen()
	await get_tree().create_timer(0.4 + silben.size() * 0.12).timeout
	if nr != aufgabe or phase != "oeffnen":
		return
	_warten = 0.0
	if gemeinsam:
		phase = "schieben"
		Sprecher.sage(["l_schieb"])
	else:
		_bilder_zeigen()


func _kloetze_legen() -> void:
	var kante := 128.0 if "".join(silben).length() < 6 else 112.0
	_fest.clear()
	for i in silben.size():
		var g := Silbe.neu(silben[i], kante, Boegen.FARBEN[i % 2])
		g.faerben()
		g.position = Vector2(_ruheort(i, kante), ZEILE)
		add_child(g)
		gruppen.append(g)
		if i > 0:
			_fest.append(not gemeinsam)
		get_tree().create_timer(i * 0.12).timeout.connect(g.auf)


## Mitte der Silbe i: verstreut (noch zu schieben) oder fertig nebeneinander.
func _ruheort(i: int, kante: float, zusammen := false) -> float:
	var ganz := 0.0
	for s in silben:
		ganz += Silbe.breite_von(s, kante)
	var luecke := 0.0 if zusammen or not gemeinsam else (200.0 if silben.size() == 2 else 58.0)
	var x := BRIEF.x - (ganz + luecke * (silben.size() - 1)) * 0.5
	for k in i:
		x += Silbe.breite_von(silben[k], kante) + luecke
	return x + Silbe.breite_von(silben[i], kante) * 0.5


## Alle Kloetze, die mit Silbe i schon verbunden sind.
func _verbund(i: int) -> Array:
	var a := i
	while a > 0 and _fest[a - 1]:
		a -= 1
	var b := i
	while b < _fest.size() and _fest[b]:
		b += 1
	return range(a, b + 1)


func _schnappen() -> void:
	for g in _fest.size():
		if _fest[g]:
			continue
		var frei := gruppen[g + 1].position.x - gruppen[g + 1].breite() * 0.5 - gruppen[g].position.x - gruppen[g].breite() * 0.5
		if frei < 34.0:
			_verbinden(g)


func _verbinden(g: int) -> void:
	_finger = -1
	var links := _verbund(g)
	var rechts := _verbund(g + 1)
	_fest[g] = true
	Klang.spiele("holz", -4.0, 1.1)
	# der bewegte Teil rutscht genau an den anderen
	var spalt := gruppen[g + 1].position.x - gruppen[g + 1].breite() * 0.5 - gruppen[g].position.x - gruppen[g].breite() * 0.5
	for i in links:
		gruppen[i].position.x += spalt * 0.5
	for i in rechts:
		gruppen[i].position.x -= spalt * 0.5
	Teilchen.einmal(self, Vector2(gruppen[g].position.x + gruppen[g].breite() * 0.5, ZEILE - 60.0), "sterne")
	if false in _fest:
		return
	phase = "lesen"
	var nr := aufgabe
	var tw := create_tween()
	for i in gruppen.size():
		tw.parallel().tween_property(gruppen[i], "position:x", _ruheort(i, gruppen[i].kante, true), 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	await tw.finished
	if nr != aufgabe or phase != "lesen":
		return
	await get_tree().create_timer(0.15).timeout
	# erst langsam, dann fluessig: so verschmelzen die Silben im Ohr zum Wort
	for pause in [0.35, 0.0]:
		if not await _vorlesen(pause) or nr != aufgabe or phase != "lesen":
			return
		await get_tree().create_timer(0.35).timeout
	if nr == aufgabe and phase == "lesen" and await _ganzes_wort() and nr == aufgabe and phase == "lesen":
		_bilder_zeigen()


func _ganzes_wort() -> bool:
	for g in gruppen:
		g.huepfen()
	return await Sprecher.sage(["wort_" + wort, 0.35])


## Jede Silbe klingt und zieht dabei ihren Bogen.
func _vorlesen(pause: float) -> bool:
	for g in gruppen:
		g.bogen = 0.0
	for i in gruppen.size():
		gruppen[i].bogen_ziehen(0.3)
		gruppen[i].huepfen()
		var teile: Array = [_ton(i)]
		if pause > 0.0:
			teile.append(pause)
		if not await Sprecher.sage(teile):
			return false
	return phase != "ende"


func _ton(i: int) -> String:
	return "takt_%s_%d" % [wort, i + 1]


func _bilder_zeigen() -> void:
	phase = "waehlen"
	_warten = 0.0
	var falsch: Array = AEHNLICH[wort].duplicate()
	falsch.shuffle()
	richtig = randi() % 3
	for i in 3:
		linsen[i].rotation = 0.0
		linsen[i].zeige_bild(wort if i == richtig else falsch.pop_back())
		get_tree().create_timer(i * 0.12).timeout.connect(linsen[i].auf)
	Sprecher.sage(["l_bild"])


func _gewaehlt(i: int) -> void:
	if linsen[i].gedimmt:
		return
	if i == richtig:
		_geloest()
		return
	hilfen += 1
	phase = "helfen"
	var nr := aufgabe
	linsen[i].schuetteln()
	Klang.spiele("plopp", -8.0, 0.8)
	await get_tree().create_timer(0.25).timeout
	linsen[i].dimmen()
	if hilfen >= 2:
		linsen[richtig].strahlen(true)
	if not await Sprecher.sage(["l_lies", 0.2]) or nr != aufgabe or phase != "helfen":
		return
	if await _vorlesen(0.3) and await _ganzes_wort() and nr == aufgabe and phase == "helfen":
		phase = "waehlen"
		_warten = 0.0


func _geloest() -> void:
	phase = "geloest"
	Stand.geloest(wort, hilfen, "woerter")
	Stand.sammeln(wort)
	for k in 3:
		linsen[k].strahlen(k == richtig)
		if k != richtig:
			linsen[k].dimmen()
	linsen[richtig].jubeln()
	Klang.spiele("glitzer", -5.0)
	Teilchen.einmal(self, linsen[richtig].position, "sterne")
	var m := muscheln[aufgabe]
	create_tween().tween_property(m, "modulate", Color(1.25, 1.05, 0.5, 1.0), 0.3)
	m.federn(0.25)
	roboter.staunen()
	pinguin.staunen()
	for g in gruppen:
		g.bogen_ziehen(0.4)
		g.huepfen()
	await Sprecher.sage([LOB.pick_random(), 0.2])
	linsen[richtig].huepfen()
	await Sprecher.sage(["wort_" + wort, 0.7])
	if phase == "ende":
		return
	for l in linsen:
		l.zu()
	for g in gruppen:
		g.weg()
	gruppen.clear()
	Klang.spiele("rascheln", -8.0)
	create_tween().tween_property(brief, "scale", Vector2(0.0, 0.9), 0.3).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	await get_tree().create_timer(0.45).timeout
	if phase == "ende":
		return
	aufgabe += 1
	if aufgabe < AUFGABEN:
		_naechste()
	else:
		_runde_fertig()


func _runde_fertig() -> void:
	Stand.runde("runden", "woerter")
	Klang.spiele("regenbogen")
	for i in 5:
		Teilchen.einmal(self, Vector2(400 + i * 280, 380 + (i % 2) * 120), "sterne")
	for i in muscheln.size():
		get_tree().create_timer(i * 0.1).timeout.connect(muscheln[i].federn.bind(0.3))
	roboter.antippen()
	drache.staunen()
	await Sprecher.sage(["l_fertig", 1.0])
	if phase == "ende":
		return
	if Stand.teil_verdienen():
		Stand.weiter = "res://szenen/lesen.tscn"
		phase = "ende"
		get_tree().change_scene_to_file("res://szenen/werft.tscn")
		return
	_neue_runde(false)


func _process(delta: float) -> void:
	_t += delta
	drache.mund(Sprecher.mund() if Sprecher.spricht() else 0.0)
	if phase == "flasche":
		flasche.bild.rotation = sin(_t * 3.0) * 0.05
	if phase in ["flasche", "schieben", "waehlen"] and _finger < 0 and not Sprecher.spricht():
		_warten += delta
		if _warten > 7.0 and _erinnert < 3:
			_warten = 0.0
			_erinnert += 1
			_wiederholen()


func _wiederholen() -> void:
	match phase:
		"flasche":
			flasche.federn(0.1)
			Sprecher.sage(["l_flasche"])
		"schieben":
			for i in gruppen.size():
				gruppen[i].huepfen()
			Sprecher.sage(["l_schieb"])
		"waehlen":
			if await _vorlesen(0.3) and phase == "waehlen" and (not gemeinsam or await _ganzes_wort()) and phase == "waehlen":
				Sprecher.sage(["l_bild"])


# --- Bedienung --------------------------------------------------------------

func _zurueck() -> void:
	Sprecher.still()
	phase = "ende"
	Klang.spiele("plopp", -4.0)
	await get_tree().create_timer(0.25).timeout
	get_tree().change_scene_to_file("res://szenen/strand.tscn")


func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventScreenTouch:
		var p: Vector2 = get_canvas_transform().affine_inverse() * e.position
		if e.pressed:
			tippen(p)
		else:
			loslassen()
	elif e is InputEventScreenDrag:
		ziehen(get_canvas_transform().affine_inverse() * e.position)
	elif e is InputEventKey and e.pressed and e.keycode == KEY_ESCAPE:
		_zurueck()


func tippen(p: Vector2) -> void:
	Tippring.zeigen(self, p)
	roboter.schau_hin(p)
	_warten = 0.0
	if zurueck.getroffen(p):
		zurueck.antippen()
		return
	if lautsprecher.getroffen(p):
		lautsprecher.antippen()
		return
	if phase == "flasche" and flasche.getroffen(p):
		_oeffnen()
		return
	if phase in ["schieben", "waehlen"]:
		for i in gruppen.size():
			if gruppen[i].getroffen(p):
				if phase == "schieben":
					_finger = i
					_griff = gruppen[i].position.x - p.x
					_weg = 0.0
				_silbe_sprechen(i)
				return
	if phase == "waehlen":
		for i in 3:
			if linsen[i].getroffen(p):
				_gewaehlt(i)
				return
	for f in [pinguin, roboter, drache]:
		if f.getroffen(p):
			f.antippen()
			return


func _silbe_sprechen(i: int) -> void:
	gruppen[i].bogen_ziehen(0.3)
	if phase == "waehlen":
		gruppen[i].huepfen()
	_gehoert[i] = true
	Sprecher.sage([_ton(i)])


func ziehen(p: Vector2) -> void:
	if _finger < 0 or phase != "schieben":
		return
	_warten = 0.0
	var dx := p.x + _griff - gruppen[_finger].position.x
	var teil := _verbund(_finger)
	var a: int = teil[0]
	var b: int = teil[-1]
	# nicht ueber die Nachbarn und nicht aus dem Brief hinaus
	var links := BRIEF.x - RAND if a == 0 else gruppen[a - 1].position.x + gruppen[a - 1].breite() * 0.5
	var rechts := BRIEF.x + RAND if b == gruppen.size() - 1 else gruppen[b + 1].position.x - gruppen[b + 1].breite() * 0.5
	dx = clampf(dx, links - (gruppen[a].position.x - gruppen[a].breite() * 0.5), rechts - (gruppen[b].position.x + gruppen[b].breite() * 0.5))
	_weg += absf(dx)
	for i in teil:
		gruppen[i].position.x += dx
	_schnappen()


func loslassen() -> void:
	var war := _finger
	_finger = -1
	if war < 0 or phase != "schieben":
		return
	# Kinder, die nur tippen: sind alle Silben gehoert, ruecken sie von selbst zusammen
	if _weg < 20.0 and _gehoert.size() == gruppen.size():
		var nr := aufgabe
		await get_tree().create_timer(0.7).timeout
		for g in _fest.size():
			if nr == aufgabe and phase == "schieben" and not _fest[g]:
				var tw := create_tween()
				var ziel := gruppen[g].position.x + gruppen[g].breite() * 0.5 + gruppen[g + 1].breite() * 0.5 + 20.0
				tw.tween_property(gruppen[g + 1], "position:x", ziel, 0.4).set_trans(Tween.TRANS_SINE)
				await tw.finished
				if nr == aufgabe and phase == "schieben" and not _fest[g]:
					_verbinden(g)
