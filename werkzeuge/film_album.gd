extends Node
## Film des Sammelalbums: neue Bilder werden eingeklebt, dann blaettern und antippen.
## Aufruf: godot --path . --write-movie x.avi --fixed-fps 30 res://szenen/album.tscn -- --film-album


func _ready() -> void:
	var s = get_parent()
	Stand.daten.album = {}
	if "--neu" in OS.get_cmdline_user_args():
		for w in ["schaf", "schuh", "schlange", "schnecke", "schmetterling", "vogel", "vulkan", "yak", "clown", "quadrat"]:
			Stand.daten.album[w] = 2
		for w in ["schiff", "xylophon", "qualle"]:
			Stand.daten.album[w] = 1
		await get_tree().create_timer(3.4).timeout
		for w in ["schiff", "schlange"]:
			await _tipp(s, w)
		s.tippen(s.reiter[-1].position - Vector2(0, 40))
		await get_tree().create_timer(3.4).timeout
		for w in ["vogel", "xylophon", "clown", "qualle"]:
			await _tipp(s, w)
		get_tree().quit()
		return
	for w in ["maus", "mond", "melone", "affe", "apfel", "ananas", "ampel", "oma", "ohr", "loewe", "lampe", "leiter", "lama", "lolli", "libelle",
			"igel", "insel", "sonne", "sofa", "salami", "hund", "katze", "banane", "ente"]:
		Stand.daten.album[w] = 2
	for w in ["mama", "motorrad", "limo", "lokomotive"]:
		Stand.daten.album[w] = 1
	for k in ["MA", "MO", "LA", "LI", "SO", "AM"]:
		Stand.silbe(k).allein = 1
	await get_tree().create_timer(3.6).timeout
	await _tipp(s, "mama")
	await _tipp(s, "maus")
	s.tippen(s.silben[0].position - Vector2(0, 40))
	await get_tree().create_timer(1.6).timeout
	s.tippen(s.reiter[3].position - Vector2(0, 40))
	await get_tree().create_timer(3.0).timeout
	for w in ["loewe", "limo", "lokomotive"]:
		await _tipp(s, w)
	s.tippen(s.reiter[-1].position - Vector2(0, 40))
	await get_tree().create_timer(1.6).timeout
	await _tipp(s, "katze")
	await get_tree().create_timer(0.6).timeout
	get_tree().quit()


func _tipp(s: Node, w: String) -> void:
	for b in s.bilder:
		if b.wort == w:
			s.tippen(b.position)
	await get_tree().process_frame
	while Sprecher.spricht():
		await get_tree().process_frame
	await get_tree().create_timer(0.55).timeout
	while Sprecher.spricht():
		await get_tree().process_frame
	await get_tree().create_timer(0.35).timeout
