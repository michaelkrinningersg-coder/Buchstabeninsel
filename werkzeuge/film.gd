extends Node
## Spielt eine feste Folge von Fingertipps ab, um einen Film aufzunehmen.
## Aufruf: godot --path . --write-movie film.avi --fixed-fps 30 -- --film


func _ready() -> void:
	var s = get_parent()
	var plan := [
		[1.6, Vector2(470, 700)], [2.6, Vector2(1530, 760)], [2.2, Vector2(1120, 900)], [2.4, Vector2(1120, 900)],
		[2.2, s.truhe.position - Vector2(0, 60)], [2.0, s.fass.position - Vector2(0, 60)], [2.6, s.ort(860, 360)],
		[1.8, s.muschel.position - Vector2(0, 40)], [1.6, Vector2(470, 700)], [2.8, s.papagei.position - Vector2(0, 40)],
		[2.4, s.ort(680, 260)], [2.0, Vector2(72, 300)], [2.2, s.krebs.position - Vector2(0, 40)], [1.8, Vector2(1530, 760)],
	]
	for p in plan:
		await get_tree().create_timer(p[0]).timeout
		s.tippen(p[1])
	await get_tree().create_timer(3.4).timeout
	get_tree().quit()
