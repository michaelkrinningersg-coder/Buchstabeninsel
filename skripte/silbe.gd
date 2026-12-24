class_name Silbe
extends Node2D
## Zwei Holzkloetze nebeneinander, darunter der Silbenbogen. Ursprung ist die Mitte der Unterkante.

var text := ""
var kante := 140.0
var kloetze: Array[Klotz] = []
var leuchten: Sprite2D
var gedimmt := false
var bogen := 0.0:                 # 0 = kein Bogen, 1 = ganz gezeichnet
	set(w):
		bogen = w
		queue_redraw()
var luecke := 0.0:                # Abstand zwischen den Kloetzen
	set(w):
		luecke = w
		for i in kloetze.size():
			kloetze[i].position.x = (i - 0.5) * (kante * 0.98 + w)


static func neu(text_: String, kante_: float) -> Silbe:
	var s := Silbe.new()
	s.text = text_
	s.kante = kante_
	s.leuchten = Sprite2D.new()
	s.leuchten.texture = load("res://bilder/schein.png")
	s.leuchten.scale = Vector2(kante_ * 4.4, kante_ * 3.0) / 512.0
	s.leuchten.position.y = -kante_ * 0.5
	s.leuchten.modulate = Color(1.0, 0.86, 0.3, 0.0)
	s.leuchten.show_behind_parent = true      # sonst liegt der Schein ueber dem Bogen
	s.add_child(s.leuchten)
	for z in text_:
		var k := Klotz.neu(z, kante_)
		s.kloetze.append(k)
		s.add_child(k)
	s.luecke = 0.0
	return s


func _draw() -> void:
	if bogen <= 0.01:
		return
	var p := PackedVector2Array()
	for i in 41:
		var u := i / 40.0 * bogen
		p.append(Vector2(lerpf(-kante * 0.92, kante * 0.92, u), kante * 0.06 + sin(u * PI) * kante * 0.24))
	draw_polyline(p, Color(1.0, 0.96, 0.86, 0.9), kante * 0.13, true)
	draw_polyline(p, Color(0.80, 0.22, 0.16), kante * 0.07, true)


func auf() -> Tween:
	Klang.spiele("plopp", -6.0, randf_range(0.9, 1.1))
	scale = Vector2.ZERO
	var tw := create_tween()
	tw.tween_property(self, "scale", Vector2.ONE, 0.32).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	return tw


func weg() -> void:
	var tw := create_tween()
	tw.tween_property(self, "scale", Vector2.ZERO, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	tw.tween_callback(queue_free)


func bogen_ziehen(dauer := 0.45) -> Tween:
	bogen = 0.0
	var tw := create_tween()
	tw.tween_property(self, "bogen", 1.0, dauer).set_trans(Tween.TRANS_SINE)
	return tw


## Kloetze gehen auseinander und rutschen wieder zusammen, passend zum langsam gezogenen Laut.
func zusammenrutschen(dauer: float) -> void:
	bogen = 0.0
	var tw := create_tween()
	tw.tween_property(self, "luecke", kante * 0.75, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(self, "luecke", 0.0, dauer).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_property(self, "bogen", 1.0, 0.4)


func schuetteln() -> void:
	var tw := create_tween()
	for w in [0.05, -0.045, 0.03, 0.0]:
		tw.tween_property(self, "rotation", w, 0.09).set_trans(Tween.TRANS_SINE)


func dimmen() -> void:
	gedimmt = true
	create_tween().tween_property(self, "modulate", Color(0.8, 0.82, 0.85, 0.42), 0.4)


func strahlen(an: bool) -> void:
	create_tween().tween_property(leuchten, "modulate:a", 0.95 if an else 0.0, 0.3)


func huepfen() -> void:
	for i in kloetze.size():
		kloetze[i].huepfen(20.0)


func getroffen(p: Vector2) -> bool:
	var q := to_local(p)
	return scale.x > 0.6 and Rect2(-kante * 1.15, -kante * 1.15, kante * 2.3, kante * 1.5).has_point(q)
