extends Node2D
## Sammelalbum: Jedes geloeste Wort klebt als Bild auf der Doppelseite seines Anlauts. Antippen spricht Laut und Wort.

const SEITEN := ["M", "A", "O", "L", "I", "S", "E", "N", "T", "R", "F", "P", "U", "D", "H", "K", "W", "B", "G", "J", "Z", "SCH", "EI", "AU", "*"]
const STERNSEITE := [["V", "X", "Y"], ["C", "Q"]]          # seltene Buchstaben links und rechts
const REITER := 59.0                                     # Abstand der Kloetze unten
const RUECKEN := 960.0
const LINKS := Rect2(366, 112, 560, 800)
const RECHTS := Rect2(1000, 112, 566, 800)
const BLATT_L := [Vector2(958, 118), Vector2(910, 92), Vector2(820, 74), Vector2(352, 72), Vector2(340, 240), Vector2(306, 560),
	Vector2(286, 930), Vector2(430, 938), Vector2(760, 920), Vector2(880, 938), Vector2(958, 974)]
const BLATT_R := [Vector2(962, 118), Vector2(1000, 90), Vector2(1080, 74), Vector2(1568, 68), Vector2(1586, 240), Vector2(1594, 400),
	Vector2(1626, 932), Vector2(1200, 924), Vector2(1080, 940), Vector2(962, 974)]

var seite := 0
var blaettert := false
var bilder: Array[Sammelbild] = []
var kloetze: Array[Klotz] = []
var silben: Array[Silbe] = []
var reiter: Array[Node2D] = []
var drache: Drache
var pinguin: Pinguin
var zurueck: Ding
var _buch: Node2D
var _l: Node2D
var _r: Node2D
var _ende := false
var _wisch := Vector2.ZERO


func _ready() -> void:
	_buehne()
	Klang.dauerschleife("meer", -18.0)
	_anfang.call_deferred()
	for a in OS.get_cmdline_user_args():
		if a == "--film-album":
			add_child(load("res://werkzeuge/film_album.gd").new())
		if a.begins_with("--probe-album="):
			var probe: Node = load("res://werkzeuge/probe_album.gd").new()
			probe.set("ordner", a.trim_prefix("--probe-album="))
			add_child(probe)


func _buehne() -> void:
	var h := Sprite2D.new()
	h.centered = false
	h.texture = load("res://bilder/buch.png")
	h.position.y = -2
	add_child(h)
	_buch = Node2D.new()
	add_child(_buch)
	for i in SEITEN.size():
		var k: Node2D
		if SEITEN[i] == "*":
			k = Klotz.neu("", 55.0)
			var s := Sprite2D.new()
			s.texture = load("res://bilder/stern.png")
			s.scale = Vector2.ONE * 40.0 / s.texture.get_width()
			s.position.y = -27.5
			s.modulate = Color(0.93, 0.62, 0.10)
			k.add_child(s)
		else:
			k = Klotz.neu(SEITEN[i], 55.0)
		k.position = Vector2(RUECKEN + (i - (SEITEN.size() - 1) * 0.5) * REITER, 1066)
		add_child(k)
		reiter.append(k)
	drache = Drache.new()
	drache.position = Vector2(138, 1052)
	drache.scale = Vector2.ONE * 0.56
	add_child(drache)
	pinguin = Pinguin.new()
	pinguin.position = Vector2(1790, 1050)
	pinguin.scale = Vector2.ONE * 0.72
	add_child(pinguin)
	zurueck = Ding.neu("knopf_zurueck", Vector2(112, 182), 150.0, false)
	zurueck.aktion = _zurueck
	add_child(zurueck)


func _anfang() -> void:
	var neu := Stand.neue_bilder()
	var erste := SEITEN.find(_seite_von(neu[0])) if not neu.is_empty() else 0
	seite = erste
	_l = _seite_bauen(seite, true)
	_r = _seite_bauen(seite, false)
	_buch.add_child(_l)
	_buch.add_child(_r)
	_reiter_zeigen()
	await get_tree().create_timer(0.4).timeout
	if _ende:
		return
	Sprecher.sage(["a_album" if neu.is_empty() else "a_neu"])
	_neue_einkleben()


static func _seite_von(w: String) -> String:
	var z := Wortschatz.anlaut(w)
	return "*" if z in Wortschatz.SELTEN else z


# --- Seiten -----------------------------------------------------------------

