extends Node2D
## Das ABC-Lied: Der Drache singt, der gesungene Buchstabe steht gross auf der Tafel,
## darunter sammelt sich nach und nach das ganze Alphabet.
## Zeiten und Mundbewegung stehen in daten/abc_<tempo>.json und passen genau zur Tondatei.

const BUCHSTABEN := "ABCDEFGHIJKLMNOPQRSTUVWXYZ"
const BRAUN := Color(0.42, 0.24, 0.11)
const HELL := Color(1.0, 0.98, 0.92)

var drache: Drache
var roboter: Roboter
var pinguin: Pinguin
var tafel: Ding
var gross: Label
var klein: Array[Label] = []
var knoepfe := {}                 # tempo -> Ding
var zurueck: Ding
var spieler: AudioStreamPlayer
var _daten := {}
var _noten: Array = []
var _naechste := 0
var _mund := 0.0
var _pinguin_y := 0.0


func _ready() -> void:
	_buehne()
	spieler = AudioStreamPlayer.new()
	add_child(spieler)
	spieler.finished.connect(_lied_zu_ende)
	Klang.dauerschleife("meer", -20.0)
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--abc="):
			_film.call_deferred(a.trim_prefix("--abc="))


func _buehne() -> void:
	var strand := Sprite2D.new()
	strand.centered = false
	strand.texture = load("res://bilder/strand.png")
	strand.scale = Vector2.ONE * 2000.0 / strand.texture.get_width()
	strand.position = Vector2(-40, -25)
	var m := ShaderMaterial.new()
	m.shader = load("res://shader/strand.gdshader")
	m.set_shader_parameter("maske", load("res://bilder/strand_maske.png"))
	m.set_shader_parameter("ufer", load("res://bilder/strand_ufer.png"))
	m.set_shader_parameter("weich", 2.4)
	strand.material = m
	add_child(strand)
	tafel = Ding.neu("tafel", Vector2(960, 700), 660.0, false)
	add_child(tafel)
	gross = _schrift(430, 0)
	gross.size = Vector2(660, 660)
	gross.position = tafel.position - Vector2(330, 672)
	gross.pivot_offset = Vector2(330, 330)
	add_child(gross)
	for i in BUCHSTABEN.length():
		var l := _schrift(62, 14)
		l.text = BUCHSTABEN[i]
		l.size = Vector2(80, 96)
		l.pivot_offset = Vector2(40, 48)
		l.position = Vector2(948 + (i % 13 - 6) * 59 - 40, 704 + floori(i / 13.0) * 80)
		l.modulate.a = 0.0
		add_child(l)
		klein.append(l)
	drache = Drache.new()
	drache.position = Vector2(330, 985)
	add_child(drache)
	roboter = Roboter.new()
	roboter.position = Vector2(1735, 965)
	add_child(roboter)
	pinguin = Pinguin.new()
	pinguin.position = Vector2(1500, 1024)
	add_child(pinguin)
	knoepfe["langsam"] = Ding.neu("knopf_schildkroete", Vector2(866, 1062), 164.0, false)
	knoepfe["schnell"] = Ding.neu("knopf_hase", Vector2(1054, 1062), 164.0, false)
	for t in knoepfe:
		knoepfe[t].aktion = singen.bind(t)
		add_child(knoepfe[t])
	zurueck = Ding.neu("knopf_zurueck", Vector2(132, 208), 160.0, false)
	zurueck.aktion = _zurueck
	add_child(zurueck)


func _schrift(groesse: int, rand: int) -> Label:
	var l := Label.new()
	var s := LabelSettings.new()
	s.font = load("res://schrift/Andika-Bold.ttf")
	s.font_size = groesse
	s.font_color = BRAUN
	s.outline_size = rand
	s.outline_color = HELL
	l.label_settings = s
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	return l


## Startet das Lied; ein zweiter Tipp wechselt das Tempo oder beginnt von vorn.
func singen(tempo: String) -> void:
	Klang.spiele("plopp", -6.0)
	knoepfe[tempo].federn()
	_daten = JSON.parse_string(FileAccess.get_file_as_string("res://daten/abc_%s.json" % tempo))
	_noten = _daten.noten
	_naechste = 0
	gross.text = ""
	for l in klein:
		l.modulate.a = 0.0
	for f in [drache, roboter, pinguin]:
		f.eigenleben = false
	spieler.stream = load("res://toene/abc_%s.ogg" % tempo)
	spieler.play()


