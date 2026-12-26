extends Node2D
## Silbenrutsche: Der Pinguin schiebt einen Laut die Rutsche hinunter, bis er an den zweiten stoesst. Aus M und A wird MA.
## Zwei Aufgabenarten: rutschen (Finger zieht den Pinguin) und finden (Wo steht MA?).
## Hilfe beim Finden: 1. die angetippte Silbe rutscht hoerbar zusammen, 2. sie verblasst, 3. gemeinsam loesen.

const WORT := {"MA": "mama", "MO": "motorrad", "AM": "ampel", "OM": "omnibus", "LA": "lama", "LO": "lokomotive",
	"LI": "libelle", "SA": "salat", "SO": "sofa", "IM": "imker",
	"NA": "nase", "RO": "roboter", "FA": "fahrrad", "FE": "feder", "EN": "ente",
	"WA": "wal", "WO": "wolke", "MU": "muschel", "UN": "unterhose",
	"JA": "jacke", "JO": "jojo", "SCHA": "schaf", "SCHU": "schuh", "MAU": "maus", "SEI": "seife", "LEI": "leiter"}
const MUND := {"M": 0.0, "L": 0.3, "S": 0.12, "I": 0.4, "A": 0.85, "O": 0.7, "E": 0.5, "N": 0.2, "R": 0.45, "F": 0.1, "U": 0.35, "W": 0.12, "J": 0.35, "SCH": 0.2, "EI": 0.7, "AU": 0.7}
const AUFGABEN := 6
const ORT := Vector2(310, 205)              # linke obere Ecke der Rutsche
const KANTE := 112.0
const ANZEIGE := Vector2(1232, 452)         # hier steht die fertige Silbe
const LINSE := Vector2(1655, 420)
const LOB := ["p_genau", "p_super", "p_toll"]
const VORSPRUNG := 138.0                    # Klotz liegt vor dem Pinguin

var drache: Drache
var roboter: Roboter
var pinguin: Pinguin
var zurueck: Ding
var lautsprecher: Ding
var linse: Linse
var weg := Curve2D.new()
var klotz_a: Klotz
var klotz_b: Klotz
var fertig: Silbe
var tafeln: Array[Silbe] = []
var muscheln: Array[Ding] = []
var phase := "start"                        # start, rutschen, zusammen, finden, geloest, ende
var silbe := "":
	set(w):
		silbe = w
		laute = Silbe.laute(w)
var laute: PackedStringArray = []            # die beiden Laute der Silbe, z. B. SCH und U
var aufgabe := 0
var hilfen := 0
var ort_s := 0.0                            # Strecke, die der Pinguin gerutscht ist
var _folge: Array = []                      # [Art, Silbe, Auswahl]
var _bahn: Node2D                           # zwischen Rutsche und vorderer Wange
var _ziel_s := 0.0
var _finger := false
var _gedrueckt_seit := 0.0
var _gezogen := 0.0
var _finger_ort := Vector2.ZERO
var _von_selbst := false
var _liegt := false
var _warten := 0.0
var _erinnert := 0
var _halt: AudioStreamPlayer                # gehaltener Laut, solange gerutscht wird
var _halt_db := -60.0
var _zeiger: Sprite2D
var _staub: CPUParticles2D


func _ready() -> void:
	_buehne()
	Klang.dauerschleife("meer", -22.0)
	_neue_runde.call_deferred(true)
	for a in OS.get_cmdline_user_args():
		if a == "--film-rutsche":
			add_child(load("res://werkzeuge/film_rutsche.gd").new())
		if a.begins_with("--probe-rutsche="):
			var probe: Node = load("res://werkzeuge/probe_rutsche.gd").new()
			probe.set("ordner", a.trim_prefix("--probe-rutsche="))
			add_child(probe)


