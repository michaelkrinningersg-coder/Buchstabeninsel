extends Node2D
## Laute selbst einsprechen. Fuer die Eltern, deshalb mit Schrift und hinter einem Knopf, den man gedrueckt halten muss.
## Die Aufnahmen bleiben auf diesem Rechner (user://laute) und ersetzen die Drachenstimme im ganzen Spiel,
## solange oben „Meine Stimme“ gewaehlt ist. Mit „Drache“ bleiben sie gespeichert, werden aber nicht benutzt.

const ORDNER := "user://laute"
const HOECHSTENS := 4.0                      # Sekunden, dann stoppt die Aufnahme von selbst
const LAUTE := [
	["M", "maus", "Maus", "Lippen zu und gleichmäßig summen, etwa zwei Sekunden.", "„em“ oder „me“ sagen"],
	["A", "ameise", "Ameise", "Mund weit auf, den Ton gleichmäßig halten, etwa zwei Sekunden.", "leiser werden"],
	["O", "ofen", "Ofen", "Lippen rund, den Ton gleichmäßig halten, etwa zwei Sekunden.", "zum U werden"],
	["L", "loewe", "Löwe", "Zungenspitze hinter die oberen Zähne und klingen lassen, etwa zwei Sekunden.", "„el“ oder „le“ sagen"],
	["I", "igel", "Igel", "Lippen breit, den Ton gleichmäßig halten, etwa zwei Sekunden.", "leiser werden"],
	["S", "sonne", "Sonne", "Summen wie eine Biene, etwa zwei Sekunden.", "„es“ sagen"],
	["E", "esel", "Esel", "Lippen breit, den Ton gleichmäßig halten, etwa zwei Sekunden.", "zum I werden"],
	["N", "nase", "Nase", "Zungenspitze oben hinter die Zähne und summen, etwa zwei Sekunden.", "„en“ oder „ne“ sagen"],
	["T", "tomate", "Tomate", "Ganz kurz und ohne Stimme, nur ein kleiner Luftstoß der Zunge.", "„te“ sagen"],
	["R", "rakete", "Rakete", "Den Laut hinten im Hals reiben oder rollen, etwa eine Sekunde.", "„er“ sagen"],
	["F", "fisch", "Fisch", "Zähne auf die Unterlippe und pusten, etwa zwei Sekunden.", "„ef“ sagen"],
	["P", "pinguin", "Pinguin", "Ganz kurz und ohne Stimme, die Lippen platzen auf.", "„pe“ sagen"],
	["U", "uhu", "Uhu", "Lippen spitz und rund, den Ton gleichmäßig halten, etwa zwei Sekunden.", "leiser werden"],
	["D", "dino", "Dino", "Ganz kurz, die Zunge löst sich weich von den Zähnen.", "„de“ sagen"],
	["H", "hase", "Hase", "Nur ausatmen, als würdest du eine Scheibe anhauchen.", "„ha“ sagen"],
	["K", "kamel", "Kamel", "Ganz kurz und ohne Stimme, ein kleiner Knacks hinten im Hals.", "„ka“ sagen"],
	["W", "wal", "Wal", "Zähne auf die Unterlippe und summen, etwa zwei Sekunden.", "„we“ sagen"],
	["B", "ball", "Ball", "Ganz kurz, die Lippen lösen sich weich.", "„be“ sagen"],
	["G", "gabel", "Gabel", "Ganz kurz und weich, hinten im Hals.", "„ge“ sagen"],
	["J", "jacke", "Jacke", "Wie ein I mit etwas Reiben, etwa eine Sekunde.", "„jott“ oder „je“ sagen"],
	["Z", "zebra", "Zebra", "Kurz und ohne Stimme: ein T, das gleich in ein scharfes S übergeht.", "„zett“ sagen"],
	["SCH", "schaf", "Schaf", "Lippen vor und zischen wie eine Dampflok, etwa zwei Sekunden.", "„sche“ sagen"],
	["EI", "eis", "Eis", "Ein Ei: von A zu I gleiten, etwa eine Sekunde.", "abgehackt sprechen"],
	["AU", "auto", "Auto", "Aua ohne das letzte A: von A zu U gleiten, etwa eine Sekunde.", "abgehackt sprechen"],
]
const KURZ := ["T", "P", "D", "K", "B", "G"]                      # Verschlusslaute: nur ganz kurz
const BRAUN := Color(0.32, 0.18, 0.08)

