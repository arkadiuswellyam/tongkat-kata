extends SceneTree
## Asset slicing tool for Tongkat Kata (run headless, see README).
##
##   Godot --headless --path . --script res://tools/slice_sheets.gd -- \
##       --icons <icon-sheet.png> --chars <character-sheet.png> --out <project-dir>
##
## The icon sheet is a 10x5 grid; the character sheet has 6 poses across
## the top row. Each cell is trimmed to the bounding box of its non-
## transparent pixels and saved as an individual PNG, plus contact-sheet
## previews for visual verification.

const ICON_NAMES := [
	["baju", "bola", "buku", "dadu", "gigi", "gula", "jari", "kaki", "", "kopi"],
	["kuda", "kuku", "mata", "meja", "nasi", "paku", "", "ban", "roti", "sapi"],
	["susu", "tali", "topi", "batu", "keju", "api", "", "ubi", "apel", "awan"],
	["ayam", "balon", "bebek", "botol", "bulan", "gajah", "gelas", "gitar", "hujan", "ikan"],
	["jarum", "jeruk", "perahu", "kasur", "kipas", "kucing", "mobil", "pohon", "rumah", "telur"],
]

const POSE_NAMES := ["idle", "point", "reach", "cast", "celebrate", "confused"]


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	var icons_path := _arg(args, "--icons")
	var chars_path := _arg(args, "--chars")
	var out_dir := _arg(args, "--out")
	if icons_path == "" or chars_path == "" or out_dir == "":
		push_error("usage: --icons <png> --chars <png> --out <dir>")
		quit(2)
		return

	DirAccess.make_dir_recursive_absolute(out_dir.path_join("words"))
	DirAccess.make_dir_recursive_absolute(out_dir.path_join("char"))

	var icon_slices := _slice_icons(icons_path, out_dir.path_join("words"))
	var char_slices := _slice_chars(chars_path, out_dir.path_join("char"))
	DirAccess.make_dir_recursive_absolute(out_dir.path_join("preview"))
	_make_contact(icon_slices, out_dir.path_join("preview/contact_icons.png"), 10, 5, 128)
	_make_contact(char_slices, out_dir.path_join("preview/contact_char.png"), 6, 1, 220)
	print("SLICE_DONE icons=%d chars=%d" % [icon_slices.size(), char_slices.size()])
	quit(0)


func _arg(args: PackedStringArray, key: String) -> String:
	var i := args.find(key)
	if i >= 0 and i + 1 < args.size():
		return args[i + 1]
	return ""


func _is_filled(img: Image, x: int, y: int) -> bool:
	return img.get_pixel(x, y).a > 0.05


func _bbox(img: Image, region: Rect2i) -> Rect2i:
	var min_x := region.end.x
	var min_y := region.end.y
	var max_x := region.position.x - 1
	var max_y := region.position.y - 1
	var r := region.intersection(Rect2i(0, 0, img.get_width(), img.get_height()))
	for y in range(r.position.y, r.end.y):
		for x in range(r.position.x, r.end.x):
			if _is_filled(img, x, y):
				if x < min_x:
					min_x = x
				if x > max_x:
					max_x = x
				if y < min_y:
					min_y = y
				if y > max_y:
					max_y = y
	if max_x < min_x:
		return Rect2i()
	return Rect2i(min_x, min_y, max_x - min_x + 1, max_y - min_y + 1)


func _crop_trimmed(img: Image, region: Rect2i, pad: int) -> Image:
	var box := _bbox(img, region)
	if box.size.x == 0:
		return null
	box = box.grow(pad).intersection(Rect2i(0, 0, img.get_width(), img.get_height()))
	return img.get_region(box)


func _slice_icons(path: String, out_dir: String) -> Array:
	var img := Image.load_from_file(path)
	if img == null:
		push_error("cannot load icons: " + path)
		quit(3)
		return []
	var cols := 10
	var rows := 5
	var cell_w := float(img.get_width()) / float(cols)
	var cell_h := float(img.get_height()) / float(rows)
	var slices: Array = []
	for row in rows:
		for col in cols:
			var name: String = ICON_NAMES[row][col]
			var region := Rect2i(
				int(round(col * cell_w)), int(round(row * cell_h)),
				int(round(cell_w)), int(round(cell_h)))
			if name == "":
				slices.append(null)
				continue
			var crop := _crop_trimmed(img, region, 5)
			if crop == null:
				push_warning("empty icon cell: " + name)
				slices.append(null)
				continue
			crop.save_png(out_dir.path_join(name + ".png"))
			slices.append(crop)
			print("ICON %s %dx%d" % [name, crop.get_width(), crop.get_height()])
	return slices


func _slice_chars(path: String, out_dir: String) -> Array:
	var img := Image.load_from_file(path)
	if img == null:
		push_error("cannot load chars: " + path)
		quit(3)
		return []
	var cols := 6
	var top_h := int(img.get_height() * 0.5)
	var cell_w := float(img.get_width()) / float(cols)
	var slices: Array = []
	for i in cols:
		var x0 := int(round(i * cell_w))
		var x1 := int(round((i + 1) * cell_w))
		if POSE_NAMES[i] == "cast":
			x1 += 58 # the magic beam reaches into the next cell
		if POSE_NAMES[i] == "celebrate":
			x0 += 38 # trim the tail of cast's beam leaking into this cell
		var region := Rect2i(x0, 0, x1 - x0, top_h)
		var crop := _crop_trimmed(img, region, 6)
		if crop == null:
			push_warning("empty pose cell: " + POSE_NAMES[i])
			slices.append(null)
			continue
		# Trim neighbour fragments leaking across cell borders (soft glow
		# areas fade out well before these cut lines).
		if POSE_NAMES[i] == "cast" and crop.get_width() > 222:
			crop = crop.get_region(Rect2i(0, 0, 222, crop.get_height()))
		if POSE_NAMES[i] == "celebrate" and crop.get_width() > 40:
			crop = crop.get_region(Rect2i(14, 0, crop.get_width() - 14, crop.get_height()))
		crop.save_png(out_dir.path_join(POSE_NAMES[i] + ".png"))
		slices.append(crop)
		print("POSE %s %dx%d" % [POSE_NAMES[i], crop.get_width(), crop.get_height()])
	return slices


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
