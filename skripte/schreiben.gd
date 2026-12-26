extends Node2D
## Schreiben im Sand: Buchstaben und Ziffern mit Finger oder Stift nachspuren. Erst in einer Rinne mit Pfeilen, dann auf Punkten, dann frei.
## Verlaesst der Finger den Weg, bleibt die Spur stehen und die Muschel zeigt, wo es weitergeht.

const AUFGABEN := 6
const ORT := Vector2(960, 566)
const HOEHE := 600.0
const LINSE := Vector2(1600, 520)
const SPIELRAUM := {1: 88.0, 2: 80.0, 3: 112.0}
const LOB := ["p_genau", "p_toll"]
const REIHE := ["I", "L", "O", "S", "A", "M", "T", "F", "E", "P", "N", "R", "U", "H", "D", "K", "W", "B", "G", "J", "V", "Z", "X", "Y", "C", "Q"]     # vom leichten zum schweren Buchstaben
const ZIFFERN := ["1", "2", "3", "4", "5", "6", "7", "8", "9", "0"]
const WECHSEL := Vector2(1716, 640)          # hier liegen drei Kloetze: 1 2 3 fuehrt zu den Ziffern, A B C zurueck

static var ziffern := false                  # bleibt auch nach der Werft bei der letzten Wahl

var drache: Drache
var pinguin: Pinguin
var zurueck: Ding
var lautsprecher: Ding
var linse: Linse
var welle: Wischwelle
var muschel: Ding                            # zeigt den Startpunkt
var krebs: Ding                              # laeuft den Weg vor
var muscheln: Array[Ding] = []
var wahl: Array[Klotz] = []
var wechsel: Node2D
var spur: Spur
var phase := "start"                         # start, wahl, zeigen, schreiben, geloest, ende
var ziel := ""
var stufe := 1
var aufgabe := 0
var hilfen := 0
var _folge: Array = []
var _finger := -1                            # Nummer des schreibenden Fingers; eine aufgelegte Hand zaehlt nicht
var _alt := Vector2.ZERO
var _warten := 0.0
var _erinnert := 0
var _t := 0.0
var _gezeigt := {}


func _ready() -> void:
	if "--ziffern" in OS.get_cmdline_user_args():
		ziffern = true
	_buehne()
	Klang.dauerschleife("meer", -16.0)
	_waehlen.call_deferred(true)
	for a in OS.get_cmdline_user_args():
		if a == "--film-schreiben":
			add_child(load("res://werkzeuge/film_schreiben.gd").new())
		if a.begins_with("--probe-schreiben="):
			var probe: Node = load("res://werkzeuge/probe_schreiben.gd").new()
			probe.set("ordner", a.trim_prefix("--probe-schreiben="))
			add_child(probe)


func _buehne() -> void:
	var h := Sprite2D.new()
	h.centered = false
	h.texture = load("res://bilder/sand.png")
	h.position.y = -2
	add_child(h)
	for i in AUFGABEN:
		var m := Ding.neu("muschel_zu", Vector2(716 + i * 97.0, 1044), 60.0, false)
		add_child(m)
		muscheln.append(m)
	muschel = Ding.neu("muschel_zu", Vector2.ZERO, 92.0, false)
	muschel.visible = false
	muschel.z_index = 2
	add_child(muschel)
	krebs = Ding.neu("krebs", Vector2.ZERO, 104.0, false)
	krebs.visible = false
	krebs.z_index = 3
	add_child(krebs)
	linse = Linse.new()
	linse.groesse = 0.8
	linse.position = LINSE
	add_child(linse)
	welle = Wischwelle.new()
	welle.z_index = 4
	add_child(welle)
	drache = Drache.new()
	drache.position = Vector2(196, 1040)
	drache.scale = Vector2.ONE * 0.7
	drache.z_index = 5
	add_child(drache)
	pinguin = Pinguin.new()
	pinguin.position = Vector2(1610, 1036)
	pinguin.scale = Vector2.ONE * 0.62
	pinguin.z_index = 5
	add_child(pinguin)
	zurueck = Ding.neu("knopf_zurueck", Vector2(114, 200), 184.0, false)
	zurueck.z_index = 6
	zurueck.aktion = _zurueck
	add_child(zurueck)
	lautsprecher = Ding.neu("knopf_lautsprecher", Vector2(1808, 182), 150.0, false)
	lautsprecher.z_index = 6
	lautsprecher.aktion = _wiederholen
	add_child(lautsprecher)


