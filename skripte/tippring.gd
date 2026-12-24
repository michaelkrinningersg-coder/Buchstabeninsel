class_name Tippring
extends Node2D
## Kleiner heller Ring dort, wo der Finger war.

var _t := 0.0


static func zeigen(eltern: Node, ort: Vector2) -> void:
	var r := Tippring.new()
	r.position = ort
	r.z_index = 50
	eltern.add_child(r)


func _process(delta: float) -> void:
	_t += delta / 0.45
	if _t >= 1.0:
		queue_free()
		return
	queue_redraw()


func _draw() -> void:
	var u := 1.0 - pow(1.0 - _t, 2.0)
	draw_arc(Vector2.ZERO, 16.0 + u * 34.0, 0.0, TAU, 48, Color(1, 1, 1, 0.75 * (1.0 - _t)), 7.0 * (1.0 - _t) + 1.0, true)
