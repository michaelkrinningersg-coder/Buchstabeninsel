extends Node
## Spielt eine feste Folge von Fingertipps ab, um einen Film aufzunehmen.
## Aufruf: godot --path . --write-movie film.avi --fixed-fps 30 -- --film


func _ready() -> void:
	var s = get_parent()
	var plan := [
		[5.5, Vector2(470, 700)], [2.6, Vector2(1530, 760)], [2.2, s.truhe.position - Vector2(0, 60)],
		[3.0, Vector2(1120, 900)], [2.6, Vector2(1120, 900)], [3.6, s.ort(860, 360)],
	]
	for p in plan:
		await get_tree().create_timer(p[0]).timeout
		s.tippen(p[1])
	await get_tree().create_timer(4.5).timeout
	get_tree().quit()
