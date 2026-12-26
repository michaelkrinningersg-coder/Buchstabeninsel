extends Node
## Selbsttest der Flaschenpost: schieben, nur tippen, falsch waehlen, allein lesen.
## Aufruf: godot --path . -- --lesen --probe-lesen=/pfad/zum/ordner

var ordner := "user://"


func _ready() -> void:
	var s = get_parent()
	Stand.daten.schiff = {"teile": 12, "gebaut": 12}      # sonst geht es am Rundenende in die Werft
	Stand.daten.woerter = {}
	for w in s.STUFEN[0]:
		Stand.eintrag("woerter", w).allein = 1
	await get_tree().process_frame
	await get_tree().process_frame
	s._folge = [["auto", true], ["eimer", true], ["jojo", true], ["leiter", false], ["seife", false], ["zebra", false]]
	for a in s.AUFGABEN:
		await _warte(s, "flasche", a)
		await get_tree().create_timer(0.7).timeout
		if a == 0:
			await bild("l0_flasche")
		s.tippen(s.flasche.position + Vector2(0, -150))
		await get_tree().create_timer(0.45).timeout
		if a == 0:
			await bild("l0_brief")
		if s.gemeinsam:
			await _warte(s, "schieben", a)
			await get_tree().create_timer(0.3).timeout
			await bild("l%d_schieben" % a)
			if a == 2:
				for i in s.gruppen.size():
					s.tippen(s.gruppen[i].position + Vector2(0, -50))
					await get_tree().create_timer(0.1).timeout
					s.loslassen()
					await get_tree().create_timer(0.5).timeout
			else:
				for g in s.silben.size() - 1:
					var von: Vector2 = s.gruppen[g + 1].position + Vector2(0, -50)
					s.tippen(von)
					for k in 12:
						s.ziehen(von + Vector2(-20.0 * (k + 1), 0))
						await get_tree().create_timer(0.02).timeout
					s.loslassen()
		await _warte(s, "waehlen", a)
		await get_tree().create_timer(0.7).timeout
		await bild("l%d_waehlen" % a)
		for f in {1: 1, 4: 2}.get(a, 0):
			for i in 3:
				if i != s.richtig and not s.linsen[i].gedimmt:
					s.tippen(s.linsen[i].position)
					break
			await get_tree().create_timer(0.3).timeout
			await _warte(s, "waehlen", a)
			await get_tree().create_timer(0.3).timeout
			await bild("l%d_hilfe_%d" % [a, f + 1])
		s.tippen(s.linsen[s.richtig].position)
		await _warte(s, "geloest", a)
		await get_tree().create_timer(0.5).timeout
		await bild("l%d_geloest" % a)
		print("AUFGABE ", a + 1, " ", s.wort, " gemeinsam ", s.gemeinsam, " Hilfen ", s.hilfen, " ok")
	print("STAND ", JSON.stringify(Stand.daten.woerter), " ", Stand.daten.album.keys())
	while s.aufgabe < s.AUFGABEN:
		await get_tree().process_frame
	await get_tree().create_timer(0.6).timeout
	await bild("l9_geschafft")
	print("PROBE FERTIG")
	get_tree().quit()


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
