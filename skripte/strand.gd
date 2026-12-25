extends Node2D
## Testszene der Pirateninsel: alles lebt, vieles laesst sich antippen.

const HINTERGRUND_GROESSE := 2000.0      # Breite des Strandbilds in Spielpunkten
const HINTERGRUND_ORT := Vector2(-40, -25)

var drache: Drache
var roboter: Roboter
var pinguin: Pinguin
var schiff: Schiff
var papagei: Ding
var fass: Ding
var affe: Ding
var truhe: Ding
var krebs: Ding
var muschel: Ding
var palmen: Array[Sprite2D] = []
var regenbogen: Node2D
var delfin: Sprite2D
var _neues := not Stand.neue_bilder().is_empty()
var _eltern: Haltering                    # Mikrofon oben rechts, nur fuer Eltern
var _stock: Ding
var _post: Ding
var _album: Ding
var _vorn: Array = []                    # antippbare Dinge, vorderstes zuerst
var _noten: Ding                         # fuehrt zum ABC-Lied
var _rohr: Ding                          # fuehrt zum Fernrohr-Spiel
var _rutsche: Ding                       # fuehrt zur Silbenrutsche
var _trommel: Ding                       # fuehrt zur Fasstrommel
var _belegt := {}                        # laufende Naturereignisse (Meer, Palme, Wasserfall)
var _ruhe := 0.0


## Rechnet Koordinaten des gemalten Bilds (1200 breit) in Spielpunkte um.
static func ort(x: float, y: float) -> Vector2:
	return Vector2(x, y) * (HINTERGRUND_GROESSE / 1200.0) + HINTERGRUND_ORT


func _ready() -> void:
	_landschaft()
	_dinge()
	_figuren()
	_noten = Ding.neu("knopf_noten", Vector2(132, 208), 160.0, false)
	_noten.aktion = _zum_lied
	add_child(_noten)
	_eltern = Haltering.neu("knopf_mikrofon", Vector2(1850, 76), 104.0)
	_eltern.ausgeloest.connect(func() -> void: get_tree().change_scene_to_file("res://szenen/aufnahme.tscn"))
	add_child(_eltern)
	_vorn = [_eltern, _noten, _album, _stock, krebs, muschel, pinguin, drache, _trommel, roboter, _rutsche, _rohr, truhe, fass, _post, papagei, schiff]
	Klang.dauerschleife("meer", -9.0)
	for a in OS.get_cmdline_user_args():
		if a == "--film":
			add_child(load("res://werkzeuge/film.gd").new())
		if a.begins_with("--fernrohr"):
			get_tree().change_scene_to_file.call_deferred("res://szenen/fernrohr.tscn")
			return
		for z in ["werft", "auslaufen", "album", "lesen", "schreiben", "aufnahme"]:
			if a == "--" + z:
				get_tree().change_scene_to_file.call_deferred("res://szenen/%s.tscn" % z)
				return
		if a.begins_with("--schatz"):
			get_tree().change_scene_to_file.call_deferred("res://szenen/schatz.tscn")
		if a.begins_with("--trommel"):
			get_tree().change_scene_to_file.call_deferred("res://szenen/trommel.tscn")
			return
		if a.begins_with("--rutsche"):
			get_tree().change_scene_to_file.call_deferred("res://szenen/rutsche.tscn")
			return
		if a.begins_with("--abc"):
			get_tree().change_scene_to_file.call_deferred("res://szenen/abc.tscn")
			return
		if a.begins_with("--probe-kette=") and not get_tree().root.has_node("Kette"):
			var kette: Node = load("res://werkzeuge/probe_kette.gd").new()
			kette.name = "Kette"
			kette.set("ordner", a.trim_prefix("--probe-kette="))
			get_tree().root.add_child.call_deferred(kette)
			return
		if a.begins_with("--probe="):
			var probe: Node = load("res://werkzeuge/probe.gd").new()
			probe.set("ordner", a.trim_prefix("--probe="))
			add_child(probe)


