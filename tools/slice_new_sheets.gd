extends SceneTree
## Slices EVERY cell of the 10x10 vocabulary sheets in assets/source/
## (sheet1..sheet5.png) into assets/raw/s{n}_r{row}c{col}.png plus a
## contact-sheet preview per sheet for manual labelling. Labelling and
## level curation then live in data/sheet_words.csv; regenerate the
## named word pictures from that CSV with tools/slice_words.gd.
##
##   Godot --headless --path . --script res://tools/slice_all_sheets.gd

const SHEETS := 3
const COLS := 10
const ROWS := 10


func _init() -> void:
	DirAccess.make_dir_recursive_absolute("res://assets/raw_new")
	DirAccess.make_dir_recursive_absolute("res://assets/preview")
	for s in range(1, SHEETS + 1):
		var path := "res://assets/source/new_sheet%d.png" % s
		var img := Image.load_from_file(path)
		if img == null:
			push_error("cannot load " + path)
			quit(3)
			return
		var cell_w := float(img.get_width()) / float(COLS)
		var cell_h := float(img.get_height()) / float(ROWS)
		var contact := Image.create(COLS * 100, ROWS * 100, false, Image.FORMAT_RGBA8)
		contact.fill(Color(0.15, 0.16, 0.22))
		for row in ROWS:
			for col in COLS:
				var region := Rect2i(
					int(round(col * cell_w)), int(round(row * cell_h)),
					int(round(cell_w)), int(round(cell_h)))
				var box := _bbox(img, region)
				if box.size.x == 0:
					push_warning("empty cell s%d r%d c%d" % [s, row + 1, col + 1])
					continue
				box = box.grow(4).intersection(Rect2i(0, 0, img.get_width(), img.get_height()))
				var crop := img.get_region(box)
				var name := "s%d_r%02dc%02d.png" % [s, row + 1, col + 1]
				crop.save_png("res://assets/raw_new/" + name)
				var scale := minf(92.0 / crop.get_width(), 92.0 / crop.get_height())
				var w := int(crop.get_width() * scale)
				var h := int(crop.get_height() * scale)
				var resized := crop.duplicate()
				resized.resize(w, h, Image.INTERPOLATE_LANCZOS)
				contact.blit_rect(resized, Rect2i(0, 0, w, h),
					Vector2i(col * 100 + (100 - w) / 2, row * 100 + (100 - h) / 2))
		contact.save_png("res://assets/preview/new%d_contact.png" % s)
		print("SHEET %d done" % s)
	print("SLICE_ALL_DONE")
	quit(0)


## Bounding box of the cell's main picture. Some sheet icons overflow
## their cell by a few pixels, leaving fragments of neighbours inside
## the cell; connected-component filtering (keep components at least
## 6% of the largest) drops those fragments while keeping multi-part
## icons (balloon bunches, cutlery pairs, ...).
func _bbox(img: Image, region: Rect2i) -> Rect2i:
	var r := region.intersection(Rect2i(0, 0, img.get_width(), img.get_height()))
	var w := r.size.x
	var h := r.size.y
	if w <= 0 or h <= 0:
		return Rect2i()
	var filled := PackedByteArray()
	filled.resize(w * h)
	for y in h:
		for x in w:
			if img.get_pixel(r.position.x + x, r.position.y + y).a > 0.05:
				filled[y * w + x] = 1
	var visited := PackedByteArray()
	visited.resize(w * h)
	var comps: Array = [] # each: [Rect2i global bbox, area]
	var largest := 0
	for start in range(w * h):
		if filled[start] == 0 or visited[start] == 1:
			continue
		var stack: Array[int] = [start]
		visited[start] = 1
		var min_x := w
		var min_y := h
		var max_x := -1
		var max_y := -1
		var area := 0
		while not stack.is_empty():
			var idx: int = stack.pop_back()
			area += 1
			var cx: int = idx % w
			var cy: int = idx / w
			if cx < min_x:
				min_x = cx
			if cx > max_x:
				max_x = cx
			if cy < min_y:
				min_y = cy
			if cy > max_y:
				max_y = cy
			var nbs := [idx - 1, idx + 1, idx - w, idx + w]
			for k in 4:
				var n: int = nbs[k]
				if n < 0 or n >= w * h or visited[n] == 1 or filled[n] == 0:
					continue
				var nx := n % w
				if (k == 0 and nx == w - 1) or (k == 1 and nx == 0):
					continue # wrapped around a row edge
				visited[n] = 1
				stack.append(n)
		comps.append([Rect2i(r.position.x + min_x, r.position.y + min_y, max_x - min_x + 1, max_y - min_y + 1), area])
		if area > largest:
			largest = area
	if comps.is_empty():
		return Rect2i()
	var keep_min := maxi(30, int(float(largest) * 0.06))
	var box := Rect2i()
	var first := true
	for c in comps:
		if int(c[1]) < keep_min:
			continue
		var b: Rect2i = c[0]
		if first:
			box = b
			first = false
		else:
			box = box.merge(b)
	if first:
		return Rect2i()
	return box
