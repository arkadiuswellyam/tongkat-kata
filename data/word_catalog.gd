class_name WordCatalog
extends RefCounted
## Reading vocabulary for Tongkat Kata. Every entry pairs an Indonesian
## word (lowercase, for early readers) with its syllable breakdown and the
## picture sliced from the icon sheet at assets/words/<id>.png.

static func all_words() -> Array:
	var raw := [
		["baju", "BA-JU"], ["bola", "BO-LA"], ["buku", "BU-KU"],
		["dadu", "DA-DU"], ["gigi", "GI-GI"], ["gula", "GU-LA"],
		["jari", "JA-RI"], ["kaki", "KA-KI"], ["kopi", "KO-PI"],
		["kuda", "KU-DA"], ["kuku", "KU-KU"], ["mata", "MA-TA"],
		["meja", "ME-JA"], ["nasi", "NA-SI"], ["paku", "PA-KU"],
		["ban", "BAN"], ["roti", "RO-TI"], ["sapi", "SA-PI"],
		["susu", "SU-SU"], ["tali", "TA-LI"], ["topi", "TO-PI"],
		["batu", "BA-TU"], ["keju", "KE-JU"], ["api", "A-PI"],
		["ubi", "U-BI"], ["apel", "A-PEL"], ["awan", "A-WAN"],
		["ayam", "A-YAM"], ["ikan", "I-KAN"],
		["balon", "BA-LON"], ["bebek", "BE-BEK"], ["botol", "BO-TOL"],
		["bulan", "BU-LAN"], ["gajah", "GA-JAH"], ["gelas", "GE-LAS"],
		["gitar", "GI-TAR"], ["hujan", "HU-JAN"], ["jarum", "JA-RUM"],
		["jeruk", "JE-RUK"], ["kasur", "KA-SUR"], ["kipas", "KI-PAS"],
		["mobil", "MO-BIL"], ["pohon", "PO-HON"], ["rumah", "RU-MAH"],
		["telur", "TE-LUR"],
		["perahu", "PE-RA-HU"], ["kucing", "KU-CING"],
	]
	var out: Array = []
	for e in raw:
		var word: String = e[0]
		out.append({
			"id": word,
			"word": word,
			"syllables": e[1],
			"length": word.length(),
			"texture": "res://assets/words/%s.png" % word,
		})
	return out


## Difficulty pools by word length:
##   0 "Kata Pendek"  3-4 letters   1 "Kata Sedang"  up to 5 letters
##   2 "Semua Kata"   everything
static func pool(difficulty: int) -> Array:
	var max_len := 4
	if difficulty == 1:
		max_len = 5
	elif difficulty >= 2:
		max_len = 99
	var out: Array = []
	for w in all_words():
		if int(w["length"]) <= max_len:
			# Only offer words whose picture actually exists in the build.
			if ResourceLoader.exists(w["texture"]):
				out.append(w)
	if out.is_empty():
		out = all_words()
	return out


static func difficulty_label(difficulty: int) -> String:
	match difficulty:
		0:
			return "Kata Pendek"
		1:
			return "Kata Sedang"
		_:
			return "Semua Kata"
