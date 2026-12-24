class_name Roboter
extends Figur
## Der Roboter ist neugierig: Seine Augen folgen jedem Fingertipp.

var blick_ziel := Vector2(-0.3, -0.5)
var freude := 0.0
var leuchten := 0.0
var _blick := Vector2.ZERO
var _runde := 0
var _schau_in := 3.0


func _ready() -> void:
	aufbauen("roboter", 410.0, [["boden", -1], ["rumpf", 0], ["kopf", 1], ["antenne", 2], ["arm_l", 1],
		["unterarm_l", 4], ["arm_r", 1], ["unterarm_r", 6]], "roboter",
		[{"teile": ["arm_l", "unterarm_l"], "hinten": true, "radius": 34.0},
		{"teile": ["arm_r", "unterarm_r"], "hinten": false, "radius": 40.0}])


func ruhe(delta: float) -> void:
	winkel.rumpf = sin(zeit * 1.4) * 0.018
	winkel.kopf = sin(zeit * 1.4 + 0.8) * 0.045 + _blick.x * 0.09
	winkel.antenne = sin(zeit * 3.4) * 0.14 - schwung * 0.7
	winkel.arm_l = 0.08 + sin(zeit * 1.9) * 0.09 + schwung * 0.8
	winkel.arm_r = -0.08 - sin(zeit * 1.9 + 0.6) * 0.09 - schwung * 0.8
	winkel.unterarm_l = sin(zeit * 1.9 - 0.8) * 0.1 + schwung * 0.4
	winkel.unterarm_r = -sin(zeit * 1.9 - 0.2) * 0.1 - schwung * 0.4
	_schau_in -= delta
	if _schau_in < 0.0:
		_schau_in = randf_range(1.6, 3.6)
		blick_ziel = Vector2.from_angle(randf() * TAU) * randf_range(0.2, 0.9)
	_blick = _blick.lerp(blick_ziel, 1.0 - exp(-delta * 9.0))
	_mat.set_shader_parameter("blick", _blick)
	_mat.set_shader_parameter("freude", freude)
	_mat.set_shader_parameter("leuchten", leuchten)


func schau_hin(p: Vector2) -> void:
	var augen := netz.global_transform * Vector2(240, 297)
	blick_ziel = ((p - augen) / 260.0).limit_length(1.0)
	_schau_in = 2.2


func ruhelage() -> void:
	freude = 0.0
	leuchten = 0.0


func einfall() -> void:
	match randi() % 3:
		0:  # kleiner Tanz
			var tf := bewegung()
			tf.tween_property(self, "freude", 1.0, 0.1)
			var tw := bewegung()
			for i in 3:
				dreh(tw, "arm_l", 0.0 if i == 0 else 0.1, 0.9, 0.17)
				dreh(tw.parallel(), "arm_r", 0.0 if i == 0 else -0.9, -0.1, 0.17)
				dreh(tw.parallel(), "kopf", 0.0 if i == 0 else 0.1, -0.1, 0.17)
				dreh(tw, "arm_l", 0.9, 0.1, 0.17)
				dreh(tw.parallel(), "arm_r", -0.1, -0.9, 0.17)
				dreh(tw.parallel(), "kopf", -0.1, 0.1, 0.17)
			dreh(tw, "arm_l", 0.1, 0.0, 0.2)
			dreh(tw.parallel(), "arm_r", -0.9, 0.0, 0.2)
			dreh(tw.parallel(), "kopf", 0.1, 0.0, 0.2)
			tw.parallel().tween_property(self, "freude", 0.0, 0.2)
			await tw.finished
		1:  # Kopf schief legen, Antenne blinkt
			var tw := bewegung()
			dreh(tw, "kopf", 0.0, 0.2, 0.22)
			for i in 2:
				tw.tween_property(self, "leuchten", 1.0, 0.12)
				tw.tween_property(self, "leuchten", 0.0, 0.18)
			dreh(tw, "kopf", 0.2, 0.0, 0.25)
			await tw.finished
		_:
			await huepfer(26.0, 0.3).finished


func antippen() -> void:
	if not frei_machen():
		return
	_runde += 1
	Klang.spiele("piep")
	var tf := bewegung()
	tf.tween_property(self, "freude", 1.0, 0.12)
	tf.parallel().tween_property(self, "leuchten", 1.0, 0.12)
	if _runde % 2 == 1:
		huepfer(70.0)
		var tw := bewegung()
		dreh(tw, "arm_r", 0.0, -1.5, 0.22)
		dreh(tw.parallel(), "arm_l", 0.0, 1.5, 0.22)
		dreh(tw.parallel(), "antenne", 0.0, 0.5, 0.2)
		dreh(tw, "antenne", 0.5, -0.4, 0.16)
		dreh(tw, "antenne", -0.4, 0.2, 0.14)
		dreh(tw, "arm_r", -1.5, 0.0, 0.3)
		dreh(tw.parallel(), "arm_l", 1.5, 0.0, 0.3)
		dreh(tw.parallel(), "antenne", 0.2, 0.0, 0.3)
		await tw.finished
	else:
		var tw := bewegung()
		dreh(tw, "kopf", 0.0, -0.2, 0.2)
		dreh(tw.parallel(), "arm_r", 0.0, -1.9, 0.25)
		dreh(tw.parallel(), "unterarm_r", 0.0, -0.7, 0.25)
		for i in 3:
			dreh(tw, "unterarm_r", -0.7, 0.0, 0.14)
			dreh(tw, "unterarm_r", 0.0, -0.7, 0.14)
		dreh(tw, "arm_r", -1.9, 0.0, 0.3)
		dreh(tw.parallel(), "unterarm_r", -0.7, 0.0, 0.3)
		dreh(tw.parallel(), "kopf", -0.2, 0.0, 0.3)
		await tw.finished
	var te := bewegung()
	te.tween_property(self, "freude", 0.0, 0.15)
	te.parallel().tween_property(self, "leuchten", 0.0, 0.3)
	beschaeftigt = false
