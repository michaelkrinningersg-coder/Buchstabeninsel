extends Node
## Selbsttest der Aufnahmeseite mit echtem Toneingang (hier ein virtuelles Mikrofon, das gerade etwas abspielt).
## Achtung: ueberschreibt und entfernt laut_m.wav im Benutzerordner, also nur auf dem Entwicklungsrechner laufen lassen.
## Aufruf: godot --path . --audio-driver PulseAudio -- --aufnahme --probe-aufnahme=/pfad

var ordner := "user://"


func _ready() -> void:
	var s = get_parent()
	print("AUFGABE Eingang ", AudioServer.input_device, " Rate ", AudioServer.get_mix_rate(), " Treiber ", AudioServer.get_driver_name())
	await get_tree().create_timer(0.8).timeout
	await bild("e0_anfang")
	s.tippen(s.mikrofon.position - Vector2(0, 60))
	await get_tree().create_timer(2.2).timeout
	await bild("e1_laeuft")
	while s.phase == "aufnahme":
		await get_tree().process_frame
	var h := 0.0
	for x in s.proben:
		h = maxf(h, absf(x))
	print("AUFGABE Uhr ", fposmod(Time.get_unix_time_from_system(), 1000.0), " Spitze ", h, " Pegel ", s._pegel.werte.map(func(w: float) -> float: return snappedf(w, 0.001)).slice(0, 400, 12))
	print("AUFGABE Phase ", s.phase, " Text ", s._status.text, " Proben ", s.proben.size())
	await get_tree().create_timer(0.6).timeout
	await bild("e2_pruefen")
	if s.ergebnis:
		print("AUFGABE Laenge ", s.ergebnis.get_length())
		s.ergebnis.save_to_wav(ordner + "/aufnahme.wav")
	s.tippen(s.behalten.position - Vector2(0, 50))
	await get_tree().create_timer(0.7).timeout
	await bild("e3_gespeichert")
	print("AUFGABE Datei da ", FileAccess.file_exists("user://laute/laut_m.wav"), " Text ", s._status.text)
	var strom = Sprecher._laden("laut_m")
	print("AUFGABE Sprecher nimmt ", strom.get_class(), " ", strom.get_length() if strom else 0)
	s._waehle(0)
	s.tippen(s.wahl.drache.position)
	await get_tree().create_timer(0.6).timeout
	await bild("e4_drache")
	print("AUFGABE Drache gewaehlt: ", Stand.daten.stimme, ", Sprecher nimmt ", Sprecher._laden("laut_m").get_class(), ", Aufnahme noch da ", FileAccess.file_exists("user://laute/laut_m.wav"))
	s.tippen(s.wahl.eigen.position)
	await get_tree().create_timer(0.6).timeout
	await bild("e5_eigen")
	print("AUFGABE Eigene gewaehlt: ", Stand.daten.stimme, ", Sprecher nimmt ", Sprecher._laden("laut_m").get_class(), ", im Stand gespeichert ", JSON.parse_string(FileAccess.get_file_as_string("user://stand.json")).stimme)
	s.tippen(s.loeschen.position - Vector2(0, 40))
	await get_tree().create_timer(0.3).timeout
	print("AUFGABE geloescht ", not FileAccess.file_exists("user://laute/laut_m.wav"), " Sprecher nimmt ", Sprecher._laden("laut_m").get_class())
	# Sonderfaelle der Bearbeitung
	var stille := PackedFloat32Array()
	stille.resize(44100)
	print("AUFGABE Stille: ", s.verarbeiten(stille, 44100).text)
	var kurz := stille.duplicate()
	for i in 1500:
		kurz[20000 + i] = 0.4 * sin(i * 0.05)
	print("AUFGABE kurz: ", s.verarbeiten(kurz, 44100).text)
	for i in stille.size():
		stille[i] = randf_range(-0.004, 0.004)
	print("AUFGABE Rauschen: ", s.verarbeiten(stille, 44100).text)
	print("PROBE FERTIG")
	get_tree().quit()


func bild(name_: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg("%s/%s.jpg" % [ordner, name_], 0.88)
