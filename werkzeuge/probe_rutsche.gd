extends Node
## Selbsttest der Silbenrutsche: zieht, tippt, macht Fehler und spielt eine ganze Runde.
## Aufruf: godot --path . -- --rutsche --probe-rutsche=/pfad/zum/ordner

var ordner := "user://"


func _ready() -> void:
	var s = get_parent()
	for w in OS.get_cmdline_user_args():                  # --silben=JA,SCHU,MAU: alle anderen gelten schon als geuebt
		if w.begins_with("--silben="):
			for k in s.WORT:
				Stand.silbe(k).runden = 0 if k in w.trim_prefix("--silben=").split(",") else 9
	Stand.daten.schiff = {"teile": 12, "gebaut": 12}      # sonst geht es am Rundenende in die Werft
	for a in s.AUFGABEN:
		await _warte(s, ["rutschen", "finden"], a)
		await get_tree().create_timer(0.7).timeout
		var art: String = s._folge[a][0]
		if art == "rutschen":
			if a == 0:
				await bild("r01_start")
				await _ziehen(s, true)
			elif a == 1:
				s.tippen(s.pinguin.global_position + Vector2(0, -60))      # nur antippen: rutscht von allein
				await get_tree().create_timer(0.1).timeout
				s.loslassen()
				await get_tree().create_timer(1.2).timeout
				await bild("r03_allein")
			else:
				await _ziehen(s, false)
			await _warte(s, ["geloest"], a)
			await get_tree().create_timer(0.9).timeout
			await bild("r04_fertig_%d" % a)
		else:
			await bild("r05_frage_%d" % a)
			var fehler: int = {2: 0, 4: 1, 5: 3}[a]
			for f in fehler:
				var i := -1
				for k in s.tafeln.size():
					if s.tafeln[k].text != s.silbe and not s.tafeln[k].gedimmt:
						i = k
				if i < 0:
					break
				s.tippen(s.tafeln[i].global_position + Vector2(0, -60))
				await get_tree().create_timer(1.0).timeout
				await bild("r06_hilfe_%d_%d" % [a, f + 1])
				await get_tree().create_timer(2.2).timeout
			for k in s.tafeln.size():
				if s.tafeln[k].text == s.silbe:
					s.tippen(s.tafeln[k].global_position + Vector2(0, -60))
					break
			await get_tree().create_timer(1.2).timeout
			await bild("r07_gefunden_%d" % a)
		print("AUFGABE ", a + 1, " ", art, " ", s.silbe, " Hilfen ", s.hilfen, " ", "ok" if s.phase in ["geloest", "zusammen"] else "FEHLT " + s.phase)
	while s.aufgabe < s.AUFGABEN:
		await get_tree().process_frame
	await get_tree().create_timer(0.8).timeout
	await bild("r08_geschafft")
	await _warte(s, ["rutschen"], 0)
	print("STAND ", JSON.stringify(Stand.daten.silben))
	print("PROBE FERTIG")
	get_tree().quit()


func _ziehen(s: Node, bilder: bool) -> void:
	s.tippen(s.weg.sample_baked(s.VORSPRUNG * 0.5) + Vector2(0, -50))
	var n := 40
	for i in n + 1:
		s.ziehen(s.weg.sample_baked(lerpf(s.VORSPRUNG * 0.5, s.weg.get_baked_length(), i / float(n))) + Vector2(0, -50))
		await get_tree().create_timer(0.05).timeout
		if bilder and i == n / 2:
			await bild("r02_unterwegs")
		if s.phase != "rutschen":
			break
	s.loslassen()


func _warte(s: Node, phasen: Array, nr: int) -> void:
	var t := 0.0
	while not (s.phase in phasen and s.aufgabe == nr):
		await get_tree().process_frame
		t += get_process_delta_time()
		if t > 40.0:
			print("HAENGT in ", s.phase, " Aufgabe ", s.aufgabe, " statt ", phasen, nr)
			get_tree().quit(1)
			return


func bild(name_: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg("%s/%s.jpg" % [ordner, name_], 0.88)
