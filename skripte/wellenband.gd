class_name Wellenband
extends Node2D
## Gemaltes Wasserband, das vor dem Schiff schwappt.

var farbe := Color(0.4, 0.75, 0.78)
var versatz := 0.0
var _t := 0.0


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()


func _hoehe(x: float) -> float:
	return sin(x * 0.0105 + _t * 1.3 + versatz) * 9.0 + sin(x * 0.023 - _t * 0.9 + versatz * 2.0) * 5.0


func _draw() -> void:
	var oben := PackedVector2Array()
	for i in 97:
		var x := i * 20.0
		oben.append(Vector2(x, _hoehe(x)))
	var p := oben.duplicate()
	p.append(Vector2(1920, 60))
	p.append(Vector2(0, 60))
	var f := PackedColorArray()
	for i in oben.size():
		f.append(Color(farbe, 0.94))
	f.append(Color(farbe, 0.0))
	f.append(Color(farbe, 0.0))
	draw_polygon(p, f)
	draw_polyline(oben, Color(1, 1, 1, 0.55), 5.0, true)
