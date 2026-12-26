class_name Spur
extends Node2D
## Ein Buchstabe als Weg im Sand. Der Finger faehrt die Striche in Schreibrichtung ab, die Rinne fuellt sich mit Wasser.
## Ursprung ist die Mitte des Buchstabens.
##
## Striche: Punkte in einem Kasten von 0..1. "l" = Strecken, "c" = Bezierkurven (Startpunkt, dann je drei Punkte),
## "p" = Pfad wie in SVG aus M, L und C, "o" = Bogen (Mitte, Halbachsen, Startwinkel, Winkel in Grad; negativ = gegen den Uhrzeigersinn).

const BREIT := {"I": 0.3, "L": 0.62, "A": 0.86, "O": 0.92, "S": 0.68, "M": 0.98, "E": 0.62, "N": 0.82, "T": 0.82, "R": 0.68, "F": 0.60, "P": 0.64,
	"U": 0.76, "D": 0.76, "H": 0.76, "K": 0.72, "W": 1.16, "B": 0.66, "G": 0.86,
	"J": 0.52, "V": 0.84, "Z": 0.74, "X": 0.78, "Y": 0.80, "C": 0.84, "Q": 0.94,
	"0": 0.66, "1": 0.46, "2": 0.66, "3": 0.62, "4": 0.74, "5": 0.64, "6": 0.62, "7": 0.64, "8": 0.62, "9": 0.62}