func _landschaft() -> void:
	var strand := Sprite2D.new()
	strand.centered = false
	strand.texture = load("res://bilder/strand.png")
	strand.scale = Vector2.ONE * HINTERGRUND_GROESSE / strand.texture.get_width()
	strand.position = HINTERGRUND_ORT
	var m := ShaderMaterial.new()
	m.shader = load("res://shader/strand.gdshader")
	m.set_shader_parameter("maske", load("res://bilder/strand_maske.png"))
	m.set_shader_parameter("ufer", load("res://bilder/strand_ufer.png"))
	strand.material = m
	add_child(strand)
	add_child(load("res://skripte/voegel.gd").new())
	regenbogen = load("res://skripte/regenbogen.gd").new()
	regenbogen.position = ort(700, 296)
	add_child(regenbogen)
	var dunst := Teilchen.dunst(48.0)
	dunst.position = ort(690, 304)
	add_child(dunst)
	delfin = Sprite2D.new()
	delfin.texture = load("res://bilder/delfin.png")
	delfin.scale = Vector2.ONE * 150.0 / delfin.texture.get_width()
	var w := ShaderMaterial.new()
	w.shader = load("res://shader/wasserlinie.gdshader")
	delfin.material = w
	delfin.visible = false
	add_child(delfin)


func _dinge() -> void:
	schiff = Schiff.neu(Vector2(505, 612), 0.53)
	schiff.aktion = _zur_werft
	add_child(schiff)
	papagei = Ding.neu("papagei", Vector2(748, 366), 92.0, false)
	papagei.aktion = _papagei_fliegt
	add_child(papagei)
	affe = Ding.neu("affe", Vector2(985, 712), 118.0, false)
	affe.visible = false
	add_child(affe)
	_rohr = Ding.neu("fernrohr", Vector2(772, 742), 232.0)
	_rohr.aktion = _zum_fernrohr
	add_child(_rohr)
	fass = Ding.neu("fass", Vector2(985, 726), 176.0)
	fass.aktion = _affe_guckt
	add_child(fass)
	truhe = Ding.neu("truhe_zu", Vector2(1252, 800), 176.0)
	truhe.aktion = _truhe_auf
	add_child(truhe)
	_post = Ding.neu("flaschenpost", Vector2(1128, 610), 150.0, false)
	var wasser := ShaderMaterial.new()
	wasser.shader = load("res://shader/wasserlinie.gdshader")
	wasser.set_shader_parameter("linie", 597.0)
	_post.bild.material = wasser
	_post.trefferrand = 34.0
	_post.aktion = _zur_post
	add_child(_post)
	_album = Ding.neu("album", Vector2(668, 1062), 176.0)
	_album.aktion = _zum_album
	add_child(_album)
	_stock = Ding.neu("stock", Vector2(1556, 1072), 118.0, false)
	_stock.aktion = _zum_sand
	add_child(_stock)
	_rutsche = Ding.neu("rutsche", Vector2(852, 908), 168.0)
	_rutsche.aktion = _zur_rutsche
	add_child(_rutsche)


func _figuren() -> void:
	drache = Drache.new()
	drache.position = Vector2(470, 950)
	add_child(drache)
	roboter = Roboter.new()
	roboter.position = Vector2(1530, 948)
	add_child(roboter)
	pinguin = Pinguin.new()
	pinguin.position = Vector2(1120, 1000)
	add_child(pinguin)
	muschel = Ding.neu("muschel_zu", Vector2(176, 1010), 104.0)
	muschel.aktion = _muschel_auf
	add_child(muschel)
	_trommel = Ding.neu("trommel", Vector2(1338, 1000), 118.0)
	_trommel.aktion = _zur_trommel
	add_child(_trommel)
	krebs = Ding.neu("krebs", Vector2(1716, 1040), 96.0)
	krebs.aktion = _krebs_laeuft
	add_child(krebs)
	for i in 2:
		var p := Sprite2D.new()
		p.texture = load("res://bilder/%s.png" % ["palme_links", "palme_rechts"][i])
		p.centered = false
		p.offset = Vector2(-p.texture.get_width() * 0.5, -p.texture.get_height())
		p.scale = Vector2.ONE * 930.0 / p.texture.get_height()
		p.position = [Vector2(-20, 900), Vector2(1925, 880)][i]
		var m := ShaderMaterial.new()
		m.shader = load("res://shader/palme.gdshader")
		p.material = m
		add_child(p)
		palmen.append(p)


