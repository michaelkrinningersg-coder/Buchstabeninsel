class_name Klotz
extends Node2D
## Holzklotz mit einem Buchstaben. Ursprung ist die Mitte der Unterkante.

var zeichen := ""
var kante := 112.0
var breite := 112.0                 # SCH, EI und AU koennen auf einem breiten Klotz stehen
var bild: Sprite2D
var schrift: Label


const BREITER := [1.0, 1.36, 1.86]


## breit: mehrere Buchstaben in voller Groesse auf einem breiten Klotz statt klein auf einem quadratischen.
static func neu(z: String, kante_: float, breit := false) -> Klotz:
	var k := Klotz.new()
	k.zeichen = z
	k.kante = kante_
	var n := mini(z.length(), 3) if breit else 1
	k.breite = kante_ * BREITER[n - 1]
	k.bild = Sprite2D.new()
	k.bild.texture = load(["res://bilder/klotz.png", "res://bilder/klotz_2.png", "res://bilder/klotz_3.png"][n - 1])
	k.bild.scale = Vector2.ONE * k.breite / k.bild.texture.get_width()
	k.bild.position.y = -kante_ * 0.5
	k.add_child(k.bild)
	k.schrift = Label.new()
	# mehrere Buchstaben fuer einen Laut (SCH, EI, AU) werden kleiner, damit sie auf den Klotz passen
	var anteil: float = 0.68 if z.length() < 2 or breit or z.is_valid_int() else (0.52 if z.length() == 2 else 0.36)
	# Andika hat viel Luft nach oben und unten: Grossbuchstaben sitzen 5,5 % unter der Zeilenmitte
	k.schrift.size = Vector2(k.breite, kante_ * 1.2) * 4.0
	k.schrift.scale = Vector2.ONE * 0.25
	k.schrift.position = Vector2(-k.breite * 0.5, -kante_ * 1.1 - kante_ * 0.053 * anteil)
	k.schrift.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	k.schrift.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var s := LabelSettings.new()
	var f: FontFile = load("res://schrift/Andika-Bold.ttf")
	f.generate_mipmaps = true                 # sonst fransen gedrehte Buchstaben aus
	s.font = f
	k.schrift.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	s.font_size = int(kante_ * anteil * 4.0)
	s.font_color = Color(0.36, 0.19, 0.08)
	k.schrift.label_settings = s
	k.schrift.text = z
	k.add_child(k.schrift)
	return k


func huepfen(hoch := 26.0) -> Tween:
	var tw := create_tween()
	for teil in [bild, schrift]:
		var y: float = teil.position.y
		var t := create_tween()
		t.tween_property(teil, "position:y", y - hoch, 0.13).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		t.tween_property(teil, "position:y", y, 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_interval(0.29)
	return tw
