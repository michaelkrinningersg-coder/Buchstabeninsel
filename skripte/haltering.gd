class_name Haltering
extends Node2D
## Knopf fuer Eltern: loest erst aus, wenn er eineinhalb Sekunden gedrueckt bleibt. Kurzes Tippen zeigt nur, wie es geht.

signal ausgeloest

const DAUER := 1.5
var knopf: Ding
var gedrueckt := false
var _u := 0.0
var _schild: Label


static func neu(datei: String, ort: Vector2, hoehe: float) -> Haltering:
	var h := Haltering.new()
	h.position = ort
	h.knopf = Ding.neu(datei, Vector2(0, hoehe * 0.5), hoehe, false)
	h.add_child(h.knopf)
	h._schild = Label.new()
	var s := LabelSettings.new()
	s.font = load("res://schrift/Andika-Bold.ttf")
	s.font_size = 30
	s.font_color = Color(1, 0.97, 0.88)
	s.outline_size = 12
	s.outline_color = Color(0.30, 0.17, 0.08)
	h._schild.label_settings = s
	h._schild.text = "Für Eltern: gedrückt halten"
	h._schild.size = Vector2(460, 50)
	h._schild.position = Vector2(-460 + hoehe * 0.5, hoehe * 0.55)
	h._schild.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	h._schild.modulate.a = 0.0
	h.add_child(h._schild)
	return h


func getroffen(p: Vector2) -> bool:
	return p.distance_to(position) < knopf.hoehe * 0.62


func antippen() -> void:
	gedrueckt = true
	_u = 0.0
	_schild.modulate.a = 1.0


func loslassen() -> void:
	if gedrueckt:
		gedrueckt = false
		create_tween().tween_property(_schild, "modulate:a", 0.0, 0.4).set_delay(1.6)


func _process(delta: float) -> void:
	_u = _u + delta / DAUER if gedrueckt else maxf(_u - delta * 3.0, 0.0)
	queue_redraw()
	if gedrueckt and _u >= 1.0:
		gedrueckt = false
		ausgeloest.emit()


func _draw() -> void:
	if _u > 0.01:
		draw_arc(Vector2.ZERO, knopf.hoehe * 0.57, -PI * 0.5, -PI * 0.5 + TAU * minf(_u, 1.0), 48, Color(1.0, 0.83, 0.3), 11.0, true)