func _process(delta: float) -> void:
	if not spieler.playing:
		return
	var t := spieler.get_playback_position() + AudioServer.get_time_since_last_mix() - AudioServer.get_output_latency()
	while _naechste < _noten.size() and t >= float(_noten[_naechste].t) - 0.03:
		_note(_noten[_naechste])
		_naechste += 1
	var bild := int(t * float(_daten.mund_fps))
	var ziel := 0.0
	if bild >= 0 and bild < _daten.mund.size():
		ziel = float(_daten.mund[bild])
	_mund = lerpf(_mund, ziel, 1.0 - exp(-delta * 28.0))
	drache.mund(smoothstep(0.25, 0.6, _mund))
	# alle wiegen sich im Takt
	var takt := t / float(_daten.schlag) * PI
	drache.pose.rumpf = sin(takt) * 0.045
	drache.pose.kopf = sin(takt + 0.4) * 0.05
	roboter.pose.kopf = -sin(takt) * 0.09
	roboter.pose.arm_l = 0.35 + sin(takt) * 0.35
	roboter.pose.arm_r = -0.35 + sin(takt) * 0.35


func _note(n: Dictionary) -> void:
	var z: String = n.zeichen
	if z == "":
		_jubel()
		return
	gross.label_settings.font_size = 430
	gross.text = z
	gross.scale = Vector2(0.72, 0.72)
	gross.rotation = -0.05 if _naechste % 2 == 0 else 0.05
	var tw := create_tween().set_parallel()
	tw.tween_property(gross, "scale", Vector2.ONE, 0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(gross, "rotation", 0.0, 0.28).set_trans(Tween.TRANS_SINE)
	var l := klein[BUCHSTABEN.find(z)]
	l.modulate.a = 1.0
	l.scale = Vector2(1.7, 1.7)
	tw.tween_property(l, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if not pinguin.beschaeftigt:
		pinguin.staunen()


## Nach dem Z: Alphabet als Welle, alle huepfen.
func _jubel() -> void:
	gross.label_settings.font_size = 200
	gross.text = "ABC"
	gross.scale = Vector2.ONE
	Teilchen.einmal(self, tafel.position - Vector2(0, 330), "sterne")
	for i in klein.size():
		var tw := create_tween()
		tw.tween_interval(i * 0.05)
		tw.tween_property(klein[i], "scale", Vector2(1.45, 1.45), 0.12)
		tw.tween_property(klein[i], "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	pinguin.staunen()
	roboter.staunen()


func _lied_zu_ende() -> void:
	drache.mund(0.0)
	for f in [drache, roboter, pinguin]:
		for k in f.pose:
			f.pose[k] = 0.0
		f.eigenleben = true


func _zurueck() -> void:
	Klang.spiele("plopp", -4.0)
	spieler.stop()
	await zurueck.federn().finished
	get_tree().change_scene_to_file("res://szenen/strand.tscn")


func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventScreenTouch and e.pressed:
		tippen(get_canvas_transform().affine_inverse() * e.position)
	elif e is InputEventKey and e.pressed and e.keycode == KEY_ESCAPE:
		_zurueck()


func tippen(p: Vector2) -> void:
	Tippring.zeigen(self, p)
	roboter.schau_hin(p)
	for d in [zurueck, knoepfe.langsam, knoepfe.schnell, pinguin, roboter, drache]:
		if d.getroffen(p):
			if spieler.playing and d is Figur:
				return      # waehrend des Lieds tanzen die Figuren
			d.antippen()
			return


## Fuer Filmaufnahmen: spielt die genannten Tempi nacheinander, dann Ende.
func _film(tempi: String) -> void:
	await get_tree().create_timer(0.8).timeout
	for t in tempi.split(","):
		tippen(knoepfe[t].position - Vector2(0, 80))
		await spieler.finished
		await get_tree().create_timer(1.0).timeout
	get_tree().quit()
