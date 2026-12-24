extends Node
## Lernstand, nur lokal auf diesem Rechner (user://stand.json).

const DATEI := "user://stand.json"
var daten := {"laute": {}, "silben": {}}


func _ready() -> void:
	if FileAccess.file_exists(DATEI):
		var d = JSON.parse_string(FileAccess.get_file_as_string(DATEI))
		if d is Dictionary and d.has("laute"):
			daten.merge(d, true)


func laut(z: String) -> Dictionary:
	return _eintrag("laute", z)


func silbe(s: String) -> Dictionary:
	return _eintrag("silben", s)


func _eintrag(bereich: String, z: String) -> Dictionary:
	if not daten[bereich].has(z):
		daten[bereich][z] = {"allein": 0, "mit_hilfe": 0, "runden": 0}
	return daten[bereich][z]


func geloest(z: String, hilfen: int, bereich := "laute") -> void:
	_eintrag(bereich, z)["allein" if hilfen == 0 else "mit_hilfe"] += 1
	_speichern()


func runde(z: String, bereich := "laute") -> void:
	_eintrag(bereich, z).runden += 1
	_speichern()


func _speichern() -> void:
	var f := FileAccess.open(DATEI, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(daten, "\t"))
