extends Node
## Film „Schatz aufteilen“: 5 auf zwei Wege verteilen, dann die fehlende Zahl nennen.
## Aufruf: godot --path . --write-movie x.avi --fixed-fps 30 -- --teilen --film-teilen


func _ready() -> void:
	var s = get_parent()
	seed(5)
	Stand.daten.teilen = {"3": {"allein": 0, "mit_hilfe": 0, "runden": 1}, "4": {"allein": 0, "mit_hilfe": 0, "runden": 1}}
	await get_tree().process_frame
	await get_tree().process_frame
	s._folge = ["teilen", "teilen", 2, 3, 4, 1]
	for i in 2:
		while s.phase != "teilen" or s.aufgabe != i:
			await get_tree().process_frame
		await _still()
		for n in 5:
			var m: Muenze = s.muenzen[n]
			await _ziehen(s, m, s.KISTE[0 if n < [3, 1][i] else 1] - Vector2(-20, 170))
			await get_tree().create_timer(0.22).timeout
	while s.phase != "waehlen":
		await get_tree().process_frame
	await _still()
	for k in s.wahl:
		if int(k.zeichen) == s.zahl - s.links:
			s.tippen(k.position - Vector2(0, 50))
			break
	while s.aufgabe < 3:
		await get_tree().process_frame
	get_tree().quit()


func _ziehen(s: Node, m: Muenze, nach: Vector2) -> void:
	var von := m.position
	s.tippen(von)
	for i in 15:
		var u := smoothstep(0.0, 1.0, (i + 1) / 15.0)
		s.ziehen(von.lerp(nach, u) + Vector2(0, -sin(u * PI) * 40.0))
		await get_tree().process_frame
	s.loslassen(nach)


func _still() -> void:
	var t := 0.0
	while t < 0.4:
		await get_tree().process_frame
		t = 0.0 if Sprecher.spricht() else t + get_process_delta_time()
