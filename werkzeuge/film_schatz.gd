extends Node
## Film der Schatzhoehle: gemeinsam die Drei, dann allein die Sieben (erst eine zu wenig).
## Aufruf: godot --path . --write-movie x.avi --fixed-fps 30 -- --schatz --film-schatz


func _ready() -> void:
	var s = get_parent()
	seed(5)
	await get_tree().process_frame
	await get_tree().process_frame
	s._folge[0] = [3, true]
	s._folge[1] = [7, false]
	for a in 2:
		while s.phase != "legen" or s.aufgabe != a:
			await get_tree().process_frame
		await _still()
		if a == 0:
			for i in 3:
				await _ziehen(s, s.HAUFEN + Vector2(-30 + i * 30, -14), s.mulde(i) + Vector2(20, 10))
				await get_tree().create_timer(0.65).timeout
		else:
			for i in 6:
				if i < 2:
					await _ziehen(s, s.HAUFEN + Vector2(-20 + i * 30, -10), s.mulde(i) + Vector2(20, 10))
					await get_tree().create_timer(0.25).timeout
				else:
					await _tipp(s, s.HAUFEN + Vector2(-40 + i * 16, -12))
			await get_tree().create_timer(0.4).timeout
			await _tipp(s, s.haken.position - Vector2(0, 70))
			while s.phase != "legen":
				await get_tree().process_frame
			await _still()
			await _ziehen(s, s.HAUFEN, s.mulde(6) + Vector2(20, 10))
			await get_tree().create_timer(0.7).timeout
			await _tipp(s, s.haken.position - Vector2(0, 70))
	while s.aufgabe < 2:
		await get_tree().process_frame
	await get_tree().create_timer(0.3).timeout
	get_tree().quit()


func _tipp(s: Node, p: Vector2) -> void:
	s.tippen(p)
	await get_tree().process_frame
	s.loslassen(p)
	await get_tree().create_timer(0.5).timeout


func _ziehen(s: Node, von: Vector2, nach: Vector2) -> void:
	s.tippen(von)
	for i in 20:
		var u := smoothstep(0.0, 1.0, (i + 1) / 20.0)
		s.ziehen(von.lerp(nach, u) + Vector2(0, -sin(u * PI) * 40.0))
		await get_tree().process_frame
	s.loslassen(nach)


func _still() -> void:
	var t := 0.0
	while t < 0.4:
		await get_tree().process_frame
		t = 0.0 if Sprecher.spricht() else t + get_process_delta_time()