const STRICHE := {
	"I": [["l", Vector2(0.5, 0), Vector2(0.5, 1)]],
	"L": [["l", Vector2(0.12, 0), Vector2(0.12, 1), Vector2(0.95, 1)]],
	"A": [["l", Vector2(0.5, 0), Vector2(0.03, 1)], ["l", Vector2(0.5, 0), Vector2(0.97, 1)], ["l", Vector2(0.2, 0.66), Vector2(0.8, 0.66)]],
	"M": [["l", Vector2(0.05, 0), Vector2(0.05, 1)], ["l", Vector2(0.05, 0), Vector2(0.5, 0.7), Vector2(0.95, 0), Vector2(0.95, 1)]],
	"O": [["o", Vector2(0.5, 0.5), Vector2(0.5, 0.5), -90.0, -360.0]],
	"S": [["c", Vector2(0.95, 0.15), Vector2(0.78, -0.05), Vector2(0.06, -0.09), Vector2(0.05, 0.25),
			Vector2(0.04, 0.55), Vector2(0.97, 0.43), Vector2(0.97, 0.74), Vector2(0.97, 1.08), Vector2(0.2, 1.06), Vector2(0.03, 0.85)]],
	"E": [["l", Vector2(0.08, 0), Vector2(0.08, 1)], ["l", Vector2(0.08, 0), Vector2(0.95, 0)], ["l", Vector2(0.08, 0.49), Vector2(0.84, 0.49)],
			["l", Vector2(0.08, 1), Vector2(0.95, 1)]],
	"F": [["l", Vector2(0.08, 0), Vector2(0.08, 1)], ["l", Vector2(0.08, 0), Vector2(0.95, 0)], ["l", Vector2(0.08, 0.49), Vector2(0.84, 0.49)]],
	"T": [["l", Vector2(0.5, 0), Vector2(0.5, 1)], ["l", Vector2(0.03, 0), Vector2(0.97, 0)]],
	"N": [["l", Vector2(0.06, 0), Vector2(0.06, 1)], ["l", Vector2(0.06, 0), Vector2(0.94, 1), Vector2(0.94, 0)]],
	"P": [["l", Vector2(0.08, 0), Vector2(0.08, 1)], ["p", "M .08 0 L .48 0 C .80 0 .97 .10 .97 .27 C .97 .44 .80 .54 .48 .54 L .08 .54"]],
	"R": [["l", Vector2(0.08, 0), Vector2(0.08, 1)], ["p", "M .08 0 L .48 0 C .78 0 .93 .10 .93 .26 C .93 .42 .78 .52 .48 .52 L .30 .52 L .97 1"]],
	"U": [["p", "M .06 0 L .06 .62 C .06 .88 .24 1 .5 1 C .76 1 .94 .88 .94 .62 L .94 0"]],
	"D": [["l", Vector2(0.08, 0), Vector2(0.08, 1)], ["p", "M .08 0 L .38 0 C .76 0 .96 .20 .96 .5 C .96 .80 .76 1 .38 1 L .08 1"]],
	"H": [["l", Vector2(0.06, 0), Vector2(0.06, 1)], ["l", Vector2(0.94, 0), Vector2(0.94, 1)], ["l", Vector2(0.06, 0.5), Vector2(0.94, 0.5)]],
	"K": [["l", Vector2(0.08, 0), Vector2(0.08, 1)], ["l", Vector2(0.92, 0), Vector2(0.14, 0.52), Vector2(0.96, 1)]],
	"W": [["l", Vector2(0.02, 0), Vector2(0.27, 1), Vector2(0.5, 0.12), Vector2(0.73, 1), Vector2(0.98, 0)]],
	"B": [["l", Vector2(0.08, 0), Vector2(0.08, 1)], ["p", "M .08 0 L .46 0 C .74 0 .88 .09 .88 .24 C .88 .39 .74 .48 .46 .48 C .80 .48 .97 .58 .97 .74 C .97 .91 .80 1 .46 1 L .08 1"]],
	"G": [["p", "M .92 .17 C .80 .04 .66 0 .53 0 C .20 0 .04 .22 .04 .5 C .04 .78 .22 1 .54 1 C .80 1 .95 .88 .95 .56 L .58 .56"]],
	"J": [["p", "M .84 0 L .84 .66 C .84 .89 .66 1 .42 1 C .24 1 .10 .93 .02 .81"]],
	"V": [["l", Vector2(0.03, 0), Vector2(0.5, 1), Vector2(0.97, 0)]],
	"Z": [["l", Vector2(0.06, 0), Vector2(0.94, 0), Vector2(0.05, 1), Vector2(0.97, 1)]],
	"X": [["l", Vector2(0.06, 0), Vector2(0.94, 1)], ["l", Vector2(0.94, 0), Vector2(0.06, 1)]],
	"Y": [["l", Vector2(0.03, 0), Vector2(0.5, 0.52)], ["l", Vector2(0.97, 0), Vector2(0.5, 0.52), Vector2(0.5, 1)]],
	"C": [["p", "M .94 .17 C .82 .04 .68 0 .55 0 C .20 0 .04 .22 .04 .5 C .04 .78 .20 1 .55 1 C .70 1 .84 .95 .95 .82"]],
	"Q": [["o", Vector2(0.5, 0.5), Vector2(0.5, 0.5), -90.0, -360.0], ["l", Vector2(0.60, 0.66), Vector2(1.0, 1.04)]],
	# Ziffern, Schreibweise wie im Schreibkurs der Grundschule: 4 und 5 mit zwei Strichen, 7 mit Querstrich
	"0": [["o", Vector2(0.5, 0.5), Vector2(0.5, 0.5), -90.0, -360.0]],
	"1": [["l", Vector2(0.08, 0.32), Vector2(0.78, 0), Vector2(0.78, 1)]],
	"2": [["p", "M .06 .24 C .09 .07 .28 0 .48 0 C .76 0 .93 .12 .93 .30 C .93 .52 .58 .70 .05 1 L .97 1"]],
	"3": [["p", "M .08 .14 C .18 .04 .32 0 .47 0 C .74 0 .89 .10 .89 .25 C .89 .40 .72 .48 .42 .48 C .76 .48 .96 .58 .96 .74 C .96 .91 .74 1 .46 1 C .28 1 .13 .95 .03 .85"]],
	"4": [["l", Vector2(0.52, 0), Vector2(0.04, 0.66), Vector2(0.97, 0.66)], ["l", Vector2(0.70, 0.36), Vector2(0.70, 1)]],
	"5": [["p", "M .16 0 L .11 .44 C .22 .38 .34 .36 .48 .36 C .78 .36 .96 .49 .96 .68 C .96 .88 .76 1 .46 1 C .27 1 .12 .95 .02 .86"], ["l", Vector2(0.16, 0), Vector2(0.90, 0)]],
	"6": [["p", "M .80 0 C .46 .08 .05 .34 .05 .68 C .05 .88 .24 1 .5 1 C .76 1 .95 .87 .95 .68 C .95 .50 .76 .38 .52 .38 C .30 .38 .10 .50 .06 .66"]],
	"7": [["l", Vector2(0.04, 0), Vector2(0.96, 0), Vector2(0.30, 1)], ["l", Vector2(0.26, 0.50), Vector2(0.88, 0.50)]],
	"8": [["p", "M .86 .18 C .80 .06 .66 0 .5 0 C .28 0 .12 .10 .12 .24 C .12 .38 .30 .44 .5 .49 C .74 .55 .96 .60 .96 .76 C .96 .91 .74 1 .5 1 C .26 1 .04 .91 .04 .76 C .04 .60 .26 .55 .5 .49 C .70 .44 .88 .36 .87 .20"]],
	"9": [["p", "M .92 .26 C .89 .10 .72 0 .5 0 C .24 0 .05 .12 .05 .31 C .05 .50 .24 .62 .48 .62 C .72 .62 .90 .48 .93 .28 C .98 .62 .82 .92 .34 1"]],
}
const RINNE := 92.0
const SAND_DUNKEL := Color(0.66, 0.49, 0.31)
const SAND_HELL := Color(1.0, 0.95, 0.83)
const GRUND := Color(0.79, 0.64, 0.45)
const MULDE := Color(0.73, 0.57, 0.38)
const WASSER := Color(0.22, 0.66, 0.73)

