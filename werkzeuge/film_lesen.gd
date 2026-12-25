extends Node
## Film der Flaschenpost: schieben und hoeren, dann allein lesen (einmal falsch gewaehlt).
## Aufruf: godot --path . --write-movie x.avi --fixed-fps 30 res://szenen/lesen.tscn -- --film-lesen


func _ready() -> void:
	var s = get_parent()
	seed(8)
	await get_tree().process_frame
	await get_tree().process_frame
	s._folge = [["limo", true], ["salami", true], ["mama", true], ["limo", false], ["mama", false], ["salami", false]]
	var kurz := "--kurz" in OS.get_cmdline_user_args()
	if kurz:
		s._folge[0] = ["papa", true]
		s._naechste()
	for a in ([0] if kurz else [0, 1, 3]):
		while s.phase != "flasche" or s.aufgabe != a:
			await get_tree().process_frame
		await get_tree().create_timer(0.9).timeout
		await _still()
		s.tippen(s.flasche.position + Vector2(0, -150))
		if s.gemeinsam:
			while s.phase != "schieben":
				await get_tree().process_frame
			await _still()
			if a == 0:
				for i in 2:
					s.tippen(s.gruppen[i].position + Vector2(0, -50))
					s._finger = -1
					await get_tree().create_timer(0.9).timeout
			for g in s.silben.size() - 1:
				var von: Vector2 = s.gruppen[g + 1].position + Vector2(0, -50)
				s.tippen(von)
				var x := 0.0
				while s.phase == "schieben" and not s._fest[g]:
					await get_tree().process_frame
					x -= 260.0 * get_process_delta_time()
					s.ziehen(von + Vector2(x, 0))
				s.loslassen()
				await get_tree().create_timer(0.5).timeout
		while s.phase != "waehlen":
			await get_tree().process_frame
		await _still()
		await get_tree().create_timer(0.5).timeout
		if a == 3:
			s.tippen(s.linsen[(s.richtig + 1) % 3].position)
			await get_tree().create_timer(0.5).timeout
			while s.phase != "waehlen":
				await get_tree().process_frame
			await get_tree().create_timer(0.7).timeout
		s.tippen(s.linsen[s.richtig].position)
		if a == 1:
			# die dritte gemeinsame Aufgabe ueberspringen
			while s.aufgabe != 2:
				await get_tree().process_frame
			s.phase = "start"
			Sprecher.still()
			s.aufgabe = 3
			s._naechste()
	while s.phase == "geloest" and s.aufgabe == (0 if kurz else 3):
		await get_tree().process_frame
	get_tree().quit()


func _still() -> void:
	var t := 0.0
	while t < 0.35:
		await get_tree().process_frame
		t = 0.0 if Sprecher.spricht() else t + get_process_delta_time()
