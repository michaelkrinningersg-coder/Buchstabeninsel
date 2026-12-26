extends Node2D
## Fasstrommel: Woerter in Silben trommeln. Bei jedem Schlag huepft der Pinguin einen Stein weiter.
## Erst gemeinsam (jeder Schlag spricht seine Silbe), dann allein (Wie oft musst du trommeln?).
## Hilfe: 1. Silben noch einmal hoeren, 2. die Boegen bleiben stehen, 3. gemeinsam trommeln.

const WOERTER := ["maus", "hund", "kuh", "fisch", "mond", "baum", "boot", "krebs",
	"affe", "ente", "igel", "loewe", "katze", "sonne", "apfel", "mama", "muschel", "lama", "lampe", "leiter", "insel", "iglu", "imker",
	"saege", "seife", "salat", "sofa", "oma", "limo", "lolli", "lasso",
	"nest", "nuss", "tisch", "ring", "frosch", "fuchs", "pilz",
	"nase", "papa", "opa", "tasse", "pirat", "pizza",
	"uhr", "haus", "hut", "herz", "wal", "wurm", "wolf", "ball", "baer", "buch", "geist",
	"uhu", "dino", "hase", "hose", "dose", "wolke", "krone", "kuchen", "gabel",
	"banane", "melone", "ameise", "ananas", "omnibus", "motorrad", "schmetterling", "salami",
	"tomate", "roboter", "gitarre",
	"zahn", "zelt", "zug", "schaf", "schiff", "schuh", "schwein", "eis", "clown",
	"auto", "auge", "aufzug", "eimer", "jacke", "jojo", "zebra", "schlange", "schnecke", "computer"]
const AUFGABEN := 6
const START := Vector2(330, 668)
const STEINE := [Vector2(610, 690), Vector2(850, 676), Vector2(1090, 690), Vector2(1330, 676)]
const PAUSE := 1.5                          # so lange nach dem letzten Schlag wird nachgezaehlt
const LOB := ["p_genau", "p_super", "p_toll"]

var drache: Drache
var roboter: Roboter
var pinguin: Pinguin
var trommel: Ding
var zurueck: Ding
var lautsprecher: Ding
var linse: Linse
var boegen: Boegen
var steine: Array[Ding] = []
var muscheln: Array[Ding] = []
var phase := "start"                        # start, zeigen, trommeln, pruefen, geloest, ende
var wort := ""
var silben := 1
var gemeinsam := true
var aufgabe := 0
var hilfen := 0
var schlaege := 0
var _folge: Array = []                      # [Wort, gemeinsam]
var _seit := 0.0                            # Zeit seit dem letzten Schlag
var _warten := 0.0
var _erinnert := 0
var _letzter := 0
var _huepf: Tween


func _ready() -> void:
	_buehne()
	Klang.dauerschleife("meer", -20.0)
	_neue_runde.call_deferred(true)
	for a in OS.get_cmdline_user_args():
		if a == "--film-trommel":
			add_child(load("res://werkzeuge/film_trommel.gd").new())
		if a.begins_with("--probe-trommel="):
			var probe: Node = load("res://werkzeuge/probe_trommel.gd").new()
			probe.set("ordner", a.trim_prefix("--probe-trommel="))
			add_child(probe)


func _buehne() -> void:
	var h := Sprite2D.new()
	h.centered = false
	h.texture = load("res://bilder/lagune.png")
	h.scale = Vector2.ONE * 1920.0 / h.texture.get_width()
	h.position.y = -2
	add_child(h)
	add_child(Ding.neu("inselchen", START + Vector2(0, 40), 172.0, false))
	for i in STEINE.size():
		var s := Ding.neu("stein", STEINE[i] + Vector2(0, 44), 88.0, false)
		if i % 2 == 1:
			s.bild.flip_h = true
		add_child(s)
		steine.append(s)
	pinguin = Pinguin.new()
	pinguin.scale = Vector2(-0.52, 0.52)
	pinguin.position = START
	add_child(pinguin)
	linse = Linse.new()
	linse.position = Vector2(960, 196)
	linse.groesse = 0.9
	add_child(linse)
	boegen = Boegen.new()
	boegen.position = Vector2(960, 456)
	add_child(boegen)
	drache = Drache.new()
	drache.position = Vector2(205, 1018)
	drache.scale = Vector2.ONE * 0.74
	add_child(drache)
	roboter = Roboter.new()
	roboter.position = Vector2(1765, 1000)
	roboter.scale = Vector2.ONE * 0.92
	add_child(roboter)
	trommel = Ding.neu("trommel", Vector2(960, 1046), 304.0)
	trommel.trefferrand = 34.0
	add_child(trommel)
	for i in AUFGABEN:
		var m := Ding.neu("muschel_zu", Vector2(960 + (i - 2.5) * 92.0 + (-210.0 if i < 3 else 210.0), 1058), 58.0, false)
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
		m.modulate = Color(0.95, 0.95, 0.95, 0.42)
	var geuebt: bool = Stand.eintrag("trommeln", "runden").runden > 0
	var topf := {}
	for w in WOERTER:
		var n: int = Wortschatz.silben(w).size()
		if not topf.has(n):
			topf[n] = []
		topf[n].append(w)
	for n in topf:
		topf[n].shuffle()
	var anzahlen := [2, 3, 1, 3, 2, 1 + randi() % 3]
	if geuebt:
		anzahlen.shuffle()
	_folge = []
	for i in AUFGABEN:
		_folge.append([topf[anzahlen[i]].pop_back(), i < (1 if geuebt else 2)])
	if erstes_mal:
		await get_tree().create_timer(0.4).timeout
		await Sprecher.sage(["t_start", 0.2])
	if phase == "start":
		_naechste()