func _leeren() -> void:
	for m in muscheln:
		m.modulate = Color(1.0, 1.0, 1.0, 0.55)


# --- Buchstaben waehlen -----------------------------------------------------

func _waehlen(erstes_mal: bool) -> void:
	phase = "wahl"
	_warten = 0.0
	_leeren()
	var zeichen := ZIFFERN if ziffern else REIHE
	for i in zeichen.size():
		var k := Klotz.neu(zeichen[i], 168.0 if ziffern else 126.0)
		k.position = ORT + (Fernrohr.raster(i, [5, 5]) * Vector2(212, 232) + Vector2(0, 76) if ziffern else Fernrohr.raster(i, [9, 9, 8]) * Vector2(146, 184) + Vector2(0, 60))
		k.scale = Vector2.ZERO
		if Stand.eintrag("schreiben", zeichen[i]).runden > 0:
			var s := Sprite2D.new()
			s.texture = load("res://bilder/schein.png")
			s.scale = Vector2.ONE * 0.62
			s.position.y = -70
			s.modulate = Color(1.0, 0.86, 0.3, 0.9)
			s.show_behind_parent = true
			k.add_child(s)
		add_child(k)
		wahl.append(k)
		var tw := create_tween()
		tw.tween_interval(i * 0.045)
		tw.tween_property(k, "scale", Vector2.ONE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_wechsel_zeigen()
	if ziffern:
		await Sprecher.sage(["z_waehle"])
	else:
		await Sprecher.sage((["x_start", 0.2] if erstes_mal else []) + ["x_waehle"])


## Drei kleine Kloetze rechts zeigen, was es noch gibt.
func _wechsel_zeigen() -> void:
	wechsel = Node2D.new()
	wechsel.position = WECHSEL
	add_child(wechsel)
	var zeichen := ["A", "B", "C"] if ziffern else ["1", "2", "3"]
	for i in 3:
		var k := Klotz.neu(zeichen[i], 92.0)
		k.position = [Vector2(-52, 60), Vector2(52, 60), Vector2(0, -30)][i]
		k.rotation = [-0.05, 0.06, 0.04][i]
		k.schrift.label_settings.font_color = Boegen.FARBEN[i % 2]
		wechsel.add_child(k)
	wechsel.scale = Vector2.ZERO
	create_tween().tween_property(wechsel, "scale", Vector2.ONE, 0.35).set_delay(0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _wechsel_weg() -> void:
	if is_instance_valid(wechsel):
		var w := wechsel
		wechsel = null
		var tw := create_tween()
		tw.tween_property(w, "scale", Vector2.ZERO, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
		tw.tween_callback(w.queue_free)


func _wechseln() -> void:
	phase = "start"
	Sprecher.still()
	Klang.spiele("plopp", -3.0, 1.2)
	ziffern = not ziffern
	_wechsel_weg()
	for k in wahl:
		var tw := create_tween()
		tw.tween_property(k, "scale", Vector2.ZERO, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
		tw.tween_callback(k.queue_free)
	wahl.clear()
	await get_tree().create_timer(0.28).timeout
	if phase == "start":
		_waehlen(false)


## Wie das Zeichen heisst: Buchstaben als Laut, Ziffern als Zahlwort.
func _name() -> String:
	return "zahl_" + ziel if ziel.is_valid_int() else Wortschatz.laut(ziel)


func _starten(z: String) -> void:
	phase = "start"
	ziel = z
	aufgabe = 0
	Klang.spiele("glitzer", -4.0)
	for k in wahl:
		var tw := create_tween()
		if k.zeichen == z:
			k.huepfen(50.0)
			tw.tween_interval(0.35)
		tw.tween_property(k, "scale", Vector2.ZERO, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
		tw.tween_callback(k.queue_free)
	wahl.clear()
	_wechsel_weg()
	_folge = [1, 1, 2, 2, 3, 3] if Stand.eintrag("schreiben", z).runden == 0 else [1, 2, 2, 3, 3, 3]
	await Sprecher.sage([_name(), 0.3])
	if phase == "start":
		_naechste()


# --- Ablauf -----------------------------------------------------------------

func _naechste() -> void:
	var neue_stufe: bool = aufgabe == 0 or _folge[aufgabe] != stufe
	stufe = _folge[aufgabe]
	hilfen = 0
	_erinnert = 0
	_finger = -1
	spur = Spur.neu(ziel, stufe, HOEHE)
	spur.position = ORT
	spur.modulate.a = 0.0
	add_child(spur)
	create_tween().tween_property(spur, "modulate:a", 1.0, 0.35)
	var nr := aufgabe
	phase = "zeigen"
	if stufe == 1 and neue_stufe:
		await _vormachen()
	elif stufe == 2 and neue_stufe:
		await Sprecher.sage(["x_punkte", 0.1])
	elif stufe == 3 and neue_stufe:
		await Sprecher.sage(["x_frei", 0.2, _name()])
	if nr != aufgabe or phase != "zeigen":
		return
	_dran(neue_stufe and stufe == 1)


## Der Krebs laeuft den ganzen Weg, das Wasser laeuft hinterher.
func _vormachen() -> void:
	var nr := aufgabe
	Sprecher.sage(["x_zeigen"])
	krebs.visible = true
	krebs.scale = Vector2.ZERO
	create_tween().tween_property(krebs, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	for i in spur.wege.size():
		spur.strich = i
		spur.vorfuehren = 0.0
		if i > 0:
			var tw := create_tween()
			tw.tween_property(krebs, "position", ORT + spur.punkt(i, 0.0) + Vector2(0, 50), 0.3).set_trans(Tween.TRANS_SINE)
			await tw.finished
		var weg := 0.0
		while weg < spur.laengen[i]:
			await get_tree().process_frame
			if nr != aufgabe or phase != "zeigen" or not is_instance_valid(spur):
				krebs.visible = false
				return
			weg = minf(weg + get_process_delta_time() * 560.0, spur.laengen[i])
			spur.vorfuehren = weg
			krebs.position = ORT + spur.punkt(i, weg) + Vector2(0, 50)
			krebs.bild.rotation = sin(_t * 22.0) * 0.08
		spur.stand[i] = spur.laengen[i]
	spur.vorfuehren = 0.0
	await get_tree().create_timer(0.35).timeout
	if nr != aufgabe or phase != "zeigen":
		krebs.visible = false
		return
	# das Wasser versickert wieder
	var tw := create_tween()
	tw.tween_method(func(u: float) -> void:
		for i in spur.stand.size():
			spur.stand[i] = spur.laengen[i] * u, 1.0, 0.0, 0.45)
	tw.parallel().tween_property(krebs, "scale", Vector2.ZERO, 0.3)
	await tw.finished
	krebs.visible = false
	spur.strich = 0


func _dran(ansagen: bool) -> void:
	phase = "schreiben"
	_warten = 0.0
	_muschel_zeigen(stufe < 3)
	if ansagen:
		Sprecher.sage(["x_dran"])


func _muschel_zeigen(an := true) -> void:
	muschel.visible = an and phase == "schreiben" and not spur.fertig()
	if muschel.visible:
		muschel.position = ORT + spur.naechster_punkt() + Vector2(0, 46)
		muschel.scale = Vector2.ONE * 0.4
		create_tween().tween_property(muschel, "scale", Vector2.ONE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _process(delta: float) -> void:
	_t += delta
	drache.mund(Sprecher.mund() if Sprecher.spricht() else 0.0)
	if muschel.visible:
		muschel.bild.scale = Vector2.ONE * 92.0 / muschel.bild.texture.get_height() * (1.0 + 0.09 * sin(_t * 5.0))
	if phase == "schreiben" and _finger < 0 and not Sprecher.spricht():
		_warten += delta
		if _warten > (4.0 if stufe == 3 and not muschel.visible else 6.5) and _erinnert < 4:
			_warten = 0.0
			_erinnert += 1
			_wiederholen()


func _wiederholen() -> void:
	match phase:
		"wahl":
			Sprecher.sage(["z_waehle" if ziffern else "x_waehle"])
		"schreiben":
			_muschel_zeigen()
			var angefangen: bool = spur.strich > 0 or spur.stand[spur.strich] > 0.0
			if stufe == 3 and not angefangen:
				Sprecher.sage([_name()])
			else:
				Sprecher.sage(["x_weiter" if angefangen else "x_dran"])


# --- Schreiben --------------------------------------------------------------

func _aufsetzen(p: Vector2, nr: int) -> void:
	var q := p - ORT
	var nah := 118.0 if stufe < 3 else 150.0
	if stufe == 3 and spur.stand[spur.strich] == 0.0:
		# frei geschrieben ist die Reihenfolge der Striche egal: der Strich, dessen Anfang am naechsten liegt
		for i in spur.wege.size():
			if spur.stand[i] == 0.0 and spur.punkt(i, 0.0).distance_to(q) < spur.punkt(spur.strich, 0.0).distance_to(q) - 1.0:
				spur.strich = i
	if spur.naechster_punkt().distance_to(q) > nah:
		if p.distance_to(ORT) < 460.0:
			hilfen += 1
			_muschel_zeigen()
		return
	_finger = nr
	_alt = p
	muschel.visible = false
	if stufe > 1:
		spur.tinte.append(PackedVector2Array([q]))
	spur.folgen(q, nah)


func _ziehen(p: Vector2) -> void:
	_warten = 0.0
	# schnelle Bewegungen in kleine Schritte teilen, sonst springt der Finger ueber Kurven
	var schritte := maxi(ceili(_alt.distance_to(p) / 14.0), 1)
	for i in range(1, schritte + 1):
		var q := _alt.lerp(p, float(i) / schritte) - ORT
		if not spur.folgen(q, SPIELRAUM[stufe]) and not (stufe == 3 and _anderer_strich(q)):
			# Weg verlassen: Spur bleibt stehen und wartet
			hilfen += 1
			_finger = -1
			_muschel_zeigen()
			return
		if stufe > 1 and spur.tinte[-1][-1].distance_to(q) > 5.0:
			spur.tinte[-1].append(q)
		if spur.strich_geschafft():
			_strich_fertig()
			return
	_alt = p


## Bei A und M beginnen zwei Striche an derselben Stelle. Passt der Finger nicht zum ersten, gilt der andere, wenn die Spur zu ihm passt.
func _anderer_strich(q: Vector2) -> bool:
	var war := spur.strich
	if spur.stand[war] > 300.0:
		return false
	for i in spur.wege.size():
		if i == war or spur.stand[i] > 0.0 or spur.punkt(i, 0.0).distance_to(spur.punkt(war, 0.0)) > 90.0:
			continue
		spur.strich = i
		var passt := true
		for p in spur.tinte[-1]:
			passt = passt and spur.folgen(p, SPIELRAUM[3])
		if passt and spur.folgen(q, SPIELRAUM[3]):
			spur.stand[war] = 0.0
			return true
		spur.stand[i] = 0.0
	spur.strich = war
	return false


func _strich_fertig() -> void:
	_finger = -1
	var ende := ORT + spur.punkt(spur.strich, spur.laengen[spur.strich])
	Klang.spiele("glitzer", -9.0, 1.0 + spur.strich * 0.12)
	Teilchen.einmal(self, ende, "sterne")
	spur.abschliessen()
	if stufe == 3 and spur.fertig():
		for i in spur.wege.size():
			if spur.stand[i] < spur.laengen[i]:
				spur.strich = i
				break
	if spur.fertig():
		_geloest()
	else:
		_warten = 0.0
		_muschel_zeigen(stufe < 3)


func _geloest() -> void:
	phase = "geloest"
	muschel.visible = false
	Stand.geloest(ziel, 0 if hilfen < 3 else hilfen, "schreiben")
	var m := muscheln[aufgabe]
	create_tween().tween_property(m, "modulate", Color(1.25, 1.05, 0.5, 1.0), 0.3)
	m.federn(0.25)
	pinguin.staunen()
	_lebendig()
	if ziel.is_valid_int():
		linse.zeige_menge(int(ziel))
		await Sprecher.sage([_name(), 0.15])
	else:
		var wort: String = Wortschatz.ANLAUTE[ziel][aufgabe % Wortschatz.ANLAUTE[ziel].size()]
		linse.zeige_bild(wort)
		if ziel in Wortschatz.SELTEN:
			Stand.sammeln(wort)                 # diese Woerter gibt es nur hier zu gewinnen
		await Sprecher.sage([Wortschatz.laut(ziel, wort), 0.15])
	if phase == "ende":
		return
	linse.auf()
	linse.huepfen()
	var lob: Array = [LOB.pick_random(), 0.2] if aufgabe % 2 == 1 else []
	if ziel.is_valid_int():
		await _menge_zaehlen()
		await Sprecher.sage([0.25] + lob)
	else:
		await Sprecher.sage(["wort_" + linse.wort, 0.3] + lob)
	if phase == "ende":
		return
	if aufgabe == 0:
		Sprecher.sage(["x_welle"])
		await get_tree().create_timer(0.9).timeout
	var alt := spur
	welle.bedeckt.connect(alt.queue_free, CONNECT_ONE_SHOT)
	linse.zu()
	await welle.laufen()
	if phase == "ende":
		return
	aufgabe += 1
	if aufgabe < AUFGABEN:
		_naechste()
	else:
		_runde_fertig()


## Zur Ziffer gehoeren so viele Muenzen. Beim ersten Mal werden sie gezaehlt, danach nur gezeigt.
func _menge_zaehlen() -> void:
	if aufgabe > 0:
		await get_tree().create_timer(0.7).timeout
		return
	await get_tree().create_timer(0.35).timeout
	for i in linse.menge.size():
		var m := linse.menge[i]
		var s := m.scale
		var tw := create_tween()
		tw.tween_property(m, "scale", s * 1.35, 0.1)
		tw.tween_property(m, "scale", s, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		if not await Sprecher.sage(["zahl_%d" % (i + 1), 0.04]) or phase == "ende":
			return


## Der geschriebene Buchstabe bewegt sich so, wie er aussieht: Das S schlaengelt, das O rollt, das I springt.
func _lebendig() -> void:
	Klang.spiele("huepf", -5.0)
	var tw := create_tween()
	match ziel:
		"S", "2", "3", "5", "Z":
			tw.tween_property(spur, "schlaengeln", 1.0, 0.3)
			tw.tween_interval(1.0)
			tw.tween_property(spur, "schlaengeln", 0.0, 0.4)
		"O", "0", "6", "8", "9", "C", "Q":
			tw.tween_property(spur, "position:x", ORT.x - 150.0, 0.5).set_trans(Tween.TRANS_SINE)
			tw.parallel().tween_property(spur, "rotation", -0.6, 0.5).set_trans(Tween.TRANS_SINE)
			tw.tween_property(spur, "position:x", ORT.x + 110.0, 0.7).set_trans(Tween.TRANS_SINE)
			tw.parallel().tween_property(spur, "rotation", 0.4, 0.7).set_trans(Tween.TRANS_SINE)
			tw.tween_property(spur, "position:x", ORT.x, 0.4).set_trans(Tween.TRANS_SINE)
			tw.parallel().tween_property(spur, "rotation", 0.0, 0.4).set_trans(Tween.TRANS_SINE)
		"I", "1":
			for i in 2:
				tw.tween_property(spur, "scale", Vector2(1.18, 0.82), 0.14)
				tw.tween_property(spur, "scale", Vector2(0.9, 1.1), 0.14)
				tw.parallel().tween_property(spur, "position:y", ORT.y - 90.0, 0.2).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
				tw.tween_property(spur, "position:y", ORT.y, 0.2).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
				tw.tween_property(spur, "scale", Vector2.ONE, 0.1)
		_:
			# A und M wackeln auf ihren Beinen, das L wippt
			for w in [0.10, -0.10, 0.08, -0.06, 0.0]:
				tw.tween_property(spur, "rotation", w, 0.2).set_trans(Tween.TRANS_SINE)
				tw.parallel().tween_property(spur, "position:x", ORT.x + w * 260.0, 0.2).set_trans(Tween.TRANS_SINE)


func _runde_fertig() -> void:
	phase = "geloest"
	Stand.runde(ziel, "schreiben")
	Klang.spiele("regenbogen")
	for i in 5:
		Teilchen.einmal(self, Vector2(400 + i * 280, 380 + (i % 2) * 120), "sterne")
	for i in muscheln.size():
		get_tree().create_timer(i * 0.1).timeout.connect(muscheln[i].federn.bind(0.3))
	drache.staunen()
	pinguin.staunen()
	await Sprecher.sage(["x_fertig", 0.8])
	if phase == "ende":
		return
	if Stand.teil_verdienen():
		Stand.weiter = "res://szenen/schreiben.tscn"
		phase = "ende"
		get_tree().change_scene_to_file("res://szenen/werft.tscn")
		return
	_waehlen(false)


# --- Bedienung --------------------------------------------------------------

func _zurueck() -> void:
	Sprecher.still()
	phase = "ende"
	Klang.spiele("plopp", -4.0)
	await get_tree().create_timer(0.25).timeout
	get_tree().change_scene_to_file("res://szenen/strand.tscn")


func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventScreenTouch:
		if e.pressed:
			tippen(get_canvas_transform().affine_inverse() * e.position, e.index)
		else:
			loslassen(e.index)
	elif e is InputEventScreenDrag:
		ziehen(get_canvas_transform().affine_inverse() * e.position, e.index)
	elif e is InputEventKey and e.pressed and e.keycode == KEY_ESCAPE:
		_zurueck()


func tippen(p: Vector2, nr := 0) -> void:
	if phase == "schreiben" and _finger >= 0:
		return                                  # es wird schon geschrieben: zweiter Finger oder Handballen
	_warten = 0.0
	if zurueck.getroffen(p):
		zurueck.antippen()
		return
	if lautsprecher.getroffen(p):
		lautsprecher.antippen()
		return
	if phase == "wahl":
		if is_instance_valid(wechsel) and p.distance_to(WECHSEL - Vector2(0, 20)) < 135.0:
			_wechseln()
			return
		for k in wahl:
			if Rect2(k.position - Vector2(k.kante * 0.55, k.kante * 1.05), Vector2.ONE * k.kante * 1.1).has_point(p):
				_starten(k.zeichen)
				return
	if phase == "schreiben" and p.distance_to(ORT) < 640.0 and not drache.getroffen(p) and not pinguin.getroffen(p):
		_aufsetzen(p, nr)
		return
	Tippring.zeigen(self, p)
	if phase == "geloest" and linse.getroffen(p):
		linse.huepfen()
		return
	for f in [pinguin, drache]:
		if f.getroffen(p):
			f.antippen()
			return


func ziehen(p: Vector2, nr := 0) -> void:
	if phase == "schreiben" and _finger == nr and _finger >= 0:
		_ziehen(p)


func loslassen(nr := 0) -> void:
	if phase != "schreiben" or _finger != nr:
		return
	_finger = -1
	_muschel_zeigen()