var zeichen := ""
var hoehe := 620.0
var stufe := 1                               # 1 Rinne mit Pfeilen, 2 nur Punkte, 3 frei
var wege: Array[PackedVector2Array] = []     # je Strich dichte Punkte
var laengen: Array[float] = []
var stand: Array[float] = []                 # geschaffte Laenge je Strich
var strich := 0                              # aktueller Strich
var tinte: Array[PackedVector2Array] = []    # was der Finger wirklich in den Sand gezogen hat (Stufe 2 und 3)
var schlaengeln := 0.0
var vorfuehren := 0.0                        # beim Zeigen: gefuellte Laenge des aktuellen Strichs
var _t := 0.0
var _schritt := 6.0


static func neu(z: String, stufe_: int, hoehe_: float) -> Spur:
	var s := Spur.new()
	s.zeichen = z
	s.stufe = stufe_
	s.hoehe = hoehe_
	s.material = gekoernt(0.42)
	var kasten := Vector2(BREIT[z] * hoehe_, hoehe_)
	for teil in STRICHE[z]:
		var roh := PackedVector2Array()
		match teil[0]:
			"l":
				for i in range(1, teil.size()):
					roh.append((teil[i] - Vector2(0.5, 0.5)) * kasten)
			"c":
				for k in range(1, teil.size() - 3, 3):
					for i in range(0 if k == 1 else 1, 41):
						roh.append((_bezier(teil[k], teil[k + 1], teil[k + 2], teil[k + 3], i / 40.0) - Vector2(0.5, 0.5)) * kasten)
			"p":
				roh = _pfad(teil[1], kasten)
			"o":
				for i in 121:
					var w := deg_to_rad(teil[3] + teil[4] * i / 120.0)
					roh.append((teil[1] + Vector2(cos(w), sin(w)) * teil[2] - Vector2(0.5, 0.5)) * kasten)
		s.wege.append(s._gleichmaessig(roh))
		s.laengen.append((s.wege[-1].size() - 1) * s._schritt)
		s.stand.append(0.0)
	return s


static func _pfad(text: String, kasten: Vector2) -> PackedVector2Array:
	var aus := PackedVector2Array()
	var w := text.split(" ", false)
	var art := "M"
	var p: Array[Vector2] = []
	var ort := Vector2.ZERO
	var i := 0
	while i < w.size():
		if w[i] in ["M", "L", "C"]:
			art = w[i]
			i += 1
		p.append(Vector2(w[i].to_float(), w[i + 1].to_float()))
		i += 2
		if art == "C" and p.size() < 3:
			continue
		if art == "C":
			for k in range(1, 41):
				aus.append((_bezier(ort, p[0], p[1], p[2], k / 40.0) - Vector2(0.5, 0.5)) * kasten)
		else:
			aus.append((p[0] - Vector2(0.5, 0.5)) * kasten)
		ort = p[-1]
		p.clear()
	return aus


