class_name Wortschatz
## Alle Woerter mit ihren Silben, und welches Wort im Album zu welchem Anlaut gehoert.

const SILBEN := {
	"maus": "MAUS", "hund": "HUND", "kuh": "KUH", "fisch": "FISCH", "mond": "MOND", "baum": "BAUM", "boot": "BOOT", "krebs": "KREBS",
	"ohr": "OHR", "affe": "AF-FE", "ente": "EN-TE", "igel": "I-GEL", "loewe": "LÖ-WE", "katze": "KAT-ZE", "sonne": "SON-NE",
	"apfel": "AP-FEL", "mama": "MA-MA", "muschel": "MU-SCHEL", "lama": "LA-MA", "lampe": "LAM-PE", "leiter": "LEI-TER",
	"insel": "IN-SEL", "iglu": "IG-LU", "imker": "IM-KER", "saege": "SÄ-GE", "seife": "SEI-FE", "salat": "SA-LAT", "sofa": "SO-FA",
	"anker": "AN-KER", "ampel": "AM-PEL", "otter": "OT-TER", "ofen": "O-FEN", "oma": "O-MA", "limo": "LI-MO", "lila": "LI-LA",
	"lolli": "LOL-LI", "lasso": "LAS-SO", "banane": "BA-NA-NE", "melone": "ME-LO-NE", "ameise": "A-MEI-SE", "ananas": "A-NA-NAS",
	"orange": "O-RAN-GE", "libelle": "LI-BEL-LE", "salami": "SA-LA-MI", "omnibus": "OM-NI-BUS", "motorrad": "MO-TOR-RAD",
	"schmetterling": "SCHMET-TER-LING", "lokomotive": "LO-KO-MO-TI-VE",
}
const ANLAUTE := {
	"M": ["maus", "mond", "mama", "muschel", "melone", "motorrad"],
	"A": ["affe", "apfel", "ameise", "ananas", "anker", "ampel"],
	"O": ["oma", "ohr", "ofen", "otter", "orange", "omnibus"],
	"L": ["loewe", "lama", "lampe", "leiter", "limo", "lolli", "lila", "lasso", "libelle", "lokomotive"],
	"I": ["igel", "insel", "iglu", "imker"],
	"S": ["sonne", "sofa", "salat", "seife", "saege", "salami"],
	"*": ["hund", "katze", "kuh", "ente", "fisch", "krebs", "baum", "boot", "banane", "schmetterling"],
}


static func silben(w: String) -> Array:
	return Array(SILBEN[w].split("-"))


static func anlaut(w: String) -> String:
	for z in ANLAUTE:
		if w in ANLAUTE[z]:
			return z
	return "*"
