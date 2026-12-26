extends Node
## Selbsttest des Albums: neue Bilder einkleben, alle Seiten blaettern, jedes Bild antippen.
## Aufruf: godot --path . -- --album --probe-album=/pfad/zum/ordner

var ordner := "user://"


func _ready() -> void:
	var s = get_parent()
	var alle: Array = Wortschatz.SILBEN.keys()
	Stand.daten.album = {}
	for i in alle.size():
		if i % 3 != 1:
			Stand.daten.album[alle[i]] = 1 if alle[i] in ["mama", "motorrad", "salat"] else 2
	Stand.daten.album["limo"] = 2
	for k in ["MA", "MO", "LA", "LI", "SO", "AM"]:
		Stand.silbe(k).allein = 1
	await get_tree().create_timer(0.55).timeout
	await bild("b0_anfang")
	await get_tree().create_timer(2.0).timeout
	for i in s.SEITEN.size():
		var ziel: int = (s.SEITEN.find("M") + i) % s.SEITEN.size()
		if ziel != s.seite:
			s.tippen(s.reiter[ziel].position - Vector2(0, 40))
			await get_tree().create_timer(0.16).timeout
			if i in [1, 3]:
				await bild("b%d_blaettert_1" % i)
			await get_tree().create_timer(0.22).timeout
			if i in [1, 3]:
				await bild("b%d_blaettert_2" % i)
			while s.blaettert:
				await get_tree().process_frame
		await get_tree().create_timer(0.7).timeout
		await bild("b%d_seite" % i)
		var da := 0
		for b in s.bilder:
			s.tippen(b.position)
			await get_tree().create_timer(0.12).timeout
			if b.da:
				da += 1
		for k in s.kloetze:
			s.tippen(k.position - Vector2(0, k.kante * 0.5))
			await get_tree().create_timer(0.1).timeout
		for t in s.silben:
			s.tippen(t.position - Vector2(0, 40))
			await get_tree().create_timer(0.1).timeout
		print("AUFGABE Seite ", s.SEITEN[s.seite], " Bilder ", s.bilder.size(), " davon da ", da, " Silben ", s.silben.size())
	# wischen und Buchecke
	var vorher: int = s.seite
	s.tippen(Vector2(500, 930))
	await get_tree().create_timer(0.8).timeout
	print("ECKE ", "ok" if s.seite == vorher - 1 else "FEHLT")
	print("NEU uebrig ", Stand.neue_bilder())
	for w in alle:
		if not w in Wortschatz.ANLAUTE[Wortschatz.anlaut(w)]:
			print("FEHLT im Album: ", w)
		if not ResourceLoader.exists("res://bilder/w_%s.png" % w) or not ResourceLoader.exists("res://toene/sprache/wort_%s.ogg" % w):
			print("fehlt Bild oder Ton: ", w)
	print("PROBE FERTIG")
	get_tree().quit()


func bild(name_: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg("%s/%s.jpg" % [ordner, name_], 0.88)
