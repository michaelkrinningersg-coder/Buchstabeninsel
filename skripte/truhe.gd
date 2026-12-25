extends Node2D
## Schatzhoehle, Stufe 2 „Wie viele sind in der Truhe?“: Der Pinguin wirft Muenzen in die Truhe (Plus) oder es kommen welche
## heraus (Minus). Dann geht der Deckel zu, und das Kind tippt die richtige Zahl an. Zur Loesung kommen die Muenzen heraus,
## die erste Gruppe mit blauem Ring, die zweite mit rotem, und darunter steht die Rechnung.
## Hilfe: 1. noch einmal zeigen, der Drache zaehlt mit, 2. Muenzen sichtbar zusammen abzaehlen.

const AUFGABEN := 6
const TRUHE := Vector2(830, 812)
const TRUHE_HOCH := 430.0
const HAUFEN := Vector2(1390, 950)
const HAND := Vector2(1440, 730)              # von hier wirft der Pinguin
const ZAHLEN_Y := 1006.0
const KANTE := 138.0
const LOB := ["p_genau", "p_toll"]
const BLAU := Color(0.10, 0.34, 0.66)
const ROT := Color(0.80, 0.20, 0.15)

var drache: Drache
var pinguin: Pinguin
var zurueck: Ding
var lautsprecher: Ding
var truhe: Ding
var muscheln: Array[Ding] = []
var wahl: Array[Klotz] = []                  # Zahlen zum Antippen
var rechnung: Array[Klotz] = []              # 3 + 2 = 5
var muenzen: Array[Muenze] = []              # sichtbar ueber der Truhe
var phase := "start"                         # start, zeigen, waehlen, helfen, geloest, ende
var art := "+"
var a := 0
var b := 0
var ergebnis := 0
var aufgabe := 0
var hilfen := 0
var _folge: Array = []                       # [Art, erste Zahl, zweite Zahl, gemeinsam]
var _rand: Sprite2D                          # Vorderwand der Truhe, liegt vor den fallenden Muenzen
var _ebene: Node2D
var _warten := 0.0
var _erinnert := 0


func _ready() -> void:
	_buehne()
	Klang.dauerschleife("meer", -27.0)
	_neue_runde.call_deferred(true)
	for arg in OS.get_cmdline_user_args():
		if arg == "--film-truhe":
			add_child(load("res://werkzeuge/film_truhe.gd").new())
		if arg.begins_with("--probe-truhe="):
			var probe: Node = load("res://werkzeuge/probe_truhe.gd").new()
			probe.set("ordner", arg.trim_prefix("--probe-truhe="))
			add_child(probe)


func _buehne() -> void:
	var h := Sprite2D.new()
	h.centered = false
	h.texture = load("res://bilder/hoehle.png")
	h.position.y = -2
	add_child(h)
	truhe = Ding.neu("truhe_leer", TRUHE, TRUHE_HOCH)
	add_child(truhe)
	_ebene = Node2D.new()
	add_child(_ebene)
	_rand = Sprite2D.new()
	_rand.texture = load("res://bilder/truhe_rand.png")
	_rand.centered = false
	_rand.scale = Vector2.ONE * TRUHE_HOCH / _rand.texture.get_height()
	_rand.position = TRUHE - Vector2(_rand.texture.get_width() * 0.5, _rand.texture.get_height()) * _rand.scale
	add_child(_rand)
	drache = Drache.new()
	drache.position = Vector2(236, 1016)
	drache.scale = Vector2.ONE * 0.74
	add_child(drache)
	pinguin = Pinguin.new()
	pinguin.position = Vector2(1620, 1000)
	pinguin.scale = Vector2.ONE * 1.12
	add_child(pinguin)
	for o in [Vector2(-66, -20), Vector2(4, -34), Vector2(74, -18), Vector2(-34, 14), Vector2(40, 16), Vector2(4, -4)]:
		var m := Muenze.neu(HAUFEN + o)
		m.rotation = o.x * 0.004
		add_child(m)
	for i in AUFGABEN:
		var m := Ding.neu("muschel_zu", Vector2(TRUHE.x + (i - 2.5) * 92.0, 1066), 50.0, false)
		add_child(m)
		muscheln.append(m)
	zurueck = Ding.neu("knopf_zurueck", Vector2(112, 182), 150.0, false)
	zurueck.aktion = _zurueck
	add_child(zurueck)
	lautsprecher = Ding.neu("knopf_lautsprecher", Vector2(1808, 182), 150.0, false)
	lautsprecher.aktion = _wiederholen
	add_child(lautsprecher)