var phase := "bereit"                        # bereit, aufnahme, pruefen, ende
var nr := 0
var kloetze: Array[Klotz] = []
var haken: Array[Sprite2D] = []
var zurueck: Ding
var mikrofon: Ding
var anhoeren: Ding
var behalten: Ding
var loeschen: Ding
var proben := PackedFloat32Array()
var ergebnis: AudioStreamWAV
var _fang: AudioEffectCapture
var _mikro: AudioStreamPlayer
var _spieler: AudioStreamPlayer
var _pegel: Pegel
var _titel: Label
var _hinweis: Label
var _nicht: Label
var _status: Label
var _bild: Sprite2D
var _schilder := {}
var wahl := {}                               # "drache" / "eigen" -> Feld oben rechts
var _wahlhaken: Sprite2D
var _zeit := 0.0


func _ready() -> void:
	Klang.dauerschleife("meer", -80.0)          # sonst nimmt das Mikrofon das Rauschen auf
	var bus := AudioServer.bus_count
	AudioServer.add_bus(bus)
	AudioServer.set_bus_name(bus, "Mikrofon")
	_fang = AudioEffectCapture.new()
	_fang.buffer_length = 1.0
	AudioServer.add_bus_effect(bus, _fang)
	AudioServer.set_bus_mute(bus, true)         # aufnehmen, aber nicht gleichzeitig abspielen
	_mikro = AudioStreamPlayer.new()
	_mikro.stream = AudioStreamMicrophone.new()
	_mikro.bus = "Mikrofon"
	add_child(_mikro)
	_spieler = AudioStreamPlayer.new()
	add_child(_spieler)
	_buehne()
	_waehle(0)
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--probe-aufnahme="):
			var probe: Node = load("res://werkzeuge/probe_aufnahme.gd").new()
			probe.set("ordner", a.trim_prefix("--probe-aufnahme="))
			add_child(probe)


func _exit_tree() -> void:
	_mikro.stop()
	AudioServer.remove_bus(AudioServer.get_bus_index("Mikrofon"))