func _process(delta: float) -> void:
	_ruhe += delta
	_post.bild.rotation = 0.22 + sin(Time.get_ticks_msec() * 0.0017) * 0.09      # schwappt am Ufer
	if _ruhe > 7.0:
		# niemand tippt: ein zufaelliges Ding macht auf sich aufmerksam
		_ruhe = 0.0
		var d: Ding = [truhe, fass, muschel, krebs, papagei, _rohr, _rutsche, _trommel, _noten, _post, _album, _stock].pick_random()
		if _neues and randf() < 0.6:
			d = _album
		if not d.beschaeftigt:
			d.federn(0.08)
			Teilchen.einmal(self, d.position - Vector2(0, d.hoehe * 0.7), "sterne")


func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventScreenTouch and e.pressed:
		tippen(get_canvas_transform().affine_inverse() * e.position)
	elif e is InputEventScreenTouch:
		_eltern.loslassen()
	elif e is InputEventKey and e.pressed:
		if e.keycode == KEY_ESCAPE:
			get_tree().quit()
		elif e.keycode == KEY_F11:
			var voll := DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if voll else DisplayServer.WINDOW_MODE_FULLSCREEN)


func tippen(p: Vector2) -> void:
	_ruhe = 0.0
	Tippring.zeigen(self, p)
	roboter.schau_hin(p)
	for d in _vorn:
		if d.getroffen(p):
			d.antippen()
			return
	for i in 2:
		if _palme_getroffen(i, p):
			_palme_schuettelt(i)
			return
	if Rect2(ort(640, 205), Vector2(130, 175)).has_point(p):
		_wasserfall()
	elif Geometry2D.is_point_in_polygon(p, PackedVector2Array([ort(560, 325), ort(700, 306), ort(960, 299), ort(1010, 345),
			ort(1080, 352), ort(1070, 436), ort(880, 432), ort(700, 392)])):
		_delfin_springt(p)
	elif p.y > 560.0:
		Klang.spiele("plopp", -10.0, randf_range(0.8, 1.1))
		Teilchen.einmal(self, p, "sand")
	else:
		Klang.spiele("plopp", -14.0, randf_range(1.3, 1.6))
		Teilchen.einmal(self, p, "sterne")


## Die drei Figuren freuen sich kurz nacheinander mit.
func _alle_staunen() -> void:
	for f in [pinguin, roboter, drache]:
		get_tree().create_timer(randf_range(0.15, 0.55)).timeout.connect(f.staunen)


func _palme_getroffen(i: int, p: Vector2) -> bool:
	var q := palmen[i].global_transform.affine_inverse() * p
	var bild := palmen[i].texture.get_image()
	var px := Vector2i(q - palmen[i].offset)
	if not Rect2i(Vector2i.ZERO, bild.get_size()).has_point(px):
		return false
	return bild.get_pixelv(px).a > 0.3


# --- Reaktionen -------------------------------------------------------------

func _zum_fernrohr() -> void:
	Klang.spiele("glitzer")
	await _rohr.federn().finished
	get_tree().change_scene_to_file("res://szenen/fernrohr.tscn")


func _zur_trommel() -> void:
	Klang.spiele("trommel_1")
	await _trommel.federn().finished
	get_tree().change_scene_to_file("res://szenen/trommel.tscn")


func _zur_rutsche() -> void:
	Klang.spiele("glitzer")
	await _rutsche.federn().finished
	get_tree().change_scene_to_file("res://szenen/rutsche.tscn")


func _zur_post() -> void:
	Klang.spiele("glitzer")
	await _post.federn().finished
	get_tree().change_scene_to_file("res://szenen/lesen.tscn")


func _zum_sand() -> void:
	Klang.spiele("glitzer")
	await _stock.federn().finished
	get_tree().change_scene_to_file("res://szenen/schreiben.tscn")


