extends Node2D
## Drei ferne Moewen ziehen durch den Himmel.

var _t := 0.0


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()


func _draw() -> void:
	for i in 3:
		var x := fposmod(_t * 26.0 + i * 74.0 + 500.0, 2300.0) - 150.0
		var y := 118.0 + i * 24.0 + sin(_t * 0.7 + i) * 10.0
		var g := 13.0 - i * 2.0
		var schlag := sin(_t * (5.0 + i * 0.6) + i * 2.0) * 0.55 - 0.15
		var p := PackedVector2Array()
		for k in 13:
			var u := k / 6.0 - 1.0
			p.append(Vector2(x + u * g, y - absf(sin(u * PI * 0.8)) * g * 0.5 + absf(u) * schlag * g))
		draw_polyline(p, Color(0.33, 0.39, 0.46, 0.75), 2.4, true)
