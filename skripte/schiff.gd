class_name Schiff
extends Node2D
## Das Piratenschiff im Bau. Ursprung ist die Mitte der Unterkante des Rumpfs.

const TEILE := ["steuerrad", "strickleiter", "bullaugen", "segel", "flagge", "rettungsring", "anker", "laterne", "fock",
	"glocke", "wimpel", "drachenkopf"]
var bild: Sprite2D
var schatten: Sprite2D
var beschaeftigt := false
var aktion: Callable
var daten: Dictionary
var _werte: Array[float] = []


static func neu(ort: Vector2, massstab: float) -> Schiff:
	var s := Schiff.new()
	s.position = ort
	s.daten = JSON.parse_string(FileAccess.get_file_as_string("res://daten/schiff.json"))
	var r: Array = s.daten.rumpf
	s.schatten = Sprite2D.new()
	s.schatten.texture = load("res://bilder/schatten.png")
	s.schatten.scale = Vector2((r[2] - r[0]) * massstab * 1.05 / 360.0, (r[2] - r[0]) * massstab * 0.22 / 200.0)
	s.schatten.position.y = -70.0 * massstab
	s.add_child(s.schatten)
	s.bild = Sprite2D.new()
	s.bild.centered = false
	s.bild.texture = load("res://bilder/schiff_wrack.png")
	s.bild.offset = -Vector2((r[0] + r[2]) * 0.5, r[3])
	s.bild.scale = Vector2.ONE * massstab
	var m := ShaderMaterial.new()
	m.shader = load("res://shader/schiff.gdshader")
	for k in ["voll", "ohne_mast", "karte"]:
		m.set_shader_parameter(k, load("res://bilder/schiff_%s.png" % k))
	s.bild.material = m
	s.add_child(s.bild)
	s._werte.resize(16)
	s._werte.fill(0.0)
	s.setze(Stand.schiff().gebaut)
	return s


## Die ersten n Teile sind angebaut.
func setze(n: int) -> void:
	for i in TEILE.size():
		_werte[i + 1] = 1.0 if i < n else 0.0
	_senden()


func anbauen(i: int) -> Tween:
	var tw := create_tween()
	tw.tween_method(func(u: float) -> void:
		_werte[i + 1] = u
		_senden(), 0.0, 1.0, 0.25)
	return tw


func _senden() -> void:
	bild.material.set_shader_parameter("gebaut", PackedFloat32Array(_werte))


## Bildpunkt des Schiffsbilds in Weltkoordinaten.
func ort_von(p: Vector2) -> Vector2:
	return bild.to_global(p + bild.offset)


func teil_ort(i: int) -> Vector2:
	var m: Array = daten.teile[i].mitte
	return ort_von(Vector2(m[0], m[1]))


func wippen() -> Tween:
	var tw := create_tween()
	for w in [0.03, -0.026, 0.018, -0.01, 0.0]:
		tw.tween_property(bild, "rotation", w, 0.28).set_trans(Tween.TRANS_SINE)
	return tw


func getroffen(p: Vector2) -> bool:
	var q := bild.to_local(p) - bild.offset
	var r: Array = daten.rumpf
	return Rect2(r[0], r[1], r[2] - r[0], r[3] - r[1]).has_point(q)


func antippen() -> void:
	if beschaeftigt or not aktion.is_valid():
		return
	beschaeftigt = true
	await aktion.call()
	beschaeftigt = false
