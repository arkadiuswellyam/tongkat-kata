extends Node
## Persistent settings for Tongkat Kata: sound toggles, reading difficulty,
## and lifetime stars. Saved to user:// so progress survives restarts.

signal changed

const SAVE_PATH := "user://tongkat_kata.cfg"

var music_on := true
var sfx_on := true
## Starting level index: 0 = Level 1, 1 = Level 2, 2 = Level 3.
## The level then rises automatically every 2 rounds (max Level 4).
var difficulty := 0
var total_stars := 0
var rounds_played := 0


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


func save() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("audio", "music_on", music_on)
	cfg.set_value("audio", "sfx_on", sfx_on)
	cfg.set_value("game", "difficulty", difficulty)
	cfg.set_value("game", "total_stars", total_stars)
	cfg.set_value("game", "rounds_played", rounds_played)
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
