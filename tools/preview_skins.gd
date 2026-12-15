extends SceneTree
## Calibration preview for skins: draws every skin x pose aligned by
## feet/center exactly like CharacterActor, and marks the wand tip
## with a red dot. Columns = skins, rows = poses. Output:
## preview/skin_preview.png. Run headless:
##   Godot --headless --path . --script res://tools/preview_skins.gd


func _init() -> void:
	var cell_w := 330
	var cell_h := 390
	var skins: Array = SkinCatalog.SKIN_ORDER
	var poses: Array = SkinCatalog.POSE_NAMES
	var sheet := Image.create(cell_w * skins.size(), cell_h * poses.size(), false, Image.FORMAT_RGBA8)
	sheet.fill(Color(0.20, 0.28, 0.22))
	for si in skins.size():
		var skin: String = skins[si]
		for pi in poses.size():
			var pose: String = poses[pi]
			var path := ProjectSettings.globalize_path(SkinCatalog.pose_path(skin, pose))
			var img := Image.load_from_file(path)
			if img == null:
				push_warning("missing skin tex " + path)
				continue
			var data := _data(skin, pose)
			var k := 340.0 / float(img.get_height())
			var bw := int(float(img.get_width()) * k)
			var bh := int(float(img.get_height()) * k)
			var resized := img.duplicate()
			resized.resize(bw, bh, Image.INTERPOLATE_LANCZOS)
			var cx := si * cell_w + cell_w / 2
			var baseline := pi * cell_h + cell_h - 16
			var dx := int(float(cx) - float(data["center"]) * float(bw))
			var dy := int(float(baseline) - float(data["feet"]) * float(bh))
			sheet.blend_rect(resized, Rect2i(0, 0, bw, bh), Vector2i(dx, dy))
			var tip: Vector2 = data["tip"]
			_draw_dot(sheet, dx + int(tip.x * float(bw)), dy + int(tip.y * float(bh)), 5,
					Color(1.0, 0.2, 0.2))
	var out_path := ProjectSettings.globalize_path("res://preview/skin_preview.png")
	sheet.save_png(out_path)
	print("PREVIEW_SAVED " + out_path)
	quit(0)


func _data(skin: String, pose: String) -> Dictionary:
	var base: Dictionary = SkinCatalog.DEFAULT_POSE_META.get(pose, SkinCatalog.DEFAULT_POSE_META["idle"])
	var out := {"tip": base["tip"], "feet": base["feet"], "center": base["center"]}
	var ov := SkinCatalog.pose_override(skin, pose)
	for kk in ov:
		out[kk] = ov[kk]
	return out


func _draw_dot(img: Image, cx: int, cy: int, r: int, col: Color) -> void:
	for y in range(cy - r, cy + r + 1):
		for x in range(cx - r, cx + r + 1):
			if Vector2(x - cx, y - cy).length() <= float(r) \
					and x >= 0 and y >= 0 and x < img.get_width() and y < img.get_height():
				img.set_pixel(x, y, col)
