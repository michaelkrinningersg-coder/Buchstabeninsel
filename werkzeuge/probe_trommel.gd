extends Node
## Selbsttest der Fasstrommel: gemeinsam und allein, mit zu wenig und zu vielen Schlaegen.
## Aufruf: godot --path . -- --trommel --probe-trommel=/pfad/zum/ordner

var ordner := "user://"


func _ready() -> void:
	var s = get_parent()
	Stand.daten.schiff = {"teile": 12, "gebaut": 12}      # sonst geht es am Rundenende in die Werft
	for a in s.AUFGABEN:
		await _warte(s, "trommeln", a)
		await get_tree().create_timer(0.8).timeout
		if a in [0, 2]:
			await bild("t01_dran_%d" % a)
		if s.gemeinsam:
			await _schlagen(s, s.silben, a == 1)
		else:
			var fehler: int = {2: 1, 3: 3}.get(a, 0)
			for f in fehler:
				if s.gemeinsam:
					break
				await _schlagen(s, s.silben % 4 + 1 if f != 1 else maxi(s.silben - 1, 0) if s.silben > 1 else 3, false)
				await _warte(s, "pruefen", a)
				await get_tree().create_timer(0.5).timeout
				await _warte(s, "trommeln", a)
				await get_tree().create_timer(0.4).timeout
				await bild("t03_hilfe_%d_%d" % [a, f + 1])
			await _schlagen(s, s.silben, a == 4)
		await _warte(s, "geloest", a)
		await get_tree().create_timer(0.3).timeout
		await bild("t04_geloest_%d" % a)
		print("AUFGABE ", a + 1, " ", s.wort, " Silben ", s.silben, " gemeinsam ", s._folge[a][1], " Hilfen ", s.hilfen, " ok")
	while s.aufgabe < s.AUFGABEN:
		await get_tree().process_frame
	await get_tree().create_timer(0.8).timeout
	await bild("t05_geschafft")
	await _warte(s, "trommeln", 0)
	print("STAND ", JSON.stringify(Stand.daten.trommeln))
	print("PROBE FERTIG")
	get_tree().quit()


func _schlagen(s: Node, mal: int, bilder: bool) -> void:
	for i in mal:
		s.tippen(s.trommel.position + Vector2(0, -150))
		await get_tree().create_timer(0.16).timeout
		if bilder:
			await bild("t02_schlag_%d_%d" % [s.aufgabe, i + 1])
		await get_tree().create_timer(0.4).timeout


func _warte(s: Node, phase: String, nr: int) -> void:
	var t := 0.0
	while s.phase != phase or s.aufgabe != nr:
		await get_tree().process_frame
		t += get_process_delta_time()
		if t > 40.0:
			print("HAENGT in ", s.phase, " Aufgabe ", s.aufgabe, " statt ", phase, " ", nr)
			get_tree().quit(1)
			return


func bild(name_: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg("%s/%s.jpg" % [ordner, name_], 0.88)
