extends Node
## Selbsttest „Schatz aufteilen“: ziehen, antippen, herausholen, gleicher Weg noch einmal, daneben fallen lassen, Fragen richtig und falsch.
## Aufruf: godot --path . -- --teilen --probe-teilen=/pfad/zum/ordner

var ordner := "user://"


func _ready() -> void:
	var s = get_parent()
	Stand.daten.schiff = {"teile": 12, "gebaut": 12}      # sonst geht es am Rundenende in die Werft
	Stand.daten.teilen = {"3": {"allein": 0, "mit_hilfe": 0, "runden": 1}, "4": {"allein": 0, "mit_hilfe": 0, "runden": 1}}
	var wege := [3, 1, 4, 0]                               # Zahl ist 5, der vierte Weg legt alles in eine Kiste
	for i in s.AUFGABEN:
		if s._folge.is_empty() or s._folge[i] is String:
			await _warte(s, "teilen", i)
			await get_tree().create_timer(0.7).timeout
			if i == 0:
				await bild("v0_dran")
				# daneben fallen lassen, eine hinein und wieder heraus
				var m: Muenze = s.muenzen[0]
				await _ziehen(s, m, Vector2(900, 200))
				await get_tree().create_timer(0.4).timeout
				await _ziehen(s, m, s.KISTE[1] - Vector2(0, 150))
				await get_tree().create_timer(0.6).timeout
				s.tippen(s.KISTE[1] - Vector2(0, 80))
				await get_tree().create_timer(0.6).timeout
				print("AUFGABE nach dem Herausholen: ", s.inhalt[0].size(), " und ", s.inhalt[1].size(), ", sichtbar ", s.muenzen.filter(func(x: Muenze) -> bool: return x.visible).size())
			if i == 1:
				for n in 2:                                    # zweimal derselbe Weg
					await _verteilen(s, 3, false)
					await get_tree().create_timer(1.5).timeout
					await _warte(s, "teilen", i)
					await get_tree().create_timer(0.5).timeout
					await bild("v2_schon_da_%d" % n)
				print("AUFGABE Vorgabe ", s.vorgabe)
			await _verteilen(s, wege[i], i == 0)
		else:
			await _warte(s, "waehlen", i)
			await get_tree().create_timer(0.6).timeout
			await bild("v3_frage_%d" % i)
			print("AUFGABE Frage: ", s.zahl, " links ", s.links, " Auswahl ", s.wahl.map(func(k: Klotz) -> String: return k.zeichen))
			for f in (2 if i == 5 else 0):
				for k in s.wahl:
					if int(k.zeichen) != s.zahl - s.links:
						s.tippen(k.position - Vector2(0, 50))
						break
				await get_tree().create_timer(0.4).timeout
				if f == 0:
					await _warte(s, "waehlen", i)
					await get_tree().create_timer(0.4).timeout
			if s.phase == "waehlen":
				for k in s.wahl:
					if int(k.zeichen) == s.zahl - s.links:
						s.tippen(k.position - Vector2(0, 50))
						break
		await _warte(s, "geloest", i)
		while s.rechnung.size() < 5:
			await get_tree().process_frame
		await get_tree().create_timer(0.45).timeout
		await bild("v4_rechnung_%d" % i)
		print("AUFGABE ", i + 1, " ", s.zahl, " = ", s.links, " + ", s.zahl - s.links, " Hilfen ", s.hilfen, " ok")
	while s.aufgabe < s.AUFGABEN:
		await get_tree().process_frame
	await get_tree().create_timer(0.8).timeout
	await bild("v5_geschafft")
	await _warte(s, "teilen", 0)
	print("AUFGABE naechste Runde Zahl ", s.zahl, " ", s._folge)
	s.zahl = 10
	s._auslegen()
	await get_tree().create_timer(0.8).timeout
	s._dran()
	await _verteilen(s, 6, false)
	while s.rechnung.size() < 5:
		await get_tree().process_frame
	await get_tree().create_timer(0.45).timeout
	await bild("v6_zehn")
	print("STAND ", JSON.stringify(Stand.daten.teilen))
	print("PROBE FERTIG")
	get_tree().quit()


func _verteilen(s: Node, links: int, foto: bool) -> void:
	for i in s.zahl:
		var m: Muenze = s.muenzen[i]
		var ziel: Vector2 = s.KISTE[0 if i < links else 1] - Vector2(randf_range(-60, 60), 160)
		await _ziehen(s, m, ziel)
		await get_tree().create_timer(0.18).timeout
		if foto and i == 3:
			await get_tree().create_timer(0.3).timeout
			await bild("v1_unterwegs")


func _ziehen(s: Node, m: Muenze, nach: Vector2) -> void:
	var von := m.position
	s.tippen(von)
	for i in 6:
		s.ziehen(von.lerp(nach, (i + 1) / 6.0))
		await get_tree().process_frame
	s.loslassen(nach)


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