func _buehne() -> void:
	var h := _bild("bucht", Vector2(0, -2))
	h.scale = Vector2.ONE * 1920.0 / h.texture.get_width()
	var daten: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://bilder/figuren.json")).rutsche
	var punkte: Array = daten.weg.map(func(p: Array) -> Vector2: return Vector2(p[0], p[1]) + ORT)
	for i in punkte.size():
		var vor: Vector2 = punkte[maxi(i - 1, 0)]
		var nach: Vector2 = punkte[mini(i + 1, punkte.size() - 1)]
		var t := (nach - vor) / 6.0
		weg.add_point(punkte[i], -t, t)
	var boden := Sprite2D.new()
	boden.texture = load("res://bilder/schatten.png")
	boden.position = ORT + Vector2(330, 640)
	boden.scale = Vector2(2.1, 0.5)
	add_child(boden)
	var boden2 := boden.duplicate()
	boden2.position = ORT + Vector2(1120, 655)
	boden2.scale = Vector2(1.5, 0.35)
	add_child(boden2)
	_bild("rutsche", ORT)
	_bahn = Node2D.new()
	add_child(_bahn)
	pinguin = Pinguin.new()
	pinguin.scale = Vector2(-0.62, 0.62)
	_bahn.add_child(pinguin)
	_staub = Teilchen.staub()
	_staub.scale = Vector2.ONE * 0.6
	_bahn.add_child(_staub)
	_bild("rutsche_vorn", ORT)
	drache = Drache.new()
	drache.position = Vector2(205, 1018)
	drache.scale = Vector2.ONE * 0.74
	add_child(drache)
	roboter = Roboter.new()
	roboter.position = Vector2(1765, 1000)
	roboter.scale = Vector2.ONE * 0.92
	add_child(roboter)
	for i in AUFGABEN:
		var m := Ding.neu("muschel_zu", Vector2(955 + (i - 2.5) * 92.0, 1066), 58.0, false)
		add_child(m)
		muscheln.append(m)
	linse = Linse.new()
	linse.position = LINSE
	add_child(linse)
	_zeiger = Sprite2D.new()
	_zeiger.texture = load("res://bilder/schein.png")
	_zeiger.scale = Vector2.ONE * 0.24
	_zeiger.modulate = Color(1, 1, 0.9, 0.0)
	add_child(_zeiger)
	zurueck = Ding.neu("knopf_zurueck", Vector2(112, 182), 150.0, false)
	zurueck.aktion = _zurueck
	add_child(zurueck)
	lautsprecher = Ding.neu("knopf_lautsprecher", Vector2(1808, 182), 150.0, false)
	lautsprecher.aktion = _wiederholen
	add_child(lautsprecher)
	_halt = AudioStreamPlayer.new()
	_halt.volume_db = -60.0
	add_child(_halt)
	_setze_pinguin(0.0)


func _bild(datei: String, ort: Vector2) -> Sprite2D:
	var s := Sprite2D.new()
	s.centered = false
	s.texture = load("res://bilder/%s.png" % datei)
	s.position = ort
	add_child(s)
	return s


# --- Ablauf -----------------------------------------------------------------

func _neue_runde(erstes_mal: bool) -> void:
	phase = "start"
	aufgabe = 0
	for m in muscheln:
		m.modulate = Color(0.95, 0.95, 0.95, 0.42)
	var s := _silben_waehlen()
	_folge = [["rutschen", s[0]], ["rutschen", s[1]], ["finden", s[randi() % 2], [s[0], s[1]]],
		["rutschen", s[2]], ["finden", s[2], [s[2], s[randi() % 2]]], ["finden", s[randi() % 3], [s[0], s[1], s[2]]]]
	if _folge[5][1] == _folge[4][1]:
		_folge[5][1] = s[randi() % 2]
	if erstes_mal:
		await get_tree().create_timer(0.4).timeout
		await Sprecher.sage(["s_start", 0.2])
	if phase == "start":
		_naechste()


## Zwei Silben, die noch am wenigsten geuebt sind, in fester Reihenfolge; dazu eine bekannte. Am Anfang MA, MO, AM.
func _silben_waehlen() -> Array:
	var alle := WORT.keys()
	var neu := alle.duplicate()
	neu.sort_custom(func(a: String, b: String) -> bool:
		var ra: int = Stand.silbe(a).runden
		var rb: int = Stand.silbe(b).runden
		return ra < rb if ra != rb else alle.find(a) < alle.find(b))
	var bekannt := alle.filter(func(x: String) -> bool: return Stand.silbe(x).runden > 0 and not x in neu.slice(0, 2))
	return [neu[0], neu[1], bekannt.pick_random() if not bekannt.is_empty() else neu[2]]


func _naechste() -> void:
	hilfen = 0
	_warten = 0.0
	_erinnert = 0
	silbe = _folge[aufgabe][1]
	if _folge[aufgabe][0] == "rutschen":
		_rutschen_anfangen()
	else:
		_finden_anfangen()


