class_name Wischwelle
extends Node2D
## Eine Welle laeuft von oben ueber den Sand und wieder zurueck. Bei voller Bedeckung wird „bedeckt“ gemeldet.

signal bedeckt

var front := -80.0
var _t := 0.0


func _ready() -> void:
	material = Spur.gekoernt(0.5)


func laufen() -> void:
	Klang.spiele("platsch", -5.0, 0.6)
	var tw := create_tween()
	tw.tween_property(self, "front", 1180.0, 0.75).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tw.tween_callback(bedeckt.emit)
	tw.tween_interval(0.08)
	tw.tween_property(self, "front", -80.0, 0.95).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	await tw.finished


func _process(delta: float) -> void:
	_t += delta
	visible = front > -79.0
	queue_redraw()


func _draw() -> void:
	var rand := PackedVector2Array()
	for i in 97:
		var x := i * 20.0
		rand.append(Vector2(x, front + sin(x * 0.006 + 1.0) * 34.0 + sin(x * 0.017 + _t * 2.0) * 14.0 + sin(x * 0.041 - _t * 3.0) * 6.0))
	for k in [[46.0, Color(0.72, 0.90, 0.88, 0.35)], [20.0, Color(1, 1, 1, 0.75)], [0.0, Color(0.42, 0.78, 0.80)], [-70.0, Color(0.33, 0.72, 0.76)], [-190.0, Color(0.27, 0.66, 0.72)]]:
		var p := PackedVector2Array()
		for r in rand:
			p.append(r + Vector2(0, k[0]))
		if k[0] < 0.0:
			draw_polyline(p, Color(1, 1, 1, 0.5), 9.0, true)
		p.append(Vector2(1920, -1400))
		p.append(Vector2(0, -1400))
		draw_colored_polygon(p, k[1])