## Platz einer Muenze ueber der Truhe: zwei Reihen mit je fuenf, wie auf dem Tablett.
static func platz(i: int) -> Vector2:
	return Vector2(TRUHE.x + (i % 5 - 2) * 118.0, 190.0 + (i / 5) * 116.0)


static func oeffnung() -> Vector2:
	return TRUHE + Vector2(26, -TRUHE_HOCH * 0.50)


# --- Ablauf -----------------------------------------------------------------

func _neue_runde(erstes_mal: bool) -> void:
	phase = "start"
	aufgabe = 0
	for m in muscheln:
		m.modulate = Color(0.95, 0.95, 0.95, 0.5)
	if Stand.eintrag("rechnen", "runden").runden == 0:
		_folge = [["+", 2, 1, true], ["+", 3, 1, false], ["+", 2, 2, false], ["-", 3, 1, false], ["+", 3, 2, false], ["-", 5, 2, false]]
	else:
		_folge = _aufgaben_waehlen()
	if erstes_mal:
		await get_tree().create_timer(0.4).timeout
		await Sprecher.sage(["n_start", 0.25])
	if phase == "start":
		_naechste()


## Drei Plus- und drei Minusaufgaben bis 10, die noch am seltensten allein gelungen sind; die leichteren zuerst.
func _aufgaben_waehlen() -> Array:
	var folge := []
	for z in ["+", "-"]:
		var alle := []
		for x in range(1 if z == "+" else 2, 11):
			for y in range(1, 1 + mini(5, 10 - x if z == "+" else x - 1)):
				alle.append([z, x, y, false])
		alle.shuffle()
		alle.sort_custom(func(p: Array, q: Array) -> bool: return _gelungen(p) < _gelungen(q))
		folge += alle.slice(0, 3)
	folge.sort_custom(func(p: Array, q: Array) -> bool: return _groesse(p) < _groesse(q))
	return folge


static func _gelungen(f: Array) -> int:
	return Stand.daten.rechnen.get(_name(f), {}).get("allein", 0)


static func _name(f: Array) -> String:
	return "%d%s%d" % [f[1], f[0], f[2]]


static func _groesse(f: Array) -> int:
	return f[1] + f[2] if f[0] == "+" else f[1]


func _naechste() -> void:
	art = _folge[aufgabe][0]
	a = _folge[aufgabe][1]
	b = _folge[aufgabe][2]
	ergebnis = a + b if art == "+" else a - b
	hilfen = 0
	_erinnert = 0
	phase = "zeigen"
	var nr := aufgabe
	if await _vormachen(_folge[aufgabe][3]) and nr == aufgabe and phase == "zeigen":
		_frage(true)


## Zeigt die Aufgabe. Mit „zaehlen“ sagt der Drache zu jeder Muenze ihre Zahl.
func _vormachen(zaehlen: bool) -> bool:
	_deckel(true)
	await get_tree().create_timer(0.35).timeout
	if art == "+":
		for gruppe in [["n_erst_%d" % a, a, 0], ["n_dazu_%d" % b, b, a]]:
			if zaehlen:
				if not await Sprecher.sage([gruppe[0], 0.1]):
					return false
				for i in gruppe[1]:
					_werfen()
					if not await Sprecher.sage([0.3, "zahl_%d" % (gruppe[2] + i + 1), 0.1]):
						return false
			else:
				Sprecher.sage([gruppe[0]])
				await get_tree().create_timer(0.35).timeout
				for i in gruppe[1]:
					_werfen()
					await get_tree().create_timer(0.42).timeout
					if phase == "ende":
						return false
				while Sprecher.spricht():
					await get_tree().process_frame
			await get_tree().create_timer(0.45).timeout
	else:
		_zeigen(a)
		if not await Sprecher.sage([0.2, "n_drin_%d" % a, 0.2]):
			return false
		if zaehlen and not await _zaehlen(a):
			return false
		_hinein()
		await get_tree().create_timer(0.9).timeout
		Sprecher.sage(["n_raus_%d" % b])
		await get_tree().create_timer(0.4).timeout
		for i in b:
			_heraus()
			await get_tree().create_timer(0.5).timeout
			if phase == "ende":
				return false
		while Sprecher.spricht():
			await get_tree().process_frame
		await get_tree().create_timer(0.35).timeout
	if phase == "ende":
		return false
	_deckel(false)
	await get_tree().create_timer(0.3).timeout
	return phase != "ende"


