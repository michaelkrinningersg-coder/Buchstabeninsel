class_name Umriss
extends Node2D
## Leuchtende gestrichelte Linie um den Platz eines Bauteils.

var linien: Array[PackedVector2Array] = []
var staerke := 1.0
var _t := 0.0


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()


func _draw() -> void:
	var puls := 0.72 + 0.28 * sin(_t * 4.2)
	for l in linien:
		draw_colored_polygon(l, Color(1.0, 0.88, 0.45, 0.16 * puls * staerke))
		var zu := l.duplicate()
		zu.append(l[0])
		draw_polyline(zu, Color(1.0, 0.82, 0.3, 0.35 * puls * staerke), 17.0, true)
		_strich(zu, puls)


func _strich(l: PackedVector2Array, puls: float) -> void:
	var strich := 20.0
	var luecke := 13.0
	var weg := fposmod(_t * 26.0, strich + luecke) - (strich + luecke)
	var s := 0.0
	for i in l.size() - 1:
		var a := l[i]
		var b := l[i + 1]
		var len := a.distance_to(b)
		if len < 0.01:
			continue
		while weg < s + len:
			var von := maxf(weg, s)
			var bis := minf(weg + strich, s + len)
			if bis > von:
				draw_line(a.lerp(b, (von - s) / len), a.lerp(b, (bis - s) / len), Color(1.0, 0.97, 0.8, puls * staerke), 7.0, true)
			if weg + strich > s + len:
				break
			weg += strich + luecke
		s += len
