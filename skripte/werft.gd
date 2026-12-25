extends Node2D
## Schiffswerft: Jede geschaffte Runde bringt ein Bauteil. Das Kind zieht es an den leuchtenden Platz.
## Sind alle zwoelf Teile angebaut, laeuft das Schiff aus.

const MASSSTAB := 0.745
const SCHIFF_ORT := Vector2(900, 862)
const TEIL_ORT := Vector2(1560, 470)
const REGAL := Vector2(930, 1072)
const REGAL_BREITE := 1290.0

var drache: Drache
var roboter: Roboter
var pinguin: Pinguin
var schiff: Schiff
var umriss: Umriss
var teil: Sprite2D
var hammer: Sprite2D
var zurueck: Ding
var weiter: Ding
var regal: Ding
var faecher: Array[Sprite2D] = []
var karten: Array[Kaertchen] = []
var phase := "start"                  # start, ziehen, bauen, frei, ende
var nr := 0                           # Teil, das gerade dran ist
var _finger := false
var _gezogen := 0.0
var _griff := Vector2.ZERO
var _warten := 0.0
var _t := 0.0
var _schein: Sprite2D


func _ready() -> void:
	_buehne()
	Klang.dauerschleife("meer", -18.0)
	_anfang.call_deferred()
	for a in OS.get_cmdline_user_args():
		if a == "--film-werft":
			add_child(load("res://werkzeuge/film_werft.gd").new())
		if a.begins_with("--probe-werft="):
			var probe: Node = load("res://werkzeuge/probe_werft.gd").new()
			probe.set("ordner", a.trim_prefix("--probe-werft="))
			add_child(probe)


func _buehne() -> void:
	var h := Sprite2D.new()
	h.centered = false
	h.texture = load("res://bilder/strand.png")
	h.scale = Vector2.ONE * 2000.0 / h.texture.get_width()
	h.position = Vector2(-40, -25)
	add_child(h)
	schiff = Schiff.neu(SCHIFF_ORT, MASSSTAB)
	add_child(schiff)
	umriss = Umriss.new()
	umriss.modulate.a = 0.0
	add_child(umriss)
	drache = Drache.new()
	drache.position = Vector2(186, 930)
	drache.scale = Vector2.ONE * 0.74
	add_child(drache)
	roboter = Roboter.new()
	roboter.position = Vector2(1712, 935)
	roboter.scale = Vector2.ONE * 0.9
	add_child(roboter)
	pinguin = Pinguin.new()
	pinguin.position = Vector2(1462, 862)
	pinguin.scale = Vector2.ONE * 0.62
	add_child(pinguin)
	regal = Ding.neu("brett", REGAL, REGAL_BREITE * 226.0 / 1400.0, false)
	add_child(regal)
	var fach := (REGAL_BREITE - 130.0) / Schiff.TEILE.size()
	for i in Schiff.TEILE.size():
		var k := Kaertchen.new()
		k.groesse = Vector2(fach - 8.0, 128.0)
		k.position = REGAL + Vector2(-(REGAL_BREITE - 130.0) * 0.5 + fach * (i + 0.5), -106.0)
		add_child(k)
		karten.append(k)
		var s := Sprite2D.new()
		s.texture = load("res://bilder/teil_%s.png" % Schiff.TEILE[i])
		var g := s.texture.get_size()
		s.scale = Vector2.ONE * minf((fach - 20.0) / g.x, 112.0 / g.y)
		s.position = REGAL + Vector2(-(REGAL_BREITE - 130.0) * 0.5 + fach * (i + 0.5), -106.0)
		add_child(s)
		faecher.append(s)
	_regal_zeigen(Stand.schiff().gebaut)
	_schein = Sprite2D.new()
	_schein.texture = load("res://bilder/schein.png")
	_schein.modulate = Color(1.0, 0.88, 0.4, 0.0)
	_schein.scale = Vector2.ONE * 1.1
	_schein.position = TEIL_ORT
	add_child(_schein)
	teil = Sprite2D.new()
	teil.visible = false
	add_child(teil)
	hammer = Sprite2D.new()
	hammer.texture = load("res://bilder/hammer.png")
	hammer.offset = Vector2(0, -hammer.texture.get_height() * 0.42)
	hammer.scale = Vector2.ONE * 0.42
	hammer.visible = false
	add_child(hammer)
	zurueck = Ding.neu("knopf_zurueck", Vector2(112, 182), 150.0, false)
	zurueck.aktion = _verlassen.bind("res://szenen/strand.tscn")
	add_child(zurueck)
	weiter = Ding.neu("knopf_start", Vector2(1770, 212), 190.0, false)
	weiter.visible = false
	weiter.aktion = func() -> void: _verlassen(Stand.weiter)
	add_child(weiter)


