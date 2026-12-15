extends SceneTree
## Calibration preview: composites the base character poses with
## sample outfits using the same placement math as CharacterActor /
## CostumeCatalog, and saves preview/costume_preview.png (columns =
## outfits, rows = poses). Run headless:
##   Godot --headless --path . --script res://tools/preview_costumes.gd

const COMBOS := [
	{"name": "default", "hat": "witch_hat", "body": "body_none", "shoes": "red_shoes"},
	{"name": "astronaut", "hat": "astro_helmet", "body": "astro_suit", "shoes": "astro_boots"},
	{"name": "fairy", "hat": "bunny_ears", "body": "fairy_dress", "shoes": "frog_boots"},
	{"name": "royal", "hat": "crown", "body": "knight_armor", "shoes": "purple_boots"},
	{"name": "chef", "hat": "chef_hat", "body": "maid_dress", "shoes": "red_shoes"},
	{"name": "frog", "hat": "hat_none", "body": "frog_costume", "shoes": "frog_boots"},
]


func _init() -> void:
	var cell_w := 330
	var cell_h := 390
	var poses: Array = CostumeCatalog.POSE_NAMES
	var sheet := Image.create(cell_w * COMBOS.size(), cell_h * poses.size(), false, Image.FORMAT_RGBA8)
	sheet.fill(Color(0.20, 0.28, 0.22))
	var base_dir := ProjectSettings.globalize_path("res://assets/char")
	var cos_dir := ProjectSettings.globalize_path("res://assets/costumes")
	for ci in COMBOS.size():
		var combo: Dictionary = COMBOS[ci]
		for pi in poses.size():
			var pose: String = poses[pi]
			var base := Image.load_from_file(base_dir.path_join(pose + ".png"))
			if base == null:
				push_warning("missing pose " + pose)
				continue
			var k := 340.0 / float(base.get_height())
			var bw := int(float(base.get_width()) * k)
			var bh := int(float(base.get_height()) * k)
			var ox := ci * cell_w + (cell_w - bw) / 2
			var oy := pi * cell_h + cell_h - 12 - bh
			var resized := base.duplicate()
			resized.resize(bw, bh, Image.INTERPOLATE_LANCZOS)
			sheet.blend_rect(resized, Rect2i(0, 0, bw, bh), Vector2i(ox, oy))
			for slot in ["body", "shoes", "hat"]:
				var id: String = combo[slot]
				var path := CostumeCatalog.texture_path(id, pose)
				if path == "":
					continue
				var tex := Image.load_from_file(ProjectSettings.globalize_path(path))
				if tex == null:
					push_warning("missing costume tex " + path)
					continue
				var desired_w := CostumeCatalog.width_frac_of(id) * CostumeCatalog.scale_mult_of(id) * float(bw) * CostumeCatalog.pose_wscale(pose)
				var dw := maxi(1, int(desired_w))
				var dh := maxi(1, int(float(tex.get_height()) * desired_w / float(tex.get_width())))
				var layer := tex.duplicate()
				layer.resize(dw, dh, Image.INTERPOLATE_LANCZOS)
				var anchor := CostumeCatalog.anchor_of(id)
				var point := CostumeCatalog.slot_point(pose, slot) + CostumeCatalog.offset_of(id)
				var tx := ox + int(point.x * float(bw) - anchor.x * float(dw))
				var ty := oy + int(point.y * float(bh) - anchor.y * float(dh))
				sheet.blend_rect(layer, Rect2i(0, 0, dw, dh), Vector2i(tx, ty))
	var out_path := ProjectSettings.globalize_path("res://preview/costume_preview.png")
	sheet.save_png(out_path)
	print("PREVIEW_SAVED " + out_path)
	quit(0)
