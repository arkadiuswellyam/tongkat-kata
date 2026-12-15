class_name WordCatalog
extends RefCounted
## Reading vocabulary for Tongkat Kata, organised in 4 difficulty
## levels that rise automatically as rounds progress (see GameScreen):
##   Level 1  Dasar      short, everyday words (2 syllables)
##   Level 2  Menengah   3-syllable common words
##   Level 3  Mahir      longer / less common words
##   Level 4  Lanjutan   longest and most specific words
##
## The original 47 words live below; the 320 words sliced from the
## five 10x10 sheets are curated in data/sheet_words.csv
## (sheet,row,col,word,syllables,level) and cut into assets/words/
## by tools/slice_words.gd. Every word appears only once in the
## catalog even if several sheets drew it.

const MAX_LEVEL := 4
const CSV_PATH := "res://data/sheet_words.csv"

static var _cache: Array = []


static func all_words() -> Array:
	if not _cache.is_empty():
		return _cache
	var out: Array = []
	# word, syllables, level
	var raw := [
		["baju", "BA-JU", 1], ["bola", "BO-LA", 1], ["buku", "BU-KU", 1],
		["dadu", "DA-DU", 1], ["gigi", "GI-GI", 1], ["gula", "GU-LA", 1],
		["jari", "JA-RI", 1], ["kaki", "KA-KI", 1], ["kopi", "KO-PI", 1],
		["kuda", "KU-DA", 1], ["kuku", "KU-KU", 1], ["mata", "MA-TA", 1],
		["meja", "ME-JA", 1], ["nasi", "NA-SI", 1], ["paku", "PA-KU", 1],
		["ban", "BAN", 1], ["roti", "RO-TI", 1], ["sapi", "SA-PI", 1],
		["susu", "SU-SU", 1], ["tali", "TA-LI", 1], ["topi", "TO-PI", 1],
		["batu", "BA-TU", 1], ["keju", "KE-JU", 1], ["api", "A-PI", 1],
		["ubi", "U-BI", 1], ["apel", "A-PEL", 1], ["awan", "A-WAN", 1],
		["ayam", "A-YAM", 1], ["ikan", "I-KAN", 1],
		["balon", "BA-LON", 2], ["bebek", "BE-BEK", 2], ["botol", "BO-TOL", 2],
		["bulan", "BU-LAN", 2], ["gajah", "GA-JAH", 2], ["gelas", "GE-LAS", 2],
		["gitar", "GI-TAR", 2], ["hujan", "HU-JAN", 2], ["jarum", "JA-RUM", 2],
		["jeruk", "JE-RUK", 2], ["kasur", "KA-SUR", 2], ["kipas", "KI-PAS", 2],
		["mobil", "MO-BIL", 2], ["pohon", "PO-HON", 2], ["rumah", "RU-MAH", 2],
		["telur", "TE-LUR", 2], ["perahu", "PE-RA-HU", 2], ["kucing", "KU-CING", 2],
	]
	for e in raw:
		out.append(_entry(e[0], e[1], int(e[2])))
	out.append_array(_csv_words())
	_cache = out
	return _cache


static func _entry(word: String, syllables: String, level: int) -> Dictionary:
	var slug := word.to_lower().replace(" ", "_")
	return {
		"id": slug,
		"word": word,
		"syllables": syllables,
		"level": level,
		"length": word.length(),
		"texture": "res://assets/words/%s.png" % slug,
	}


static func _csv_words() -> Array:
	var out: Array = []
	var f := FileAccess.open(CSV_PATH, FileAccess.READ)
	if f == null:
		return out
	var header := true
	while not f.eof_reached():
		var line := f.get_line().strip_edges()
		if header:
			header = false
			continue
		if line == "":
			continue
		var p := line.split(",")
		if p.size() < 6:
			continue
		out.append(_entry(p[3].strip_edges(), p[4].strip_edges(), int(p[5])))
	return out


## Words of one level whose picture exists in the build.
static func pool_for_level(level: int) -> Array:
	var out: Array = []
	for w in all_words():
		if int(w["level"]) == level and ResourceLoader.exists(w["texture"]):
			out.append(w)
	return out


static func level_title(level: int) -> String:
	match level:
		1:
			return "Level 1"
		2:
			return "Level 2"
		3:
			return "Level 3"
		_:
			return "Level 4"


## Menu selector chooses the STARTING level (0 -> Level 1, 1 -> Level 2,
## 2 -> Level 3); the level then rises automatically every 2 rounds.
static func start_level(difficulty: int) -> int:
	return clampi(difficulty + 1, 1, MAX_LEVEL - 1)
