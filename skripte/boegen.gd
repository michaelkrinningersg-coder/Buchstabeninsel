class_name Boegen
extends Node2D
## Reihe unter dem Wortbild: ein Punkt je Trommelschlag, ein roter Bogen je gesprochener Silbe.

const BREITE := 128.0
var punkte := 0
var werte: Array[float] = []      # Bogen 0..1 gezeichnet
var _platz := 1.0                 # Anzahl der Plaetze, weich nachgefuehrt


func leeren() -> void:
	punkte = 0
	werte.clear()
	queue_redraw()


func punkt() -> void:
	punkte += 1
	queue_redraw()


func bogen() -> void:
	werte.append(0.0)
	var i := werte.size() - 1
	var tw := create_tween()
	tw.tween_method(func(w: float) -> void:
		if i < werte.size():
			werte[i] = w
			queue_redraw(), 0.0, 1.0, 0.28).set_trans(Tween.TRANS_SINE)


func _process(delta: float) -> void:
	var soll := float(maxi(maxi(punkte, werte.size()), 1))
	if absf(soll - _platz) > 0.01:
		_platz = lerpf(_platz, soll, minf(delta * 14.0, 1.0))
		queue_redraw()


func _x(i: int) -> float:
	return (i - (_platz - 1.0) * 0.5) * BREITE


func _draw() -> void:
	for i in punkte:
		var q := Vector2(_x(i), 4)
		draw_circle(q, 17.0, Color(1.0, 0.96, 0.86, 0.95), true, -1.0, true)
		draw_circle(q, 12.0, Color(0.55, 0.33, 0.16), true, -1.0, true)
	for i in werte.size():
		if werte[i] <= 0.01:
			continue
		var p := PackedVector2Array()
		for k in 25:
			var u := k / 24.0 * werte[i]
			p.append(Vector2(_x(i) + lerpf(-BREITE * 0.43, BREITE * 0.43, u), sin(u * PI) * 34.0))
		draw_polyline(p, Color(1.0, 0.96, 0.86, 0.95), 20.0, true)
		draw_polyline(p, Color(0.80, 0.22, 0.16), 11.0, true)
