extends Node
## Spielt den Anfang einer Runde fuer einen Film: Buchstabe waehlen, richtig, einmal falsch mit Hilfe, richtig.
## Aufruf: godot --path . --write-movie x.avi --fixed-fps 24 -- --fernrohr --film-fernrohr


func _ready() -> void:
	var s = get_parent()
	await _warte(s, "wahl", 2.6)
	s.tippen(s.linsen[0].global_position)
	for a in 4:
		await _warte(s, "frage", 1.0)
		if a == 1:
			var i := 0 if s.richtig != 0 else 1
			s.tippen(s.linsen[i].global_position)
			await get_tree().create_timer(5.5).timeout
		s.tippen(s.linsen[s.richtig].global_position)
		await get_tree().create_timer(1.0).timeout
	await get_tree().create_timer(3.0).timeout
	get_tree().quit()


func _warte(s: Node, phase: String, dann: float) -> void:
	while s.phase != phase:
		await get_tree().process_frame
	var still := 0.0                                  # erst weiter, wenn fertig gesprochen ist
	while still < dann:
		await get_tree().process_frame
		still = 0.0 if Sprecher.spricht() else still + get_process_delta_time()
