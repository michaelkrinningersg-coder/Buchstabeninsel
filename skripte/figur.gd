class_name Figur
extends Node2D
## Gemalte Figur, die sich wie eine Gliederpuppe bewegt.
## Das Bild liegt auf einem feinen Netz; jeder Netzpunkt haengt an bis zu 8 Knochen.
## Ursprung der Figur ist die Stelle zwischen den Fuessen.

const NETZ := 72

var daten: Dictionary
var massstab := 1.0
var bild_groesse: Vector2
var knochen: Array = []           # {name, eltern, punkt}
var winkel := {}                  # Ruhebewegung, wird jedes Bild neu gesetzt
var pose := {}                    # Zusatzdrehung aus Reaktionen, per Tween bewegt
var stauchung := 1.0              # 1 = normal, < 1 gestaucht, > 1 gestreckt
var blinzeln := 0.0
var zeit := randf() * 10.0
var beschaeftigt := false
var schatten: Sprite2D
var netz: MeshInstance2D
var _mat: ShaderMaterial          # Koerper
var _mats: Array[ShaderMaterial] = []  # Koerper und Arme
var _blinzel_in := 2.0
var schwung := 0.0                # Nachschwingen von Armen und Schwanz, folgt der Auf- und Abbewegung
var _schwung_tempo := 0.0
var _hoehe_alt := 0.0
var _einfall_in := randf_range(1.5, 4.0)
var _einfall_laeuft := false
var eigenleben := true            # aus, solange die Figur gefuehrt wird (Lied, Aufgabe)
var _tweens: Array[Tween] = []
var _glatt := {}                  # geglaettete Pose, damit Unterbrechungen nicht ruckeln
var _grund := Vector2.ZERO        # Ruheplatz des Netzes


## arme: Liste {teile: [Oberarm, Unterarm], hinten: liegt hinter dem Koerper, radius: Schulter in Bildpunkten}
func aufbauen(name_: String, hoehe: float, plan: Array, shader: String, arme: Array = []) -> void:
	var alle: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://bilder/figuren.json"))
	daten = alle[name_]
	bild_groesse = Vector2(daten.groesse[0], daten.groesse[1])
	massstab = hoehe / bild_groesse.y
	for eintrag in plan:
		var p: Array = daten.punkte[eintrag[0]]
		knochen.append({"name": eintrag[0], "eltern": eintrag[1], "punkt": Vector2(p[0], p[1])})
		winkel[eintrag[0]] = 0.0
		pose[eintrag[0]] = 0.0
		_glatt[eintrag[0]] = 0.0
	schatten = Sprite2D.new()
	schatten.texture = load("res://bilder/schatten.png")
	schatten.scale = Vector2(bild_groesse.x * massstab / 360.0, 0.22 * bild_groesse.x * massstab / 200.0)
	add_child(schatten)
	netz = MeshInstance2D.new()       # unsichtbarer Traeger, die Lagen haengen darunter
	netz.scale = Vector2.ONE * massstab
	netz.position = -knochen[0].punkt * massstab
	add_child(netz)
	_grund = netz.position
	_hoehe_alt = _grund.y
	var form := _netz_bauen()
	var bild: Texture2D = load("res://bilder/%s.png" % name_)
	var namen := knochen.map(func(k: Dictionary) -> String: return k.name)
	var reihe := []
	for i in arme.size():
		if arme[i].hinten:
			reihe.append(i + 1)
	reihe.append(0)
	for i in arme.size():
		if not arme[i].hinten:
			reihe.append(i + 1)
	for lage in reihe:
		var m := ShaderMaterial.new()
		m.shader = load("res://shader/%s.gdshader" % shader)
		m.set_shader_parameter("lage", lage)
		m.set_shader_parameter("bildgroesse", bild_groesse)
		for k in ["a", "b", "c"]:
			m.set_shader_parameter("gew_" + k, load("res://bilder/%s_gewicht_%s.png" % [name_, k]))
		for i in arme.size():
			var t: Array = arme[i].teile
			var idx := Vector2i(namen.find(t[0]), namen.find(t[1]) if t.size() > 1 else -1)
			m.set_shader_parameter("arm_" + ["a", "b"][i], idx)
			m.set_shader_parameter("schulter_" + ["a", "b"][i], knochen[idx.x].punkt)
			m.set_shader_parameter("schulter_r", arme[i].radius)
		var teil := MeshInstance2D.new()
		teil.mesh = form
		teil.texture = bild
		teil.material = m
		netz.add_child(teil)
		_mats.append(m)
		if lage == 0:
			_mat = m


