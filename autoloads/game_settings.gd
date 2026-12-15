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
## Full-character skins bought with stars, see data/skin_catalog.gd.
var owned_skins: Array = ["default"]
var eq_skin := "default"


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
	var owned_csv := str(cfg.get_value("skin", "owned", "default"))
	owned_skins = []
	for id in owned_csv.split(","):
		if id != "" and SkinCatalog.has_skin(id) and not owned_skins.has(id):
			owned_skins.append(id)
	if not owned_skins.has("default"):
		owned_skins.append("default")
	eq_skin = _valid_skin(str(cfg.get_value("skin", "eq", "default")))


func save() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("audio", "music_on", music_on)
	cfg.set_value("audio", "sfx_on", sfx_on)
	cfg.set_value("game", "difficulty", difficulty)
	cfg.set_value("game", "total_stars", total_stars)
	cfg.set_value("game", "rounds_played", rounds_played)
	var owned_parts := PackedStringArray()
	for id in owned_skins:
		owned_parts.append(str(id))
	cfg.set_value("skin", "owned", ",".join(owned_parts))
	cfg.set_value("skin", "eq", eq_skin)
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


func owns_skin(id: String) -> bool:
	return id == "default" or owned_skins.has(id)


func equipped_skin() -> String:
	return eq_skin


func equip_skin(id: String) -> void:
	if not SkinCatalog.has_skin(id) or not owns_skin(id):
		return
	eq_skin = id
	changed.emit()


## Buys with stars and equips right away. Returns false without
## charging anything when the star balance is too low.
func buy_skin(id: String) -> bool:
	if not SkinCatalog.has_skin(id):
		return false
	if owns_skin(id):
		equip_skin(id)
		return true
	if not spend_stars(SkinCatalog.price_of(id)):
		return false
	owned_skins.append(id)
	changed.emit()
	equip_skin(id)
	return true


func _valid_skin(id: String) -> String:
	if SkinCatalog.has_skin(id) and owns_skin(id):
		return id
	return "default"
