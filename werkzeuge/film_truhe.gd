extends Node
## Film „Wie viele sind in der Truhe?“: 3 + 2 (erst falsch, dann richtig) und 5 - 2.
## Aufruf: godot --path . --write-movie x.avi --fixed-fps 30 -- --truhe --film-truhe


func _ready() -> void:
	var s = get_parent()
	seed(5)
	await get_tree().process_frame
	await get_tree().process_frame
	s._folge[0] = ["+", 3, 2, false]
	s._folge[1] = ["-", 5, 2, false]
	for i in 2:
		while s.phase != "waehlen" or s.aufgabe != i:
			await get_tree().process_frame
		await _still()
		if i == 0:
			_tippe(s, s.wahl.map(func(k: Klotz) -> int: return int(k.zeichen)).filter(func(z: int) -> bool: return z != s.ergebnis)[0])
			while s.phase != "waehlen":
				await get_tree().process_frame
			await _still()
		_tippe(s, s.ergebnis)
	while s.aufgabe < 2:
		await get_tree().process_frame
	await get_tree().create_timer(0.3).timeout
	get_tree().quit()


func _tippe(s: Node, zahl: int) -> void:
	for k in s.wahl:
		if int(k.zeichen) == zahl:
			s.tippen(k.position - Vector2(0, 66))
			return


func _still() -> void:
	var t := 0.0
	while t < 0.5:
		await get_tree().process_frame
		t = 0.0 if Sprecher.spricht() else t + get_process_delta_time()