func _seite_bauen(nr: int, links: bool) -> Node2D:
	var c := Node2D.new()
	var z: String = SEITEN[nr]
	var w: Array = Wortschatz.ANLAUTE.get(z, [])
	if z == "*":
		var feld := LINKS if links else RECHTS
		var gruppe: Array = STERNSEITE[0 if links else 1]
		for i in gruppe.size():
			var k := Klotz.neu(gruppe[i], 112.0)
			k.position = Vector2(feld.get_center().x + (i - (gruppe.size() - 1) * 0.5) * 150.0, 262)
			c.add_child(k)
			w = w + Wortschatz.ANLAUTE[gruppe[i]]
		_raster(c, w, Rect2(feld.position.x, 288, feld.size.x, 640))
	elif not links:
		_raster(c, w.slice(0, 6), RECHTS)
	else:
		# mehr als sechs Bilder: der Buchstabe wird kleiner und macht auch links Platz
		var voll := w.size() > 6
		var mitte := LINKS.get_center().x
		var k := Klotz.neu(z, 206.0 if voll else 330.0)
		k.position = Vector2(mitte - (130.0 if voll else 0.0), 330.0 if voll else 560.0)
		c.add_child(k)
		if voll:
			_raster(c, w.slice(6), Rect2(LINKS.position.x, 380, LINKS.size.x, 532))
		var s := []
		for x in Stand.daten.silben:
			if x.begins_with(z) and Stand.daten.silben[x].allein + Stand.daten.silben[x].mit_hilfe > 0:
				s.append(x)
		for i in s.size():
			var t := Silbe.neu(s[i], 70.0 if voll else 84.0)
			t.position = Vector2(mitte + 150.0, 230.0 + (i - (s.size() - 1) * 0.5) * 98.0 + 35.0) if voll else \
					Vector2(mitte + (i - (s.size() - 1) * 0.5) * 196.0, 790)
			c.add_child(t)
	return c


func _raster(c: Node2D, w: Array, feld: Rect2) -> void:
	var spalten := 3 if w.size() > 6 else 2
	var zeilen := ceili(float(w.size()) / spalten)
	var zelle := Vector2(feld.size.x / spalten, minf(feld.size.y / zeilen, 270.0 if spalten == 2 else 210.0))
	var oben := feld.position.y + (feld.size.y - zelle.y * zeilen) * 0.5
	for i in w.size():
		var in_reihe := mini(w.size() - (i / spalten) * spalten, spalten)
		var x := feld.get_center().x + ((i % spalten) - (in_reihe - 1) * 0.5) * zelle.x
		var b := Sammelbild.neu(w[i], zelle - Vector2(18, 18), Stand.daten.album.get(w[i], 0) == 2)
		b.position = Vector2(x, oben + (i / spalten + 0.5) * zelle.y)
		c.add_child(b)


func _bestand() -> void:
	bilder.clear()
	silben.clear()
	kloetze.clear()
	for c in [_l, _r]:
		for k in c.get_children():
			if k is Sammelbild:
				bilder.append(k)
			elif k is Silbe:
				silben.append(k)
			elif k is Klotz:
				kloetze.append(k)


func _neue_einkleben() -> void:
	_bestand()
	var nr := seite
	for b in bilder:
		if Stand.daten.album.get(b.wort, 0) == 1:
			await b.einkleben().finished
			if nr != seite or _ende:
				return
			Stand.angesehen(b.wort)
			await get_tree().create_timer(0.15).timeout
			if nr != seite or _ende:
				return
	_reiter_zeigen()


