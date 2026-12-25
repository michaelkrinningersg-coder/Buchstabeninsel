extends Node
## Selbsttest des Hoehleneingangs: Bild, dann fuehrt das Tablett ins Spiel „Truhe fuellen“.
var ordner := "user://"


func _ready() -> void:
	var s = get_parent()
	await get_tree().create_timer(1.6).timeout
	await bild("h0_hoehle")
	var baum := get_tree()
	for ziel in [["truhe", s.truhe.position - Vector2(0, 100)], ["schatz", s.tablett.position - Vector2(0, 100)]]:
		if s == null or not is_instance_valid(s):
			break
		print("AUFGABE trifft ", ziel[0], " ", s.get(("truhe" if ziel[0] == "truhe" else "tablett")).getroffen(ziel[1]))
	print("PROBE FERTIG")
	baum.quit()


func bild(name_: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg("%s/%s.jpg" % [ordner, name_], 0.88)
