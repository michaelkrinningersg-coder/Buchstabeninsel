class_name Kaertchen
extends Node2D
## Helles Papierfeld hinter einem Bild. „hell“ 0 = kaum sichtbar, 1 = ganz da.

var groesse := Vector2(100, 120)
var farbe := Color(0.99, 0.94, 0.82)
var ecke := 16
var hell := 1.0:
	set(w):
		hell = w
		queue_redraw()
var _kasten := StyleBoxFlat.new()


func _draw() -> void:
	_kasten.set_corner_radius_all(ecke)
	_kasten.anti_aliasing_size = 1.5
	_kasten.shadow_size = 5
	_kasten.shadow_offset = Vector2(0, 3)
	_kasten.shadow_color = Color(0.2, 0.1, 0.03, 0.28 * hell)
	_kasten.bg_color = Color(farbe, lerpf(0.13, 0.96, hell))
	draw_style_box(_kasten, Rect2(-groesse * 0.5, groesse))
