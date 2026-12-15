extends SceneTree
## Slices full-character skin sheets into per-pose PNGs.
## Sheets live in assets/source/skins/<skin_id>.png: one row of the
## 6 character poses in the usual order (idle, point, reach, cast,
## celebrate, confused), like assets/source/character_sheet.png.
## Each cell is trimmed to the dense bounding box of its pixels
## (specks ignored) and saved as assets/skins/<skin_id>/<pose>.png.
## A contact sheet of all poses is written to
## preview/skin_contact.png for visual verification.
##
## Run headless:
##   Godot --headless --path . --script res://tools/slice_skins.gd

const POSE_NAMES := ["idle", "point", "reach", "cast", "celebrate", "confused"]
const SKIN_IDS := [
	"skin_pink", "skin_bunny", "skin_panda", "skin_white", "skin_red",
	"skin_kebaya", "skin_black", "skin_punk", "skin_mage", "skin_fairy",
	"skin_pelangi", "skin_princess",
]


func _init() -> void:
	var src_dir := ProjectSettings.globalize_path("res://assets/source/skins")
	var out_dir := ProjectSettings.globalize_path("res://assets/skins")
	var prev_dir := ProjectSettings.globalize_path("res://preview")
	DirAccess.make_dir_recursive_absolute(out_dir)
	DirAccess.make_dir_recursive_absolute(prev_dir)
	var crops: Array = []
	var count := 0
	for id in SKIN_IDS:
		var img := Image.load_from_file(src_dir.path_join(id + ".png"))
		if img == null:
			push_error("cannot load skin sheet: " + id)
			quit(3)
			return
		DirAccess.make_dir_recursive_absolute(out_dir.path_join(id))
		var cols := 6
		var w := float(img.get_width())
		for c in cols:
			var x0 := int(round(c * w / cols))
			var x1 := int(round((c + 1) * w / cols))
			if POSE_NAMES[c] == "celebrate":
				# The cast beam glow leaks into this cell's left edge.
				x0 += int(round(w / cols * 0.18))
			var region := Rect2i(x0, 0, x1 - x0, img.get_height())
			var crop := _crop_trimmed(img, region, 4)
			if crop == null:
				push_warning("empty skin cell: %s c%d" % [id, c])
				continue
			crop.save_png(out_dir.path_join(id).path_join(POSE_NAMES[c] + ".png"))
			crops.append(crop)
			count += 1
			print("SKIN %s %s %dx%d" % [id, POSE_NAMES[c], crop.get_width(), crop.get_height()])
	_make_contact(crops, prev_dir.path_join("skin_contact.png"), 6,
			int(ceil(float(crops.size()) / 6.0)), 170)
	print("SKIN_SLICE_DONE files=%d" % count)
	quit(0)


func _is_filled(img: Image, x: int, y: int) -> bool:
	return img.get_pixel(x, y).a > 0.05


## Trim to rows/cols holding at least 4 filled pixels, so isolated
## sparkles near the cell edge don't stretch the bounding box.
func _crop_trimmed(img: Image, region: Rect2i, pad: int) -> Image:
	var r := region.intersection(Rect2i(0, 0, img.get_width(), img.get_height()))
	if r.size.x <= 0 or r.size.y <= 0:
		return null
	var row_counts := PackedInt32Array()
	row_counts.resize(r.size.y)
	var col_counts := PackedInt32Array()
	col_counts.resize(r.size.x)
	for y in r.size.y:
		for x in r.size.x:
			if _is_filled(img, r.position.x + x, r.position.y + y):
				row_counts[y] += 1
				col_counts[x] += 1
	var min_x := -1
	var max_x := -1
	var min_y := -1
	var max_y := -1
	for x in r.size.x:
		if col_counts[x] >= 4:
			if min_x < 0:
				min_x = x
			max_x = x
	for y in r.size.y:
		if row_counts[y] >= 4:
			if min_y < 0:
				min_y = y
			max_y = y
	if min_x < 0 or min_y < 0:
		return null
	var box := Rect2i(r.position.x + min_x, r.position.y + min_y,
			max_x - min_x + 1, max_y - min_y + 1)
	box = box.grow(pad).intersection(Rect2i(0, 0, img.get_width(), img.get_height()))
	return img.get_region(box)


func _make_contact(slices: Array, out_path: String, cols: int, rows: int, cell: int) -> void:
	var sheet := Image.create(cols * cell, rows * cell, false, Image.FORMAT_RGBA8)
	sheet.fill(Color(0.15, 0.16, 0.22))
	for idx in slices.size():
		var crop: Image = slices[idx]
		if crop == null:
			continue
		var col := idx % cols
		var row := idx / cols
		var scale := minf(float(cell - 8) / crop.get_width(), float(cell - 8) / crop.get_height())
		var w := int(crop.get_width() * scale)
		var h := int(crop.get_height() * scale)
		var resized := crop.duplicate()
		resized.resize(w, h, Image.INTERPOLATE_LANCZOS)
		var dx := col * cell + (cell - w) / 2
		var dy := row * cell + (cell - h) / 2
		sheet.blit_rect(resized, Rect2i(0, 0, w, h), Vector2i(dx, dy))
	sheet.save_png(out_path)
	print("CONTACT " + out_path)
