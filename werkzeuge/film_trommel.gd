extends Node
## Film der Fasstrommel: gemeinsam, dann allein (einmal zu wenig geschlagen).
## Aufruf: godot --path . --write-movie x.avi --fixed-fps 30 -- --trommel --film-trommel


func _ready() -> void:
	var s = get_parent()
	seed(11)
	await get_tree().process_frame
	await get_tree().process_frame
	s._folge[0] = ["banane", true]
	s._folge[1] = ["ameise", false]
	s._folge[2] = ["hund", false]
	for a in 3:
		while s.phase != "trommeln" or s.aufgabe != a:
			await get_tree().process_frame
		await _still()
		if a == 1:
			await _schlagen(s, 2)
			while s.phase == "trommeln":
				await get_tree().process_frame
			while s.phase != "trommeln":
				await get_tree().process_frame
			await _still()
		await _schlagen(s, s.silben)
	while s.phase != "geloest":
		await get_tree().process_frame
	await get_tree().create_timer(2.6).timeout
	get_tree().quit()


func _schlagen(s: Node, mal: int) -> void:
	for i in mal:
		s.tippen(s.trommel.position + Vector2(-40 + 40 * i, -245))
		await get_tree().create_timer(0.62).timeout


func _still() -> void:
	var t := 0.0
	while t < 0.4:
		await get_tree().process_frame
		t = 0.0 if Sprecher.spricht() else t + get_process_delta_time()