func _reiter_zeigen() -> void:
	var neu := Stand.neue_bilder().map(func(w: String) -> String: return _seite_von(w))
	for i in reiter.size():
		var an := i == seite
		var tw := create_tween()
		tw.tween_property(reiter[i], "scale", Vector2.ONE * (1.3 if an else 1.0), 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		reiter[i].modulate = Color.WHITE if an or SEITEN[i] in neu else Color(0.86, 0.82, 0.78)
		if SEITEN[i] in neu and not an:
			Teilchen.einmal(self, reiter[i].position + Vector2(0, -60), "sterne")


func blaettern(ziel: int) -> void:
	if blaettert or ziel == seite or ziel < 0 or ziel >= SEITEN.size():
		return
	blaettert = true
	Klang.spiele("rascheln", -3.0)
	var vor := ziel > seite
	seite = ziel
	_reiter_zeigen()
	var neu_l := _seite_bauen(ziel, true)
	var neu_r := _seite_bauen(ziel, false)
	# Das alte Blatt klappt zum Buchruecken, dahinter liegt schon die neue Seite; dann klappt die Rueckseite auf.
	var alt := _r if vor else _l
	var bleibt := _l if vor else _r
	var unten := neu_r if vor else neu_l
	var kommt := neu_l if vor else neu_r
	_buch.add_child(unten)
	var hin := _blatt(BLATT_R if vor else BLATT_L, alt)
	var tw := create_tween()
	tw.tween_property(hin, "scale:x", 0.0, 0.26).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(hin, "modulate", Color(0.78, 0.72, 0.64), 0.26)
	await tw.finished
	hin.queue_free()
	var her := _blatt(BLATT_L if vor else BLATT_R, kommt)
	her.scale.x = 0.0
	her.modulate = Color(0.78, 0.72, 0.64)
	tw = create_tween()
	tw.tween_property(her, "scale:x", 1.0, 0.28).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(her, "modulate", Color.WHITE, 0.28)
	await tw.finished
	her.remove_child(kommt)
	kommt.position = Vector2.ZERO
	_buch.add_child(kommt)
	her.queue_free()
	bleibt.queue_free()
	_l = neu_l
	_r = neu_r
	blaettert = false
	if _ende:
		return
	if SEITEN[seite] != "*":
		Sprecher.sage(["laut_" + SEITEN[seite].to_lower()])
	_neue_einkleben()


## Papierblatt mit Inhalt, das sich um den Buchruecken dreht.
func _blatt(form: Array, inhalt: Node2D) -> Node2D:
	var b := Node2D.new()
	b.position.x = RUECKEN
	var p := Polygon2D.new()
	var ecken := PackedVector2Array(form)
	p.polygon = ecken
	var bildpunkte := PackedVector2Array()
	for e in ecken:
		bildpunkte.append(e + Vector2(0, 2))
	p.uv = bildpunkte
	p.texture = load("res://bilder/buch.png")
	p.position.x = -RUECKEN
	b.add_child(p)
	if inhalt.get_parent():
		inhalt.get_parent().remove_child(inhalt)
	inhalt.position.x = -RUECKEN
	b.add_child(inhalt)
	_buch.add_child(b)
	return b


func _process(_delta: float) -> void:
	drache.mund(Sprecher.mund() if Sprecher.spricht() else 0.0)


# --- Bedienung --------------------------------------------------------------

func _zurueck() -> void:
	Sprecher.still()
	_ende = true
	Klang.spiele("plopp", -4.0)
	await get_tree().create_timer(0.25).timeout
	get_tree().change_scene_to_file("res://szenen/strand.tscn")


func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventScreenTouch:
		var p: Vector2 = get_canvas_transform().affine_inverse() * e.position
		if e.pressed:
			_wisch = p
			tippen(p)
		elif absf(p.x - _wisch.x) > 220.0 and absf(p.y - _wisch.y) < 260.0:
			blaettern(seite + (1 if p.x < _wisch.x else -1))
	elif e is InputEventKey and e.pressed and e.keycode == KEY_ESCAPE:
		_zurueck()


func tippen(p: Vector2) -> void:
	Tippring.zeigen(self, p)
	if zurueck.getroffen(p):
		zurueck.antippen()
		return
	for f in [drache, pinguin]:
		if f.getroffen(p):
			f.antippen()
			return
	for i in reiter.size():
		if absf(p.x - reiter[i].position.x) < REITER * 0.5 and p.y > 975.0:
			blaettern(i)
			return
	if blaettert:
		return
	var z: String = SEITEN[seite]
	for k in kloetze:
		if Rect2(k.position - Vector2(k.kante * 0.52, k.kante * 1.02), Vector2.ONE * k.kante * 1.04).has_point(p):
			k.huepfen()
			Sprecher.sage([Wortschatz.laut(k.zeichen)])
			return
	for s in silben:
		if s.getroffen(p):
			s.bogen_ziehen(0.4)
			s.huepfen()
			Sprecher.sage(["silbe_" + s.text.to_lower()])
			return
	for b in bilder:
		if b.getroffen(p):
			if b.da:
				b.huepfen()
				Klang.spiele("plopp", -10.0)
				Sprecher.sage([Wortschatz.laut(Wortschatz.anlaut(b.wort), b.wort), 0.25, "wort_" + b.wort])
			else:
				b.wackeln()
				Sprecher.sage([Wortschatz.laut(Wortschatz.anlaut(b.wort), b.wort)])
			return
	# untere Buchecken blaettern um
	if p.y > 780.0:
		blaettern(seite + (1 if p.x > RUECKEN else -1))
