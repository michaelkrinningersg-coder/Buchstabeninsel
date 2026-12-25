extends Node
## Selbsttest des Fernrohr-Spiels: spielt eine ganze Runde mit Fehlern, Hilfen und richtigen Antworten.
## Aufruf: godot --path . -- --fernrohr --probe-fernrohr=/pfad/zum/ordner

var ordner := "user://"


func _ready() -> void:
	var s = get_parent()
	Stand.daten.schiff = {"teile": 12, "gebaut": 12}      # sonst geht es am Rundenende in die Werft
	var buchstabe := 0
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--buchstabe="):
			buchstabe = s.ZIELE.keys().find(a.trim_prefix("--buchstabe="))
	await _warte_auf(s, "wahl")
	await get_tree().create_timer(1.2).timeout
	await bild("f01_wahl")
	s.tippen(s.wahl[buchstabe].global_position)
	for a in s.AUFGABEN:
		await _warte_auf(s, "frage")
		await get_tree().create_timer(0.8).timeout
		if a == 0:
			await bild("f02_frage")
		assert(s.aufgabe == a)
		var fehler: int = [3, 0, 1, 0, 2, 0][a]
		for f in fehler:
			var i := 0
			while i == s.richtig or s.linsen[i].gedimmt:
				i += 1
				if i > 2:
					break
			if i > 2:
				break
			s.tippen(s.linsen[i].global_position)
			await get_tree().create_timer(1.6).timeout
			await bild("f03_hilfe_%d_%d" % [a, f + 1])
		s.tippen(s.linsen[s.richtig].global_position)
		await get_tree().create_timer(0.5).timeout
		print("AUFGABE ", a + 1, " ", s.linsen[s.richtig].wort, " Hilfen ", s.hilfen, " ", "ok" if s.phase == "geloest" else "FEHLT")
		if a in [0, 3]:
			await bild("f04_geloest_%d" % a)
	await get_tree().create_timer(1.0).timeout
	while s.aufgabe < s.AUFGABEN:
		await get_tree().process_frame
	await get_tree().create_timer(0.7).timeout
	await bild("f05_geschafft")
	await _warte_auf(s, "wahl")
	await get_tree().create_timer(1.0).timeout
	await bild("f06_wieder_wahl")
	print("STAND ", JSON.stringify(Stand.daten))
	print("PROBE FERTIG")
	get_tree().quit()


func _warte_auf(s: Node, phase: String) -> void:
	var t := 0.0
	while s.phase != phase:
		await get_tree().process_frame
		t += get_process_delta_time()
		if t > 40.0:
			print("HAENGT in ", s.phase, " statt ", phase)
			get_tree().quit(1)
			return


func bild(name_: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg("%s/%s.jpg" % [ordner, name_], 0.88)