func _aufgabe_fertig() -> void:
	if fertig:
		fertig.weg()
		fertig = null
	linse.zu()
	await get_tree().create_timer(0.35).timeout
	if phase == "ende":
		return
	aufgabe += 1
	if aufgabe < AUFGABEN:
		_naechste()
	else:
		_runde_fertig()


func _runde_fertig() -> void:
	for s in _folge:
		if s[0] == "rutschen":
			Stand.runde(s[1], "silben")
	phase = "geloest"
	Klang.spiele("regenbogen")
	for i in 5:
		Teilchen.einmal(self, Vector2(400 + i * 280, 420 + (i % 2) * 120), "sterne")
	for i in muscheln.size():
		get_tree().create_timer(i * 0.1).timeout.connect(muscheln[i].federn.bind(0.3))
	roboter.antippen()
	drache.staunen()
	await Sprecher.sage(["s_fertig", 1.0])
	if phase == "ende":
		return
	if Stand.teil_verdienen():
		Stand.weiter = "res://szenen/rutsche.tscn"
		phase = "ende"
		get_tree().change_scene_to_file("res://szenen/werft.tscn")
		return
	_neue_runde(false)


# --- Rutschen ---------------------------------------------------------------

func _rutschen_anfangen() -> void:
	phase = "start"
	_von_selbst = false
	_finger = false
	_ziel_s = 0.0
	if ort_s > 1.0 or _liegt:
		await _zurueck_auf_den_turm()
	klotz_a = Klotz.neu(laute[0], KANTE, true)
	klotz_b = Klotz.neu(laute[1], KANTE, true)
	_bahn.add_child(klotz_a)
	_bahn.add_child(klotz_b)
	_setze_pinguin(0.0)
	_auf_bahn(klotz_b, _kontakt() + _vorsprung() + _abstand())
	for k in [klotz_a, klotz_b]:
		k.scale = Vector2.ZERO
		create_tween().tween_property(k, "scale", Vector2.ONE, 0.32).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		Klang.spiele("plopp", -6.0)
		await get_tree().create_timer(0.2).timeout
	_halt.stream = _halteton(laute[0])
	_halt.volume_db = -60.0
	_halt_db = -60.0
	phase = "rutschen"
	klotz_a.huepfen()
	var nr := aufgabe
	if await Sprecher.sage([_laut(laute[0]), 0.25]) and phase == "rutschen" and nr == aufgabe and ort_s < 5.0:
		klotz_b.huepfen()
		if await Sprecher.sage([_laut(laute[1]), 0.3]) and phase == "rutschen" and nr == aufgabe and ort_s < 5.0 and not _finger:
			if nr == 0:
				await Sprecher.sage(["s_zieh"])
			_zeige_weg()


func _laut(z: String) -> String:
	return "laut_" + z.to_lower()


func _halteton(z: String) -> AudioStream:
	# EN beginnt mit kurzem e wie in Ente, das gehaltene E klingt sonst wie in Esel
	var datei := "res://toene/sprache/halt_%s.ogg" % silbe.to_lower()
	if not ResourceLoader.exists(datei):
		datei = "res://toene/sprache/halt_%s.ogg" % z.to_lower()
	var strom: AudioStreamOggVorbis = load(datei)
	strom.loop = true
	return strom


## Strecke, bei der der vordere Klotz den hinteren beruehrt.
func _kontakt() -> float:
	return weg.get_baked_length() - _vorsprung() - _abstand() - 12.0 - (_breite_b() - KANTE) * 0.5


## Der Klotz liegt vor dem Pinguin; ein breiter braucht mehr Platz.
func _vorsprung() -> float:
	return VORSPRUNG + ((klotz_a.breite - KANTE) * 0.5 if klotz_a else 0.0)


## Abstand der beiden Klotzmitten, wenn sie sich beruehren.
func _abstand() -> float:
	return (klotz_a.breite if klotz_a else KANTE) * 0.5 + _breite_b() * 0.5


func _breite_b() -> float:
	return klotz_b.breite if klotz_b else KANTE


func _auf_bahn(n: Node2D, s: float) -> void:
	var t := weg.sample_baked_with_rotation(clampf(s, 0.0, weg.get_baked_length()), true)
	n.position = t.origin
	n.rotation = t.get_rotation()