func _zum_album() -> void:
	Klang.spiele("glitzer")
	await _album.federn().finished
	get_tree().change_scene_to_file("res://szenen/album.tscn")


func _zum_lied() -> void:
	Klang.spiele("glitzer")
	await _noten.federn().finished
	get_tree().change_scene_to_file("res://szenen/abc.tscn")


func _zur_werft() -> void:
	Klang.spiele("knarz")
	await schiff.wippen().finished
	get_tree().change_scene_to_file("res://szenen/%s.tscn" % ("auslaufen" if Stand.schiff().gebaut >= 12 else "werft"))


func _papagei_fliegt() -> void:
	Klang.spiele("papagei")
	var start := papagei.position
	var weg := Curve2D.new()
	weg.add_point(start, Vector2.ZERO, Vector2(160, -80))
	weg.add_point(Vector2(1240, 300), Vector2(-120, 60), Vector2(160, -80))
	weg.add_point(Vector2(1330, 215), Vector2(120, 40), Vector2(-160, -50))
	weg.add_point(Vector2(700, 190), Vector2(200, -20), Vector2(-130, 14))
	weg.add_point(Vector2(610, 280), Vector2(-90, -30), Vector2(50, 40))
	weg.add_point(start, Vector2(-120, -10), Vector2.ZERO)
	papagei.hoehe = 118.0
	var laenge := weg.get_baked_length()
	var dauer := 3.6
	var t := 0.0
	var alt := start
	while t < dauer:
		await get_tree().process_frame
		var dt := get_process_delta_time()
		t += dt
		var s := smoothstep(0.0, 1.0, clampf(t / dauer, 0.0, 1.0)) * 0.55 + clampf(t / dauer, 0.0, 1.0) * 0.45
		var ort_neu := weg.sample_baked(s * laenge)
		papagei.zeige("papagei_hoch" if fmod(t, 0.26) < 0.13 else "papagei_runter")
		var dx := ort_neu.x - alt.x
		papagei.scale.x = -1.0 if dx < -0.4 else (1.0 if dx > 0.4 else papagei.scale.x)
		papagei.position = ort_neu
		alt = ort_neu
	papagei.hoehe = 96.0
	papagei.scale.x = 1.0
	papagei.position = start
	papagei.zeige("papagei")
	papagei.federn()