func _frage(neu: bool) -> void:
	if neu:
		_zahlen_hinlegen()
	phase = "waehlen"
	_warten = 0.0
	Sprecher.sage(["n_frage"])


func _zahlen_hinlegen() -> void:
	var andere := [ergebnis - 1, ergebnis + 1, a, ergebnis + 2, ergebnis - 2].filter(func(z: int) -> bool: return z >= 1 and z <= 10 and z != ergebnis)
	var zahlen := [ergebnis]
	andere = andere.slice(0, 3)
	andere.shuffle()
	for z in andere:
		if zahlen.size() < 3 and not z in zahlen:
			zahlen.append(z)
	zahlen.sort()
	for i in zahlen.size():
		var k := Klotz.neu(str(zahlen[i]), KANTE)
		k.position = Vector2(TRUHE.x + (i - 1) * 186.0, ZAHLEN_Y)
		add_child(k)
		wahl.append(k)
		_aufploppen(k, i * 0.09)


func _aufploppen(k: Klotz, warten := 0.0) -> void:
	k.scale = Vector2.ZERO
	create_tween().tween_property(k, "scale", Vector2.ONE, 0.3).set_delay(warten).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	Klang.spiele("plopp", -10.0, 1.0 + warten * 2.0)


func _waehlen(k: Klotz) -> void:
	if int(k.zeichen) == ergebnis:
		k.huepfen()
		_geloest()
		return
	# falsch: der Klotz tritt zurueck, dann gibt es Hilfe
	phase = "helfen"
	Klang.spiele("holz", -8.0, 0.8)
	wahl.erase(k)
	var tw := create_tween()
	for i in 3:
		tw.tween_property(k, "rotation", 0.08 - i * 0.02, 0.06)
		tw.tween_property(k, "rotation", -0.08 + i * 0.02, 0.08)
	tw.tween_property(k, "modulate:a", 0.0, 0.25)
	tw.tween_callback(k.queue_free)
	_helfen()


func _helfen() -> void:
	hilfen += 1
	var nr := aufgabe
	if hilfen == 1:
		if not await Sprecher.sage([0.3, "n_nochmal", 0.2]) or nr != aufgabe or phase != "helfen":
			return
		if await _vormachen(true) and nr == aufgabe and phase == "helfen":
			_frage(false)
		return
	if not await Sprecher.sage([0.3, "p_zusammen", 0.2]) or nr != aufgabe or phase != "helfen":
		return
	_deckel(true)
	await _aufsteigen()
	if await _zaehlen(ergebnis) and nr == aufgabe and phase == "helfen":
		_geloest()


## Jede Muenze huepft, waehrend der Drache ihre Zahl sagt.
func _zaehlen(bis: int) -> bool:
	for i in bis:
		_huepfen(muenzen[i])
		if not await Sprecher.sage(["zahl_%d" % (i + 1), 0.06]):
			return false
	return true


func _geloest() -> void:
	phase = "geloest"
	Stand.geloest("%d%s%d" % [a, art, b], hilfen, "rechnen")
	for k in wahl:
		if int(k.zeichen) != ergebnis:
			create_tween().tween_property(k, "modulate:a", 0.0, 0.2)
	Klang.spiele("glitzer", -5.0)
	Teilchen.einmal(self, Vector2(TRUHE.x, 560), "sterne")
	var mu := muscheln[aufgabe]
	create_tween().tween_property(mu, "modulate", Color(1.25, 1.05, 0.5, 1.0), 0.3)
	mu.federn(0.25)
	pinguin.staunen()
	await Sprecher.sage([LOB.pick_random(), 0.1])
	if phase == "ende":
		return
	if muenzen.is_empty():
		_deckel(true)
		await _aufsteigen()
	await _rechnung_zeigen()
	if phase == "ende":
		return
	await get_tree().create_timer(0.9).timeout
	for k in rechnung + wahl:
		create_tween().tween_property(k, "modulate:a", 0.0, 0.25)
	_hinein()
	await get_tree().create_timer(0.75).timeout
	for k in rechnung + wahl:
		k.queue_free()
	rechnung.clear()
	wahl.clear()
	if phase == "ende":
		return
	aufgabe += 1
	if aufgabe < AUFGABEN:
		_naechste()
	else:
		_runde_fertig()