func _buehne() -> void:
	var h := Sprite2D.new()
	h.centered = false
	h.texture = load("res://bilder/kajuete.png")
	h.position.y = -2
	h.modulate = Color(0.72, 0.68, 0.64)
	add_child(h)
	var k := Kaertchen.new()
	k.groesse = Vector2(1440, 960)
	k.ecke = 40
	k.farbe = Color(0.98, 0.93, 0.81)
	k.position = Vector2(960, 540)
	add_child(k)
	_schrift("Laute einsprechen", 48, Rect2(330, 74, 470, 70), HORIZONTAL_ALIGNMENT_LEFT)
	_schrift("Im Spiel:", 34, Rect2(850, 83, 180, 60), HORIZONTAL_ALIGNMENT_RIGHT)
	_wahlfeld("drache", "Drache", Vector2(1160, 108), 226.0)
	_wahlfeld("eigen", "Meine Stimme", Vector2(1450, 108), 322.0)
	_wahlhaken = Sprite2D.new()
	_wahlhaken.texture = load("res://bilder/knopf_haken.png")
	_wahlhaken.scale = Vector2.ONE * 44.0 / _wahlhaken.texture.get_width()
	add_child(_wahlhaken)
	for i in LAUTE.size():
		var b := Klotz.neu(LAUTE[i][0], 80.0)
		b.position = Vector2(960, 300) + Fernrohr.raster(i, [12, 12]) * Vector2(112, 96)
		add_child(b)
		kloetze.append(b)
		var s := Sprite2D.new()
		s.texture = load("res://bilder/knopf_haken.png")
		s.scale = Vector2.ONE * 42.0 / s.texture.get_width()
		s.position = b.position + Vector2(38, -76)
		add_child(s)
		haken.append(s)
	_titel = _schrift("", 56, Rect2(330, 360, 900, 80), HORIZONTAL_ALIGNMENT_LEFT)
	_hinweis = _schrift("", 36, Rect2(330, 442, 940, 110), HORIZONTAL_ALIGNMENT_LEFT)
	_nicht = _schrift("", 32, Rect2(330, 552, 940, 50), HORIZONTAL_ALIGNMENT_LEFT, Color(0.66, 0.22, 0.12))
	_bild = Sprite2D.new()
	_bild.position = Vector2(1448, 476)
	add_child(_bild)
	_pegel = Pegel.new()
	_pegel.position = Vector2(330, 616)
	add_child(_pegel)
	_status = _schrift("", 32, Rect2(330, 742, 1260, 48))
	mikrofon = _knopf("mikrofon", Vector2(960, 950), 156.0, "Aufnehmen", _aufnehmen)
	anhoeren = _knopf("start", Vector2(700, 940), 124.0, "Anhören", _anhoeren)
	behalten = _knopf("haken", Vector2(1220, 940), 124.0, "Behalten", _behalten)
	loeschen = _knopf("korb", Vector2(1470, 940), 104.0, "Löschen", _loeschen)
	zurueck = Ding.neu("knopf_zurueck", Vector2(112, 182), 150.0, false)
	zurueck.aktion = _zurueck
	add_child(zurueck)


func _schrift(text: String, groesse: int, feld: Rect2, lage := HORIZONTAL_ALIGNMENT_CENTER, farbe := BRAUN) -> Label:
	var l := Label.new()
	l.text = text
	l.position = feld.position
	l.size = feld.size
	l.horizontal_alignment = lage
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var s := LabelSettings.new()
	s.font = load("res://schrift/Andika-Bold.ttf")
	s.font_size = groesse
	s.font_color = farbe
	s.line_spacing = -groesse * 0.28
	l.label_settings = s
	add_child(l)
	return l


func _knopf(datei: String, ort: Vector2, hoehe: float, text: String, was: Callable) -> Ding:
	var d := Ding.neu("knopf_" + datei, ort, hoehe, false)
	d.aktion = was
	add_child(d)
	_schilder[d] = _schrift(text, 28, Rect2(ort.x - 130, 952, 260, 44))
	return d


## Auswahl oben: Wessen Laute sind im Spiel zu hoeren?
func _wahlfeld(name_: String, text: String, ort: Vector2, breite: float) -> void:
	var feld := Kaertchen.new()
	feld.groesse = Vector2(breite, 72)
	feld.ecke = 34
	feld.position = ort
	add_child(feld)
	var b := Sprite2D.new()
	if name_ == "drache":
		var kopf := AtlasTexture.new()
		kopf.atlas = load("res://bilder/drache.png")
		kopf.region = Rect2(268, 8, 492, 420)
		b.texture = kopf
	else:
		b.texture = load("res://bilder/knopf_mikrofon.png")
	b.scale = Vector2.ONE * 62.0 / b.texture.get_height()
	b.position = Vector2(-breite * 0.5 + 44, 0)
	feld.add_child(b)
	var l := _schrift(text, 32, Rect2(ort.x - breite * 0.5 + 82, ort.y - 27, breite - 90, 54), HORIZONTAL_ALIGNMENT_LEFT)
	wahl[name_] = feld
	_schilder[feld] = l


