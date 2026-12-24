class_name Drache
extends Figur
## Der Drache hilft. Antippen: abwechselnd winken und fliegen.

var _runde := 0
var _schlag := 0.0      # 0 = ruhige Fluegel, 1 = schneller Fluegelschlag


func _ready() -> void:
	aufbauen("drache", 500.0, [["boden", -1], ["rumpf", 0], ["kopf", 1], ["arm_r", 1], ["arm_l", 1],
		["fluegel", 1], ["schwanz", 0], ["schwanzspitze", 6]], "figur")
	gesicht("drache", true, true)


func ruhe(_delta: float) -> void:
	winkel.rumpf = sin(zeit * 1.15) * 0.022
	winkel.kopf = sin(zeit * 1.15 + 0.7) * 0.05 + sin(zeit * 0.43 + 1.0) * 0.035
	winkel.arm_r = sin(zeit * 1.9) * 0.1 - schwung * 0.8
	winkel.arm_l = sin(zeit * 1.9 + 2.0) * 0.05 + schwung * 0.3
	winkel.fluegel = sin(zeit * 2.4) * 0.11 + schwung * 0.35 + _schlag * (sin(zeit * 26.0) * 0.3 + 0.08)
	winkel.schwanz = sin(zeit * 1.8) * 0.09 - schwung * 0.3
	winkel.schwanzspitze = sin(zeit * 1.8 - 0.9) * 0.26 - schwung * 0.4


func antippen() -> void:
	if not frei_machen():
		return
	_runde += 1
	if _runde % 2 == 1:
		await winken()
	else:
		await fliegen()
	beschaeftigt = false


func ruhelage() -> void:
	mund(0.0)
	_schlag = 0.0


func einfall() -> void:
	match randi() % 4:
		0:  # neugierig umsehen
			var tw := bewegung()
			dreh(tw, "kopf", 0.0, -0.16, 0.3)
			tw.tween_interval(0.35)
			dreh(tw, "kopf", -0.16, 0.13, 0.4)
			tw.tween_interval(0.3)
			dreh(tw, "kopf", 0.13, 0.0, 0.3)
			await tw.finished
		1:  # Fluegel ausschuetteln
			var tw := bewegung()
			tw.tween_property(self, "_schlag", 0.8, 0.1)
			tw.parallel().tween_property(self, "stauchung", 1.04, 0.1)
			tw.tween_interval(0.5)
			tw.tween_property(self, "_schlag", 0.0, 0.2)
			tw.parallel().tween_property(self, "stauchung", 1.0, 0.2)
			await tw.finished
		2:  # kichern
			var tw := bewegung()
			tw.tween_method(mund, 0.0, 1.0, 0.08)
			for i in 4:
				tw.tween_property(self, "stauchung", 0.965, 0.07)
				tw.tween_property(self, "stauchung", 1.02, 0.08)
			tw.tween_property(self, "stauchung", 1.0, 0.08)
			tw.parallel().tween_method(mund, 1.0, 0.0, 0.1)
			await tw.finished
		_:
			await huepfer(30.0, 0.34).finished


func reden(dauer: float) -> void:
	var tw := bewegung()
	var n := int(dauer / 0.22)
	for i in n:
		tw.tween_method(mund, 0.0, 1.0, 0.07)
		tw.tween_interval(0.06)
		tw.tween_method(mund, 1.0, 0.0, 0.07)
		tw.tween_interval(0.02)


func winken() -> void:
	Klang.spiele("drache")
	var tm := bewegung()
	tm.tween_method(mund, 0.0, 1.0, 0.1)
	huepfer(54.0, 0.38)
	var tw := bewegung()
	dreh(tw, "arm_r", 0.0, -1.15, 0.28).set_ease(Tween.EASE_OUT)
	dreh(tw.parallel(), "kopf", 0.0, 0.07, 0.28)
	for i in 4:
		dreh(tw, "arm_r", -1.15, -0.6, 0.14)
		dreh(tw.parallel(), "kopf", 0.07, -0.05, 0.14)
		dreh(tw, "arm_r", -0.6, -1.15, 0.14)
		dreh(tw.parallel(), "kopf", -0.05, 0.07, 0.14)
	dreh(tw, "arm_r", -1.15, 0.0, 0.34)
	dreh(tw.parallel(), "kopf", 0.07, 0.0, 0.34)
	tw.parallel().tween_method(mund, 1.0, 0.0, 0.12)
	await tw.finished


func fliegen() -> void:
	Klang.spiele("rascheln", -4.0, 1.25)
	var y := _grund.y
	var tw := bewegung()
	tw.tween_property(self, "stauchung", 0.9, 0.12)
	tw.tween_property(self, "_schlag", 1.0, 0.1)
	tw.parallel().tween_property(self, "stauchung", 1.0, 0.1)
	tw.parallel().tween_method(mund, 0.0, 1.0, 0.1)
	tw.tween_property(netz, "position:y", y - 150.0, 0.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(schatten, "modulate:a", 0.4, 0.6)
	tw.parallel().tween_property(schatten, "scale", schatten.scale * 0.8, 0.6)
	dreh(tw.parallel(), "arm_r", 0.0, -0.6, 0.5)
	dreh(tw.parallel(), "schwanz", 0.0, 0.2, 0.5)
	tw.tween_property(netz, "position:y", y - 125.0, 0.35).set_trans(Tween.TRANS_SINE)
	tw.tween_property(netz, "position:y", y - 150.0, 0.35).set_trans(Tween.TRANS_SINE)
	tw.tween_property(netz, "position:y", y, 0.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(schatten, "modulate:a", 1.0, 0.5)
	tw.parallel().tween_property(schatten, "scale", schatten.scale, 0.5)
	dreh(tw.parallel(), "arm_r", -0.6, 0.0, 0.5)
	dreh(tw.parallel(), "schwanz", 0.2, 0.0, 0.5)
	tw.parallel().tween_method(mund, 1.0, 0.0, 0.3)
	tw.tween_callback(Klang.spiele.bind("landen", -4.0))
	tw.tween_property(self, "_schlag", 0.0, 0.15)
	tw.parallel().tween_property(self, "stauchung", 0.9, 0.08)
	tw.tween_property(self, "stauchung", 1.0, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	await tw.finished
