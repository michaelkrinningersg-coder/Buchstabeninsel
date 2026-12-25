extends Node
## Selbsttest „Wie viele sind in der Truhe?“: richtig, einmal falsch, zweimal falsch, waehrend des Zeigens tippen, Wiederholung.
## Aufruf: godot --path . -- --truhe --probe-truhe=/pfad/zum/ordner

var ordner := "user://"


func _ready() -> void:
	var s = get_parent()
	Stand.daten.schiff = {"teile": 12, "gebaut": 12}      # sonst geht es am Rundenende in die Werft
	Stand.daten.rechnen = {}
	for i in s.AUFGABEN:
		while s.phase != "zeigen" or s.aufgabe != i:
			await get_tree().process_frame
		if i in [1, 3]:
			await get_tree().create_timer(1.25 if i == 1 else 1.0).timeout
			await bild("r1_zeigen_%d" % i)
			if i == 1:
				s.tippen(Vector2(830, 940))
			else:
				while s.muenzen.size() > 0:
					await get_tree().process_frame
				await get_tree().create_timer(1.75).timeout
				await bild("r1_heraus")
		await _warte(s, "waehlen", i)
		await get_tree().create_timer(0.7).timeout
		if i in [0, 3]:
			await bild("r2_frage_%d" % i)
		print("AUFGABE ", i + 1, ": ", s.a, s.art, s.b, " Auswahl ", s.wahl.map(func(k: Klotz) -> String: return k.zeichen), " Truhe leer ", s.muenzen.is_empty())
		if i == 2:
			s._wiederholen()
			await _warte(s, "waehlen", i)
			await get_tree().create_timer(0.5).timeout
		for f in {1: 1, 5: 2, 4: 2}.get(i, 0):
			for k in s.wahl:
				if int(k.zeichen) != s.ergebnis:
					s.tippen(k.position - Vector2(0, 60))
					break
			await get_tree().create_timer(0.4).timeout
			if f == 1:
				while s.muenzen.size() < 3:
					await get_tree().process_frame
				await get_tree().create_timer(1.4).timeout
				await bild("r3_zusammen_%d" % i)
			else:
				await _warte(s, "waehlen", i)
				await get_tree().create_timer(0.5).timeout
		if s.phase == "waehlen":
			for k in s.wahl:
				if int(k.zeichen) == s.ergebnis:
					s.tippen(k.position - Vector2(0, 60))
					break
		await _warte(s, "geloest", i)
		while s.rechnung.size() < 5:
			await get_tree().process_frame
		await get_tree().create_timer(0.45).timeout
		await bild("r4_rechnung_%d" % i)
		print("AUFGABE ", i + 1, " geloest, Hilfen ", s.hilfen, " ok")
	while s.aufgabe < s.AUFGABEN:
		await get_tree().process_frame
	await get_tree().create_timer(0.8).timeout
	await bild("r5_geschafft")
	await _warte(s, "waehlen", 0)
	print("AUFGABE naechste Runde ", s._folge)
	for n in 300:                                          # viele Runden auslosen: nie ausserhalb von 1 bis 10
		for f in s._aufgaben_waehlen():
			var e: int = f[1] + f[2] if f[0] == "+" else f[1] - f[2]
			if e < 1 or e > 10 or f[1] > 10 or not FileAccess.file_exists("res://toene/sprache/%s_%d.ogg.import" % ["n_erst" if f[0] == "+" else "n_drin", f[1]]):
				print("FEHLT oder falsch: ", f)
	print("STAND ", JSON.stringify(Stand.daten.rechnen))
	print("PROBE FERTIG")
	get_tree().quit()


func _warte(s: Node, phase: String, nr: int) -> void:
	var t := 0.0
	while s.phase != phase or s.aufgabe != nr:
		await get_tree().process_frame
		t += get_process_delta_time()
		if t > 60.0:
			print("HAENGT in ", s.phase, " Aufgabe ", s.aufgabe, " statt ", phase, " ", nr)
			get_tree().quit(1)
			return


func bild(name_: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg("%s/%s.jpg" % [ordner, name_], 0.88)
