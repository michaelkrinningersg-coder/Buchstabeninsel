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
	winkel.kopf = sin(zeit * 0.8) * 0.035 + _blick.x * 0.05
	winkel.antenne = sin(zeit * 2.3) * 0.07
	winkel.arm_l = sin(zeit * 1.2) * 0.04
	winkel.arm_r = -sin(zeit * 1.2) * 0.04
	winkel.unterarm_l = sin(zeit * 1.2 - 0.6) * 0.05
	winkel.unterarm_r = -sin(zeit * 1.2 - 0.6) * 0.05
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


func antippen() -> void:
	if beschaeftigt:
		return
	beschaeftigt = true
	_runde += 1
	Klang.spiele("piep")
	var tf := create_tween()
	tf.tween_property(self, "freude", 1.0, 0.12)
	tf.parallel().tween_property(self, "leuchten", 1.0, 0.12)
	if _runde % 2 == 1:
		huepfer(70.0)
		var tw := create_tween()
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
		var tw := create_tween()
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
	var te := create_tween()
	te.tween_property(self, "freude", 0.0, 0.15)
	te.parallel().tween_property(self, "leuchten", 0.0, 0.3)
	beschaeftigt = false