func _stimme(welche: String) -> void:
	Stand.stimme_waehlen(welche)
	Klang.spiele("plopp", -8.0)
	_zeigen()
	_status.text = "Im Spiel spricht jetzt der Drache. Deine Aufnahmen bleiben gespeichert."
	if welche == "eigen":
		var da := range(LAUTE.size()).any(func(i: int) -> bool: return FileAccess.file_exists(_pfad(i)))
		_status.text = "Im Spiel hört man jetzt deine Aufnahmen. Wo eine fehlt, spricht der Drache." if da else "Noch ist nichts aufgenommen. Bis dahin spricht der Drache."
	await get_tree().create_timer(0.25).timeout
	Sprecher.sage(["laut_" + LAUTE[nr][0].to_lower()])


func _pfad(i: int) -> String:
	return "%s/laut_%s.wav" % [ORDNER, LAUTE[i][0].to_lower()]


func _waehle(i: int) -> void:
	nr = i
	phase = "bereit"
	ergebnis = null
	_pegel.werte.clear()
	_pegel.queue_redraw()
	_titel.text = "%s wie in %s" % [LAUTE[i][0], LAUTE[i][2]]
	_hinweis.text = LAUTE[i][3]
	_nicht.text = "Bitte nicht " + LAUTE[i][4] + "."
	_bild.texture = load("res://bilder/w_%s.png" % LAUTE[i][1])
	var g := _bild.texture.get_size()
	_bild.scale = Vector2.ONE * minf(230.0 / g.x, 230.0 / g.y)
	_status.text = "Auf das Mikrofon tippen und nach einem kurzen Moment sprechen."
	_zeigen()


func _zeigen() -> void:
	for i in LAUTE.size():
		kloetze[i].modulate = Color.WHITE if i == nr else Color(0.80, 0.76, 0.72)
		create_tween().tween_property(kloetze[i], "scale", Vector2.ONE * (1.14 if i == nr else 0.94), 0.15)
		haken[i].visible = FileAccess.file_exists(_pfad(i))
	mikrofon.zeige("knopf_stopp" if phase == "aufnahme" else "knopf_mikrofon")
	_schilder[mikrofon].text = "Fertig" if phase == "aufnahme" else ("Noch einmal" if phase == "pruefen" else "Aufnehmen")
	for w in wahl:
		var an: bool = (w == "eigen") == Stand.eigene_laute()
		wahl[w].farbe = Color(0.97, 0.78, 0.42) if an else Color(0.86, 0.77, 0.62)
		wahl[w].hell = 1.0 if an else 0.35
		wahl[w].modulate.a = 1.0 if an else 0.7
		_schilder[wahl[w]].modulate.a = 1.0 if an else 0.62
		if an:
			_wahlhaken.position = wahl[w].position + Vector2(wahl[w].groesse.x * 0.5 - 14, -30)
	_an(anhoeren, phase != "aufnahme")
	_an(behalten, phase == "pruefen")
	_an(loeschen, phase == "bereit" and FileAccess.file_exists(_pfad(nr)))


func _an(d: Ding, an: bool) -> void:
	d.modulate.a = 1.0 if an else 0.22
	_schilder[d].modulate.a = 1.0 if an else 0.22
	d.set_meta("an", an)


# --- Aufnehmen --------------------------------------------------------------

func _aufnehmen() -> void:
	if phase == "aufnahme":
		_stoppen()
		return
	Sprecher.still()
	_spieler.stop()
	phase = "aufnahme"
	proben.clear()
	_pegel.werte.clear()
	_zeit = 0.0
	_mikro.play()
	_fang.clear_buffer()
	_status.text = "Aufnahme läuft …"
	_zeigen()


