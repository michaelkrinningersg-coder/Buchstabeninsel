class_name Welle
extends Node2D
## Schallwelle ueber dem Trommelfell.

var _t := 0.0


func _process(delta: float) -> void:
	_t += delta / 0.5
	if _t >= 1.0:
		queue_free()
		return
	queue_redraw()


func _draw() -> void:
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.26))
	for k in 2:
		var u := clampf(_t * 1.25 - k * 0.22, 0.0, 1.0)
		if u > 0.0:
			draw_arc(Vector2.ZERO, 60.0 + u * 170.0, 0.0, TAU, 64, Color(1.0, 0.97, 0.85, 0.85 * (1.0 - u)), 12.0 * (1.0 - u) + 2.0, true)
