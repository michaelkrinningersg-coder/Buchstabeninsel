class_name Pegel
extends Node2D
## Lautstaerkeverlauf einer Aufnahme als Balkenreihe.

const FELD := Vector2(1260, 118)
var werte: Array[float] = []


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, FELD), Color(0.62, 0.45, 0.27, 0.16))
	draw_line(Vector2(0, FELD.y * 0.5), Vector2(FELD.x, FELD.y * 0.5), Color(0.5, 0.34, 0.2, 0.35), 2.0)
	var n := maxi(werte.size(), 180)
	var b := FELD.x / n
	for i in werte.size():
		var w := werte[i]
		var h := clampf(1.0 + 20.0 * log(w + 1e-6) / log(10.0) / 52.0, 0.02, 1.0) * FELD.y * 0.94
		draw_rect(Rect2((i + 0.15) * b, (FELD.y - h) * 0.5, b * 0.7, h), Color(0.80, 0.24, 0.14) if w > 0.97 else Color(0.16, 0.50, 0.56))
