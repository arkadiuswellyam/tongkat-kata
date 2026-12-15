class_name CharacterActor
extends Node2D
## The young witch whose magic wand connects pictures to words.
## Poses are sliced from the character sheet (assets/char/*.png):
## idle, point (wand toward the picture), reach (guiding the trail),
## cast (both hands + beam), celebrate (jump), confused (scratch head).
## Node origin is the ground point under her feet, so swapping poses
## keeps her planted while only the upper body changes.

# pose -> [texture path, wand tip (fraction of crop), feet height fraction,
#          body-center x fraction]
const POSES := {
	"idle": ["res://assets/char/idle.png", Vector2(0.82, 0.40), 0.94, 0.50],
	"point": ["res://assets/char/point.png", Vector2(0.18, 0.45), 0.94, 0.62],
	"reach": ["res://assets/char/reach.png", Vector2(0.87, 0.40), 0.94, 0.42],
	"cast": ["res://assets/char/cast.png", Vector2(0.60, 0.48), 0.92, 0.28],
	"celebrate": ["res://assets/char/celebrate.png", Vector2(0.22, 0.18), 0.80, 0.52],
	"confused": ["res://assets/char/confused.png", Vector2(0.83, 0.88), 0.94, 0.50],
}

var target_height := 215.0 # display height in pixels for the idle crop
var bob_enabled := true

var _sprite: Sprite2D
var _sparkles: CPUParticles2D
var _textures: Dictionary = {}
# Costume layers (children of _sprite, in draw order body < shoes <
# hat). They follow the current pose and the equipped items in
# GameSettings; see CostumeCatalog for placement math.
var _layer_body: Sprite2D
var _layer_shoes: Sprite2D
var _layer_hat: Sprite2D
var _costume_cache: Dictionary = {}
var _pose := "idle"
var _base_y := 0.0
var _time := 0.0


func _ready() -> void:
	for key in POSES:
		_textures[key] = load(POSES[key][0])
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
	_layer_body = _make_layer()
	_layer_shoes = _make_layer()
	_layer_hat = _make_layer()
	if not GameSettings.changed.is_connected(_refresh_costume):
		GameSettings.changed.connect(_refresh_costume)
	set_pose("idle")


func _process(delta: float) -> void:
	_time += delta
	if bob_enabled and is_instance_valid(_sprite):
		_sprite.position.y = _base_y + sin(_time * 2.4) * 3.0


func set_pose(pose: String) -> void:
	if not POSES.has(pose) or _sprite == null:
		_pose = pose
		return
	_pose = pose
	var data: Array = POSES[pose]
	var tex: Texture2D = _textures.get(pose)
	if tex == null:
		tex = load(data[0])
		_textures[pose] = tex
	_sprite.texture = tex
	var idle_h := float((load(POSES["idle"][0]) as Texture2D).get_height()) if pose != "idle" else float(tex.get_height())
	var s := target_height / idle_h
	_sprite.scale = Vector2.ONE * s
	var w := float(tex.get_width())
	var h := float(tex.get_height())
	var feet_frac: float = data[2]
	var center_frac: float = data[3]
	_base_y = h * s * (0.5 - feet_frac)
	_sprite.position = Vector2(-(center_frac - 0.5) * w * s, _base_y)
	var tip: Vector2 = data[1]
	_sparkles.position = Vector2((tip.x - 0.5) * w, (tip.y - 0.5) * h)
	_layout_layers(pose, tex)


func current_pose() -> String:
	return _pose


## Global position of the wand tip (start of the magic trail / sparkles).
func wand_tip() -> Vector2:
	var data: Array = POSES.get(_pose, POSES["idle"])
	var tex: Texture2D = _textures.get(_pose)
	if tex == null:
		return global_position + Vector2(60, -90)
	var tip: Vector2 = data[1]
	var local := _sprite.position + Vector2((tip.x - 0.5) * tex.get_width(), (tip.y - 0.5) * tex.get_height()) * _sprite.scale.x
	return global_position + local


func burst_at_wand() -> void:
	_sparkles.restart()


func costume_layer_texture(slot: String) -> Texture2D:
	var layer := _layer_for(slot)
	return layer.texture if layer else null


func _make_layer() -> Sprite2D:
	var s := Sprite2D.new()
	_sprite.add_child(s)
	return s


func _layer_for(slot: String) -> Sprite2D:
	match slot:
		"hat":
			return _layer_hat
		"body":
			return _layer_body
		"shoes":
			return _layer_shoes
	return null


func _refresh_costume() -> void:
	if _sprite == null or not POSES.has(_pose):
		return
	var tex: Texture2D = _textures.get(_pose)
	if tex != null:
		_layout_layers(_pose, tex)


func _costume_tex(path: String) -> Texture2D:
	if _costume_cache.has(path):
		return _costume_cache[path]
	var tex: Texture2D = load(path)
	_costume_cache[path] = tex
	return tex


## Positions the hat/body/shoes layers for the equipped items on the
## given pose. Layers are children of _sprite, so positions are in
## pose-texture pixels relative to the sprite center and inherit the
## sprite's scale/bob.
func _layout_layers(pose: String, pose_tex: Texture2D) -> void:
	if _layer_hat == null:
		return
	var pw := float(pose_tex.get_width())
	var ph := float(pose_tex.get_height())
	for slot in ["body", "shoes", "hat"]:
		var layer := _layer_for(slot)
		var id := GameSettings.equipped_costume(slot)
		var path := CostumeCatalog.texture_path(id, pose)
		if path == "":
			layer.visible = false
			continue
		var tex := _costume_tex(path)
		if tex == null:
			layer.visible = false
			continue
		layer.visible = true
		layer.texture = tex
		var desired_w := CostumeCatalog.width_frac_of(id) * CostumeCatalog.scale_mult_of(id) * pw * CostumeCatalog.pose_wscale(pose)
		var s := desired_w / float(tex.get_width())
		layer.scale = Vector2.ONE * s
		var anchor := CostumeCatalog.anchor_of(id)
		var point := CostumeCatalog.slot_point(pose, slot) + CostumeCatalog.offset_of(id)
		var target := Vector2((point.x - 0.5) * pw, (point.y - 0.5) * ph)
		var shift := (anchor - Vector2(0.5, 0.5)) * Vector2(tex.get_width(), tex.get_height()) * s
		layer.position = target - shift


func _make_dot_texture() -> ImageTexture:
	var img := Image.create(32, 32, false, Image.FORMAT_RGBA8)
	for y in 32:
		for x in 32:
			var d := Vector2(x - 15.5, y - 15.5).length() / 15.5
			var a := clampf(1.0 - d, 0.0, 1.0)
			img.set_pixel(x, y, Color(1, 1, 1, a * a))
	return ImageTexture.create_from_image(img)
