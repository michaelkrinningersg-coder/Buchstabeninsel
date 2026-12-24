class_name Pinguin
extends Figur
## Der Piratenpinguin mit Umhaengetasche. Antippen: huepft PIN-GU-IN oder rutscht auf dem Bauch.

signal gerutscht(von: Vector2, nach: Vector2)

var _runde := 0
var _staub: CPUParticles2D


func _ready() -> void:
	aufbauen("pinguin", 290.0, [["boden", -1], ["rumpf", 0], ["kopf", 1], ["knoten", 2], ["arm_l", 1],
		["arm_r", 1], ["tasche", 1]], "figur")
	gesicht("pinguin", true, false)
	_staub = Teilchen.staub()
	add_child(_staub)


func ruhe(_delta: float) -> void:
	winkel.rumpf = sin(zeit * 1.7) * 0.03
	winkel.kopf = sin(zeit * 1.7 + 0.8) * 0.05
	winkel.knoten = sin(zeit * 3.0) * 0.16 - schwung * 0.6
	winkel.arm_l = sin(zeit * 2.6) * 0.14 + schwung * 0.6
	winkel.arm_r = -sin(zeit * 2.6) * 0.09 - schwung * 0.6
	winkel.tasche = sin(zeit * 2.6 + 0.8) * 0.035 - schwung * 0.1


func einfall() -> void:
	match randi() % 3:
		0:  # mit den Fluegeln schlagen
			var tw := bewegung()
			for i in 4:
				dreh(tw, "arm_l", 0.0, 0.6, 0.08)
				dreh(tw.parallel(), "arm_r", 0.0, -0.5, 0.08)
				dreh(tw, "arm_l", 0.6, 0.0, 0.08)
				dreh(tw.parallel(), "arm_r", -0.5, 0.0, 0.08)
			await tw.finished
		1:  # auf der Stelle watscheln
			var tw := bewegung()
			for i in 6:
				tw.tween_property(netz, "rotation", 0.08 if i % 2 == 0 else -0.08, 0.13).set_trans(Tween.TRANS_SINE)
			tw.tween_property(netz, "rotation", 0.0, 0.12)
			await tw.finished
		_:
			await huepfer(36.0, 0.32).finished


func antippen() -> void:
	if not frei_machen():
		return
	_runde += 1
	if _runde % 2 == 1:
		await silben_huepfen(3)
	else:
		await rutschen()
	beschaeftigt = false


## Ein Huepfer je Silbe, mit steigendem Ton.
func silben_huepfen(silben: int) -> void:
	for i in silben:
		Klang.spiele("silbe_%d" % (i % 3 + 1))
		var tw := bewegung()
		dreh(tw, "arm_l", 0.0, 0.55, 0.18)
		dreh(tw.parallel(), "arm_r", 0.0, -0.4, 0.18)
		dreh(tw, "arm_l", 0.55, 0.0, 0.2)
		dreh(tw.parallel(), "arm_r", -0.4, 0.0, 0.2)
		var h := huepfer(58.0 + i * 14.0, 0.36)
		await h.finished


func rutschen() -> void:
	var start := position
	var weg := -400.0
	var ruhe_y := _grund.y
	# Anlauf: kurz ducken, dann auf den Bauch
	var tw := bewegung()
	tw.tween_property(self, "stauchung", 0.86, 0.14)
	tw.tween_callback(Klang.spiele.bind("huepf"))
	tw.tween_property(self, "stauchung", 1.0, 0.1)
	tw.parallel().tween_property(netz, "rotation", -1.25, 0.24).set_trans(Tween.TRANS_SINE)
	tw.parallel().tween_property(netz, "position", _liegend(-1.25), 0.24)
	dreh(tw.parallel(), "kopf", 0.0, 0.5, 0.24)
	dreh(tw.parallel(), "arm_l", 0.0, 0.7, 0.24)
	tw.tween_callback(Klang.spiele.bind("sand"))
	tw.tween_callback(_staub.set.bind("emitting", true))
	tw.tween_property(self, "position:x", start.x + weg, 0.85).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_callback(_staub.set.bind("emitting", false))
	tw.tween_property(netz, "rotation", 0.0, 0.24).set_trans(Tween.TRANS_SINE)
	tw.parallel().tween_property(netz, "position", Vector2(_grund.x, ruhe_y), 0.24)
	dreh(tw.parallel(), "kopf", 0.5, 0.0, 0.24)
	dreh(tw.parallel(), "arm_l", 0.7, 0.0, 0.24)
	tw.tween_callback(Klang.spiele.bind("landen", -8.0))
	tw.tween_interval(0.35)
	await tw.finished
	gerutscht.emit(start, position)
	await watscheln(start.x)


## Netzposition, bei der die gekippte Figur mit dem Bauch auf dem Boden liegt.
func _liegend(w: float) -> Vector2:
	var bauch := Vector2(-150.0, -95.0) * (290.0 / 290.0)
	var stehend := -Vector2(knochen[0].punkt) * massstab
	return Vector2(0, -18) + stehend.rotated(w) - bauch.rotated(w) * 0.42


func watscheln(ziel_x: float) -> void:
	var strecke := ziel_x - position.x
	var schritte := int(absf(strecke) / 48.0)
	var tw := bewegung()
	for i in schritte:
		var seite := 0.09 if i % 2 == 0 else -0.09
		tw.tween_property(netz, "rotation", seite, 0.13).set_trans(Tween.TRANS_SINE)
		tw.parallel().tween_property(self, "position:x", position.x + strecke * (i + 1) / schritte, 0.13)
		tw.parallel().tween_property(self, "stauchung", 0.97 if i % 2 == 0 else 1.02, 0.13)
	tw.tween_property(netz, "rotation", 0.0, 0.12)
	tw.parallel().tween_property(self, "stauchung", 1.0, 0.12)
	await tw.finished


## Legt sich fuer die Rutsche auf den Bauch (Blick nach links; gespiegelt nach rechts).
func hinlegen(neigung := -0.8, dauer := 0.24) -> Tween:
	frei_machen()
	var tw := bewegung()
	tw.tween_property(netz, "rotation", neigung, dauer).set_trans(Tween.TRANS_SINE)
	tw.parallel().tween_property(netz, "position", _liegend(neigung), dauer)
	tw.parallel().tween_property(schatten, "modulate:a", 0.0, dauer)
	dreh(tw.parallel(), "kopf", pose.kopf, 0.3, dauer)
	dreh(tw.parallel(), "arm_l", pose.arm_l, 0.45, dauer)
	return tw


func aufstehen(dauer := 0.24) -> Tween:
	var tw := bewegung()
	tw.tween_property(netz, "rotation", 0.0, dauer).set_trans(Tween.TRANS_SINE)
	tw.parallel().tween_property(netz, "position", _grund, dauer)
	tw.parallel().tween_property(schatten, "modulate:a", 1.0, dauer)
	dreh(tw.parallel(), "kopf", pose.kopf, 0.0, dauer)
	dreh(tw.parallel(), "arm_l", pose.arm_l, 0.0, dauer)
	tw.tween_callback(func() -> void: beschaeftigt = false)
	return tw