func _process(delta: float) -> void:
	if phase != "aufnahme":
		return
	_zeit += delta
	mikrofon.modulate = Color(1.0, 0.72 + 0.2 * sin(_zeit * 8.0), 0.68 + 0.2 * sin(_zeit * 8.0))
	var n := _fang.get_frames_available()
	if n > 0:
		var spitze := 0.0
		for v in _fang.get_buffer(n):
			var x := (v.x + v.y) * 0.5
			proben.append(x)
			spitze = maxf(spitze, absf(x))
		_pegel.werte.append(spitze)
		_pegel.queue_redraw()
	if _zeit > HOECHSTENS:
		_stoppen()


func _stoppen() -> void:
	_mikro.stop()
	mikrofon.modulate = Color.WHITE
	var e := verarbeiten(proben, int(AudioServer.get_mix_rate()), LAUTE[nr][0] in KURZ)
	if e.strom == null:
		phase = "bereit"
	else:
		phase = "pruefen"
		ergebnis = e.strom
		_spieler.stream = ergebnis
		_spieler.play()
	_status.text = e.text
	_zeigen()


## Stille vorn und hinten abschneiden, Brummen entfernen, Lautstaerke angleichen, weich ein- und ausblenden.
## Bei kurzen Lauten (T, P) zaehlt das lauteste Stueck, sonst das laengste.
static func verarbeiten(roh: PackedFloat32Array, rate: int, kurz := false) -> Dictionary:
	var laut := 0.0
	for x in roh:
		laut = maxf(laut, absf(x))
	if roh.size() < rate / 5 or laut < 0.0005:
		return {"strom": null, "text": "Es kam kein Ton an. In den Windows-Einstellungen das Mikrofon für Desktop-Apps erlauben."}
	# Hochpass bei etwa 70 Hz gegen Netzbrummen und Gleichanteil
	var y := roh.duplicate()
	var k := 1.0 / (1.0 + TAU * 70.0 / rate)
	var vor_x := roh[0]
	var vor_y := 0.0
	for i in roh.size():
		vor_y = k * (vor_y + roh[i] - vor_x)
		vor_x = roh[i]
		y[i] = vor_y
	# Lautstaerke in Schritten von 10 ms
	var f := rate / 100
	var db: Array[float] = []
	for i in y.size() / f:
		var s := 0.0
		for j in f:
			s += y[i * f + j] * y[i * f + j]
		db.append(10.0 * log(s / f + 1e-12) / log(10.0))
	var sortiert := db.duplicate()
	sortiert.sort()
	var grund: float = sortiert[sortiert.size() / 10]
	var spitze: float = sortiert[-1]
	if spitze < -52.0 or spitze - grund < 8.0 and spitze < -30.0:
		return {"strom": null, "text": "Das war sehr leise. Etwas näher an den Bildschirm und noch einmal."}
	var schwelle := maxf(spitze - 26.0, minf(grund + 8.0, spitze - 8.0))
	# laengstes zusammenhaengendes Stueck, Luecken bis 80 ms zaehlen mit; so faellt der Tipp auf den Knopf weg
	var a := 0
	var b := 0
	var i := 0
	var bester := -200.0
	while i < db.size():
		if db[i] < schwelle:
			i += 1
			continue
		var j := i
		var letzter := i
		while j < db.size() and j - letzter <= 8:
			if db[j] >= schwelle:
				letzter = j
			j += 1
		var wert := float(letzter - i)
		if kurz:
			# der Tipp auf den Knopf am Anfang zaehlt nicht
			wert = db.slice(i, letzter + 1).max() if i > 35 else -150.0
		if wert > bester:
			bester = wert
			a = i
			b = letzter
		i = letzter + 1
	if b - a < (1 if kurz else 12):
		return {"strom": null, "text": "Das war sehr kurz. Den Laut etwas länger halten."}
	var von := maxi((a - 3) * f, 0)
	var bis := mini(mini((b + 6) * f, y.size()), von + int(rate * (0.3 if kurz else 2.2)))
	var st := y.slice(von, bis)
	var summe := 0.0
	var hoch := 0.0
	for x in st:
		summe += x * x
		hoch = maxf(hoch, absf(x))
	var g := minf(0.13 / sqrt(summe / st.size()), (0.6 if kurz else 0.95) / hoch)
	var ein := mini(rate / (300 if kurz else 60), st.size() / 4)
	var aus := mini(rate / 10, st.size() / 3)
	var bytes := PackedByteArray()
	bytes.resize(st.size() * 2)
	for n in st.size():
		var h := minf(1.0, minf(float(n) / ein, float(st.size() - 1 - n) / aus))
		bytes.encode_s16(n * 2, int(clampf(st[n] * g * h, -1.0, 1.0) * 32767.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = rate
	w.data = bytes
	var text := "Gut so? Dann auf „Behalten“ tippen."
	if laut > 0.985:
		text = "Das war etwas zu laut und kann knistern. Lieber noch einmal mit mehr Abstand."
	return {"strom": w, "text": text}


# --- Knoepfe ----------------------------------------------------------------

func _anhoeren() -> void:
	if phase == "pruefen":
		_spieler.play()
		return
	if not Stand.eigene_laute():
		_status.text = "Das ist der Drache."
	else:
		_status.text = "Das ist deine Aufnahme." if FileAccess.file_exists(_pfad(nr)) else "Das ist der Drache. Eine Aufnahme gibt es hier noch nicht."
	Sprecher.sage(["laut_" + LAUTE[nr][0].to_lower()])


func _behalten() -> void:
	if ergebnis == null:
		return
	DirAccess.make_dir_recursive_absolute(ORDNER)
	var fehler := ergebnis.save_to_wav(_pfad(nr))
	if fehler != OK:
		_status.text = "Speichern hat nicht geklappt (Fehler %d)." % fehler
		return
	_spieler.stop()
	Klang.spiele("glitzer", -8.0)
	Teilchen.einmal(self, haken[nr].position, "sterne")
	var weiter := nr
	for i in LAUTE.size():
		if not FileAccess.file_exists(_pfad((nr + i) % LAUTE.size())):
			weiter = (nr + i) % LAUTE.size()
			break
	_waehle(weiter)
	_status.text = "Gespeichert. Alle Laute sind aufgenommen." if FileAccess.file_exists(_pfad(weiter)) else "Gespeichert. Weiter geht es mit %s." % LAUTE[weiter][0]
	if not Stand.eigene_laute():
		_status.text = "Gespeichert. Im Spiel spricht aber noch der Drache, siehe oben."


func _loeschen() -> void:
	DirAccess.remove_absolute(_pfad(nr))
	_waehle(nr)
	_status.text = "Gelöscht. Hier spricht jetzt wieder der Drache."


func _zurueck() -> void:
	phase = "ende"
	_spieler.stop()
	Sprecher.still()
	Klang.spiele("plopp", -4.0)
	await get_tree().create_timer(0.25).timeout
	get_tree().change_scene_to_file("res://szenen/strand.tscn")


func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventScreenTouch and e.pressed:
		tippen(get_canvas_transform().affine_inverse() * e.position)
	elif e is InputEventKey and e.pressed and e.keycode == KEY_ESCAPE:
		_zurueck()


func tippen(p: Vector2) -> void:
	if zurueck.getroffen(p):
		zurueck.antippen()
		return
	for d in [mikrofon, anhoeren, behalten, loeschen]:
		if d.get_meta("an", true) and d.getroffen(p):
			d.federn(0.06)
			d.aktion.call()
			return
	if phase == "aufnahme":
		return
	for w in wahl:
		if Rect2(wahl[w].position - wahl[w].groesse * 0.5, wahl[w].groesse).grow(8).has_point(p):
			_stimme(w)
			return
	for i in LAUTE.size():
		if Rect2(kloetze[i].position - Vector2(55, 90), Vector2(110, 98)).has_point(p):
			_waehle(i)
			_anhoeren()
			return
