class_name Linse
extends Node2D
## Blick durchs Fernrohr: runder Ausschnitt mit Messingring und einem Bild (oder Buchstaben) darin.

const DURCHMESSER := 400.0

var wort := ""
var bild: Sprite2D
var ring: Sprite2D
var himmel: Sprite2D
var schrift: Label
var leuchten: Sprite2D
var gedimmt := false
var menge: Array[Muenze] = []
var groesse := 1.0                 # Groesse im offenen Zustand
var _t := randf() * 6.0
var _bild_s := Vector2.ONE


func _init() -> void:
	leuchten = _sprite("schein", DURCHMESSER * 1.85)
	leuchten.modulate = Color(1.0, 0.86, 0.3, 0.0)
	himmel = _sprite("linse", DURCHMESSER * 0.9)
	bild = Sprite2D.new()
	add_child(bild)
	schrift = Label.new()
	schrift.size = Vector2(DURCHMESSER, DURCHMESSER)
	schrift.position = -schrift.size * 0.5
	schrift.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	schrift.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var s := LabelSettings.new()
	s.font = load("res://schrift/Andika-Bold.ttf")
	s.font_size = 250
	s.font_color = Color(0.42, 0.24, 0.11)
	schrift.label_settings = s
	add_child(schrift)
	ring = _sprite("messingring", DURCHMESSER)
	scale = Vector2.ZERO


func _sprite(datei: String, breite: float) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = load("res://bilder/%s.png" % datei)
	s.scale = Vector2.ONE * breite / s.texture.get_width()
	add_child(s)
	return s


const WUERFEL := {1: [4], 2: [0, 8], 3: [0, 4, 8], 4: [0, 2, 6, 8], 5: [0, 2, 4, 6, 8]}      # Plaetze in einem Feld von 3 x 3


## n Muenzen: bis 5 wie auf dem Wuerfel, darueber eine volle Fuenferreihe und der Rest. Bei 0 bleibt die Linse leer.
func zeige_menge(n: int) -> void:
	_menge_weg()
	wort = str(n)
	schrift.text = ""
	bild.texture = null
	_bild_s = Vector2.ONE
	bild.scale = _bild_s
	for i in n:
		var ort := Vector2((i % 5 - 2) * 60.0, -32.0 + (i / 5) * 64.0)
		if n <= 5:
			ort = Vector2(WUERFEL[n][i] % 3 - 1, WUERFEL[n][i] / 3 - 1) * 74.0
		var m := Muenze.neu(ort, 86.0 if n <= 5 else 56.0)
		bild.add_child(m)
		menge.append(m)
	_ruhe()


func _menge_weg() -> void:
	for m in menge:
		m.queue_free()
	menge.clear()


func zeige_bild(w: String) -> void:
	_menge_weg()
	wort = w
	schrift.text = ""
	bild.texture = load("res://bilder/w_%s.png" % w)
	var g := bild.texture.get_size()
	_bild_s = Vector2.ONE * minf(DURCHMESSER * 0.62 / g.x, DURCHMESSER * 0.58 / g.y)
	bild.scale = _bild_s
	_ruhe()


func zeige_buchstabe(z: String) -> void:
	_menge_weg()
	wort = z
	bild.texture = null
	schrift.label_settings.font_size = [250, 178, 140][mini(z.length(), 3) - 1]
	schrift.text = z
	_ruhe()


func _ruhe() -> void:
	gedimmt = false
	modulate = Color.WHITE
	leuchten.modulate.a = 0.0


func _process(delta: float) -> void:
	_t += delta
	bild.rotation = sin(_t * 1.6) * 0.04
	bild.position.y = sin(_t * 2.1) * 4.0


func auf() -> Tween:
	Klang.spiele("plopp", -6.0, randf_range(0.9, 1.1))
	var tw := create_tween()
	tw.tween_property(self, "scale", Vector2.ONE * groesse, 0.32).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	return tw


func zu() -> Tween:
	var tw := create_tween()
	tw.tween_property(self, "scale", Vector2.ZERO, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	return tw


## Bild huepft kurz, zum Beispiel wenn sein Wort gesprochen wird.
func huepfen() -> void:
	var tw := create_tween()
	tw.tween_property(bild, "scale", _bild_s * 1.18, 0.14).set_trans(Tween.TRANS_SINE)
	tw.tween_property(bild, "scale", _bild_s, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## Freundliches Kopfschuetteln statt Fehlerton.
func schuetteln() -> void:
	var tw := create_tween()
	for w in [0.07, -0.06, 0.04, 0.0]:
		tw.tween_property(self, "rotation", w, 0.09).set_trans(Tween.TRANS_SINE)


func dimmen() -> void:
	gedimmt = true
	create_tween().tween_property(self, "modulate", Color(0.8, 0.82, 0.85, 0.42), 0.4)


func strahlen(an: bool) -> void:
	create_tween().tween_property(leuchten, "modulate:a", 1.0 if an else 0.0, 0.3)


func jubeln() -> void:
	var tw := create_tween()
	tw.tween_property(self, "scale", Vector2.ONE * groesse * 1.16, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(self, "scale", Vector2.ONE * groesse * 1.08, 0.2)


func getroffen(p: Vector2) -> bool:
	return scale.x > groesse * 0.6 and global_position.distance_to(p) < DURCHMESSER * 0.52 * groesse
