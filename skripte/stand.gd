extends Node
## Lernstand, nur lokal auf diesem Rechner (user://stand.json).

const DATEI := "user://stand.json"
var daten := {"laute": {}}


func _ready() -> void:
	if FileAccess.file_exists(DATEI):
		var d = JSON.parse_string(FileAccess.get_file_as_string(DATEI))
		if d is Dictionary and d.has("laute"):
			daten = d


func laut(z: String) -> Dictionary:
	if not daten.laute.has(z):
		daten.laute[z] = {"allein": 0, "mit_hilfe": 0, "runden": 0}
	return daten.laute[z]


func geloest(z: String, hilfen: int) -> void:
	laut(z)["allein" if hilfen == 0 else "mit_hilfe"] += 1
	_speichern()


func runde(z: String) -> void:
	laut(z).runden += 1
	_speichern()


func _speichern() -> void:
	var f := FileAccess.open(DATEI, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(daten, "\t"))