static func gekoernt(staerke: float) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://shader/korn.gdshader")
	m.set_shader_parameter("korn", load("res://bilder/korn.png"))
	m.set_shader_parameter("staerke", staerke)
	return m


static func _bezier(a: Vector2, b: Vector2, c: Vector2, d: Vector2, u: float) -> Vector2:
	return a.lerp(b, u).lerp(b.lerp(c, u), u).lerp(b.lerp(c, u).lerp(c.lerp(d, u), u), u)


func _gleichmaessig(roh: PackedVector2Array) -> PackedVector2Array:
	var aus := PackedVector2Array([roh[0]])
	var rest := _schritt
	for i in roh.size() - 1:
		var a := roh[i]
		var len := a.distance_to(roh[i + 1])
		var weg := rest
		while weg <= len:
			aus.append(a.lerp(roh[i + 1], weg / len))
			weg += _schritt
		rest = weg - len
	aus.append(roh[-1])
	return aus


func punkt(nr: int, weg: float) -> Vector2:
	var w := wege[nr]
	return w[clampi(int(weg / _schritt), 0, w.size() - 1)]


## Hier geht es weiter: Anfang des Strichs oder die Stelle, an der das Kind aufgehoert hat.
func naechster_punkt() -> Vector2:
	return punkt(strich, stand[strich])


func fertig() -> bool:
	return strich >= wege.size()


## Finger bei p (in eigenen Koordinaten). Liefert false, wenn er den Weg verlassen hat.
func folgen(p: Vector2, spielraum: float) -> bool:
	var w := wege[strich]
	var i0 := maxi(int(stand[strich] / _schritt) - 6, 0)
	var i1 := mini(int(stand[strich] / _schritt) + 20, w.size() - 1)
	var bester := -1
	var weite := spielraum
	for i in range(i0, i1 + 1):
		var d := w[i].distance_to(p)
		if d < weite:
			weite = d
			bester = i
	if bester < 0:
		return false
	stand[strich] = maxf(stand[strich], minf(bester * _schritt, laengen[strich]))
	queue_redraw()
	return true


func strich_geschafft() -> bool:
	return stand[strich] >= laengen[strich] - 20.0


func abschliessen() -> void:
	stand[strich] = laengen[strich]
	strich += 1
	# frei geschrieben: Striche, die schon da sind, ueberspringen
	while strich < wege.size() and stand[strich] >= laengen[strich]:
		strich += 1
	queue_redraw()


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()


func _biegen(p: PackedVector2Array) -> PackedVector2Array:
	if schlaengeln <= 0.001:
		return p
	var q := p.duplicate()
	for i in q.size():
		q[i].x += sin(q[i].y * 0.013 + _t * 9.0) * 34.0 * schlaengeln
	return q


## Zittern aus der Fingerspur nehmen, die Form bleibt die des Kindes.
func _glatt(p: PackedVector2Array) -> PackedVector2Array:
	var a := p
	for runde in 3:
		var b := a.duplicate()
		for i in range(1, a.size() - 1):
			b[i] = (a[i - 1] + a[i] * 2.0 + a[i + 1]) * 0.25
		a = b
	return a


func _linie(p: PackedVector2Array, f: Color, b: float, versatz := Vector2.ZERO) -> void:
	if p.size() < 2:
		if p.size() == 1:
			draw_circle(p[0] + versatz, b * 0.5, f, true, -1.0, true)
		return
	draw_set_transform(versatz)
	# Kreise an Ecken und Enden runden den Strich ab
	draw_circle(p[0], b * 0.5, f, true, -1.0, true)
	draw_circle(p[-1], b * 0.5, f, true, -1.0, true)
	var stueck := PackedVector2Array([p[0]])
	for i in range(1, p.size()):
		stueck.append(p[i])
		if i < p.size() - 1 and absf((p[i] - p[i - 1]).angle_to(p[i + 1] - p[i])) > 0.35:
			draw_circle(p[i], b * 0.5, f, true, -1.0, true)
			draw_polyline(stueck, f, b, true)
			stueck = PackedVector2Array([p[i]])
	if stueck.size() > 1:
		draw_polyline(stueck, f, b, true)
	draw_set_transform(Vector2.ZERO)


