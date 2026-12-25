extends Node2D
## Schatzhoehle, Stufe 3 „Schatz aufteilen“: Eine Menge auf zwei Kisten verteilen (5 = 3 + 2) und moeglichst viele Wege finden.
## Danach das Gegenstueck: In einer Kiste sind drei von fuenf, wie viele sind in der anderen? Blau gehoert zur linken Kiste, Rot zur rechten.
## Hilfe beim Verteilen: 1. der schon gefundene Weg wackelt, 2. die Kloetze vor den Kisten zeigen einen neuen Weg.
## Hilfe beim Fragen: 1. noch einmal zeigen, 2. zusammen abzaehlen.

const AUFGABEN := 6
const KISTE := [Vector2(640, 868), Vector2(1190, 868)]
const HOCH := 330.0
const MITTE := 915.0
const FARBE := [Color(0.10, 0.34, 0.66), Color(0.80, 0.20, 0.15)]
const ZAHL_Y := 1004.0
const LOB := ["p_genau", "p_toll"]

var drache: Drache
var pinguin: Pinguin
var zurueck: Ding
var lautsprecher: Ding
var kisten: Array[Ding] = []
var raender: Array[Sprite2D] = []
var muscheln: Array[Ding] = []
var schilder: Array[Klotz] = []              # vor jeder Kiste: so viele sind drin
var ganzes: Klotz                            # oben: so viele sind es zusammen
var rechnung: Array[Klotz] = []
var gefunden: Array = []                     # linke Zahlen, die schon da waren
var tafeln: Array[Node2D] = []               # gefundene Wege rechts an der Wand
var wahl: Array[Klotz] = []
var muenzen: Array[Muenze] = []
var inhalt := [[], []]                       # Muenzen je Kiste
var phase := "start"                         # start, zeigen, teilen, waehlen, pruefen, helfen, geloest, ende
var zahl := 0
var links := 0                               # bei der Frage: so viele sind in der linken Kiste
var aufgabe := 0
var hilfen := 0
var vorgabe := -1                            # Hilfe: dieser Weg fehlt noch
var _folge: Array = []                       # "teilen" oder Zahl links fuer die Frage
var _griff := {}
var _ebene: Node2D
var _warten := 0.0
var _erinnert := 0


func _ready() -> void:
	_buehne()
	Klang.dauerschleife("meer", -27.0)
	_neue_runde.call_deferred(true)
	for arg in OS.get_cmdline_user_args():
		if arg == "--film-teilen":
			add_child(load("res://werkzeuge/film_teilen.gd").new())
		if arg.begins_with("--probe-teilen="):
			var probe: Node = load("res://werkzeuge/probe_teilen.gd").new()
			probe.set("ordner", arg.trim_prefix("--probe-teilen="))
			add_child(probe)


func _buehne() -> void:
	var h := Sprite2D.new()
	h.centered = false
	h.texture = load("res://bilder/hoehle.png")
	h.position.y = -2
	add_child(h)
	for i in 2:
		var k := Ding.neu("truhe_leer", KISTE[i], HOCH)
		add_child(k)
		kisten.append(k)
	_ebene = Node2D.new()
	add_child(_ebene)
	for i in 2:
		var r := Sprite2D.new()
		r.texture = load("res://bilder/truhe_rand.png")
		r.centered = false
		r.scale = Vector2.ONE * HOCH / r.texture.get_height()
		r.position = KISTE[i] - Vector2(r.texture.get_width() * 0.5, r.texture.get_height()) * r.scale
		add_child(r)
		raender.append(r)
	drache = Drache.new()
	drache.position = Vector2(236, 1016)
	drache.scale = Vector2.ONE * 0.74
	add_child(drache)
	pinguin = Pinguin.new()
	pinguin.position = Vector2(1650, 1010)
	pinguin.scale = Vector2.ONE * 0.94
	add_child(pinguin)
	for i in 2:
		var k := Klotz.neu("0", 108.0)
		k.position = Vector2(KISTE[i].x, ZAHL_Y)
		k.schrift.label_settings.font_color = FARBE[i]
		k.scale = Vector2.ZERO
		add_child(k)
		schilder.append(k)
	for i in AUFGABEN:
		var m := Ding.neu("muschel_zu", Vector2(MITTE + (i - 2.5) * 92.0, 1066), 50.0, false)
		add_child(m)
		muscheln.append(m)
	zurueck = Ding.neu("knopf_zurueck", Vector2(112, 182), 150.0, false)
	zurueck.aktion = _zurueck
	add_child(zurueck)
	lautsprecher = Ding.neu("knopf_lautsprecher", Vector2(1808, 182), 150.0, false)
	lautsprecher.aktion = _wiederholen
	add_child(lautsprecher)


