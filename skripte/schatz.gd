extends Node2D
## Schatzhoehle, Stufe 1 „Truhe fuellen“: Auf dem Schild steht eine Zahl, so viele Muenzen kommen auf das Tablett.
## Das Tablett ist ein Zehnerfeld: zwei Reihen mit fuenf Mulden. Muenzen rollen immer in die naechste freie Mulde,
## so sieht man die Sieben als fuenf und zwei. Fertig ist, wer auf den Haken tippt; danach wird gemeinsam gezaehlt.
## Hilfe: 1. nachzaehlen und sagen, ob welche fehlen oder zu viel sind, 2. die Plaetze schimmern, 3. gemeinsam loesen.

const AUFGABEN := 6
const TABLETT := Vector2(930, 938)          # Mitte der Unterkante
const BREITE := 860.0
const MULDEN_X := [[220.0, 368.0, 516.0, 668.0, 820.0], [186.0, 348.0, 513.0, 678.0, 839.0]]   # im Bild, das 1000 breit ist
const MULDEN_Y := [127.0, 253.0]
const MUENZE := 100.0
const HAUFEN := Vector2(1462, 978)
const TRUHE := Vector2(930, 596)
const SCHILD := Vector2(1560, 650)
const LOB := ["p_genau", "p_toll"]              # „p_super“ lobt das Zuhoeren, das passt hier nicht

var drache: Drache
var roboter: Roboter
var pinguin: Pinguin
var zurueck: Ding
var lautsprecher: Ding
var haken: Ding
var truhe: Ding
var schild: Ding
var tablett: Ding
var ziffer: Label
var muscheln: Array[Ding] = []
var schimmer: Array[Sprite2D] = []           # zeigt als Hilfe, wo Muenzen hinkommen
var liegt: Array[Sprite2D] = []              # Muenzen auf dem Tablett, in Reihenfolge der Mulden
var phase := "start"                         # start, zeigen, legen, pruefen, geloest, ende
var zahl := 0
var gemeinsam := true
var aufgabe := 0
var hilfen := 0
var _folge: Array = []                       # [Zahl, gemeinsam]
var _griff := {}                             # Fingernummer -> {muenze, start, weg}
var _muenzen: Node2D
var _haufen: Array[Sprite2D] = []
var _warten := 0.0
var _erinnert := 0
var _haken_erklaert := false


func _ready() -> void:
	_buehne()
	Klang.dauerschleife("meer", -27.0)
	_neue_runde.call_deferred(true)
	for a in OS.get_cmdline_user_args():
		if a == "--film-schatz":
			add_child(load("res://werkzeuge/film_schatz.gd").new())
		if a.begins_with("--probe-schatz="):
			var probe: Node = load("res://werkzeuge/probe_schatz.gd").new()
			probe.set("ordner", a.trim_prefix("--probe-schatz="))
			add_child(probe)


func _buehne() -> void:
	var h := Sprite2D.new()
	h.centered = false
	h.texture = load("res://bilder/hoehle.png")
	h.position.y = -2
	add_child(h)
	truhe = Ding.neu("truhe_zu", TRUHE, 236.0)
	add_child(truhe)
	schild = Ding.neu("schild", SCHILD, 344.0)
	add_child(schild)
	ziffer = Label.new()
	ziffer.size = Vector2(260, 200)
	ziffer.position = Vector2(-130, -338)
	ziffer.pivot_offset = ziffer.size * 0.5
	ziffer.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ziffer.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var s := LabelSettings.new()
	s.font = load("res://schrift/Andika-Bold.ttf")
	s.font_size = 156
	s.font_color = Color(0.32, 0.18, 0.08)
	ziffer.label_settings = s
	schild.add_child(ziffer)
	drache = Drache.new()
	drache.position = Vector2(236, 1016)
	drache.scale = Vector2.ONE * 0.74
	add_child(drache)
	pinguin = Pinguin.new()
	pinguin.position = Vector2(1744, 1012)
	pinguin.scale = Vector2.ONE * 0.92
	add_child(pinguin)
	tablett = Ding.neu("tablett", TABLETT, BREITE * 0.433)
	add_child(tablett)
	for i in 10:
		var g := _neue_muenze(mulde(i))
		g.modulate = Color(1, 1, 1, 0)
		g.scale *= Vector2(1.0, 0.88)
		add_child(g)
		schimmer.append(g)
	for o in [Vector2(-66, -20), Vector2(4, -34), Vector2(74, -18), Vector2(-34, 14), Vector2(40, 16), Vector2(4, -4)]:
		var m := _neue_muenze(HAUFEN + o)
		m.rotation = o.x * 0.004
		add_child(m)
		_haufen.append(m)
	_muenzen = Node2D.new()
	add_child(_muenzen)
	for i in AUFGABEN:
		var m := Ding.neu("muschel_zu", Vector2(TABLETT.x + (i - 2.5) * 92.0, 1062), 56.0, false)
		add_child(m)
		muscheln.append(m)
	haken = Ding.neu("knopf_haken", Vector2(1466, 846), 142.0, false)
	haken.aktion = _fertig
	haken.modulate.a = 0.0
	add_child(haken)
	zurueck = Ding.neu("knopf_zurueck", Vector2(112, 182), 150.0, false)
	zurueck.aktion = _zurueck
	add_child(zurueck)
	lautsprecher = Ding.neu("knopf_lautsprecher", Vector2(1808, 182), 150.0, false)
	lautsprecher.aktion = _wiederholen
	add_child(lautsprecher)