func _wasser(p: PackedVector2Array) -> void:
	_linie(p, Color(0.93, 0.98, 0.98), RINNE - 10.0)
	_linie(p, WASSER, RINNE - 24.0 + sin(_t * 5.0) * 2.0)
	_linie(p, Color(0.50, 0.84, 0.86), 20.0, Vector2(-9, -9))


func _draw() -> void:
	if stufe == 1:
		# alle Rinnen zuerst, damit sich die Raender nicht ueberschneiden
		var gebogen: Array[PackedVector2Array] = []
		for w in wege:
			gebogen.append(_biegen(w))
		for w in gebogen:
			_linie(w, SAND_HELL, RINNE + 16.0, Vector2(4, 6))
		for w in gebogen:
			_linie(w, SAND_DUNKEL, RINNE + 6.0, Vector2(-2, -4))
		for w in gebogen:
			_linie(w, GRUND, RINNE - 4.0, Vector2(1, 3))
		for w in gebogen:
			_linie(w, MULDE, RINNE - 40.0, Vector2(-3, -4))
		for i in wege.size():
			var voll := maxf(stand[i], vorfuehren if i == strich else 0.0)
			if voll > 0.0:
				_wasser(gebogen[i].slice(0, int(voll / _schritt) + 1))
		if not fertig():
			_pfeile(strich, maxf(stand[strich], vorfuehren))
	else:
		if stufe == 3:
			# zwei Hilfslinien geben Groesse und Platz vor
			for y in [-hoehe * 0.5, hoehe * 0.5]:
				var l := PackedVector2Array()
				for i in 25:
					l.append(Vector2(-430.0 + i * 860.0 / 24.0, y + sin(i * 1.3) * 3.0))
				draw_polyline(l, Color(SAND_HELL, 0.9), 11.0, true)
				draw_set_transform(Vector2(0, -3))
				draw_polyline(l, Color(0.60, 0.44, 0.27, 0.65), 6.0, true)
				draw_set_transform(Vector2.ZERO)
		if stufe == 2 and not fertig():
			for i in range(strich, wege.size()):
				var w := wege[i]
				for k in range(0, w.size(), 8):
					if k * _schritt > stand[i]:
						draw_circle(w[k], 10.0, Color(0.45, 0.31, 0.18, 0.62 if i == strich else 0.34), true, -1.0, true)
						draw_circle(w[k] + Vector2(-2, -3), 4.0, Color(1, 0.95, 0.85, 0.5), true, -1.0, true)
		var spuren := tinte.map(_glatt)
		for s in spuren:
			_linie(_biegen(s), SAND_HELL, 60.0, Vector2(4, 6))
		for s in spuren:
			_linie(_biegen(s), SAND_DUNKEL, 52.0, Vector2(-2, -4))
		for s in spuren:
			_linie(_biegen(s), GRUND, 44.0, Vector2(1, 3))
		for s in spuren:
			_linie(_biegen(s), MULDE, 24.0, Vector2(-2, -2))


## Helle Pfeile wandern in Schreibrichtung durch den Rest der Rinne.
func _pfeile(nr: int, ab: float) -> void:
	var abstand := 104.0
	var weg := ab + 74.0 + fposmod(_t * 46.0, abstand)
	while weg < laengen[nr] - 26.0:
		var p := punkt(nr, weg)
		var r := (punkt(nr, weg + 12.0) - punkt(nr, weg - 12.0)).normalized()
		var q := r.orthogonal()
		var sicht := clampf((weg - ab - 60.0) / 40.0, 0.0, 1.0) * clampf((laengen[nr] - 20.0 - weg) / 40.0, 0.0, 1.0)
		draw_polyline(PackedVector2Array([p - r * 11.0 + q * 19.0, p + r * 11.0, p - r * 11.0 - q * 19.0]), Color(1, 0.98, 0.9, 0.92 * sicht), 10.0, true)
		weg += abstand