func gesicht(name_: String, zu: bool, auf: bool) -> void:
	_mat.set_shader_parameter("hat_zu", zu)
	_mat.set_shader_parameter("hat_auf", auf)
	if zu:
		_mat.set_shader_parameter("bild_zu", load("res://bilder/%s_zu.png" % name_))
	if auf:
		_mat.set_shader_parameter("bild_auf", load("res://bilder/%s_auf.png" % name_))
	for k in ["lid_oben", "lid_unten", "trennung"]:
		_mat.set_shader_parameter(k, daten.punkte[k][1] / bild_groesse.y)


func mund(wert: float) -> void:
	_mat.set_shader_parameter("mund", wert)


func _netz_bauen() -> ArrayMesh:
	var ecken := PackedVector3Array()
	var uv := PackedVector2Array()
	var idx := PackedInt32Array()
	var ny := int(NETZ * bild_groesse.y / bild_groesse.x)
	for j in ny + 1:
		for i in NETZ + 1:
			var q := Vector2(float(i) / NETZ, float(j) / ny)
			uv.append(q)
			ecken.append(Vector3(q.x * bild_groesse.x, q.y * bild_groesse.y, 0))
	for j in ny:
		for i in NETZ:
			var a := j * (NETZ + 1) + i
			idx.append_array([a, a + 1, a + NETZ + 1, a + 1, a + NETZ + 2, a + NETZ + 1])
	var felder := []
	felder.resize(Mesh.ARRAY_MAX)
	felder[Mesh.ARRAY_VERTEX] = ecken
	felder[Mesh.ARRAY_TEX_UV] = uv
	felder[Mesh.ARRAY_INDEX] = idx
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, felder)
	return m


func _process(delta: float) -> void:
	zeit += delta
	_blinzeln(delta)
	_nachschwingen(delta)
	if eigenleben and not beschaeftigt:
		_einfall_in -= delta
		if _einfall_in < 0.0:
			_einfall_in = randf_range(2.4, 5.0)
			_einfall_spielen()
	ruhe(delta)
	_knochen_senden()


## Von den Figuren ueberschrieben: setzt winkel[...] fuer die Ruhebewegung.
func ruhe(_delta: float) -> void:
	pass


## Kleine Regung von sich aus, wenn niemand tippt. Von den Figuren ueberschrieben.
func einfall() -> void:
	pass


func _einfall_spielen() -> void:
	beschaeftigt = true
	_einfall_laeuft = true
	await einfall()
	_einfall_laeuft = false
	beschaeftigt = false


## Tween, der sich durch einen Fingertipp unterbrechen laesst.
func bewegung() -> Tween:
	_tweens = _tweens.filter(func(t: Tween) -> bool: return t.is_valid())
	var tw := create_tween()
	_tweens.append(tw)
	return tw


## Belegt die Figur fuer eine Reaktion. Eigene Einfaelle werden dafuer sofort abgebrochen,
## damit jeder Fingertipp eine Antwort bekommt.
func frei_machen() -> bool:
	if beschaeftigt and not _einfall_laeuft:
		return false
	if _einfall_laeuft:
		for t in _tweens:
			t.kill()      # die wartende Funktion laeuft danach nicht mehr weiter
		_tweens.clear()
		_einfall_laeuft = false
		for k in pose:
			pose[k] = 0.0
		stauchung = 1.0
		netz.position = _grund
		netz.rotation = 0.0
		schatten.modulate.a = 1.0
		ruhelage()
	beschaeftigt = true
	return true