func _neue_muenze(ort: Vector2) -> Sprite2D:
	var m := Sprite2D.new()
	m.texture = load("res://bilder/sternmuenze.png")
	m.scale = Vector2.ONE * MUENZE / m.texture.get_width()
	m.position = ort
	return m


## Mitte der Mulde i auf dem Tablett (0 bis 4 oben, 5 bis 9 unten).
static func mulde(i: int) -> Vector2:
	return TABLETT + Vector2(MULDEN_X[i / 5][i % 5] - 500.0, MULDEN_Y[i / 5] - 433.0) * BREITE / 1000.0


# --- Ablauf -----------------------------------------------------------------

func _neue_runde(erstes_mal: bool) -> void:
	phase = "start"
	aufgabe = 0
	for m in muscheln:
		m.modulate = Color(0.95, 0.95, 0.95, 0.5)
	var geuebt: bool = Stand.eintrag("zahlen", "runden").runden > 0
	var zahlen := _zahlen_waehlen() if geuebt else [3, 5, 2, 7, 4, 10]
	_folge = []
	for i in AUFGABEN:
		_folge.append([zahlen[i], i < (1 if geuebt else 2)])
	if erstes_mal:
		await get_tree().create_timer(0.4).timeout
		await Sprecher.sage(["m_start", 0.25])
	if phase == "start":
		_naechste()


## Vier Zahlen, die noch am seltensten allein gelungen sind, und zwei andere. Die erste ist hoechstens fuenf.
func _zahlen_waehlen() -> Array:
	var alle := range(1, 11)
	alle.shuffle()
	alle.sort_custom(func(a: int, b: int) -> bool: return Stand.eintrag("zahlen", str(a)).allein < Stand.eintrag("zahlen", str(b)).allein)
	var rest := alle.slice(4)
	rest.shuffle()
	var wahl := alle.slice(0, 4) + rest.slice(0, 2)
	wahl.shuffle()
	for i in wahl.size():
		if wahl[i] <= 5:
			var erste: int = wahl[i]
			wahl.remove_at(i)
			wahl.push_front(erste)
			break
	return wahl


func _naechste() -> void:
	zahl = _folge[aufgabe][0]
	gemeinsam = _folge[aufgabe][1]
	hilfen = 0
	_erinnert = 0
	_warten = 0.0
	phase = "zeigen"
	var nr := aufgabe
	_schimmern(0)
	ziffer.text = str(zahl)
	ziffer.scale = Vector2.ONE * 0.2
	create_tween().tween_property(ziffer, "scale", Vector2.ONE, 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	schild.federn(0.08)
	Klang.spiele("holz", -6.0, 1.3)
	if not await Sprecher.sage([0.25, "m_lege_%d" % zahl]) or nr != aufgabe or phase != "zeigen":
		return
	_dran()
	if not gemeinsam and not _haken_erklaert:
		_haken_erklaert = true
		Sprecher.sage([0.2, "m_haken"])


func _dran() -> void:
	phase = "legen"
	_warten = 0.0
	if gemeinsam:
		_schimmern(zahl)
	_haken_zeigen()
	for m in _haufen:
		var tw := create_tween()
		tw.tween_property(m, "position:y", m.position.y - 14.0, 0.12).set_delay(randf() * 0.15)
		tw.tween_property(m, "position:y", m.position.y, 0.16).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)