## Darunter entsteht Klotz fuer Klotz die Rechnung, dazu huepfen die Muenzen der Gruppe.
func _rechnung_zeigen() -> void:
	for k in wahl:
		k.queue_free()
	wahl.clear()
	var teile := [[str(a), BLAU if art == "+" else null, "zahl_%d" % a], ["+" if art == "+" else "−", null, "r_plus" if art == "+" else "r_minus"], [str(b), ROT, "zahl_%d" % b],
		["=", null, "r_gleich"], [str(ergebnis), null if art == "+" else BLAU, "zahl_%d" % ergebnis]]   # bei Minus ist blau, was uebrig bleibt
	for i in teile.size():
		var k := Klotz.neu(teile[i][0], 116.0)
		k.position = Vector2(TRUHE.x + (i - 2) * 126.0, ZAHLEN_Y)
		if teile[i][1] != null:
			k.schrift.label_settings.font_color = teile[i][1]
		add_child(k)
		rechnung.append(k)
		_aufploppen(k)
		var gruppe := []
		match i:
			0:
				gruppe = range(0, a)
			2:
				gruppe = range(a, a + b) if art == "+" else range(a - b, a)
			4:
				gruppe = range(0, ergebnis)
		for m in gruppe:
			_huepfen(muenzen[m])
		if not await Sprecher.sage([teile[i][2], 0.1]):
			return


# --- Muenzen ----------------------------------------------------------------

func _deckel(offen: bool) -> void:
	var war: bool = _rand.visible
	truhe.hoehe = TRUHE_HOCH if offen else TRUHE_HOCH * 0.9
	truhe.zeige("truhe_leer" if offen else "truhe_zu")
	_rand.visible = offen
	if war != offen:
		Klang.spiele("holz", -5.0, 1.2 if offen else 0.9)


## Eine Muenze fliegt vom Pinguin in die Truhe und verschwindet hinter der Vorderwand.
func _werfen() -> void:
	var m := Muenze.neu(HAND, 92.0)
	_ebene.add_child(m)
	pinguin.frei_machen()
	var arm := pinguin.bewegung()
	pinguin.dreh(arm, "arm_l", 0.0, 0.75, 0.09)
	pinguin.dreh(arm, "arm_l", 0.75, 0.0, 0.2)
	arm.tween_callback(func() -> void: pinguin.beschaeftigt = false)
	_flug(m, HAND, oeffnung(), 250.0, 0.5, _fallen.bind(m))


func _flug(m: Muenze, von: Vector2, nach: Vector2, hoch: float, dauer: float, danach: Callable) -> void:
	var tw := create_tween()
	tw.tween_method(func(u: float) -> void:
		m.position = von.lerp(nach, u) + Vector2(0, -sin(u * PI) * hoch)
		m.rotation = u * TAU * signf(nach.x - von.x), 0.0, 1.0, dauer)
	tw.tween_callback(danach)


func _fallen(m: Muenze) -> void:
	var tw := create_tween()
	tw.tween_property(m, "position:y", oeffnung().y + 130.0, 0.13)
	tw.tween_callback(func() -> void:
		Klang.spiele("klack", -2.0, randf_range(1.05, 1.35))
		m.queue_free())


## n Muenzen erscheinen ueber der Truhe.
func _zeigen(n: int) -> void:
	_leeren()
	for i in n:
		var m := Muenze.neu(platz(i))
		var s := m.scale
		m.scale = Vector2.ZERO
		_ebene.add_child(m)
		muenzen.append(m)
		create_tween().tween_property(m, "scale", s, 0.25).set_delay(i * 0.05).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## Alle sichtbaren Muenzen fallen in die Truhe.
func _hinein() -> void:
	for i in muenzen.size():
		var m := muenzen[i]
		m.ringfarbe = Color.TRANSPARENT
		if m.modulate.a < 0.9:
			m.queue_free()
			continue
		get_tree().create_timer(i * 0.05).timeout.connect(func() -> void:
			if is_instance_valid(m):
				_flug(m, m.position, oeffnung() + Vector2(randf_range(-60, 60), 0), 30.0, 0.32, _fallen.bind(m)))
	muenzen.clear()


## Eine Muenze springt aus der Truhe zum Haufen des Pinguins.
func _heraus() -> void:
	var m := Muenze.neu(oeffnung() + Vector2(0, 110), 92.0)
	_ebene.add_child(m)
	Klang.spiele("klack", -3.0, randf_range(0.9, 1.1))
	_flug(m, m.position, HAUFEN, 420.0, 0.62, func() -> void:
		Klang.spiele("klack", -8.0, 0.8)
		m.queue_free())


