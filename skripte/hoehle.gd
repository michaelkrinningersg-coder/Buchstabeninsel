extends Node2D
## Eingang der Schatzhoehle: Das Kind tippt an, was es spielen moechte. Tablett = Truhe fuellen, Truhe = Wie viele sind drin?

var drache: Drache
var zurueck: Ding
var tablett: Ding
var truhe: Ding
var _spring: Array[Muenze] = []
var _t := 0.0
var _fertig := false


func _ready() -> void:
	var h := Sprite2D.new()
	h.centered = false
	h.texture = load("res://bilder/hoehle.png")
	h.position.y = -2
	add_child(h)
	Klang.dauerschleife("meer", -27.0)
	tablett = Ding.neu("tablett", Vector2(730, 900), 262.0)
	tablett.aktion = _los.bind("schatz", tablett)
	add_child(tablett)
	for i in 7:
		var m := Muenze.neu((load("res://skripte/schatz.gd").mulde(i) - load("res://skripte/schatz.gd").TABLETT) * 0.7035, 70.0)
		m.scale.y *= 0.88
		tablett.add_child(m)
	truhe = Ding.neu("truhe_leer", Vector2(1330, 880), 400.0)
	truhe.aktion = _los.bind("truhe", truhe)
	add_child(truhe)
	var ebene := Node2D.new()
	truhe.add_child(ebene)
	var rand := Sprite2D.new()
	rand.texture = load("res://bilder/truhe_rand.png")
	rand.centered = false
	rand.scale = Vector2.ONE * 400.0 / rand.texture.get_height()
	rand.position = -Vector2(rand.texture.get_width() * 0.5, rand.texture.get_height()) * rand.scale
	truhe.add_child(rand)
	for i in 3:
		var m := Muenze.neu(Vector2(-60 + i * 74, -150), 78.0)
		ebene.add_child(m)
		_spring.append(m)
	drache = Drache.new()
	drache.position = Vector2(236, 1016)
	drache.scale = Vector2.ONE * 0.74
	add_child(drache)
	zurueck = Ding.neu("knopf_zurueck", Vector2(112, 182), 150.0, false)
	zurueck.aktion = _zurueck
	add_child(zurueck)
	_frage.call_deferred()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--probe-hoehle="):
			var probe: Node = load("res://werkzeuge/probe_hoehle.gd").new()
			probe.set("ordner", a.trim_prefix("--probe-hoehle="))
			add_child(probe)


func _frage() -> void:
	await get_tree().create_timer(0.35).timeout
	if not _fertig:
		Sprecher.sage(["h_waehle"])


func _process(delta: float) -> void:
	_t += delta
	drache.mund(Sprecher.mund() if Sprecher.spricht() else 0.0)
	# drei Muenzen huepfen nacheinander aus der Truhe und fallen wieder hinein
	for i in _spring.size():
		var u := fposmod(_t * 0.55 - i * 0.16, 1.0)
		var hub := sin(clampf(u / 0.55, 0.0, 1.0) * PI)
		_spring[i].position.y = -120.0 - hub * 215.0
		_spring[i].rotation = hub * 0.5 * (i - 1)


func _los(spiel: String, d: Ding) -> void:
	_fertig = true
	Sprecher.still()
	Klang.spiele("muenzen", -6.0)
	Teilchen.einmal(self, d.position - Vector2(0, 160), "sterne")
	await d.federn().finished
	get_tree().change_scene_to_file("res://szenen/%s.tscn" % spiel)


func _zurueck() -> void:
	_fertig = true
	Sprecher.still()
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
	if _fertig:
		return
	for d in [zurueck, tablett, truhe]:
		if d.getroffen(p):
			d.antippen()
			return
	if drache.getroffen(p):
		Sprecher.sage(["h_waehle"])