func _setze_pinguin(s: float) -> void:
	ort_s = s
	var t := weg.sample_baked_with_rotation(clampf(s, 0.0, weg.get_baked_length()), true)
	pinguin.position = t.origin + Vector2(-34, 10) * clampf(1.0 - s / 60.0, 0.0, 1.0)
	pinguin.rotation = t.get_rotation() * clampf(s / 60.0, 0.0, 1.0)
	if klotz_a and phase != "zusammen":
		_auf_bahn(klotz_a, s + _vorsprung())
	_staub.position = t.origin


func _process(delta: float) -> void:
	var tempo := 0.0
	if phase == "rutschen":
		if _finger:
			_gedrueckt_seit += delta
		elif _von_selbst:
			_ziel_s = minf(_ziel_s + 330.0 * delta, _kontakt() + 1.0)
		var alt := ort_s
		var schritt := clampf((_ziel_s - ort_s) * minf(delta * 10.0, 1.0), -900.0 * delta, 620.0 * delta)
		if absf(schritt) > 0.05:
			if ort_s + schritt > 14.0 and not _liegt:
				_liegt = true
				pinguin.hinlegen()
			_setze_pinguin(maxf(ort_s + schritt, 0.0))
		tempo = absf(ort_s - alt) / maxf(delta, 0.001)
		if ort_s >= _kontakt() - 0.5:
			_zusammen()
		if tempo > 4.0 or _finger:
			_warten = 0.0
		elif not Sprecher.spricht():
			_warten += delta
			if _warten > 6.0 and _erinnert < 3:
				_warten = 0.0
				_erinnert += 1
				if _erinnert == 2:
					Sprecher.sage(["s_zieh"])
				_zeige_weg()
	elif phase == "finden" and not Sprecher.spricht():
		_warten += delta
		if _warten > 9.0 and _erinnert < 2:
			_warten = 0.0
			_erinnert += 1
			_frage()
	# der Laut klingt, solange der Pinguin rutscht oder festgehalten wird
	var klingt := phase == "rutschen" and _liegt and (_finger or _von_selbst or tempo > 4.0)
	_halt_db = move_toward(_halt_db, -3.0 if klingt else -60.0, delta * (420.0 if klingt else 260.0))
	if klingt and not _halt.playing and _halt.stream:
		Sprecher.still()
		_halt.play()
	elif not klingt and _halt_db <= -59.0 and _halt.playing:
		_halt.stop()
	_halt.volume_db = _halt_db
	_staub.emitting = _liegt and tempo > 140.0
	if _halt.playing and _halt_db > -30.0:
		drache.mund(MUND[laute[0]])
	else:
		drache.mund(Sprecher.mund() if Sprecher.spricht() else 0.0)


## Heller Punkt laeuft die Rutsche hinunter: hier entlang ziehen.
func _zeige_weg() -> void:
	var tw := create_tween()
	var nr := aufgabe
	tw.tween_property(_zeiger, "modulate:a", 0.95, 0.2)
	tw.parallel().tween_method(func(s: float) -> void:
		_zeiger.position = weg.sample_baked(s, true) + Vector2(0, -50)
		if _finger or _von_selbst or phase != "rutschen" or nr != aufgabe:
			_zeiger.visible = false, ort_s + 20.0, _kontakt() + VORSPRUNG, 1.7).set_trans(Tween.TRANS_SINE)
	tw.tween_property(_zeiger, "modulate:a", 0.0, 0.25)
	_zeiger.visible = true
	if not pinguin.beschaeftigt and not _liegt:
		pinguin.staunen()


## Die Laute stossen zusammen: aus M und A wird MA.
func _zusammen() -> void:
	phase = "zusammen"
	_finger = false
	_von_selbst = false
	_halt_db = -24.0
	Klang.spiele("landen", -3.0, 1.3)
	Teilchen.einmal(self, (klotz_a.global_position + klotz_b.global_position) * 0.5 + Vector2(0, -60), "sterne")
	fertig = Silbe.neu(silbe, KANTE)
	fertig.position = (klotz_a.global_position + klotz_b.global_position) * 0.5
	fertig.rotation = (klotz_a.rotation + klotz_b.rotation) * 0.5
	add_child(fertig)
	klotz_a.queue_free()
	klotz_b.queue_free()
	klotz_a = null
	klotz_b = null
	var nr := aufgabe
	_zur_anzeige(fertig, 0.55)
	await Sprecher.sage(["zug_" + silbe.to_lower(), 0.2])
	if phase != "zusammen" or nr != aufgabe:
		return
	fertig.bogen_ziehen(0.5)
	pinguin.aufstehen()
	_liegt = false
	roboter.staunen()
	await Sprecher.sage(["z_" + silbe.to_lower(), 0.25])
	await _wort_zeigen()