func _regal_zeigen(n: int) -> void:
	for i in faecher.size():
		faecher[i].modulate = Color.WHITE if i < n else Color(0.12, 0.06, 0.03, 0.34)
		karten[i].hell = 1.0 if i < n else 0.0


func _anfang() -> void:
	var s: Dictionary = Stand.schiff()
	await get_tree().create_timer(0.5).timeout
	if phase == "ende":
		return
	if s.teile > s.gebaut:
		_neues_teil()
	else:
		_frei()
		Sprecher.sage(["b_schiff"])


# --- Ein Teil anbauen -------------------------------------------------------

func _neues_teil() -> void:
	nr = Stand.schiff().gebaut
	phase = "start"
	teil.texture = load("res://bilder/teil_%s.png" % Schiff.TEILE[nr])
	teil.position = TEIL_ORT
	teil.rotation = 0.0
	teil.scale = Vector2.ZERO
	teil.modulate.a = 1.0
	teil.visible = true
	Klang.spiele("glitzer", -4.0)
	Teilchen.einmal(self, TEIL_ORT, "sterne")
	var tw := create_tween()
	tw.tween_property(teil, "scale", Vector2.ONE * _gross(), 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(_schein, "modulate:a", 0.9, 0.4)
	roboter.staunen()
	drache.staunen()
	var i := nr
	if not await Sprecher.sage(["b_neu", 0.15, "teil_" + Schiff.TEILE[nr], 0.2]) or i != nr:
		return
	if phase == "start":
		_platz_zeigen()
		phase = "ziehen"
		Sprecher.sage(["b_zieh"])


## Groesse, in der das Teil angeboten wird: gut greifbar, hoechstens 330 Punkte.
func _gross() -> float:
	var g := teil.texture.get_size()
	return minf(330.0 / maxf(g.x, g.y), 1.25)


## Massstab, in dem das Teil genau an seinen Platz passt.
func _passend() -> float:
	return schiff.daten.teile[nr].groesse[0] * MASSSTAB / teil.texture.get_width()


func _platz_zeigen() -> void:
	umriss.linien.clear()
	for u in schiff.daten.teile[nr].umriss:
		var l := PackedVector2Array()
		for p in u:
			l.append(schiff.ort_von(Vector2(p[0], p[1])))
		umriss.linien.append(l)
	create_tween().tween_property(umriss, "modulate:a", 1.0, 0.4)


func _anbauen() -> void:
	phase = "bauen"
	_finger = false
	Sprecher.still()
	var ziel := schiff.teil_ort(nr)
	var tw := create_tween()
	tw.tween_property(teil, "position", ziel, 0.32).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(teil, "scale", Vector2.ONE * _passend(), 0.32).set_trans(Tween.TRANS_SINE)
	tw.parallel().tween_property(teil, "rotation", 0.0, 0.2)
	tw.parallel().tween_property(_schein, "modulate:a", 0.0, 0.3)
	tw.parallel().tween_property(umriss, "modulate:a", 0.0, 0.3)
	await tw.finished
	await _haemmern(ziel)
	schiff.anbauen(nr)
	create_tween().tween_property(teil, "modulate:a", 0.0, 0.25)
	Klang.spiele("glitzer", -3.0)
	Teilchen.einmal(self, ziel, "sterne")
	schiff.wippen()
	var f := faecher[nr]
	f.modulate = Color.WHITE
	create_tween().tween_property(karten[nr], "hell", 1.0, 0.3)
	var s := f.scale
	var fw := create_tween()
	fw.tween_property(f, "scale", s * 1.35, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	fw.tween_property(f, "scale", s, 0.3).set_trans(Tween.TRANS_SINE)
	Stand.teil_angebaut()
	for g in [drache, roboter, pinguin]:
		g.staunen()
	await Sprecher.sage(["b_super", 0.4])
	teil.visible = false
	if phase == "ende":
		return
	var stand: Dictionary = Stand.schiff()
	if stand.gebaut >= Schiff.TEILE.size():
		await Sprecher.sage(["b_fertig", 0.3])
		if phase != "ende":
			_verlassen("res://szenen/auslaufen.tscn")
	elif stand.teile > stand.gebaut:
		_neues_teil()
	else:
		_frei()


func _haemmern(ziel: Vector2) -> void:
	hammer.visible = true
	hammer.position = ziel + Vector2(120, 90)
	hammer.rotation = 0.5
	hammer.modulate.a = 1.0
	for i in 3:
		var tw := create_tween()
		tw.tween_property(hammer, "rotation", 0.75, 0.13).set_trans(Tween.TRANS_SINE)
		tw.tween_property(hammer, "rotation", -0.55, 0.09).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		await tw.finished
		Klang.spiele("holz", -3.0, 0.9 + i * 0.12)
		Teilchen.einmal(self, ziel, "sterne" if i == 2 else "sand")
		schiff.bild.rotation = 0.006
		create_tween().tween_property(schiff.bild, "rotation", 0.0, 0.12)
	create_tween().tween_property(hammer, "modulate:a", 0.0, 0.2)


func _frei() -> void:
	phase = "frei"
	if Stand.weiter != "":
		weiter.visible = true
		weiter.federn(0.2)


func _process(delta: float) -> void:
	_t += delta
	drache.mund(Sprecher.mund() if Sprecher.spricht() else 0.0)
	if teil.visible and phase in ["start", "ziehen"] and not _finger:
		teil.rotation = sin(_t * 1.8) * 0.05
		teil.position = teil.position.lerp(TEIL_ORT + Vector2(0, sin(_t * 2.4) * 9.0), minf(delta * 7.0, 1.0))
	if phase == "ziehen" and not _finger and not Sprecher.spricht():
		_warten += delta
		if _warten > 7.0:
			_warten = -6.0
			teil.scale = Vector2.ONE * _gross()
			var tw := create_tween()
			tw.tween_property(teil, "scale", Vector2.ONE * _gross() * 1.15, 0.2)
			tw.tween_property(teil, "scale", Vector2.ONE * _gross(), 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			Sprecher.sage(["b_zieh"])
	elif phase == "frei" and weiter.visible:
		_warten += delta
		if _warten > 4.0:
			_warten = 0.0
			weiter.federn(0.1)


# --- Bedienung --------------------------------------------------------------

func _verlassen(szene: String) -> void:
	Sprecher.still()
	phase = "ende"
	Klang.spiele("plopp", -4.0)
	Stand.weiter = ""
	await get_tree().create_timer(0.25).timeout
	get_tree().change_scene_to_file(szene)


func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventScreenTouch:
		if e.pressed:
			tippen(get_canvas_transform().affine_inverse() * e.position)
		else:
			loslassen()
	elif e is InputEventScreenDrag:
		ziehen(get_canvas_transform().affine_inverse() * e.position)
	elif e is InputEventKey and e.pressed and e.keycode == KEY_ESCAPE:
		_verlassen("res://szenen/strand.tscn")


func tippen(p: Vector2) -> void:
	Tippring.zeigen(self, p)
	roboter.schau_hin(p)
	if zurueck.getroffen(p):
		zurueck.antippen()
		return
	if weiter.visible and weiter.getroffen(p):
		weiter.antippen()
		return
	if phase in ["start", "ziehen"] and teil.visible and p.distance_to(teil.position) < 200.0:
		if phase == "start":
			# nicht warten muessen, bis alles gesagt ist
			phase = "ziehen"
			_platz_zeigen()
		_finger = true
		_gezogen = 0.0
		_griff = teil.position - p
		return
	for i in faecher.size():
		if absf(p.x - faecher[i].position.x) < 48.0 and absf(p.y - faecher[i].position.y) < 70.0:
			if i < Stand.schiff().gebaut:
				_teil_nennen(i)
			return
	if phase == "frei":
		var naechstes := -1
		var weite := 95.0
		for i in Stand.schiff().gebaut:
			var d := schiff.teil_ort(i).distance_to(p)
			if d < weite:
				weite = d
				naechstes = i
		if naechstes >= 0:
			_teil_nennen(naechstes)
			return
		if schiff.getroffen(p):
			Klang.spiele("knarz")
			schiff.wippen()
			return
	for f in [pinguin, roboter, drache]:
		if f.getroffen(p):
			f.antippen()
			return


func _teil_nennen(i: int) -> void:
	Teilchen.einmal(self, schiff.teil_ort(i), "sterne")
	Klang.spiele("glocke" if Schiff.TEILE[i] == "glocke" else "klack", -4.0)
	Sprecher.sage(["teil_" + Schiff.TEILE[i]])


func ziehen(p: Vector2) -> void:
	if not _finger:
		return
	var neu := p + _griff
	_gezogen += neu.distance_to(teil.position)
	teil.position = neu
	var ziel := schiff.teil_ort(nr)
	# je naeher am Platz, desto mehr nimmt das Teil seine wahre Groesse an
	var u := clampf(1.0 - neu.distance_to(ziel) / 420.0, 0.0, 1.0)
	teil.scale = Vector2.ONE * lerpf(_gross(), _passend(), u)
	if neu.distance_to(ziel) < 62.0:
		_anbauen()


func loslassen() -> void:
	if not _finger:
		return
	_finger = false
	if phase != "ziehen":
		return
	# nur angetippt oder nah genug: das Teil findet selbst hin
	if _gezogen < 25.0 or teil.position.distance_to(schiff.teil_ort(nr)) < 190.0:
		_anbauen()
	else:
		create_tween().tween_property(teil, "scale", Vector2.ONE * _gross(), 0.25)
