extends Node
## Selbsttest: tippt alles der Reihe nach an und speichert Bilder.
## Aufruf: godot --path . -- --probe=/pfad/zum/ordner

var ordner := "user://"


func _ready() -> void:
	var s = get_parent()
	await get_tree().create_timer(0.6).timeout
	await bild("01_ruhe")
	var plan := [
		["02_drache_winkt", Vector2(470, 700), 0.5],
		["03_roboter_freut_sich", Vector2(1530, 760), 0.35],
		["04_pinguin_huepft", Vector2(1120, 900), 0.3],
		["05_truhe", s.truhe.position - Vector2(0, 60), 0.35],
		["06_affe", s.fass.position - Vector2(0, 60), 0.9],
		["07_muschel", s.muschel.position - Vector2(0, 40), 0.35],
		["08_delfin", s.ort(860, 360), 0.62],
		["09_wasserfall", s.ort(680, 260), 1.2],
		["10_papagei", s.papagei.position - Vector2(0, 40), 1.1],
		["11_palme", Vector2(72, 300), 0.45],
		["12_krebs", s.krebs.position - Vector2(0, 40), 0.7],
		["13_drache_fliegt", Vector2(470, 700), 1.0],
		["14_pinguin_rutscht", Vector2(1120, 900), 0.85],
		["16_roboter_winkt", Vector2(1530, 760), 0.45],
	]
	for p in plan:
		s.tippen(p[1])
		await get_tree().create_timer(p[2]).timeout
		await bild(p[0])
		await get_tree().create_timer(3.4 if p[0].begins_with("04") or p[0].begins_with("10") else 1.0).timeout
	for f in [s.drache, s.roboter, s.pinguin]:
		for i in 3:
			while f.beschaeftigt:
				await get_tree().process_frame
			f._einfall_spielen()
			await get_tree().create_timer(0.12).timeout
			var vorher: int = f._runde
			f.antippen()
			print("UNTERBRECHEN ", f.get_script().get_global_name(), ": ", "ok" if f._runde == vorher + 1 else "FEHLT")
			await get_tree().create_timer(0.2).timeout
	# echte Eingaben: Fingertipp und Mausklick muessen beide ankommen
	for art in ["finger", "maus"]:
		var ziel: Ding = s.truhe if art == "finger" else s.muschel
		var p: Vector2 = get_viewport().get_screen_transform() * (ziel.position - Vector2(0, 50))
		var e: InputEvent = InputEventScreenTouch.new() if art == "finger" else InputEventMouseButton.new()
		e.position = p
		e.pressed = true
		if art == "maus":
			e.button_index = MOUSE_BUTTON_LEFT
		Input.parse_input_event(e)
		await get_tree().create_timer(0.3).timeout
		print("EINGABE ", art, ": ", "ok" if ziel.beschaeftigt else "FEHLT")
	# das Schiff zuletzt: es fuehrt in die Werft, diese Szene endet damit
	print("SCHIFF ", "ok" if s.schiff.getroffen(Vector2(560, 380)) else "FEHLT")
	for n in [4, 12]:
		s.schiff.setze(n)
		await bild("17_schiff_%d" % n)
	print("PROBE FERTIG")
	get_tree().quit()


func bild(name_: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg("%s/%s.jpg" % [ordner, name_], 0.88)
