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
	"nest": "NEST", "nuss": "NUSS", "tisch": "TISCH", "ring": "RING", "frosch": "FROSCH", "fuchs": "FUCHS", "pilz": "PILZ",
	"nase": "NA-SE", "papa": "PA-PA", "opa": "O-PA", "tasse": "TAS-SE", "palme": "PAL-ME", "esel": "E-SEL", "pirat": "PI-RAT", "tiger": "TI-GER",
	"feder": "FE-DER", "fahrrad": "FAHR-RAD", "pizza": "PIZ-ZA", "nashorn": "NAS-HORN", "nadel": "NA-DEL", "rucksack": "RUCK-SACK",
	"tomate": "TO-MA-TE", "elefant": "E-LE-FANT", "rakete": "RA-KE-TE", "roboter": "RO-BO-TER", "telefon": "TE-LE-FON", "pinguin": "PIN-GU-IN",
	"papagei": "PA-PA-GEI", "erdbeere": "ERD-BEE-RE", "regenbogen": "RE-GEN-BO-GEN",
	"uhr": "UHR", "haus": "HAUS", "hut": "HUT", "herz": "HERZ", "wal": "WAL", "wurm": "WURM", "wolf": "WOLF", "ball": "BALL", "baer": "BÄR",
	"buch": "BUCH", "geist": "GEIST", "uhu": "U-HU", "ufo": "U-FO", "dino": "DI-NO", "delfin": "DEL-FIN", "drache": "DRA-CHE", "dose": "DO-SE",
	"daumen": "DAU-MEN", "hase": "HA-SE", "hose": "HO-SE", "koffer": "KOF-FER", "kamel": "KA-MEL", "kuchen": "KU-CHEN", "krone": "KRO-NE",
	"wolke": "WOL-KE", "wuerfel": "WÜR-FEL", "biene": "BIE-NE", "gabel": "GA-BEL", "gurke": "GUR-KE", "giraffe": "GI-RAF-FE",
	"gitarre": "GI-TAR-RE", "unterhose": "UN-TER-HO-SE",
	"schmetterling": "SCHMET-TER-LING", "lokomotive": "LO-KO-MO-TI-VE",
	"jacke": "JA-CKE", "jojo": "JO-JO", "joghurt": "JO-GHURT", "zebra": "ZE-BRA", "zahn": "ZAHN", "zitrone": "ZI-TRO-NE", "zelt": "ZELT", "zug": "ZUG",
	"schaf": "SCHAF", "schiff": "SCHIFF", "schuh": "SCHUH", "schere": "SCHE-RE", "schlange": "SCHLAN-GE", "schnecke": "SCHNE-CKE", "schwein": "SCHWEIN",
	"eis": "EIS", "eimer": "EI-MER", "eidechse": "EI-DECH-SE", "eichhoernchen": "EICH-HÖRN-CHEN", "auto": "AU-TO", "auge": "AU-GE", "aufzug": "AUF-ZUG",
	"vogel": "VO-GEL", "vase": "VA-SE", "vulkan": "VUL-KAN", "xylophon": "XY-LO-FON", "yak": "YAK", "clown": "CLOWN", "computer": "COM-PU-TER",
	"qualle": "QUAL-LE", "quadrat": "QUA-DRAT",
}
const ANLAUTE := {
	"M": ["maus", "mond", "mama", "muschel", "melone", "motorrad"],
	"A": ["affe", "apfel", "ameise", "ananas", "anker", "ampel"],
	"O": ["oma", "opa", "ohr", "ofen", "otter", "orange", "omnibus"],
	"L": ["loewe", "lama", "lampe", "leiter", "limo", "lolli", "lila", "lasso", "libelle", "lokomotive"],
	"I": ["igel", "insel", "iglu", "imker"],
	"S": ["sonne", "sofa", "salat", "seife", "saege", "salami"],
	"E": ["ente", "esel", "elefant", "erdbeere"],
	"N": ["nase", "nest", "nuss", "nadel", "nashorn"],
	"T": ["tomate", "tiger", "tasse", "tisch", "telefon"],
	"R": ["rakete", "roboter", "ring", "rucksack", "regenbogen"],
	"F": ["fisch", "frosch", "fuchs", "feder", "fahrrad"],
	"P": ["papa", "pinguin", "papagei", "pilz", "palme", "pizza", "pirat"],
	"U": ["uhu", "uhr", "ufo", "unterhose"],
	"D": ["drache", "dino", "delfin", "dose", "daumen"],
	"H": ["hund", "hase", "haus", "hose", "hut", "herz"],
	"K": ["katze", "kuh", "krebs", "kamel", "koffer", "kuchen", "krone"],
	"W": ["wal", "wolke", "wolf", "wurm", "wuerfel"],
	"B": ["baum", "boot", "ball", "baer", "biene", "buch", "banane"],
	"G": ["gabel", "gurke", "geist", "giraffe", "gitarre"],
	"J": ["jacke", "jojo", "joghurt"],
	"Z": ["zebra", "zahn", "zitrone", "zelt", "zug"],
	"SCH": ["schaf", "schiff", "schuh", "schere", "schlange", "schnecke", "schwein", "schmetterling"],
	"EI": ["eis", "eimer", "eidechse", "eichhoernchen"],
	"AU": ["auto", "auge", "aufzug"],
	"V": ["vogel", "vase", "vulkan"],
	"X": ["xylophon"],
	"Y": ["yak"],
	"C": ["clown", "computer"],
	"Q": ["qualle", "quadrat"],
}
## Buchstaben, deren Laut zu einem anderen Zeichen gehoert (V klingt wie F oder W, C wie K). Mit dem Ohr findet man sie nicht,
## deshalb kommen sie nicht ins Fernrohr, sondern nur in den Sand und auf die Sternseite des Albums.
const SELTEN := ["V", "X", "Y", "C", "Q"]
const LAUT_WIE := {"V": "f", "C": "k", "Y": "j"}
const LAUT_IM_WORT := {"vase": "w", "vulkan": "w"}


static func silben(w: String) -> Array:
	return Array(SILBEN[w].split("-"))


static func anlaut(w: String) -> String:
	for z in ANLAUTE:
		if w in ANLAUTE[z]:
			return z
	return "*"


## Tondatei zum Laut eines Buchstabens. Bei V kommt es auf das Wort an: Vogel mit F, Vase mit W.
static func laut(z: String, wort := "") -> String:
	return "laut_" + LAUT_IM_WORT.get(wort, LAUT_WIE.get(z, z.to_lower()))
