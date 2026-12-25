extends Node
## Selbsttest der Schatzhoehle: ziehen, antippen, zu viele, zu wenige, zweiter Finger, Muenze daneben fallen lassen.
## Aufruf: godot --path . -- --schatz --probe-schatz=/pfad/zum/ordner

var ordner := "user://"


func _ready() -> void:
	var s = get_parent()
	Stand.daten.schiff = {"teile": 12, "gebaut": 12}      # sonst geht es am Rundenende in die Werft
	Stand.daten.zahlen = {}
	for a in s.AUFGABEN:
		await _warte(s, "legen", a)
		await get_tree().create_timer(0.7).timeout
		if a in [0, 2]:
			await bild("m01_dran_%d" % a)
		if s.gemeinsam:
			for i in s.zahl:
				await _ziehen(s, s.HAUFEN, s.TABLETT - Vector2(randf_range(-300, 300), 200), a == 0 and i == 1)
				await get_tree().create_timer(0.5).timeout
		else:
			var plan: Array = {2: [s.zahl + 1, s.zahl], 3: [s.zahl - 2, s.zahl + 2, s.zahl - 1], 4: [s.zahl + 1, s.zahl + 2, s.zahl + 1]}.get(a, [s.zahl])
			for k in plan.size():
				if s.gemeinsam:
					break
				await _auf(s, plan[k])
				if k == 0 and a == 2:
					# daneben fallen lassen und eine Muenze mit zweitem Finger halten, waehrend der erste sie loslaesst
					await _ziehen(s, s.HAUFEN, Vector2(700, 300), false)
					await get_tree().create_timer(0.4).timeout
					print("AUFGABE daneben: auf dem Tablett ", s.liegt.size(), " erwartet ", plan[k])
				await bild("m02_gelegt_%d_%d" % [a, k])
				s.tippen(s.haken.position - Vector2(0, 60))
				s.loslassen(s.haken.position - Vector2(0, 60))
				await get_tree().create_timer(0.9).timeout
				if k == 0 and a == 5:
					await bild("m03_zaehlen")
				if s.liegt.size() != s.zahl:
					while s.phase == "pruefen":
						await get_tree().process_frame
					await get_tree().create_timer(0.5).timeout
					await bild("m04_hilfe_%d_%d" % [a, k + 1])
			if s.gemeinsam and s.phase == "legen":
				await _auf(s, s.zahl)
		await _warte(s, "geloest", a)
		await get_tree().create_timer(0.3).timeout
		await bild("m05_geloest_%d" % a)
		if a == 3:
			while not s.truhe.bild.texture.resource_path.contains("offen"):
				await get_tree().process_frame
			await get_tree().create_timer(0.7).timeout
			await bild("m06_in_die_truhe")
		print("AUFGABE ", a + 1, " Zahl ", s._folge[a][0], " gemeinsam ", s._folge[a][1], " Hilfen ", s.hilfen, " ok")
	while s.aufgabe < s.AUFGABEN:
		await get_tree().process_frame
	await get_tree().create_timer(0.8).timeout
	await bild("m07_geschafft")
	await _warte(s, "legen", 0)
	print("AUFGABE naechste Runde ", s._folge)
	print("STAND ", JSON.stringify(Stand.daten.zahlen))
	print("PROBE FERTIG")
	get_tree().quit()


## Muenzen hinzulegen (antippen) oder wegnehmen (antippen), bis es n sind.
func _auf(s: Node, n: int) -> void:
	while s.liegt.size() != n and s.phase == "legen":
		var p: Vector2 = s.HAUFEN if s.liegt.size() < n else s.liegt[0].position
		s.tippen(p)
		await get_tree().process_frame
		s.loslassen(p)
		await get_tree().create_timer(0.35).timeout


func _ziehen(s: Node, von: Vector2, nach: Vector2, foto: bool) -> void:
	s.tippen(von)
	for i in 8:
		s.ziehen(von.lerp(nach, (i + 1) / 8.0))
		await get_tree().process_frame
		if foto and i == 4:
			await bild("m01_ziehen")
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