func _zur_anzeige(s: Silbe, pause := 0.0) -> void:
	var f := minf(1.72 * KANTE / s.kante, 415.0 / s.breite())      # breite Silben stossen sonst an die Linse
	var tw := create_tween()
	if pause > 0.0:
		s.huepfen()
		tw.tween_interval(pause)
	tw.tween_property(s, "position", ANZEIGE, 0.6).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(s, "scale", Vector2.ONE * f, 0.6).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(s, "rotation", 0.0, 0.4)


## Ein Bild, dessen Wort mit der Silbe anfaengt. Danach leuchtet eine Muschel.
func _wort_zeigen() -> void:
	if phase == "ende":
		return
	phase = "geloest"
	linse.zeige_bild(WORT[silbe])
	linse.scale = Vector2.ZERO
	linse.auf()
	fertig.huepfen()
	Klang.spiele("glitzer", -6.0)
	var m := muscheln[aufgabe]
	create_tween().tween_property(m, "modulate", Color(1.25, 1.05, 0.5, 1.0), 0.3)
	m.federn(0.25)
	await Sprecher.sage(["silbe_" + silbe.to_lower(), 0.3])
	linse.huepfen()
	await Sprecher.sage(["wort_" + WORT[silbe], 0.8])
	if phase != "ende":
		_aufgabe_fertig()


func _zurueck_auf_den_turm() -> void:
	if _liegt:
		_liegt = false
		await pinguin.aufstehen().finished
	var von := pinguin.position
	var nach := weg.sample_baked(0.0) + Vector2(-34, 10)
	Klang.spiele("huepf")
	pinguin.scale.x = 0.62
	var tw := create_tween()
	tw.tween_property(pinguin, "rotation", 0.0, 0.1)
	tw.tween_method(func(u: float) -> void:
		pinguin.position = von.lerp(nach, u) + Vector2(0, -sin(u * PI) * 190.0), 0.0, 1.0, 0.75).set_trans(Tween.TRANS_SINE)
	await tw.finished
	pinguin.scale.x = -0.62
	ort_s = 0.0
	Klang.spiele("landen", -6.0)
	pinguin.staunen()


# --- Finden -----------------------------------------------------------------

func _finden_anfangen() -> void:
	phase = "start"
	if ort_s > 1.0:
		await _zurueck_auf_den_turm()
	var auswahl: Array = _folge[aufgabe][2].duplicate()
	auswahl.shuffle()
	tafeln.clear()
	var ganz := 0.0
	for a in auswahl:
		ganz += Silbe.breite_von(a, 1.0)
	var kante := minf(150.0, 1010.0 / ganz)
	var luecke := 106.0
	var x := 960.0 - (ganz * kante + luecke * (auswahl.size() - 1)) * 0.5
	for i in auswahl.size():
		var t := Silbe.neu(auswahl[i], kante)
		t.position = Vector2(x + t.breite() * 0.5, 958)
		x += t.breite() + luecke
		t.scale = Vector2.ZERO
		add_child(t)
		move_child(t, muscheln[0].get_index())
		tafeln.append(t)
	for t in tafeln:
		t.auf()
		t.bogen_ziehen(0.6)
		await get_tree().create_timer(0.22).timeout
	if phase == "start":
		_frage()


func _frage() -> void:
	phase = "finden"
	_warten = 0.0
	Sprecher.sage(["f_" + silbe.to_lower()])


func antwort(i: int) -> void:
	var t := tafeln[i]
	if t.gedimmt:
		return
	if t.text == silbe:
		_gefunden(t)
	else:
		_helfen(t)


func _gefunden(t: Silbe) -> void:
	phase = "geloest"
	Stand.geloest(silbe, hilfen, "silben")
	Stand.sammeln(WORT[silbe])
	t.strahlen(true)
	t.huepfen()
	Klang.spiele("glitzer", -5.0)
	Teilchen.einmal(self, t.position + Vector2(0, -70), "sterne")
	for k in tafeln:
		if k != t:
			k.weg()
	tafeln.clear()
	fertig = t
	roboter.staunen()
	pinguin.staunen()
	_zur_anzeige(t, 0.3)
	await Sprecher.sage([LOB.pick_random(), 0.2])
	t.strahlen(false)
	await _wort_zeigen()