func _naechste() -> void:
	wort = _folge[aufgabe][0]
	gemeinsam = _folge[aufgabe][1]
	boegen.texte = Wortschatz.silben(wort)
	silben = boegen.texte.size()
	hilfen = 0
	_erinnert = 0
	schlaege = 0
	boegen.leeren()
	phase = "zeigen"
	var nr := aufgabe
	_zum_start()
	linse.zeige_bild(wort)
	linse.auf()
	await get_tree().create_timer(0.4).timeout
	linse.huepfen()
	if not await Sprecher.sage(["wort_" + wort, 0.4]) or nr != aufgabe or phase != "zeigen":
		return
	if gemeinsam:
		if not await _vorsprechen() or nr != aufgabe or phase != "zeigen":
			return
	_dran("t_dran" if gemeinsam else "t_wie")


## Spricht das Wort in Silben. Die Trommel schlaegt mit, unter dem Bild entsteht je Silbe ein Bogen.
func _vorsprechen(mit_huepfen := false) -> bool:
	boegen.werte.clear()
	for i in silben:
		boegen.bogen()
		_trommel_bebt(i, -9.0)
		linse.huepfen()
		if mit_huepfen and i < steine.size():
			steine[i].federn(0.1)
		if not await Sprecher.sage([_silbe(i), 0.12]):
			return false
	await get_tree().create_timer(0.25).timeout
	return phase != "ende"


func _silbe(i: int) -> String:
	return "wort_" + wort if silben == 1 else "takt_%s_%d" % [wort, i + 1]


func _dran(ansage: String, boegen_lassen := false) -> void:
	schlaege = 0
	_seit = 0.0
	_warten = 0.0
	boegen.punkte = 0
	if not boegen_lassen:
		boegen.leeren()
	phase = "trommeln"
	trommel.federn(0.1)
	Teilchen.einmal(self, trommel.position + Vector2(0, -250), "sterne")
	Sprecher.sage([ansage])


func schlagen() -> void:
	# zwei Finger gleichzeitig oder ein prellender Finger zaehlen als ein Schlag
	var jetzt := Time.get_ticks_msec()
	if jetzt - _letzter < 110:
		return
	_letzter = jetzt
	if phase != "trommeln":
		_trommel_bebt(0, -6.0)
		return
	if schlaege >= STEINE.size() or (gemeinsam and schlaege >= silben):
		return
	_trommel_bebt(schlaege, -1.0)
	_huepfe_zu(STEINE[schlaege])
	steine[schlaege].federn(0.1)
	schlaege += 1
	_seit = 0.0
	_warten = 0.0
	if gemeinsam:
		if boegen.werte.size() < schlaege:
			boegen.bogen()
		linse.huepfen()
		Sprecher.sage([_silbe(schlaege - 1)])
		if schlaege == silben:
			phase = "pruefen"
			await get_tree().create_timer(1.0).timeout
			if phase == "pruefen":
				_geloest()
	else:
		Sprecher.still()
		boegen.punkt()


func _trommel_bebt(nr: int, laut: float) -> void:
	Klang.spiele("trommel_%d" % (nr % 3 + 1), laut)
	trommel.federn(0.09)
	var r := Welle.new()
	r.position = trommel.position + Vector2(0, -258)
	add_child(r)


func _process(delta: float) -> void:
	drache.mund(Sprecher.mund() if Sprecher.spricht() else 0.0)
	if phase != "trommeln":
		return
	if schlaege > 0 and not gemeinsam:
		_seit += delta
		if _seit > PAUSE or schlaege >= STEINE.size():
			_pruefen()
	elif not Sprecher.spricht():
		_warten += delta
		if _warten > 7.0 and _erinnert < 2:
			_warten = 0.0
			_erinnert += 1
			_wiederholen()