## Platz der Muenze i in der Mitte: Reihen mit je fuenf.
func heim(i: int) -> Vector2:
	return Vector2(MITTE + (i % 5 - (mini(zahl, 5) - 1) * 0.5) * 118.0, 330.0 + (i / 5) * 112.0)


## Platz ueber der Kiste, wenn die Muenzen zur Loesung aufsteigen.
static func ueber(k: int, i: int, n: int) -> Vector2:
	return Vector2(KISTE[k].x + (i % 5 - (mini(n, 5) - 1) * 0.5) * 90.0, 492.0 - ((n - 1) / 5 - i / 5) * 88.0)


static func oeffnung(k: int) -> Vector2:
	return KISTE[k] + Vector2(20, -HOCH * 0.5)


# --- Ablauf -----------------------------------------------------------------

func _neue_runde(erstes_mal: bool) -> void:
	phase = "start"
	aufgabe = 0
	for m in muscheln:
		m.modulate = Color(0.95, 0.95, 0.95, 0.5)
	for t in tafeln:
		t.queue_free()
	tafeln.clear()
	gefunden.clear()
	# die Zahl, die am seltensten dran war; kleine zuerst
	zahl = 3
	for n in range(3, 11):
		if _runden(n) < _runden(zahl):
			zahl = n
	var wege := mini(4, zahl - 1)
	_folge = []
	for i in wege:
		_folge.append("teilen")
	var fragen := range(1, zahl)
	fragen.shuffle()
	for i in AUFGABEN - wege:
		_folge.append(fragen[i % fragen.size()])
	ganzes = _klotz(str(zahl), Vector2(MITTE, 216), 118.0)
	if erstes_mal:
		await get_tree().create_timer(0.4).timeout
		await Sprecher.sage(["v_start", 0.2])
	if phase == "start":
		_naechste()


static func _runden(n: int) -> int:
	return Stand.daten.teilen.get(str(n), {}).get("runden", 0)


func _klotz(z: String, ort: Vector2, kante: float, warten := 0.0) -> Klotz:
	var k := Klotz.neu(z, kante)
	k.position = ort
	k.scale = Vector2.ZERO
	add_child(k)
	create_tween().tween_property(k, "scale", Vector2.ONE, 0.3).set_delay(warten).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	return k


func _naechste() -> void:
	hilfen = 0
	vorgabe = -1
	_erinnert = 0
	_warten = 0.0
	phase = "zeigen"
	var nr := aufgabe
	_deckel(0, true)
	_deckel(1, true)
	_auslegen()
	for t in tafeln:                             # bei der Frage nicht zum Ablesen
		create_tween().tween_property(t, "modulate:a", 1.0 if _folge[aufgabe] is String else 0.0, 0.3)
	if _folge[aufgabe] is String:
		if not await Sprecher.sage([0.2, "v_zusammen_%d" % zahl, 0.15, "v_teile"] if aufgabe == 0 else [0.2, "v_andere"]) or nr != aufgabe or phase != "zeigen":
			return
		_dran()
	else:
		links = _folge[aufgabe]
		if await _vormachen() and nr == aufgabe and phase == "zeigen":
			_fragen(true)


## Alle Muenzen liegen in der Mitte.
func _auslegen() -> void:
	for m in muenzen:
		m.queue_free()
	muenzen.clear()
	inhalt = [[], []]
	for i in zahl:
		var m := Muenze.neu(heim(i))
		var s := m.scale
		m.scale = Vector2.ZERO
		_ebene.add_child(m)
		muenzen.append(m)
		create_tween().tween_property(m, "scale", s, 0.25).set_delay(i * 0.05).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	Klang.spiele("muenzen", -14.0)


