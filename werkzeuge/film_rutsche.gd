extends Node
## Film der Silbenrutsche: MA ziehen, MO antippen, dann finden (einmal falsch).
## Aufruf: godot --path . --write-movie x.avi --fixed-fps 20 -- --rutsche --film-rutsche


func _ready() -> void:
	var s = get_parent()
	for w in OS.get_cmdline_user_args():                  # --silben=JA,SCHU,MAU: alle anderen gelten schon als geuebt
		if w.begins_with("--silben="):
			for k in s.WORT:
				Stand.silbe(k).runden = 0 if k in w.trim_prefix("--silben=").split(",") else 9
	seed(4)
	await _warte(s, "rutschen", 0)
	while Sprecher.spricht() or s._zeiger.modulate.a < 0.5:
		await get_tree().process_frame
	await get_tree().create_timer(1.9).timeout
	s.tippen(s.weg.sample_baked(s.VORSPRUNG * 0.5) + Vector2(0, -50))
	for i in 57:
		s.ziehen(s.weg.sample_baked(lerpf(s.VORSPRUNG * 0.5, s.weg.get_baked_length(), i / 52.0)) + Vector2(0, -50))
		await get_tree().create_timer(0.05).timeout
	s.loslassen()
	if "--kurz" in OS.get_cmdline_user_args():
		await _warte(s, "geloest", 0)
		await get_tree().create_timer(2.6).timeout
		get_tree().quit()
		return
	await _warte(s, "rutschen", 1)
	await get_tree().create_timer(3.4).timeout
	s.tippen(s.pinguin.global_position + Vector2(0, -60))
	await get_tree().create_timer(0.1).timeout
	s.loslassen()
	await _warte(s, "finden", 2)
	await get_tree().create_timer(0.5).timeout
	await _still()
	var falsch: int = 0 if s.tafeln[0].text != s.silbe else 1
	s.tippen(s.tafeln[falsch].global_position + Vector2(0, -60))
	await get_tree().create_timer(1.0).timeout
	await _still()
	s.tippen(s.tafeln[1 - falsch].global_position + Vector2(0, -60))
	await get_tree().create_timer(1.0).timeout
	while s.aufgabe < 3:
		await get_tree().process_frame
	get_tree().quit()


func _still() -> void:
	var t := 0.0
	while t < 0.7:
		await get_tree().process_frame
		t = 0.0 if Sprecher.spricht() else t + get_process_delta_time()


func _warte(s: Node, phase: String, nr: int) -> void:
	while s.phase != phase or s.aufgabe != nr:
		await get_tree().process_frame
