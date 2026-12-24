class_name Teilchen
## Fertige Teilcheneffekte: Staub, Tropfen, Sterne, Dunst.


static func _grund(bild: String, anzahl: int, dauer: float) -> CPUParticles2D:
	var p := CPUParticles2D.new()
	p.texture = load("res://bilder/%s.png" % bild)
	p.amount = anzahl
	p.lifetime = dauer
	p.emitting = false
	return p


static func _verlauf(farben: Array) -> Gradient:
	var g := Gradient.new()
	g.offsets = PackedFloat32Array()
	g.colors = PackedColorArray()
	for i in farben.size():
		g.add_point(float(i) / (farben.size() - 1), farben[i])
	return g


static func staub() -> CPUParticles2D:
	var p := _grund("tupfen", 26, 0.7)
	p.local_coords = false
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.emission_rect_extents = Vector2(70, 6)
	p.direction = Vector2(1, -0.5)
	p.spread = 30.0
	p.gravity = Vector2(0, 120)
	p.initial_velocity_min = 60.0
	p.initial_velocity_max = 170.0
	p.scale_amount_min = 0.35
	p.scale_amount_max = 0.95
	p.color_ramp = _verlauf([Color(0.86, 0.71, 0.49, 0.7), Color(0.9, 0.77, 0.56, 0.0)])
	return p


static func einmal(eltern: Node, ort: Vector2, art: String) -> void:
	var p: CPUParticles2D
	match art:
		"sterne":
			p = _grund("stern", 16, 0.9)
			p.spread = 180.0
			p.gravity = Vector2(0, 160)
			p.initial_velocity_min = 90.0
			p.initial_velocity_max = 260.0
			p.scale_amount_min = 0.25
			p.scale_amount_max = 0.7
			p.angular_velocity_min = -160.0
			p.angular_velocity_max = 160.0
			p.color_ramp = _verlauf([Color(1, 0.95, 0.65, 1), Color(1, 0.8, 0.35, 0.9), Color(1, 0.75, 0.3, 0)])
		"tropfen":
			p = _grund("tupfen", 34, 0.8)
			p.direction = Vector2(0, -1)
			p.spread = 48.0
			p.gravity = Vector2(0, 620)
			p.initial_velocity_min = 110.0
			p.initial_velocity_max = 300.0
			p.scale_amount_min = 0.1
			p.scale_amount_max = 0.3
			p.color_ramp = _verlauf([Color(1, 1, 1, 0.95), Color(0.8, 0.96, 1, 0.8), Color(0.8, 0.96, 1, 0)])
		"muenzen":
			p = _grund("muenze", 12, 1.15)
			p.direction = Vector2(0, -1)
			p.spread = 34.0
			p.gravity = Vector2(0, 980)
			p.initial_velocity_min = 380.0
			p.initial_velocity_max = 620.0
			p.scale_amount_min = 0.35
			p.scale_amount_max = 0.55
			p.angular_velocity_min = -300.0
			p.angular_velocity_max = 300.0
			p.color_ramp = _verlauf([Color.WHITE, Color.WHITE, Color.WHITE, Color(1, 1, 1, 0)])
		_:
			p = _grund("tupfen", 14, 0.6)
			p.spread = 180.0
			p.gravity = Vector2(0, -20)
			p.initial_velocity_min = 40.0
			p.initial_velocity_max = 110.0
			p.scale_amount_min = 0.3
			p.scale_amount_max = 0.7
			p.color_ramp = _verlauf([Color(0.88, 0.74, 0.52, 0.65), Color(0.9, 0.78, 0.57, 0.0)])
	p.one_shot = true
	p.explosiveness = 0.9
	p.position = ort
	eltern.add_child(p)
	p.emitting = true
	p.finished.connect(p.queue_free)


static func dunst(breite: float) -> CPUParticles2D:
	var p := _grund("tupfen", 22, 2.6)
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.emission_rect_extents = Vector2(breite, 4)
	p.direction = Vector2(0, -1)
	p.spread = 60.0
	p.gravity = Vector2.ZERO
	p.initial_velocity_min = 4.0
	p.initial_velocity_max = 14.0
	p.scale_amount_min = 0.5
	p.scale_amount_max = 1.1
	p.color_ramp = _verlauf([Color(1, 1, 1, 0), Color(1, 1, 1, 0.2), Color(1, 1, 1, 0)])
	p.emitting = true
	return p
