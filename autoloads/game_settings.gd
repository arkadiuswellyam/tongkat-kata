extends Node
## Persistent settings for Tongkat Kata: sound toggles, reading difficulty,
## and lifetime stars. Saved to user:// so progress survives restarts.

signal changed

const SAVE_PATH := "user://tongkat_kata.cfg"

var music_on := true
var sfx_on := true
## Starting level index: 0 = Level 1, 1 = Level 2, 2 = Level 3.
## The level then rises automatically every 4 rounds (max Level 3).
var difficulty := 0
var total_stars := 0
var rounds_played := 0
## Costumes bought with stars and the equipped item per slot
## ("hat" / "body" / "shoes"), see data/costume_catalog.gd.
var owned_costumes: Array = ["witch_hat", "red_shoes"]
var eq_hat := "witch_hat"
var eq_body := "body_none"
var eq_shoes := "red_shoes"


func _ready() -> void:
	load_settings()
	changed.connect(func() -> void: save())


func load_settings() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SAVE_PATH) != OK:
		return
	music_on = bool(cfg.get_value("audio", "music_on", true))
	sfx_on = bool(cfg.get_value("audio", "sfx_on", true))
	difficulty = clampi(int(cfg.get_value("game", "difficulty", 0)), 0, 2)
	total_stars = int(cfg.get_value("game", "total_stars", 0))
	rounds_played = int(cfg.get_value("game", "rounds_played", 0))
	var owned_csv := str(cfg.get_value("costume", "owned", "witch_hat,red_shoes"))
	owned_costumes = []
	for id in owned_csv.split(","):
		if id != "" and CostumeCatalog.has_item(id) and not owned_costumes.has(id):
			owned_costumes.append(id)
	for id in CostumeCatalog.FREE_ITEMS:
		if not owned_costumes.has(id):
			owned_costumes.append(id)
	eq_hat = _valid_equipped(str(cfg.get_value("costume", "eq_hat", "witch_hat")), "hat")
	eq_body = _valid_equipped(str(cfg.get_value("costume", "eq_body", "body_none")), "body")
	eq_shoes = _valid_equipped(str(cfg.get_value("costume", "eq_shoes", "red_shoes")), "shoes")


func save() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("audio", "music_on", music_on)
	cfg.set_value("audio", "sfx_on", sfx_on)
	cfg.set_value("game", "difficulty", difficulty)
	cfg.set_value("game", "total_stars", total_stars)
	cfg.set_value("game", "rounds_played", rounds_played)
	var owned_parts := PackedStringArray()
	for id in owned_costumes:
		owned_parts.append(str(id))
	cfg.set_value("costume", "owned", ",".join(owned_parts))
	cfg.set_value("costume", "eq_hat", eq_hat)
	cfg.set_value("costume", "eq_body", eq_body)
	cfg.set_value("costume", "eq_shoes", eq_shoes)
	cfg.save(SAVE_PATH)


func set_music(on: bool) -> void:
	music_on = on
	changed.emit()


func set_sfx(on: bool) -> void:
	sfx_on = on
	changed.emit()


func set_difficulty(idx: int) -> void:
	difficulty = clampi(idx, 0, 2)
	changed.emit()


func add_stars(amount: int) -> void:
	total_stars += amount
	rounds_played += 1
	changed.emit()


func spend_stars(amount: int) -> bool:
	if amount < 0 or total_stars < amount:
		return false
	total_stars -= amount
	changed.emit()
	return true


func owns_costume(id: String) -> bool:
	return CostumeCatalog.is_free(id) or owned_costumes.has(id)


func equipped_costume(slot: String) -> String:
	match slot:
		"hat":
			return eq_hat
		"body":
			return eq_body
		"shoes":
			return eq_shoes
	return ""


func equip_costume(id: String) -> void:
	if not owns_costume(id):
		return
	match CostumeCatalog.slot_of(id):
		"hat":
			eq_hat = id
		"body":
			eq_body = id
		"shoes":
			eq_shoes = id
		_:
			return
	changed.emit()


## Buys with stars and equips right away. Returns false without
## charging anything when the star balance is too low.
func buy_costume(id: String) -> bool:
	if owns_costume(id):
		equip_costume(id)
		return true
	if not spend_stars(CostumeCatalog.price_of(id)):
		return false
	owned_costumes.append(id)
	changed.emit()
	equip_costume(id)
	return true


func _valid_equipped(id: String, slot: String) -> String:
	if CostumeCatalog.has_item(id) and CostumeCatalog.slot_of(id) == slot and owns_costume(id):
		return id
	match slot:
		"hat":
			return "witch_hat"
		"body":
			return "body_none"
		_:
			return "red_shoes"