func _haken_zeigen() -> void:
	var an := phase == "legen" and not gemeinsam and not liegt.is_empty()
	create_tween().tween_property(haken, "modulate:a", 1.0 if an else 0.0, 0.2)


func _schimmern(bis: int) -> void:
	for i in schimmer.size():
		create_tween().tween_property(schimmer[i], "modulate:a", 0.34 if i < bis else 0.0, 0.3)


# --- Muenzen ----------------------------------------------------------------

## Muenze rollt in die naechste freie Mulde.
func _ablegen(m: Sprite2D) -> void:
	var n := liegt.size()
	liegt.append(m)
	_rolle(m, mulde(n))
	Klang.spiele("klack", -5.0, 0.9 + n * 0.05)
	_warten = 0.0
	if gemeinsam:
		Sprecher.sage(["zahl_%d" % (n + 1)])
		if n + 1 == zahl:
			phase = "pruefen"
			await get_tree().create_timer(1.0).timeout
			if phase == "pruefen":
				_geloest()
	else:
		Sprecher.still()
	_haken_zeigen()


func _rolle(m: Sprite2D, ziel: Vector2, dauer := 0.24) -> Tween:
	var s := MUENZE / m.texture.get_width()
	var tw := create_tween().set_parallel()
	tw.tween_property(m, "position", ziel, dauer).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(m, "rotation", 0.0 if absf(m.rotation) < 0.1 else TAU * signf(ziel.x - m.position.x), dauer)
	tw.tween_property(m, "scale", Vector2(s, s * 0.88), dauer)
	tw.chain().tween_callback(func() -> void: m.rotation = 0.0)
	return tw


## Muenze zurueck auf den Haufen; die anderen ruecken nach.
func _zurueck_zum_haufen(m: Sprite2D) -> void:
	var war_da := liegt.has(m)
	liegt.erase(m)
	if war_da:
		_nachruecken()
	Klang.spiele("klack", -9.0, 0.75)
	var tw := _rolle(m, HAUFEN + Vector2(randf_range(-40, 40), -10.0), 0.28)
	tw.chain().tween_callback(m.queue_free)
	_haken_zeigen()


func _nachruecken() -> void:
	for i in liegt.size():
		if liegt[i].position.distance_to(mulde(i)) > 2.0:
			_rolle(liegt[i], mulde(i), 0.2)


func _huepfen(i: int, hoch := 34.0) -> void:
	var m := liegt[i]
	var y := mulde(i).y
	var tw := create_tween()
	tw.tween_property(m, "position:y", y - hoch, 0.11).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tw.tween_property(m, "position:y", y, 0.17).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)


# --- Pruefen ----------------------------------------------------------------

func _fertig() -> void:
	if phase != "legen" or gemeinsam or liegt.is_empty():
		return
	phase = "pruefen"
	var nr := aufgabe
	haken.federn(0.12)
	_haken_zeigen()
	Klang.spiele("plopp", -5.0)
	if not await _zaehlen() or nr != aufgabe or phase != "pruefen":
		return
	if liegt.size() == zahl:
		_geloest()
	else:
		_helfen()


## Jede Muenze huepft, waehrend der Drache ihre Zahl sagt.
func _zaehlen() -> bool:
	for i in liegt.size():
		_huepfen(i)
		if not await Sprecher.sage(["zahl_%d" % (i + 1), 0.06]):
			return false
	return true


func _helfen() -> void:
	hilfen += 1
	var nr := aufgabe
	var zu_viele := liegt.size() > zahl
	schild.wackeln(0.03)
	if hilfen >= 2:
		_schimmern(zahl)
	if hilfen >= 3:
		gemeinsam = true
	if not await Sprecher.sage([0.2, "m_weniger" if zu_viele else "m_mehr"]) or nr != aufgabe or phase != "pruefen":
		return
	if gemeinsam and zu_viele:
		# gemeinsam loesen: was zu viel ist, rollt von selbst zurueck
		while liegt.size() > zahl:
			_zurueck_zum_haufen(liegt[-1])
			await get_tree().create_timer(0.3).timeout
		if nr == aufgabe and phase == "pruefen" and await _zaehlen() and phase == "pruefen":
			_geloest()
		return
	_dran()