## Setzt Mimik und Sonderwerte zurueck. Von den Figuren ueberschrieben.
func ruhelage() -> void:
	pass


## Freude ueber etwas, das in der Szene passiert.
func staunen() -> void:
	if not frei_machen():
		return
	await huepfer(randf_range(34.0, 52.0), 0.36).finished
	beschaeftigt = false


func _nachschwingen(delta: float) -> void:
	var tempo := (netz.position.y - _hoehe_alt) / maxf(delta, 0.001)
	_hoehe_alt = netz.position.y
	var ziel := clampf(tempo / 700.0, -1.0, 1.0)
	_schwung_tempo += ((ziel - schwung) * 260.0 - _schwung_tempo * 13.0) * minf(delta, 0.033)
	schwung += _schwung_tempo * minf(delta, 0.033)


func _blinzeln(delta: float) -> void:
	_blinzel_in -= delta
	if _blinzel_in < 0.0:
		_blinzel_in = randf_range(2.2, 5.0)
		var tw := create_tween()
		tw.tween_property(self, "blinzeln", 1.0, 0.07)
		tw.tween_interval(0.05)
		tw.tween_property(self, "blinzeln", 0.0, 0.1)
		if randf() < 0.25:
			tw.tween_property(self, "blinzeln", 1.0, 0.07)
			tw.tween_property(self, "blinzeln", 0.0, 0.1)
	_mat.set_shader_parameter("blinzeln", blinzeln)


func _knochen_senden() -> void:
	var welt := []
	var achsen := PackedVector4Array()
	var versatz := PackedVector2Array()
	for k in knochen:
		var skala := Vector2.ONE
		if k.name == "rumpf":
			var atem := sin(zeit * 2.3) * 0.02
			skala = Vector2(1.0 - atem * 0.5 + (1.0 - stauchung) * 0.5, stauchung + atem)
		_glatt[k.name] = lerpf(_glatt[k.name], pose[k.name], 1.0 - exp(-get_process_delta_time() * 38.0))
		var w: float = winkel[k.name] + _glatt[k.name]
		var eigen := Transform2D(w, skala, 0.0, k.punkt) * Transform2D(0.0, -k.punkt)
		var t: Transform2D = eigen if k.eltern < 0 else welt[k.eltern] * eigen
		welt.append(t)
		achsen.append(Vector4(t.x.x, t.x.y, t.y.x, t.y.y))
		versatz.append(t.origin)
	while achsen.size() < 8:
		achsen.append(Vector4(1, 0, 0, 1))
		versatz.append(Vector2.ZERO)
	for m in _mats:
		m.set_shader_parameter("achsen", achsen)
		m.set_shader_parameter("versatz", versatz)


func setze_pose(wert: float, teil: String) -> void:
	pose[teil] = wert


## Haengt eine Drehung an einen Tween an.
func dreh(tw: Tween, teil: String, von: float, nach: float, dauer: float) -> MethodTweener:
	return tw.tween_method(setze_pose.bind(teil), von, nach, dauer).set_trans(Tween.TRANS_SINE)


func getroffen(p: Vector2) -> bool:
	var q := (netz.global_transform.affine_inverse() * p) / bild_groesse
	return Rect2(0.12, 0.02, 0.76, 0.96).has_point(q)


func huepfer(hoehe: float, dauer := 0.42) -> Tween:
	var start := _grund.y
	var tw := bewegung()
	tw.tween_property(self, "stauchung", 0.88, 0.09)
	tw.tween_property(self, "stauchung", 1.06, 0.07)
	tw.parallel().tween_property(netz, "position:y", start - hoehe, dauer * 0.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(schatten, "modulate:a", 0.45, dauer * 0.5)
	tw.tween_property(netz, "position:y", start, dauer * 0.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(schatten, "modulate:a", 1.0, dauer * 0.5)
	tw.tween_callback(Klang.spiele.bind("landen", -8.0))
	tw.tween_property(self, "stauchung", 0.9, 0.07)
	tw.tween_property(self, "stauchung", 1.0, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	return tw
