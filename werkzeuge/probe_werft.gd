extends Node
## Selbsttest der Werft: baut alle zwoelf Teile an (gezogen, angetippt, danebengelegt) und faehrt dann aus.
## Aufruf: godot --path . -- --werft --probe-werft=/pfad/zum/ordner

var ordner := "user://"


func _ready() -> void:
	var s = get_parent()
	Stand.daten.schiff = {"teile": 12, "gebaut": 0}
	s.schiff.setze(0)
	s._regal_zeigen(0)
	for i in 12:
		await _warte(s, "ziehen", i)
		await get_tree().create_timer(0.55).timeout
		await bild("w%02d_platz" % (i + 1))
		var ziel: Vector2 = s.schiff.teil_ort(i)
		if i == 3:
			s.tippen(s.teil.position)
			s.loslassen()
		else:
			if i == 1:
				s.tippen(s.teil.position)
				s.ziehen(Vector2(1300, 300))
				s.loslassen()
				await get_tree().create_timer(0.7).timeout
				print("DANEBEN Phase ", s.phase, " Abstand ", s.teil.position.distance_to(s.TEIL_ORT) < 40.0)
			var von: Vector2 = s.teil.position
			s.tippen(von)
			for k in 12:
				if s.phase != "ziehen":
					break
				s.ziehen(von.lerp(ziel, (k + 1) / 12.0))
				await get_tree().create_timer(0.03).timeout
				if k == 7 and i in [0, 8]:
					await bild("w%02d_zieht" % (i + 1))
		while s.phase == "ziehen":
			await get_tree().process_frame
		if i in [0, 6]:
			await get_tree().create_timer(0.55).timeout
			await bild("w%02d_hammer" % (i + 1))
		while Stand.schiff().gebaut <= i:
			await get_tree().process_frame
		await get_tree().create_timer(0.5).timeout
		await bild("w%02d_fertig" % (i + 1))
		print("TEIL ", i + 1, " ", Schiff.TEILE[i], " ok")
	print("PROBE FERTIG")
	get_tree().quit()


func _warte(s: Node, phase: String, nr: int) -> void:
	var t := 0.0
	while s.phase != phase or s.nr != nr:
		await get_tree().process_frame
		t += get_process_delta_time()
		if t > 40.0:
			print("HAENGT in ", s.phase, " Teil ", s.nr, " statt ", phase, " ", nr)
			get_tree().quit(1)
			return


func bild(name_: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg("%s/%s.jpg" % [ordner, name_], 0.88)
