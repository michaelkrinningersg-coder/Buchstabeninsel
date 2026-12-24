class_name Ding
extends Node2D
## Gemalter Gegenstand mit Schatten. Ursprung ist der Mittelpunkt der Unterkante.

var bild: Sprite2D
var schatten: Sprite2D
var hoehe := 100.0
var beschaeftigt := false
var aktion: Callable          # wird beim Antippen aufgerufen und abgewartet
var trefferrand := 14.0


static func neu(datei: String, ort: Vector2, hoehe_: float, mit_schatten := true) -> Ding:
	var d := Ding.new()
	d.position = ort
	d.hoehe = hoehe_
	if mit_schatten:
		d.schatten = Sprite2D.new()
		d.schatten.texture = load("res://bilder/schatten.png")
		d.add_child(d.schatten)
	d.bild = Sprite2D.new()
	d.bild.centered = false
	d.add_child(d.bild)
	d.zeige(datei)
	if mit_schatten:
		var b := d.breite()
		d.schatten.scale = Vector2(b * 1.12 / 360.0, b * 0.26 / 200.0)
	return d


func zeige(datei: String) -> void:
	bild.texture = load("res://bilder/%s.png" % datei)
	var g := bild.texture.get_size()
	bild.offset = Vector2(-g.x * 0.5, -g.y)
	var s := hoehe / g.y
	bild.scale = Vector2(s, s)


func breite() -> float:
	return bild.texture.get_width() * bild.scale.x


func getroffen(p: Vector2) -> bool:
	var q := bild.global_transform.affine_inverse() * p
	return bild.get_rect().grow(trefferrand / bild.scale.x).has_point(q)


func antippen() -> void:
	if beschaeftigt or not aktion.is_valid():
		return
	beschaeftigt = true
	await aktion.call()
	beschaeftigt = false


func federn(staerke := 0.12) -> Tween:
	var s := bild.scale
	var tw := create_tween()
	tw.tween_property(bild, "scale", Vector2(s.x * (1.0 + staerke), s.y * (1.0 - staerke)), 0.08)
	tw.tween_property(bild, "scale", Vector2(s.x * (1.0 - staerke * 0.5), s.y * (1.0 + staerke * 0.6)), 0.1)
	tw.tween_property(bild, "scale", s, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	return tw


func wackeln(winkel := 0.09, mal := 3) -> Tween:
	var tw := create_tween()
	for i in mal:
		tw.tween_property(bild, "rotation", winkel * (1.0 - i * 0.25), 0.08).set_trans(Tween.TRANS_SINE)
		tw.tween_property(bild, "rotation", -winkel * (1.0 - i * 0.25), 0.11).set_trans(Tween.TRANS_SINE)
	tw.tween_property(bild, "rotation", 0.0, 0.08)
	return tw
