class_name Boegen
extends Node2D
## Reihe unter dem Wortbild: ein Punkt je Trommelschlag, je gesprochener Silbe ein Bogen mit der Silbe darueber.
## Die Silben wechseln die Farbe wie in Silbenfibeln: BA blau, NA rot, NE blau.

const BREITE := 118.0             # Abstand der Punkte, solange noch keine Silbe zu sehen ist
const FARBEN := [Color(0.10, 0.34, 0.66), Color(0.80, 0.20, 0.15)]
const SAUM := Color(1.0, 0.96, 0.86, 0.95)
const GROESSE := 74

var punkte := 0
var werte: Array[float] = []      # Bogen 0..1 gezeichnet, je gesprochener Silbe
var texte: Array = []             # Silben des Worts in Grossbuchstaben
var _plaetze: Array[float] = []   # Breite je Platz, weich nachgefuehrt
var _schrift: Font = load("res://schrift/Andika-Bold.ttf")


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


func _breite(i: int) -> float:
	if i < werte.size() and i < texte.size():
		return maxf(_schrift.get_string_size(texte[i], HORIZONTAL_ALIGNMENT_LEFT, -1, GROESSE).x + 26.0, 96.0)
	return BREITE


func _process(delta: float) -> void:
	var n := maxi(punkte, werte.size())
	while _plaetze.size() < n:
		_plaetze.append(0.0)
	var neu := false
	for i in _plaetze.size():
		var soll := _breite(i) if i < n else 0.0
		if absf(soll - _plaetze[i]) > 0.3:
			_plaetze[i] = lerpf(_plaetze[i], soll, minf(delta * 14.0, 1.0))
			neu = true
	if neu:
		queue_redraw()


func _draw() -> void:
	var x := 0.0
	for b in _plaetze:
		x -= b * 0.5
	for i in _plaetze.size():
		var b := _plaetze[i]
		var mitte := x + b * 0.5
		x += b
		var w := werte[i] if i < werte.size() else 0.0
		var f: Color = FARBEN[i % 2]
		if i < punkte and w < 0.99:
			var q := Vector2(mitte, 36)
			draw_circle(q, 17.0 * (1.0 - w), SAUM, true, -1.0, true)
			draw_circle(q, 12.0 * (1.0 - w), Color(0.55, 0.33, 0.16), true, -1.0, true)
		if w <= 0.01:
			continue
		var p := PackedVector2Array()
		var halb := maxf(b * 0.5 - 9.0, 8.0)
		for k in 25:
			var u := k / 24.0 * w
			p.append(Vector2(mitte + lerpf(-halb, halb, u), 30.0 + sin(u * PI) * 30.0))
		draw_polyline(p, SAUM, 19.0, true)
		draw_polyline(p, f, 10.0, true)
		if i < texte.size():
			var g := _schrift.get_string_size(texte[i], HORIZONTAL_ALIGNMENT_LEFT, -1, GROESSE)
			var o := Vector2(mitte - g.x * 0.5, 16.0 + (1.0 - w) * 10.0)
			draw_string_outline(_schrift, o, texte[i], HORIZONTAL_ALIGNMENT_LEFT, -1, GROESSE, 18, Color(SAUM, SAUM.a * w))
			draw_string(_schrift, o, texte[i], HORIZONTAL_ALIGNMENT_LEFT, -1, GROESSE, Color(f, w))
