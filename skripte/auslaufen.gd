extends Node2D
## Das fertige Schiff laeuft aus, alle drei Freunde stehen an Deck. Danach geht es zurueck zum Strand.

const MASSSTAB := 0.68
const WASSER := 676.0

var schiff: Schiff
var _t := 0.0
var _figuren: Array = []
var _traeger: Node2D
var _wellen: Array[Node2D] = []
var drache: Drache


func _ready() -> void:
	var h := Sprite2D.new()
	h.centered = false
	h.texture = load("res://bilder/bucht.png")
	h.scale = Vector2.ONE * 1920.0 / h.texture.get_width()
	h.position.y = -2
	add_child(h)
	_wellen.append(_welle(WASSER - 38.0, 0.0, Color(0.36, 0.70, 0.74)))
	_traeger = Node2D.new()
	_traeger.position = Vector2(-620, WASSER)
	add_child(_traeger)
	# Ursprung des Schiffs so legen, dass die Wasserlinie bei 0 liegt
	schiff = Schiff.neu(Vector2(0, 178.0 * MASSSTAB), MASSSTAB)
	schiff.schatten.visible = false
	schiff.setze(Schiff.TEILE.size())
	schiff.bild.material.set_shader_parameter("linie", WASSER + 12.0)
	_traeger.add_child(schiff)
	drache = Drache.new()
	var roboter := Roboter.new()
	var pinguin := Pinguin.new()
	var plan := [[drache, Vector2(200, 700), 0.36], [roboter, Vector2(520, 800), 0.42], [pinguin, Vector2(930, 700), 0.46]]
	for p in plan:
		var f: Figur = p[0]
		f.scale = Vector2.ONE * p[2]
		_traeger.add_child(f)
		f.schatten.visible = false
		f.position = schiff.position + (p[1] + schiff.bild.offset) * MASSSTAB
		_figuren.append(f)
	var rumpf := Sprite2D.new()
	rumpf.centered = false
	rumpf.texture = load("res://bilder/schiff_rumpf.png")
	rumpf.offset = schiff.bild.offset
	rumpf.scale = schiff.bild.scale
	rumpf.position = schiff.position
	var m := ShaderMaterial.new()
	m.shader = load("res://shader/wasserlinie.gdshader")
	m.set_shader_parameter("linie", WASSER + 12.0)
	rumpf.material = m
	_traeger.add_child(rumpf)
	_wellen.append(_welle(WASSER - 6.0, 1.7, Color(0.42, 0.76, 0.78)))
	_wellen.append(_welle(WASSER + 26.0, 3.1, Color(0.55, 0.82, 0.82)))
	Klang.dauerschleife("meer", -10.0)
	_fahren.call_deferred()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--probe-auslaufen="):
			_probe(a.trim_prefix("--probe-auslaufen="))


## Selbsttest: jede Sekunde ein Bild.
func _probe(ordner: String) -> void:
	for i in 10:
		await get_tree().create_timer(1.0).timeout
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg("%s/a%02d.jpg" % [ordner, i], 0.88)
	print("PROBE FERTIG")
	get_tree().quit()


func _welle(y: float, versatz: float, farbe: Color) -> Node2D:
	var w := Wellenband.new()
	w.position.y = y
	w.versatz = versatz
	w.farbe = farbe
	add_child(w)
	return w


func _fahren() -> void:
	Klang.spiele("regenbogen")
	var tw := create_tween()
	tw.tween_property(_traeger, "position:x", 960.0, 5.2).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	await tw.finished
	for f in _figuren:
		f.staunen()
	for i in 6:
		Teilchen.einmal(self, Vector2(360 + i * 240, 170 + (i % 2) * 120), "sterne")
	Klang.spiele("glitzer")
	await Sprecher.sage(["b_fertig", 1.2])
	for f in _figuren:
		f.staunen()
	await get_tree().create_timer(1.0).timeout
	tw = create_tween()
	tw.tween_property(_traeger, "position:x", 2700.0, 4.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	await tw.finished
	get_tree().change_scene_to_file("res://szenen/strand.tscn")


func _process(delta: float) -> void:
	_t += delta
	_traeger.position.y = WASSER + sin(_t * 1.5) * 7.0
	_traeger.rotation = sin(_t * 1.1 + 0.6) * 0.022
	drache.mund(Sprecher.mund() if Sprecher.spricht() else 0.0)


func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventScreenTouch and e.pressed:
		var p: Vector2 = get_canvas_transform().affine_inverse() * e.position
		Tippring.zeigen(self, p)
		Teilchen.einmal(self, p, "sterne")
		Klang.spiele("glocke" if p.y < WASSER else "platsch", -8.0)
	elif e is InputEventKey and e.pressed and e.keycode == KEY_ESCAPE:
		get_tree().change_scene_to_file("res://szenen/strand.tscn")
