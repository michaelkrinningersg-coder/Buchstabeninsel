extends Node2D
## Weicher Regenbogen, erscheint beim Antippen des Wasserfalls.

const FARBEN := [Color(0.93, 0.36, 0.34), Color(0.97, 0.62, 0.3), Color(0.98, 0.87, 0.42),
	Color(0.52, 0.78, 0.45), Color(0.4, 0.66, 0.88), Color(0.6, 0.48, 0.8)]


func _ready() -> void:
	modulate.a = 0.0


func _draw() -> void:
	for i in FARBEN.size():
		var f: Color = FARBEN[i]
		for k in 3:
			f.a = 0.2
			draw_arc(Vector2.ZERO, 190.0 - i * 11.0, PI * 1.02, PI * 1.98, 72, f, 12.0 - k * 3.0, true)


func zeigen() -> void:
	var tw := create_tween()
	tw.tween_property(self, "modulate:a", 1.0, 0.8)
	tw.tween_interval(2.6)
	tw.tween_property(self, "modulate:a", 0.0, 1.2)
	await tw.finished
