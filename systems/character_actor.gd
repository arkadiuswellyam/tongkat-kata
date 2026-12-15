class_name CharacterActor
extends Node2D
## The young witch whose magic wand connects pictures to words.
## Poses are sliced from character sheets (the default skin in
## assets/char/, bought skins in assets/skins/<skin_id>/): idle,
## point (wand toward the picture), reach (guiding the trail), cast
## (both hands + beam), celebrate (jump), confused (scratch head).
## Node origin is the ground point under her feet, so swapping poses
## keeps her planted while only the upper body changes. The equipped
## skin comes from GameSettings; per-skin pose placement overrides
## (wand tip / feet / center fractions) live in SkinCatalog.

# Pose placement defaults (wand tip / feet / center fractions) live
# in SkinCatalog.DEFAULT_POSE_META so tools can share them.

var target_height := 215.0 # display height in pixels for the idle crop
var bob_enabled := true

var _sprite: Sprite2D
var _sparkles: CPUParticles2D
var _textures: Dictionary = {}
var _pose := "idle"
var _skin_id := "default"
var _base_y := 0.0
var _time := 0.0


func _ready() -> void:
	_skin_id = GameSettings.equipped_skin()
	for pose in SkinCatalog.POSE_NAMES:
		_textures[pose] = load(SkinCatalog.pose_path(_skin_id, pose))
	_sprite = Sprite2D.new()
	add_child(_sprite)
	_sparkles = CPUParticles2D.new()
	_sparkles.amount = 12
	_sparkles.lifetime = 0.8
	_sparkles.emission_shape = CPUParticles2D.EMISSION_SHAPE_SPHERE
	_sparkles.emission_sphere_radius = 8.0
	_sparkles.direction = Vector2(0, -1)
	_sparkles.spread = 70.0
	_sparkles.gravity = Vector2(0, -18)
	_sparkles.initial_velocity_min = 12.0
	_sparkles.initial_velocity_max = 30.0
	_sparkles.scale_amount_min = 2.0
	_sparkles.scale_amount_max = 4.0
	_sparkles.color = Color(1.0, 0.85, 0.35, 0.9)
	_sparkles.texture = _make_dot_texture()
	_sprite.add_child(_sparkles)
	if not GameSettings.changed.is_connected(_on_settings_changed):
		GameSettings.changed.connect(_on_settings_changed)
	set_pose("idle")


func _process(delta: float) -> void:
	_time += delta
	if bob_enabled and is_instance_valid(_sprite):
		_sprite.position.y = _base_y + sin(_time * 2.4) * 3.0


func set_pose(pose: String) -> void:
	if not SkinCatalog.POSE_NAMES.has(pose) or _sprite == null:
		_pose = pose
		return
	_pose = pose
	var tex: Texture2D = _textures.get(pose)
	if tex == null:
		tex = load(SkinCatalog.pose_path(_skin_id, pose))
		_textures[pose] = tex
	_sprite.texture = tex
	var data := _pose_data(pose)
	var idle_tex: Texture2D = _textures.get("idle")
	var idle_h := float(tex.get_height())
	if idle_tex != null and pose != "idle":
		idle_h = float(idle_tex.get_height())
	var s := target_height / idle_h
	_sprite.scale = Vector2.ONE * s
	var w := float(tex.get_width())
	var h := float(tex.get_height())
	_base_y = h * s * (0.5 - float(data["feet"]))
	_sprite.position = Vector2(-(float(data["center"]) - 0.5) * w * s, _base_y)
	var tip: Vector2 = data["tip"]
	_sparkles.position = Vector2((tip.x - 0.5) * w, (tip.y - 0.5) * h)


func current_pose() -> String:
	return _pose


## Global position of the wand tip (start of the magic trail / sparkles).
func wand_tip() -> Vector2:
	var data := _pose_data(_pose)
	var tex: Texture2D = _textures.get(_pose)
	if tex == null:
		return global_position + Vector2(60, -90)
	var tip: Vector2 = data["tip"]
	var local := _sprite.position + Vector2((tip.x - 0.5) * tex.get_width(), (tip.y - 0.5) * tex.get_height()) * _sprite.scale.x
	return global_position + local


func burst_at_wand() -> void:
	_sparkles.restart()


func debug_skin_id() -> String:
	return _skin_id


func debug_texture(pose: String) -> Texture2D:
	return _textures.get(pose)


func _pose_data(pose: String) -> Dictionary:
	var base: Dictionary = SkinCatalog.DEFAULT_POSE_META.get(pose, SkinCatalog.DEFAULT_POSE_META["idle"])
	var out := {"tip": base["tip"], "feet": base["feet"], "center": base["center"]}
	var ov := SkinCatalog.pose_override(_skin_id, pose)
	for k in ov:
		out[k] = ov[k]
	return out


func _on_settings_changed() -> void:
	var skin := GameSettings.equipped_skin()
	if skin == _skin_id or _sprite == null:
		return
	_skin_id = skin
	_textures.clear()
	for pose in SkinCatalog.POSE_NAMES:
		_textures[pose] = load(SkinCatalog.pose_path(_skin_id, pose))
	set_pose(_pose)


func _make_dot_texture() -> ImageTexture:
	var img := Image.create(32, 32, false, Image.FORMAT_RGBA8)
	for y in 32:
		for x in 32:
			var d := Vector2(x - 15.5, y - 15.5).length() / 15.5
			var a := clampf(1.0 - d, 0.0, 1.0)
			img.set_pixel(x, y, Color(1, 1, 1, a * a))
	return ImageTexture.create_from_image(img)