func _dran() -> void:
	phase = "teilen"
	_warten = 0.0
	for i in 2:
		create_tween().tween_property(schilder[i], "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_schilder_setzen()


## Vor der Kiste steht, wie viele drin sind; als Hilfe steht dort blass, wie viele hinein sollen.
func _schilder_setzen() -> void:
	for i in 2:
		var n: int = inhalt[i].size()
		if vorgabe >= 0:
			var soll: int = vorgabe if i == 0 else zahl - vorgabe
			schilder[i].schrift.text = str(soll)
			schilder[i].schrift.modulate.a = 1.0 if n == soll else 0.45
		else:
			schilder[i].schrift.text = str(n)
			schilder[i].schrift.modulate.a = 1.0


func _in_kiste(m: Muenze, k: int) -> void:
	inhalt[k].append(m)
	_warten = 0.0
	_flug(m, m.position, oeffnung(k), 60.0, 0.26, func() -> void:
		if not inhalt[k].has(m):
			return                               # schon wieder herausgeholt
		var tw := m.create_tween()
		tw.tween_property(m, "position:y", oeffnung(k).y + 110.0, 0.12)
		tw.tween_callback(func() -> void:
			if not inhalt[k].has(m):
				return
			Klang.spiele("klack", -3.0, 0.95 + inhalt[k].size() * 0.05)
			m.visible = false
			kisten[k].federn(0.02)))
	_schilder_setzen()
	schilder[k].huepfen(14.0)
	if inhalt[0].size() + inhalt[1].size() == zahl:
		phase = "pruefen"
		await get_tree().create_timer(0.9).timeout
		if phase == "pruefen":
			_pruefen()


## Antippen der Kiste holt die letzte Muenze wieder heraus.
func _aus_kiste(k: int) -> void:
	if inhalt[k].is_empty():
		return
	var m: Muenze = inhalt[k].pop_back()
	m.visible = true
	Klang.spiele("klack", -7.0, 0.8)
	_flug(m, oeffnung(k) + Vector2(0, 60), heim(muenzen.find(m)), 120.0, 0.36, Callable())
	_schilder_setzen()


func _flug(m: Muenze, von: Vector2, nach: Vector2, hoch: float, dauer: float, danach: Callable) -> void:
	var tw := m.create_tween()
	tw.tween_method(func(u: float) -> void:
		m.position = von.lerp(nach, u) + Vector2(0, -sin(u * PI) * hoch)
		m.rotation = u * TAU * signf(nach.x - von.x + 0.1), 0.0, 1.0, dauer)
	if danach.is_valid():
		tw.tween_callback(danach)


func _pruefen() -> void:
	links = inhalt[0].size()
	if links in gefunden:
		_schon_da()
	else:
		_geloest()


func _schon_da() -> void:
	hilfen += 1
	phase = "helfen"
	var nr := aufgabe
	var t := tafeln[gefunden.find(links)]
	var tw := create_tween()
	for w in [0.12, -0.12, 0.09, -0.06, 0.0]:
		tw.tween_property(t, "rotation", w, 0.09)
	if not await Sprecher.sage([0.1, "v_schon", 0.1]) or nr != aufgabe or phase != "helfen":
		return
	if hilfen >= 2:
		for n in range(1, zahl):
			if not n in gefunden:
				vorgabe = n
				break
	while not inhalt[0].is_empty() or not inhalt[1].is_empty():
		_aus_kiste(0)
		_aus_kiste(1)
		await get_tree().create_timer(0.09).timeout
	await get_tree().create_timer(0.35).timeout
	if nr == aufgabe and phase == "helfen":
		_dran()


# --- Frage: Wie viele sind in der anderen? ----------------------------------

func _vormachen() -> bool:
	for i in 2:
		create_tween().tween_property(schilder[i], "scale", Vector2.ZERO, 0.15)
	_deckel(0, true)
	_deckel(1, true)
	if not await Sprecher.sage([0.3, "v_zusammen_%d" % zahl, 0.25]):
		return false
	# rechts verschwindet der Rest in einem Rutsch, links zaehlt man mit
	for i in range(links, zahl):
		_still_hinein(muenzen[i], 1)
	await get_tree().create_timer(0.75).timeout
	_deckel(1, false)
	for i in links:
		_still_hinein(muenzen[i], 0)
		await get_tree().create_timer(0.36).timeout
		if phase == "ende":
			return false
	await get_tree().create_timer(0.3).timeout
	schilder[0].schrift.text = str(links)
	schilder[0].schrift.modulate.a = 1.0
	create_tween().tween_property(schilder[0], "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if not await Sprecher.sage(["n_drin_%d" % links, 0.2]):
		return false
	return phase != "ende"


func _still_hinein(m: Muenze, k: int) -> void:
	inhalt[k].append(m)
	_flug(m, m.position, oeffnung(k), 60.0, 0.3, func() -> void:
		var tw := m.create_tween()
		tw.tween_property(m, "position:y", oeffnung(k).y + 110.0, 0.12)
		tw.tween_callback(func() -> void:
			Klang.spiele("klack", -4.0, randf_range(1.0, 1.3))
			m.visible = false))


func _fragen(neu: bool) -> void:
	if neu:
		var rest := zahl - links
		var andere := [rest - 1, rest + 1, links, rest + 2, rest - 2, rest + 3].filter(func(z: int) -> bool: return z >= 1 and z <= 10 and z != rest)
		var zahlen := [rest]
		for z in andere:
			if zahlen.size() < 3 and not z in zahlen:
				zahlen.append(z)
		zahlen.sort()
		for i in 3:
			wahl.append(_klotz(str(zahlen[i]), Vector2(KISTE[1].x + (i - 1) * 142.0, ZAHL_Y), 118.0, i * 0.08))
	phase = "waehlen"
	_warten = 0.0
	Sprecher.sage(["v_frage"])


func _waehlen(k: Klotz) -> void:
	if int(k.zeichen) == zahl - links:
		k.huepfen()
		_geloest()
		return
	phase = "helfen"
	hilfen += 1
	Klang.spiele("holz", -8.0, 0.8)
	wahl.erase(k)
	var tw := create_tween()
	for i in 3:
		tw.tween_property(k, "rotation", 0.08 - i * 0.02, 0.06)
		tw.tween_property(k, "rotation", -0.08 + i * 0.02, 0.08)
	tw.tween_property(k, "modulate:a", 0.0, 0.25)
	tw.tween_callback(k.queue_free)
	var nr := aufgabe
	if not await Sprecher.sage([0.3, "n_nochmal" if hilfen == 1 else "p_zusammen", 0.2]) or nr != aufgabe or phase != "helfen":
		return
	if hilfen == 1:
		_auslegen()
		if await _vormachen() and nr == aufgabe and phase == "helfen":
			_fragen(false)
		return
	_deckel(1, true)
	await _aufsteigen()
	for i in inhalt[1].size():
		_huepfen(inhalt[1][i])
		if not await Sprecher.sage(["zahl_%d" % (i + 1), 0.06]):
			return
	if nr == aufgabe and phase == "helfen":
		_geloest()


# --- Loesung ----------------------------------------------------------------

func _geloest() -> void:
	phase = "geloest"
	var teilen: bool = _folge[aufgabe] is String
	Stand.geloest(str(zahl), hilfen, "teilen")
	Klang.spiele("glitzer", -5.0)
	for i in 2:
		Teilchen.einmal(self, KISTE[i] - Vector2(0, 240), "sterne")
	var mu := muscheln[aufgabe]
	create_tween().tween_property(mu, "modulate", Color(1.25, 1.05, 0.5, 1.0), 0.3)
	mu.federn(0.25)
	pinguin.staunen()
	for k in wahl:
		create_tween().tween_property(k, "modulate:a", 0.0, 0.2)
	vorgabe = -1
	schilder[0].schrift.text = str(links)
	schilder[1].schrift.text = str(zahl - links)
	for i in 2:
		schilder[i].schrift.modulate.a = 1.0
		create_tween().tween_property(schilder[i], "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	await Sprecher.sage([LOB.pick_random(), 0.1])
	if phase == "ende":
		return
	_deckel(1, true)
	if not inhalt[1].any(func(m: Muenze) -> bool: return m.visible):
		await _aufsteigen()
	await _rechnung_zeigen()
	if phase == "ende":
		return
	if teilen:
		gefunden.append(links)
		_tafel(links)
	await get_tree().create_timer(0.8).timeout
	for k in rechnung:
		var tw := create_tween()
		tw.tween_property(k, "scale", Vector2.ZERO, 0.2)
		tw.tween_callback(k.queue_free)
	rechnung.clear()
	for k in wahl:
		k.queue_free()
	wahl.clear()
	for i in 2:
		create_tween().tween_property(schilder[i], "scale", Vector2.ZERO, 0.2)
	if phase == "ende":
		return
	aufgabe += 1
	if aufgabe < AUFGABEN:
		create_tween().tween_property(ganzes, "scale", Vector2.ONE, 0.25)
		_naechste()
	else:
		_runde_fertig()


## Die Muenzen steigen ueber ihre Kiste: links mit blauem Ring, rechts mit rotem.
func _aufsteigen() -> void:
	for k in 2:
		for i in inhalt[k].size():
			var m: Muenze = inhalt[k][i]
			m.visible = true
			m.rotation = 0.0
			m.position = oeffnung(k) + Vector2(0, 80)
			m.breit(76.0)
			m.ringfarbe = FARBE[k]
			create_tween().tween_property(m, "position", ueber(k, i, inhalt[k].size()), 0.4).set_delay(i * 0.05).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	Klang.spiele("muenzen", -12.0)
	await get_tree().create_timer(0.75).timeout


## Oben entsteht 5 = 3 + 2.
func _rechnung_zeigen() -> void:
	create_tween().tween_property(ganzes, "scale", Vector2.ZERO, 0.15)
	var teile := [[str(zahl), null, "zahl_%d" % zahl], ["=", null, "r_gleich"], [str(links), FARBE[0], "zahl_%d" % links], ["+", null, "r_plus"],
		[str(zahl - links), FARBE[1], "zahl_%d" % (zahl - links)]]
	for i in teile.size():
		var k := _klotz(teile[i][0], Vector2(MITTE + (i - 2) * 122.0, 216), 112.0)
		if teile[i][1] != null:
			k.schrift.label_settings.font_color = teile[i][1]
		rechnung.append(k)
		Klang.spiele("plopp", -11.0, 1.0 + i * 0.06)
		if i == 0 or i == 2:
			for m in inhalt[0]:
				_huepfen(m)
		if i == 0 or i == 4:
			for m in inhalt[1]:
				_huepfen(m)
		if not await Sprecher.sage([teile[i][2], 0.08]):
			return


func _huepfen(m: Muenze) -> void:
	var y := m.position.y
	var tw := create_tween()
	tw.tween_property(m, "position:y", y - 26.0, 0.11).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tw.tween_property(m, "position:y", y, 0.17).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)


## Gefundener Weg als kleines Klotzpaar rechts an der Wand.
func _tafel(n: int) -> void:
	var t := Node2D.new()
	t.position = Vector2(1560, 330 + tafeln.size() * 98.0)
	add_child(t)
	for i in 2:
		var k := Klotz.neu(str(n if i == 0 else zahl - n), 78.0)
		k.position = Vector2(-42 + i * 84.0, 39)
		k.schrift.label_settings.font_color = FARBE[i]
		t.add_child(k)
	t.scale = Vector2.ZERO
	create_tween().tween_property(t, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	Klang.spiele("holz", -8.0, 1.4)
	tafeln.append(t)


func _deckel(k: int, offen: bool) -> void:
	if raender[k].visible == offen:
		return
	kisten[k].hoehe = HOCH if offen else HOCH * 0.9
	kisten[k].zeige("truhe_leer" if offen else "truhe_zu")
	raender[k].visible = offen
	Klang.spiele("holz", -5.0, 1.2 if offen else 0.9)


func _runde_fertig() -> void:
	Stand.runde(str(zahl), "teilen")
	phase = "geloest"
	Klang.spiele("regenbogen")
	create_tween().tween_property(ganzes, "scale", Vector2.ZERO, 0.2)
	for m in muenzen:
		m.queue_free()
	muenzen.clear()
	for t in tafeln:
		create_tween().tween_property(t, "modulate:a", 1.0, 0.3)
	for i in 2:
		raender[i].visible = false
		kisten[i].zeige("truhe_offen")
		kisten[i].federn(0.08)
		Teilchen.einmal(self, KISTE[i] - Vector2(0, 210), "muenzen")
	for i in 5:
		Teilchen.einmal(self, Vector2(400 + i * 280, 400 + (i % 2) * 120), "sterne")
	for i in muscheln.size():
		get_tree().create_timer(i * 0.1).timeout.connect(muscheln[i].federn.bind(0.3))
	pinguin.staunen()
	drache.staunen()
	await Sprecher.sage(["v_ende", 1.0])
	if phase == "ende":
		return
	if Stand.teil_verdienen():
		Stand.weiter = "res://szenen/teilen.tscn"
		phase = "ende"
		get_tree().change_scene_to_file("res://szenen/werft.tscn")
		return
	ganzes.queue_free()
	_neue_runde(false)


func _process(delta: float) -> void:
	drache.mund(Sprecher.mund() if Sprecher.spricht() else 0.0)
	if not phase in ["teilen", "waehlen"] or Sprecher.spricht() or not _griff.is_empty():
		return
	_warten += delta
	if _warten > 8.0 and _erinnert < 2:
		_erinnert += 1
		_wiederholen()


# --- Bedienung --------------------------------------------------------------

func _wiederholen() -> void:
	lautsprecher.federn(0.08)
	_warten = 0.0
	if phase == "teilen":
		Sprecher.sage(["v_teile" if aufgabe == 0 else "v_andere"])
	elif phase == "waehlen":
		phase = "zeigen"
		var nr := aufgabe
		_auslegen()
		if await _vormachen() and nr == aufgabe and phase == "zeigen":
			_fragen(false)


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
	if phase == "teilen":
		for m in muenzen:
			if m.visible and not inhalt[0].has(m) and not inhalt[1].has(m) and m.position.distance_to(p) < 62.0 and not _griff.values().any(func(g: Dictionary) -> bool: return g.muenze == m):
				_griff[finger] = {"muenze": m, "start": p, "weg": 0.0}
				_ebene.move_child(m, -1)
				Klang.spiele("klack", -12.0, 1.3)
				return
		for k in 2:
			if kisten[k].getroffen(p):
				_aus_kiste(k)
				return
	if phase == "waehlen":
		for k in wahl:
			if Rect2(k.position - Vector2(68, 134), Vector2(136, 152)).has_point(p):
				_waehlen(k)
				return
	if drache.getroffen(p):
		if phase in ["teilen", "waehlen"]:
			_wiederholen()
		else:
			drache.staunen()
	elif pinguin.getroffen(p) and phase in ["teilen", "waehlen"]:
		pinguin.antippen()


func ziehen(p: Vector2, finger := 0) -> void:
	if _griff.has(finger):
		var g: Dictionary = _griff[finger]
		g.weg = maxf(g.weg, p.distance_to(g.start))
		g.muenze.position = p


func loslassen(p: Vector2, finger := 0) -> void:
	if not _griff.has(finger):
		return
	var g: Dictionary = _griff[finger]
	_griff.erase(finger)
	var m: Muenze = g.muenze
	if phase != "teilen":
		return
	if g.weg < 24.0:                             # nur angetippt: springt in die naehere Kiste
		_in_kiste(m, 0 if m.position.x < MITTE else 1)
	elif p.y > 500.0 and p.x > 380.0 and p.x < 1480.0:
		_in_kiste(m, 0 if p.x < MITTE else 1)
	else:
		_flug(m, m.position, heim(muenzen.find(m)), 20.0, 0.22, Callable())
