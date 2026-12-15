class_name WordCatalog
extends RefCounted
## Reading vocabulary for Tongkat Kata: 277 words from three 10x10
## picture sheets (assets/source/new_sheet1..3.png), curated in
## data/new_words.csv (sheet,row,col,word,syllables) and cut into
## assets/words/<slug>.png by tools/slice_words.gd --sheet-prefix
## new_sheet. Duplicate drawings across sheets were kept only once.
##
## The three levels follow a phonics progression, computed from the
## word itself (see level_for):
##   Level 1  Bunyi dasar     open syllables only, word ends in a vowel
##   Level 2  Huruf akhir     trains a final consonant (konsonan mati)
##   Level 3  Gabungan bunyi  digraphs ng/ny plus longer words
##            (4+ syllables) for reading stamina.
## A word containing "ng"/"ny" is always Level 3; otherwise a final
## consonant puts it in Level 2; vowel-final words with 4+ syllables
## also go to Level 3; the rest are Level 1.
## Counts: Level 1 = 108, Level 2 = 112, Level 3 = 57.

const MAX_LEVEL := 3
const CSV_PATH := "res://data/new_words.csv"

static var _cache: Array = []


static func all_words() -> Array:
	if not _cache.is_empty():
		return _cache
	var out: Array = []
	var f := FileAccess.open(CSV_PATH, FileAccess.READ)
	if f != null:
		var header := true
		while not f.eof_reached():
			var line := f.get_line().strip_edges()
			if header:
				header = false
				continue
			if line == "":
				continue
			var p := line.split(",")
			if p.size() < 5:
				continue
			var word := p[3].strip_edges()
			var syllables := p[4].strip_edges()
			out.append(_entry(word, syllables, level_for(word, syllables)))
	_cache = out
	return _cache


static func level_for(word: String, syllables: String) -> int:
	var w := word.to_lower()
	if w.contains("ng") or w.contains("ny"):
		return 3
	var last := w.substr(w.length() - 1, 1)
	if not "aiueo".contains(last):
		return 2
	var count := 0
	for part in syllables.replace(" ", "").split("-"):
		if part != "":
			count += 1
	return 3 if count >= 4 else 1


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


## Words of one level. Deliberately NOT filtered by picture
## existence: in exported Android builds ResourceLoader.exists()
## on the source .png path returns false for imported textures
## (only the .import remap + imported data are packed), which
## would empty the pool and crash the round setup. Textures are
## loaded by path when cards are built; a missing picture would
## only blank that one card, never break the round.
static func pool_for_level(level: int) -> Array:
	var out: Array = []
	for w in all_words():
		if int(w["level"]) == level:
			out.append(w)
	return out


static func level_title(level: int) -> String:
	match level:
		1:
			return "Level 1"
		2:
			return "Level 2"
		_:
			return "Level 3"


## Menu selector chooses the STARTING level (0 -> Level 1, 1 -> Level 2,
## 2 -> Level 3); the level then rises automatically every 4 rounds.
static func start_level(difficulty: int) -> int:
	return clampi(difficulty + 1, 1, MAX_LEVEL)
