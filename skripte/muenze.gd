class_name Muenze
extends Sprite2D
## Goldmuenze mit Stern. Ein farbiger Ring zeigt, zu welcher Gruppe sie gehoert (blau zuerst da, rot kommt dazu oder geht weg).

const BREIT := 100.0
var ringfarbe := Color.TRANSPARENT:
	set(f):
		ringfarbe = f
		queue_redraw()


static func neu(ort: Vector2, breite := BREIT) -> Muenze:
	var m := Muenze.new()
	m.texture = load("res://bilder/sternmuenze.png")
	m.position = ort
	m.breit(breite)
	return m


func breit(b: float) -> void:
	scale = Vector2.ONE * b / texture.get_width()


func _draw() -> void:
	if ringfarbe.a > 0.0:
		draw_arc(Vector2.ZERO, texture.get_width() * 0.545, 0.0, TAU, 48, Color(1.0, 0.96, 0.86), 24.0, true)
		draw_arc(Vector2.ZERO, texture.get_width() * 0.545, 0.0, TAU, 48, ringfarbe, 15.0, true)
