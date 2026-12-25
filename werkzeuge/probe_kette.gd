extends Node
## Selbsttest des Wegs: Runde geschafft -> Werft -> Teil anbauen -> weiterspielen, am Ende laeuft das Schiff aus.
## Aufruf: godot --path . -- --probe-kette=/pfad/zum/ordner


var ordner := "user://"


func _ready() -> void:
	Stand.daten.schiff = {"teile": 0, "gebaut": 0}
	var n := 0
	for spiel in ["fernrohr", "rutsche", "trommel", "lesen", "schreiben", "schatz", "truhe", "teilen", "trommel"]:
		if spiel == "trommel" and n == 8:
			Stand.daten.schiff = {"teile": 11, "gebaut": 11}
		get_tree().change_scene_to_file("res://szenen/%s.tscn" % spiel)
		await _szene(spiel)
		await get_tree().create_timer(0.5).timeout
		get_tree().current_scene.phase = "geloest"
		get_tree().current_scene._runde_fertig()
		await _szene("werft")
		var w: Node = get_tree().current_scene
		while w.phase != "ziehen":
			await get_tree().process_frame
		w.tippen(w.teil.position)
		w.loslassen()
		if n == 8:
			break
		while w.phase != "frei":
			await get_tree().process_frame
		await get_tree().create_timer(0.3).timeout
		if n == 0:
			await bild("k0_weiter")
		print("AUFGABE Kette ", spiel, " Teile ", Stand.schiff(), " Weiter-Knopf ", w.weiter.visible)
		w.tippen(w.weiter.position - Vector2(0, 90))
		await _szene(spiel)
		print("AUFGABE zurueck in ", spiel, " ok")
		n += 1
	await _szene("auslaufen")
	print("AUFGABE laeuft aus ok")
	await _szene("strand")
	print("AUFGABE Strand ", Stand.schiff(), " ok")
	await get_tree().create_timer(0.5).timeout
	await bild("k1_strand")
	print("PROBE FERTIG")
	get_tree().quit()


func _szene(name_: String) -> void:
	var t := 0.0
	while get_tree().current_scene == null or get_tree().current_scene.scene_file_path != "res://szenen/%s.tscn" % name_:
		await get_tree().process_frame
		t += get_process_delta_time()
		if t > 40.0:
			print("HAENGT, erwartet ", name_)
			get_tree().quit(1)
			return


func bild(name_: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg("%s/%s.jpg" % [ordner, name_], 0.88)