func _pruefen() -> void:
	phase = "pruefen"
	var nr := aufgabe
	if schlaege != silben:
		_helfen()
		return
	# nachzaehlen: jede Silbe legt sich als Bogen ueber ihren Schlag
	if await _vorsprechen(true) and nr == aufgabe and phase == "pruefen":
		_geloest()


func _geloest() -> void:
	phase = "geloest"
	Stand.geloest(str(silben), hilfen, "trommeln")
	Stand.sammeln(wort)
	Klang.spiele("glitzer", -5.0)
	Teilchen.einmal(self, linse.position, "sterne")
	linse.jubeln()
	var m := muscheln[aufgabe]
	create_tween().tween_property(m, "modulate", Color(1.25, 1.05, 0.5, 1.0), 0.3)
	m.federn(0.25)
	roboter.staunen()
	pinguin.staunen()
	await Sprecher.sage([LOB.pick_random(), 0.2])
	linse.huepfen()
	await Sprecher.sage(["wort_" + wort, 0.6])
	if phase == "ende":
		return
	linse.zu()
	boegen.leeren()
	await get_tree().create_timer(0.35).timeout
	if phase == "ende":
		return
	aufgabe += 1
	if aufgabe < AUFGABEN:
		_naechste()
	else:
		_runde_fertig()


func _helfen() -> void:
	hilfen += 1
	var nr := aufgabe
	linse.schuetteln()
	await get_tree().create_timer(0.3).timeout
	_zum_start()
	if hilfen >= 3:
		gemeinsam = true
	if not await Sprecher.sage(["p_zusammen" if gemeinsam else "p_nochmal", 0.25]) or nr != aufgabe or phase != "pruefen":
		return
	boegen.leeren()
	if await _vorsprechen() and nr == aufgabe and phase == "pruefen":
		_dran("t_dran", hilfen >= 2)


func _runde_fertig() -> void:
	Stand.runde("runden", "trommeln")
	phase = "geloest"
	Klang.spiele("regenbogen")
	for i in 5:
		Teilchen.einmal(self, Vector2(400 + i * 280, 380 + (i % 2) * 120), "sterne")
	for i in muscheln.size():
		get_tree().create_timer(i * 0.1).timeout.connect(muscheln[i].federn.bind(0.3))
	roboter.antippen()
	drache.staunen()
	await Sprecher.sage(["t_fertig", 1.0])
	if phase == "ende":
		return
	if Stand.teil_verdienen():
		Stand.weiter = "res://szenen/trommel.tscn"
		phase = "ende"
		get_tree().change_scene_to_file("res://szenen/werft.tscn")
		return
	_neue_runde(false)


# --- Pinguin ----------------------------------------------------------------

func _zum_start() -> void:
	if pinguin.position.distance_to(START) > 5.0:
		pinguin.scale.x = 0.52
		_huepfe_zu(START, 0.55, 150.0)
		await get_tree().create_timer(0.56).timeout
		pinguin.scale.x = -0.52


func _huepfe_zu(ziel: Vector2, dauer := 0.3, hoch := 78.0) -> void:
	if _huepf and _huepf.is_valid():
		_huepf.kill()
	pinguin.frei_machen()
	var von := pinguin.position
	_huepf = pinguin.bewegung()
	_huepf.tween_method(func(u: float) -> void:
		pinguin.position = von.lerp(ziel, u) + Vector2(0, -sin(u * PI) * hoch), 0.0, 1.0, dauer)
	pinguin.dreh(_huepf.parallel(), "arm_l", 0.6, 0.0, dauer)
	pinguin.dreh(_huepf.parallel(), "arm_r", -0.5, 0.0, dauer)
	_huepf.tween_callback(func() -> void: pinguin.beschaeftigt = false)


# --- Bedienung --------------------------------------------------------------

func _wiederholen() -> void:
	lautsprecher.federn(0.08)
	if phase != "trommeln" or schlaege > 0:
		return
	var nr := aufgabe
	linse.huepfen()
	if await Sprecher.sage(["wort_" + wort, 0.3]) and nr == aufgabe and phase == "trommeln" and schlaege == 0:
		trommel.federn(0.1)
		Sprecher.sage(["t_dran" if gemeinsam else "t_wie"])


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
	if trommel.getroffen(p):
		schlagen()
		return
	if linse.getroffen(p) and phase == "trommeln" and schlaege == 0:
		linse.huepfen()
		Sprecher.sage(["wort_" + wort])
		return
	if drache.getroffen(p):
		_wiederholen()
	elif roboter.getroffen(p):
		roboter.antippen()