func _affe_guckt() -> void:
	Klang.spiele("holz")
	fass.wackeln(0.07, 2)
	affe.visible = true
	affe.position = Vector2(985, 712)
	var tw := create_tween()
	tw.tween_interval(0.25)
	tw.tween_callback(Klang.spiele.bind("huepf"))
	tw.tween_property(affe, "position:y", 572.0, 0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(affe, "rotation", 0.09, 0.22).set_trans(Tween.TRANS_SINE)
	tw.tween_property(affe, "rotation", -0.09, 0.34).set_trans(Tween.TRANS_SINE)
	tw.tween_property(affe, "rotation", 0.0, 0.22).set_trans(Tween.TRANS_SINE)
	tw.tween_interval(0.7)
	tw.tween_property(affe, "position:y", 712.0, 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(affe.hide)
	await tw.finished


func _truhe_auf() -> void:
	Klang.spiele("holz", 0.0, 1.2)
	truhe.hoehe = 194.0
	truhe.zeige("truhe_offen")
	truhe.federn()
	Klang.spiele("muenzen")
	_alle_staunen()
	Teilchen.einmal(self, truhe.position - Vector2(0, 118), "muenzen")
	Teilchen.einmal(self, truhe.position - Vector2(0, 130), "sterne")
	await get_tree().create_timer(1.1).timeout
	get_tree().change_scene_to_file("res://szenen/schatz.tscn")


func _muschel_auf() -> void:
	Klang.spiele("glitzer")
	muschel.hoehe = 126.0
	muschel.zeige("muschel_offen")
	muschel.federn()
	Teilchen.einmal(self, muschel.position - Vector2(0, 55), "sterne")
	await get_tree().create_timer(2.4).timeout
	Klang.spiele("plopp", -4.0, 0.8)
	muschel.hoehe = 104.0
	muschel.zeige("muschel_zu")
	await muschel.federn(0.07).finished


func _krebs_laeuft() -> void:
	var start := krebs.position.x
	for ziel in [start - 330.0, start]:
		Klang.spiele("klack")
		var tw := create_tween()
		var schritte := 10
		var von := krebs.position.x
		for i in schritte:
			tw.tween_property(krebs, "position:x", lerpf(von, ziel, float(i + 1) / schritte), 0.085)
			tw.parallel().tween_property(krebs.bild, "rotation", 0.07 if i % 2 == 0 else -0.07, 0.085)
		tw.tween_property(krebs.bild, "rotation", 0.0, 0.08)
		tw.tween_interval(0.5)
		await tw.finished


func _palme_schuettelt(i: int) -> void:
	if _belegt.get("palme%d" % i, false):
		return
	_belegt["palme%d" % i] = true
	Klang.spiele("rascheln")
	var m: ShaderMaterial = palmen[i].material
	var biegen := func(w: float) -> void: m.set_shader_parameter("biegung", w)
	var tw := create_tween()
	var alt := 0.0
	for w in [0.05, -0.045, 0.03, -0.02, 0.0]:
		tw.tween_method(biegen, alt, w, 0.24).set_trans(Tween.TRANS_SINE)
		alt = w
	var krone := palmen[i].position + Vector2([72.0, -72.0][i], -640)
	var nuss := Ding.neu("kokosnuss", krone, 62.0, false)
	add_child(nuss)
	nuss.bild.offset = -nuss.bild.texture.get_size() * 0.5
	var richtung := 1.0 if i == 0 else -1.0
	var boden: float = palmen[i].position.y - 10.0
	var tn := create_tween()
	tn.tween_property(nuss, "position:y", boden, 0.62).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tn.tween_callback(Klang.spiele.bind("holz", -2.0, 0.8))
	tn.tween_callback(func() -> void: Teilchen.einmal(self, nuss.position + Vector2(0, 26), "sand"))
	tn.tween_property(nuss, "position:y", boden - 90.0, 0.2).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tn.parallel().tween_property(nuss, "position:x", krone.x + richtung * 70.0, 0.4)
	tn.tween_property(nuss, "position:y", boden + 8.0, 0.2).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tn.tween_property(nuss, "position:x", krone.x + richtung * 190.0, 0.8).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tn.parallel().tween_property(nuss, "rotation", richtung * 4.4, 0.8).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tn.tween_interval(1.2)
	tn.tween_property(nuss, "modulate:a", 0.0, 0.5)
	await tn.finished
	nuss.queue_free()
	_belegt["palme%d" % i] = false


func _wasserfall() -> void:
	if _belegt.get("fall", false):
		return
	_belegt["fall"] = true
	Klang.spiele("regenbogen")
	_alle_staunen()
	await regenbogen.zeigen()
	_belegt["fall"] = false


func _delfin_springt(p: Vector2) -> void:
	if _belegt.get("delfin", false):
		Klang.spiele("platsch", -8.0, 1.3)
		Teilchen.einmal(self, p, "tropfen")
		return
	_belegt["delfin"] = true
	var x := clampf(p.x, ort(690, 0).x, ort(1000, 0).x)
	var y := clampf(p.y, ort(0, 342).y, ort(0, 385).y)
	(delfin.material as ShaderMaterial).set_shader_parameter("linie", y)
	delfin.visible = true
	_alle_staunen()
	Klang.spiele("platsch")
	Teilchen.einmal(self, Vector2(x - 95, y), "tropfen")
	var t := 0.0
	while t < 1.0:
		await get_tree().process_frame
		t = minf(t + get_process_delta_time() / 1.15, 1.0)
		delfin.position = Vector2(x + lerpf(-115, 115, t), y + 62.0 - sin(t * PI) * 165.0)
		delfin.rotation = lerpf(-0.45, 1.25, t)
	delfin.visible = false
	Klang.spiele("platsch", -3.0, 0.9)
	Teilchen.einmal(self, Vector2(x + 95, y), "tropfen")
	await get_tree().create_timer(0.5).timeout
	_belegt["delfin"] = false
