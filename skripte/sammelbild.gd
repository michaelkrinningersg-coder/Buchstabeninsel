class_name Sammelbild
extends Node2D
## Ein eingeklebtes Bild im Album: Papier, Bild und das Wort in Silbenfarben. Noch nicht gesammelte Bilder sind nur ein Schatten.

var wort := ""
var da := false
var groesse := Vector2(240, 240)
var _karte: Kaertchen
var _bild: Sprite2D
var _zeile: Silbenzeile
var _bild_s := Vector2.ONE


static func neu(w: String, g: Vector2, da_: bool) -> Sammelbild:
	var s := Sammelbild.new()
	s.wort = w
	s.groesse = g
	s._karte = Kaertchen.new()
	s._karte.groesse = g
	s._karte.farbe = Color(1.0, 0.985, 0.95)
	s.add_child(s._karte)
	var schrift := clampf(g.y * 0.17, 28.0, 46.0)
	s._bild = Sprite2D.new()
	s._bild.texture = load("res://bilder/w_%s.png" % w)
	var b := s._bild.texture.get_size()
	s._bild_s = Vector2.ONE * minf(g.x * 0.80 / b.x, (g.y - schrift * 1.5 - 22.0) / b.y)
	s._bild.scale = s._bild_s
	s._bild.position.y = -schrift * 0.72
	s.add_child(s._bild)
	s._zeile = Silbenzeile.neu(w, int(schrift), g.x - 24.0)
	s._zeile.position.y = g.y * 0.5 - schrift * 0.42
	s.add_child(s._zeile)
	s.rotation = (hash(w) % 100 / 100.0 - 0.5) * 0.06       # nicht ganz gerade eingeklebt
	s.zeige(da_)
	return s


func zeige(da_: bool) -> void:
	da = da_
	_karte.hell = 1.0 if da else 0.0
	_bild.modulate = Color.WHITE if da else Color(0.30, 0.20, 0.10, 0.20)
	_zeile.visible = da


## Ein neues Bild wird eingeklebt.
func einkleben() -> Tween:
	zeige(true)
	var z := get_parent().get_parent()
	z_index = 5
	scale = Vector2.ONE * 1.9
	modulate.a = 0.0
	var tw := create_tween()
	tw.tween_property(self, "modulate:a", 1.0, 0.12)
	tw.parallel().tween_property(self, "scale", Vector2.ONE, 0.36).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	tw.tween_callback(func() -> void:
		z_index = 0
		Klang.spiele("klack", -4.0)
		if z is Node2D:
			Teilchen.einmal(z, global_position, "sterne"))
	return tw


func huepfen() -> void:
	var tw := create_tween()
	tw.tween_property(_bild, "scale", _bild_s * 1.16, 0.14).set_trans(Tween.TRANS_SINE)
	tw.tween_property(_bild, "scale", _bild_s, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func wackeln() -> void:
	var r := rotation
	var tw := create_tween()
	for w in [0.05, -0.04, 0.0]:
		tw.tween_property(self, "rotation", r + w, 0.08).set_trans(Tween.TRANS_SINE)


func getroffen(p: Vector2) -> bool:
	return Rect2(-groesse * 0.5, groesse).has_point(to_local(p))