func _geloest() -> void:
	phase = "geloest"
	Stand.geloest(str(zahl), hilfen, "zahlen")
	_haken_zeigen()
	_schimmern(0)
	Klang.spiele("glitzer", -5.0)
	Teilchen.einmal(self, tablett.position + Vector2(0, -230), "sterne")
	var mu := muscheln[aufgabe]
	create_tween().tween_property(mu, "modulate", Color(1.25, 1.05, 0.5, 1.0), 0.3)
	mu.federn(0.25)
	pinguin.staunen()
	await Sprecher.sage([LOB.pick_random(), 0.15])
	if phase == "ende":
		return
	if zahl > 5:
		# die Fuenf auf einen Blick: erst huepft die obere Reihe, dann die untere
		for i in 5:
			_huepfen(i, 46.0)
		get_tree().create_timer(0.75).timeout.connect(func() -> void:
			for i in range(5, liegt.size()):
				_huepfen(i, 46.0))
		await Sprecher.sage(["m_und_%d" % zahl, 0.2])
	else:
		ziffer.pivot_offset = ziffer.size * 0.5
		var tw := create_tween()
		tw.tween_property(ziffer, "scale", Vector2.ONE * 1.25, 0.15)
		tw.tween_property(ziffer, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		await Sprecher.sage(["zahl_%d" % zahl, 0.25])
	if phase == "ende":
		return
	await _in_die_truhe()
	if phase == "ende":
		return
	aufgabe += 1
	if aufgabe < AUFGABEN:
		_naechste()
	else:
		_runde_fertig()


## Die Muenzen springen eine nach der anderen in die Truhe.
func _in_die_truhe() -> void:
	_truhe(true)
	await get_tree().create_timer(0.25).timeout
	var oeffnung := TRUHE + Vector2(6, -112)
	for m in liegt:
		var von := m.position
		var tw := create_tween()
		tw.tween_method(func(u: float) -> void:
			m.position = von.lerp(oeffnung, u) + Vector2(0, -sin(u * PI) * 190.0)
			m.rotation = u * 5.0
			m.scale = Vector2.ONE * lerpf(MUENZE, 46.0, u) / m.texture.get_width(), 0.0, 1.0, 0.46)
		tw.tween_callback(func() -> void:
			Klang.spiele("klack", -4.0, randf_range(1.1, 1.5))
			truhe.federn(0.035)
			m.queue_free())
		await get_tree().create_timer(0.1).timeout
	liegt = []
	await get_tree().create_timer(0.55).timeout
	Klang.spiele("muenzen", -8.0)
	_truhe(false)
	await get_tree().create_timer(0.3).timeout


func _truhe(offen: bool) -> void:
	truhe.hoehe = 260.0 if offen else 236.0
	truhe.zeige("truhe_offen" if offen else "truhe_zu")
	truhe.federn(0.08)
	Klang.spiele("holz", -5.0, 1.2 if offen else 0.9)


func _runde_fertig() -> void:
	Stand.runde("runden", "zahlen")
	phase = "geloest"
	Klang.spiele("regenbogen")
	_truhe(true)
	Teilchen.einmal(self, TRUHE - Vector2(0, 150), "muenzen")
	for i in 5:
		Teilchen.einmal(self, Vector2(400 + i * 280, 400 + (i % 2) * 120), "sterne")
	for i in muscheln.size():
		get_tree().create_timer(i * 0.1).timeout.connect(muscheln[i].federn.bind(0.3))
	pinguin.staunen()
	drache.staunen()
	await Sprecher.sage(["m_ende", 1.0])
	if phase == "ende":
		return
	_truhe(false)
	if Stand.teil_verdienen():
		Stand.weiter = "res://szenen/schatz.tscn"
		phase = "ende"
		get_tree().change_scene_to_file("res://szenen/werft.tscn")
		return
	_neue_runde(false)


func _process(delta: float) -> void:
	drache.mund(Sprecher.mund() if Sprecher.spricht() else 0.0)
	if phase != "legen" or not _griff.is_empty() or Sprecher.spricht():
		return
	_warten += delta
	if _warten > 7.0 and _erinnert < 3:
		_warten = 0.0
		_erinnert += 1
		if liegt.is_empty() or gemeinsam:
			_wiederholen()
		else:
			haken.federn(0.12)
			Sprecher.sage(["m_haken"])


# --- Bedienung --------------------------------------------------------------

func _wiederholen() -> void:
	lautsprecher.federn(0.08)
	if phase == "legen":
		schild.federn(0.05)
		_warten = 0.0
		Sprecher.sage(["m_lege_%d" % zahl])


func _zurueck() -> void:
	Sprecher.still()
	phase = "ende"
	Klang.spiele("plopp", -4.0)
	await zurueck.federn().finished
	get_tree().change_scene_to_file("res://szenen/hoehle.tscn")


func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventScreenTouch:
		var p: Vector2 = get_canvas_transform().affine_inverse() * e.position
		if e.pressed:
			tippen(p, e.index)
		else:
			loslassen(p, e.index)
	elif e is InputEventScreenDrag:
		ziehen(get_canvas_transform().affine_inverse() * e.position, e.index)
	elif e is InputEventKey and e.pressed and e.keycode == KEY_ESCAPE:
		_zurueck()


func tippen(p: Vector2, finger := 0) -> void:
	Tippring.zeigen(self, p)
	for d in [zurueck, lautsprecher]:
		if d.getroffen(p):
			d.antippen()
			return
	if phase == "legen":
		if haken.modulate.a > 0.5 and haken.getroffen(p):
			_fertig()
			return
		for m in liegt:
			if m.position.distance_to(p) < MUENZE * 0.56 and not gemeinsam:
				_greifen(m, p, finger)
				return
		if Rect2(HAUFEN - Vector2(150, 110), Vector2(300, 200)).has_point(p):
			var frei := 10 - liegt.size() - _griff.values().filter(func(g: Dictionary) -> bool: return not liegt.has(g.muenze)).size()
			if frei <= 0 or (gemeinsam and 10 - frei >= zahl):
				return
			var m := _neue_muenze(p)
			_muenzen.add_child(m)
			_greifen(m, p, finger)
			return
	if schild.getroffen(p):
		_wiederholen()
	elif drache.getroffen(p):
		if phase == "legen":
			_wiederholen()
		else:
			drache.staunen()
	elif pinguin.getroffen(p):
		pinguin.antippen()


func _greifen(m: Sprite2D, p: Vector2, finger: int) -> void:
	_griff[finger] = {"muenze": m, "start": p, "weg": 0.0}
	_muenzen.move_child(m, -1)
	_warten = 0.0
	Klang.spiele("klack", -12.0, 1.3)
	var s := MUENZE * 1.2 / m.texture.get_width()
	create_tween().tween_property(m, "scale", Vector2.ONE * s, 0.1)


func ziehen(p: Vector2, finger := 0) -> void:
	if not _griff.has(finger):
		return
	var g: Dictionary = _griff[finger]
	g.weg = maxf(g.weg, p.distance_to(g.start))
	g.muenze.position = p


func loslassen(p: Vector2, finger := 0) -> void:
	if not _griff.has(finger):
		return
	var g: Dictionary = _griff[finger]
	_griff.erase(finger)
	var m: Sprite2D = g.muenze
	if phase != "legen":
		# waehrend des Pruefens losgelassen: alles wieder an seinen Platz
		if liegt.has(m):
			_nachruecken()
		else:
			_zurueck_zum_haufen(m)
		return
	var getippt: bool = g.weg < 24.0
	var auf_tablett := Rect2(TABLETT - Vector2(BREITE * 0.5 + 50, 430), Vector2(BREITE + 100, 480)).has_point(p)
	if liegt.has(m):
		if getippt or not auf_tablett:
			_zurueck_zum_haufen(m)
		else:
			_nachruecken()
			_rolle(m, mulde(liegt.find(m)), 0.2)
	elif getippt or auf_tablett:
		_ablegen(m)
	else:
		_zurueck_zum_haufen(m)
