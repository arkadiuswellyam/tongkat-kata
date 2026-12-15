extends SceneTree
## Slices costume sheets into per-item, per-pose PNGs.
## Sheets live in assets/source/costumes/sheetNN.png (1024x576):
## 6 columns x 3 rows. Columns use the same pose order as the
## character sheet (idle, point, reach, cast, celebrate, confused);
## rows are the three items listed per sheet below. Row bands are
## located by scanning each sheet's horizontal alpha density for the
## emptiest gaps (the generated items sometimes cross the nominal
## third-of-image lines). Each cell is then trimmed to the dense
## bounding box of its pixels (specks/sparkles ignored) and saved as
## assets/costumes/<item_id>_<pose>.png. A contact sheet of all idle
## crops is written to preview/costume_contact.png.
##
## Run headless:
##   Godot --headless --path . --script res://tools/slice_costumes.gd

const POSE_NAMES := ["idle", "point", "reach", "cast", "celebrate", "confused"]
const SHEETS := {
	"sheet01": ["crown", "bunny_ears", "frog_boots"],
	"sheet02": ["astro_helmet", "bear_ears", "astro_boots"],
	"sheet03": ["chef_hat", "safari_hat", "purple_boots"],
	"sheet04": ["witch_hat", "pink_bow", "red_shoes"],
	"sheet05": ["sailor_dress", "safari_outfit", "fairy_dress"],
	"sheet06": ["karate_gi", "batik_shirt", "mage_robe"],
	"sheet07": ["maid_dress", "star_dress", "sun_dress"],
	"sheet08": ["pink_dress", "denim_overall", "hoodie"],
	"sheet09": ["frog_costume", "knight_armor", "sailor_uniform"],
	"sheet10": ["yellow_overall", "astro_suit", "kebaya"],
}


func _init() -> void:
	var src_dir := ProjectSettings.globalize_path("res://assets/source/costumes")
	var out_dir := ProjectSettings.globalize_path("res://assets/costumes")
	var prev_dir := ProjectSettings.globalize_path("res://preview")
	DirAccess.make_dir_recursive_absolute(out_dir)
	DirAccess.make_dir_recursive_absolute(prev_dir)
	var idle_crops: Array = []
	var count := 0
	for sheet in SHEETS:
		var img := Image.load_from_file(src_dir.path_join(sheet + ".png"))
		if img == null:
			push_error("cannot load costume sheet: " + sheet)
			quit(3)
			return
		var cols := 6
		var rows := 3
		var w := float(img.get_width())
		var h := float(img.get_height())
		var splits := _row_splits(img)
		var band_y := [0, splits[0], splits[1], int(img.get_height())]
		print("SHEET %s bands=%s" % [sheet, str(band_y)])
		var ids: Array = SHEETS[sheet]
		for r in rows:
			for c in cols:
				var x0 := int(round(c * w / cols))
				var x1 := int(round((c + 1) * w / cols))
				var region := Rect2i(x0, band_y[r], x1 - x0, band_y[r + 1] - band_y[r])
				var crop := _crop_trimmed(img, region, 4)
				if crop == null:
					push_warning("empty costume cell: %s r%d c%d" % [sheet, r, c])
					continue
				var fname := "%s_%s.png" % [ids[r], POSE_NAMES[c]]
				crop.save_png(out_dir.path_join(fname))
				count += 1
				if c == 0:
					idle_crops.append(crop)
					print("COSTUME %s %dx%d" % [fname, crop.get_width(), crop.get_height()])
	_make_contact(idle_crops, prev_dir.path_join("costume_contact.png"), 5, 6, 170)
	print("COSTUME_SLICE_DONE files=%d items=%d" % [count, idle_crops.size()])
	quit(0)


## y boundaries (2 midpoints) between the three item rows, found by
## grouping rows whose smoothed alpha density is above a small
## threshold, then merging/splitting groups until exactly 3 remain.
func _row_splits(img: Image) -> Array:
	var w := img.get_width()
	var h := img.get_height()
	var dens := PackedFloat32Array()
	dens.resize(h)
	for y in h:
		var c := 0
		for x in w:
			if _is_filled(img, x, y):
				c += 1
		dens[y] = float(c)
	# Smooth with a moving average so single sparkly rows don't win.
	var sm := PackedFloat32Array()
	sm.resize(h)
	for y in h:
		var lo := maxi(0, y - 6)
		var hi := mini(h - 1, y + 6)
		var s := 0.0
		for k in range(lo, hi + 1):
			s += dens[k]
		sm[y] = s / float(hi - lo + 1)
	# Contiguous groups of "active" rows.
	var groups: Array = []
	var y := 0
	while y < h:
		if sm[y] > 2.0:
			var start := y
			while y < h and sm[y] > 2.0:
				y += 1
			groups.append([start, y - 1])
		else:
			y += 1
	# Merge groups separated by small gaps (holes inside one item).
	var merged: Array = []
	for g in groups:
		if not merged.is_empty() and int(g[0]) - int(merged.back()[1]) - 1 < 18:
			var last: Array = merged[merged.size() - 1]
			last[1] = g[1]
		else:
			merged.append([g[0], g[1]])
	groups = merged
	# Merge closest groups until 3 remain.
	while groups.size() > 3:
		var best_i := 0
		var best_gap := 1000000
		for i in range(groups.size() - 1):
			var gap: int = int(groups[i + 1][0]) - int(groups[i][1])
			if gap < best_gap:
				best_gap = gap
				best_i = i
		groups[best_i][1] = groups[best_i + 1][1]
		groups.remove_at(best_i + 1)
	# Split the tallest group at its internal density minimum.
	while groups.size() < 3 and not groups.is_empty():
		var best_i := 0
		var best_h := 0
		for i in groups.size():
			var gh: int = int(groups[i][1]) - int(groups[i][0])
			if gh > best_h:
				best_h = gh
				best_i = i
		var g: Array = groups[best_i]
		var lo: int = int(g[0]) + int((int(g[1]) - int(g[0])) * 0.35)
		var hi: int = int(g[0]) + int((int(g[1]) - int(g[0])) * 0.65)
		var cut := _argmin(sm, lo, hi)
		groups[best_i] = [g[0], cut]
		groups.insert(best_i + 1, [cut + 1, g[1]])
	if groups.size() != 3:
		return [h / 3, 2 * h / 3]
	var b1: int = int((int(groups[0][1]) + int(groups[1][0])) * 0.5)
	var b2: int = int((int(groups[1][1]) + int(groups[2][0])) * 0.5)
	return [b1, b2]


func _argmin(a: PackedFloat32Array, lo: int, hi: int) -> int:
	var best := lo
	for y in range(lo, hi + 1):
		if a[y] < a[best]:
			best = y
	return best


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