## Zur Loesung kommen alle Muenzen aus der Truhe: die erste Gruppe blau, die zweite rot. Bei Minus sind die weggenommenen blass.
func _aufsteigen() -> void:
	_leeren()
	var alle := a + b if art == "+" else a
	for i in alle:
		var m := Muenze.neu(oeffnung() + Vector2(0, 100))
		_ebene.add_child(m)
		muenzen.append(m)
		var weg: bool = art == "-" and i >= ergebnis
		var ziel := platz(i)
		var tw := create_tween()
		tw.tween_property(m, "position", ziel, 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_callback(func() -> void:
			m.ringfarbe = ROT if (art == "+" and i >= a) or weg else BLAU
			if weg:
				create_tween().tween_property(m, "modulate:a", 0.36, 0.2))
		Klang.spiele("klack", -8.0, 1.0 + i * 0.05)
		await get_tree().create_timer(0.09).timeout
	await get_tree().create_timer(0.5).timeout


func _huepfen(m: Muenze) -> void:
	var y := m.position.y
	var tw := create_tween()
	tw.tween_property(m, "position:y", y - 34.0, 0.11).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tw.tween_property(m, "position:y", y, 0.17).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)


func _leeren() -> void:
	for m in muenzen:
		m.queue_free()
	muenzen.clear()


func _runde_fertig() -> void:
	Stand.runde("runden", "rechnen")
	phase = "geloest"
	Klang.spiele("regenbogen")
	truhe.zeige("truhe_offen")
	_rand.visible = false
	truhe.federn(0.08)
	Teilchen.einmal(self, TRUHE - Vector2(0, 260), "muenzen")
	for i in 5:
		Teilchen.einmal(self, Vector2(400 + i * 280, 400 + (i % 2) * 120), "sterne")
	for i in muscheln.size():
		get_tree().create_timer(i * 0.1).timeout.connect(muscheln[i].federn.bind(0.3))
	pinguin.staunen()
	drache.staunen()
	await Sprecher.sage(["n_ende", 1.0])
	if phase == "ende":
		return
	if Stand.teil_verdienen():
		Stand.weiter = "res://szenen/truhe.tscn"
		phase = "ende"
		get_tree().change_scene_to_file("res://szenen/werft.tscn")
		return
	_neue_runde(false)


func _process(delta: float) -> void:
	drache.mund(Sprecher.mund() if Sprecher.spricht() else 0.0)
	if phase != "waehlen" or Sprecher.spricht():
		return
	_warten += delta
	if _warten > 8.0 and _erinnert < 2:
		_erinnert += 1
		_wiederholen()


# --- Bedienung --------------------------------------------------------------

## Zeigt dieselbe Aufgabe noch einmal, ohne dass es als Fehler zaehlt.
func _wiederholen() -> void:
	lautsprecher.federn(0.08)
	if phase != "waehlen":
		return
	phase = "zeigen"
	var nr := aufgabe
	if await _vormachen(false) and nr == aufgabe and phase == "zeigen":
		_frage(false)


func _zurueck() -> void:
	Sprecher.still()
	phase = "ende"
	Klang.spiele("plopp", -4.0)
	await zurueck.federn().finished
	get_tree().change_scene_to_file("res://szenen/hoehle.tscn")


func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventScreenTouch and e.pressed:
		tippen(get_canvas_transform().affine_inverse() * e.position)
	elif e is InputEventKey and e.pressed and e.keycode == KEY_ESCAPE:
		_zurueck()


func tippen(p: Vector2) -> void:
	Tippring.zeigen(self, p)
	for d in [zurueck, lautsprecher]:
		if d.getroffen(p):
			d.antippen()
			return
	if phase == "waehlen":
		for k in wahl:
			if Rect2(k.position - Vector2(KANTE * 0.62, KANTE * 1.15), Vector2(KANTE * 1.24, KANTE * 1.3)).has_point(p):
				_waehlen(k)
				return
	if truhe.getroffen(p) or drache.getroffen(p):
		if phase == "waehlen":
			_wiederholen()
		elif drache.getroffen(p):
			drache.staunen()
	elif pinguin.getroffen(p) and phase == "waehlen":
		pinguin.antippen()
