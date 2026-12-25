extends Node
## Film vom Schreiben im Sand: vormachen, nachspuren, Punkte, frei.
## Aufruf: godot --path . --write-movie x.avi --fixed-fps 30 res://szenen/schreiben.tscn -- --film-schreiben

var _t := 0.0


func _ready() -> void:
	var s = get_parent()
	seed(5)
	var z := "S"
	var kurz := false
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--buchstabe="):
			z = a.trim_prefix("--buchstabe=")
		kurz = kurz or a == "--kurz"
	while s.phase != "wahl":
		await get_tree().process_frame
	await get_tree().create_timer(0.3).timeout
	while Sprecher.spricht():
		await get_tree().process_frame
	await get_tree().create_timer(0.4).timeout
	if "--wechsel" in OS.get_cmdline_user_args():
		s.tippen(s.WECHSEL)
		await get_tree().create_timer(0.6).timeout
		while s.phase != "wahl":
			await get_tree().process_frame
		await get_tree().create_timer(0.8).timeout
		while Sprecher.spricht():
			await get_tree().process_frame
		await get_tree().create_timer(0.3).timeout
	for k in s.wahl:
		if k.zeichen == z:
			s.tippen(k.position - Vector2(0, 90))
	while s._folge.is_empty():
		await get_tree().process_frame
	s._folge = [1] if kurz else ([1, 3] if z.is_valid_int() else [1, 2, 3])
	for a in s._folge.size():
		while s.phase != "schreiben" or s.aufgabe != a:
			await get_tree().process_frame
		await _still()
		await _schreiben(s, a == 0 and not kurz)
	if kurz:
		await get_tree().create_timer(3.0).timeout
		get_tree().quit()
		return
	while s.welle.front < 1100.0:
		await get_tree().process_frame
	await get_tree().create_timer(1.1).timeout
	get_tree().quit()


func _schreiben(s: Node, verlassen: bool) -> void:
	for i in s.spur.wege.size():
		var w: PackedVector2Array = s.spur.wege[i]
		await get_tree().create_timer(0.35).timeout
		s.tippen(s.ORT + w[0], 0)
		var weg := 0.0
		while s.phase == "schreiben" and s.spur.strich == i:
			await get_tree().process_frame
			var dt := get_process_delta_time()
			_t += dt
			weg += dt * 520.0
			var k := mini(int(weg / 6.0), w.size() - 1)
			var p: Vector2 = s.ORT + w[k] + Vector2(sin(_t * 5.0) * 13.0, cos(_t * 4.0) * 11.0)
			if verlassen and k > w.size() * 0.55:
				verlassen = false
				s.ziehen(p + Vector2(170, 30), 0)
				await get_tree().create_timer(2.6).timeout
				s.tippen(s.ORT + s.spur.naechster_punkt(), 0)
				weg = s.spur.stand[i]
				continue
			s.ziehen(p, 0)
			if weg > w.size() * 6.0 + 200.0:
				break


func _still() -> void:
	var t := 0.0
	while t < 0.3:
		await get_tree().process_frame
		t = 0.0 if Sprecher.spricht() else t + get_process_delta_time()
