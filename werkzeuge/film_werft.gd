extends Node
## Film der Werft: zieht die naechsten Teile an ihren Platz.
## Aufruf: godot --path . --write-movie x.avi --fixed-fps 30 res://szenen/werft.tscn -- --film-werft --ab=2 --bis=4


func _ready() -> void:
	var s = get_parent()
	seed(4)
	var ab := 0
	var bis := 12
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--ab="):
			ab = int(a.trim_prefix("--ab="))
		if a.begins_with("--bis="):
			bis = int(a.trim_prefix("--bis="))
	Stand.daten.schiff = {"teile": bis, "gebaut": ab}
	Stand.weiter = "" if bis == 12 else "res://szenen/fernrohr.tscn"
	s.schiff.setze(ab)
	s._regal_zeigen(ab)
	for i in range(ab, bis):
		while s.phase != "ziehen" or s.nr != i:
			await get_tree().process_frame
		await get_tree().create_timer(1.9).timeout
		var von: Vector2 = s.teil.position + Vector2(10, 10)
		var ziel: Vector2 = s.schiff.teil_ort(i)
		s.tippen(von)
		var t := 0.0
		while s.phase == "ziehen":
			await get_tree().process_frame
			t = minf(t + get_process_delta_time() / 1.1, 1.0)
			s.ziehen(von.lerp(ziel, smoothstep(0.0, 1.0, t)) + Vector2(0, -sin(t * PI) * 60.0))
		while s.phase == "bauen":
			await get_tree().process_frame
	if bis == 12:
		return                                  # das Schiff laeuft aus, die Szene wechselt von selbst
	while s.phase != "frei":
		await get_tree().process_frame
	await get_tree().create_timer(0.8).timeout
	for i in [bis - 1, 0]:
		s.tippen(s.schiff.teil_ort(i))
		await get_tree().create_timer(2.4).timeout
	get_tree().quit()
