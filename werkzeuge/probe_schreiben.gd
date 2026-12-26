extends Node
## Selbsttest Schreiben: zittrig nachspuren, den Weg verlassen, neu ansetzen, zweiter Finger, frei in anderer Reihenfolge.
## Aufruf: godot --path . -- --schreiben --probe-schreiben=/pfad/zum/ordner   (alle Buchstaben, je sechs Aufgaben nur beim ersten)

var ordner := "user://"


func _ready() -> void:
	var s = get_parent()
	Stand.daten.schreiben = {}
	Stand.daten.schiff = {"teile": 12, "gebaut": 12}
	await get_tree().create_timer(1.2).timeout
	await bild("s0_wahl")
	# Wechsel zu den Ziffern und zurueck
	for i in 2:
		s.tippen(s.WECHSEL)
		await get_tree().create_timer(0.4).timeout
		while s.phase != "wahl":
			await get_tree().process_frame
		await get_tree().create_timer(2.0).timeout
		await bild("s0_wechsel_%d" % i)
		print("AUFGABE Wechsel: Ziffern ", s.ziffern, " Kloetze ", s.wahl.size())
	var liste := ["M", "J", "V", "Z", "X", "Y", "C", "Q"]
	if "--ziffern" in OS.get_cmdline_user_args():
		liste = s.ZIFFERN
	for z in (["M"] if "--kurz" in OS.get_cmdline_user_args() else liste):
		while s.phase != "wahl":
			await get_tree().process_frame
		await get_tree().create_timer(0.7).timeout
		for k in s.wahl:
			if k.zeichen == z:
				s.tippen(k.position - Vector2(0, 90))
				break
		if z != "M":
			while s._folge.is_empty() or s.ziel != z:
				await get_tree().process_frame
			s._folge = [1, 3]
		var anzahl: int = 6 if z == "M" else 2
		for a in anzahl:
			if a == 0:
				await _warte(s, "zeigen", a)
				await get_tree().create_timer(1.3).timeout
				await bild("s1_%s_zeigen" % z)
			await _warte(s, "schreiben", a)
			await get_tree().create_timer(0.4).timeout
			var fehler: bool = a in [1, 3] and z == "M"
			if z == "M" and a == 0:
				await bild("s1_dran")
			var reihe := range(s.spur.wege.size())
			if s.stufe == 3 and z in ["M", "A", "E", "R", "P", "X", "Y", "Q", "4", "5", "7"]:
				reihe.reverse()
			for i in reihe:
				await _strich(s, i, fehler and i == 0, "s2_%s_%d_%d" % [z, a, i])
			await _warte(s, "geloest", a)
			await get_tree().create_timer(1.9 if z.is_valid_int() else 1.1).timeout
			await bild("s3_%s_%d_geloest" % [z, a])
			print("AUFGABE ", z, " ", a + 1, " Stufe ", s.stufe, " Hilfen ", s.hilfen, " ok")
			if a == 0 and z == "M":
				await get_tree().create_timer(3.0).timeout
				await bild("s4_welle")
			if a == anzahl - 1 and z != "M":
				while s.phase == "geloest" and s.aufgabe == a:
					s.aufgabe = 5
					await get_tree().process_frame
	while s.phase != "wahl":
		await get_tree().process_frame
	print("STAND ", JSON.stringify(Stand.daten.schreiben))
	print("PROBE FERTIG")
	get_tree().quit()


func _strich(s: Node, i: int, fehler: bool, name_: String) -> void:
	var w: PackedVector2Array = s.spur.wege[i]
	s.tippen(s.ORT + w[0] + Vector2(20, 15), 0)
	for k in range(0, w.size(), 5):
		if fehler and k > w.size() * 0.5:
			fehler = false
			s.ziehen(s.ORT + w[k] + Vector2(190, 0), 0)      # Weg verlassen
			await get_tree().create_timer(0.35).timeout
			await bild(name_ + "_verlassen")
			s.loslassen(0)
			s.tippen(s.ORT + w[k], 1)
			s.tippen(s.ORT + Vector2(200, 200), 2)            # Handballen
			s.ziehen(s.ORT + Vector2(210, 210), 2)
			s._finger = 0 if s._finger == 1 else -5
		if s.phase != "schreiben":
			return
		s.ziehen(s.ORT + w[k] + Vector2(sin(k * 0.21) * 22.0, cos(k * 0.17) * 18.0), 0)
		await get_tree().process_frame
		if k == 5 * int(w.size() * 0.12) and i == 1:
			await bild(name_)
	if s.phase == "schreiben" and s._finger >= 0:
		s.ziehen(s.ORT + w[-1], 0)
	await get_tree().create_timer(0.2).timeout


func _warte(s: Node, phase: String, nr: int) -> void:
	var t := 0.0
	while s.phase != phase or s.aufgabe != nr:
		await get_tree().process_frame
		t += get_process_delta_time()
		if t > 40.0:
			print("HAENGT in ", s.phase, " Aufgabe ", s.aufgabe, " statt ", phase, " ", nr, " Strich ", s.spur.strich, " ", s.spur.stand, " ", s.spur.laengen)
			get_tree().quit(1)
			return


func bild(name_: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg("%s/%s.jpg" % [ordner, name_], 0.88)