func _helfen(t: Silbe) -> void:
	hilfen += 1
	_warten = 0.0
	var nr := aufgabe
	var klein := silbe.to_lower()
	t.schuetteln()
	var ziel: Silbe = tafeln.filter(func(k: Silbe) -> bool: return k.text == silbe)[0]
	if hilfen == 1:
		# hoeren, was auf dem angetippten Schild steht
		t.zusammenrutschen(0.9)
		if await Sprecher.sage(["langsam_" + t.text.to_lower(), 0.3, "p_nochmal", 0.15]) and nr == aufgabe and phase == "finden":
			Sprecher.sage(["silbe_" + klein])
	elif hilfen == 2:
		t.dimmen()
		if await Sprecher.sage(["silbe_" + t.text.to_lower(), 0.35]) and nr == aufgabe and phase == "finden":
			ziel.zusammenrutschen(0.9)
			Sprecher.sage(["langsam_" + klein])
	else:
		t.dimmen()
		ziel.strahlen(true)
		if await Sprecher.sage(["p_zusammen", 0.15]) and nr == aufgabe and phase == "finden":
			ziel.zusammenrutschen(0.9)
			Sprecher.sage(["langsam_" + klein, 0.3, "s_tipp"])


# --- Bedienung --------------------------------------------------------------

func _wiederholen() -> void:
	lautsprecher.federn(0.08)
	match phase:
		"rutschen":
			if ort_s < 5.0:
				klotz_a.huepfen()
				if await Sprecher.sage([_laut(laute[0]), 0.25]) and phase == "rutschen":
					klotz_b.huepfen()
					if await Sprecher.sage([_laut(laute[1]), 0.25, "s_zieh"]) and phase == "rutschen":
						_zeige_weg()
		"finden":
			_frage()


func _zurueck() -> void:
	Sprecher.still()
	phase = "ende"
	Klang.spiele("plopp", -4.0)
	await zurueck.federn().finished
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
	for d in [zurueck, lautsprecher]:
		if d.getroffen(p):
			d.antippen()
			return
	if phase == "rutschen" and _am_pinguin(p):
		_finger = true
		_von_selbst = false
		_gedrueckt_seit = 0.0
		_gezogen = 0.0
		_finger_ort = p
		_ziel_s = ort_s
		return
	if phase == "rutschen":
		for k in [klotz_a, klotz_b]:
			if p.distance_to(k.global_position + Vector2(0, -56).rotated(k.rotation)) < 80.0:
				k.huepfen()
				Sprecher.sage([_laut(k.zeichen)])
				return
	if phase == "finden":
		for i in tafeln.size():
			if tafeln[i].getroffen(p):
				antwort(i)
				return
	if drache.getroffen(p):
		if phase == "finden":
			_frage()
		return
	if fertig and phase == "geloest" and fertig.getroffen(p):
		fertig.huepfen()
		return
	if roboter.getroffen(p):
		roboter.antippen()


## Pinguin und der Klotz vor ihm zaehlen als Griff, mit etwas Rand fuer kleine Finger.
func _am_pinguin(p: Vector2) -> bool:
	if klotz_a == null:
		return false
	var a := pinguin.global_position + Vector2(0, -75).rotated(pinguin.rotation)
	var b := klotz_a.global_position + Vector2(0, -56).rotated(klotz_a.rotation)
	return Geometry2D.get_closest_point_to_segment(p, a, b).distance_to(p) < 115.0


func ziehen(p: Vector2) -> void:
	if not _finger or phase != "rutschen":
		return
	_gezogen += p.distance_to(_finger_ort)
	var vorher := weg.get_closest_offset(_finger_ort)
	_finger_ort = p
	_ziel_s = clampf(_ziel_s + weg.get_closest_offset(p) - vorher, 0.0, _kontakt() + 1.0)


func loslassen() -> void:
	if not _finger:
		return
	_finger = false
	if phase == "rutschen" and _gezogen < 30.0 and _gedrueckt_seit < 0.5:
		_von_selbst = true          # nur angetippt: der Pinguin rutscht von allein
		_ziel_s = ort_s
