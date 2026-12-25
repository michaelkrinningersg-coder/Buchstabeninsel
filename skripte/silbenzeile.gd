class_name Silbenzeile
extends Node2D
## Wort in Grossbuchstaben, die Silben abwechselnd blau und rot wie in Silbenfibeln. Ursprung ist die Mitte der Grundlinie.

var texte: Array = []
var groesse := 48
var platz := 300.0                # breiter wird die Zeile nicht, lieber kleiner
var _schrift: Font = load("res://schrift/Andika-Bold.ttf")


static func neu(wort: String, groesse_: int, platz_: float) -> Silbenzeile:
	var z := Silbenzeile.new()
	z.texte = Wortschatz.silben(wort)
	z.groesse = groesse_
	z.platz = platz_
	return z


func _draw() -> void:
	var g := groesse
	var ganz := _schrift.get_string_size("".join(texte), HORIZONTAL_ALIGNMENT_LEFT, -1, g).x
	if ganz > platz:
		g = int(g * platz / ganz)
		ganz = _schrift.get_string_size("".join(texte), HORIZONTAL_ALIGNMENT_LEFT, -1, g).x
	var x := -ganz * 0.5
	for i in texte.size():
		draw_string(_schrift, Vector2(x, 0), texte[i], HORIZONTAL_ALIGNMENT_LEFT, -1, g, Boegen.FARBEN[i % 2])
		x += _schrift.get_string_size(texte[i], HORIZONTAL_ALIGNMENT_LEFT, -1, g).x
