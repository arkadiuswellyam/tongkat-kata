extends SceneTree
## Slices the curated vocabulary in data/sheet_words.csv out of the
## 10x10 sheets in assets/source/ into assets/words/<slug>.png, and
## builds one contact preview per level in assets/preview/.
##
##   Godot --headless --path . --script res://tools/slice_words.gd
##       [-- --words res://data/sheet_words.csv]

const COLS := 10
const ROWS := 10


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	var csv_path := "res://data/sheet_words.csv"
	var wi := args.find("--words")
	if wi < 0:
		wi = args.find("--csv")
	if wi >= 0 and wi + 1 < args.size():
		csv_path = args[wi + 1]
	var out_dir := "res://assets/words"
	var oi := args.find("--outdir")
	if oi >= 0 and oi + 1 < args.size():
		out_dir = args[oi + 1]
	var sheet_prefix := "sheet"
	var spi := args.find("--sheet-prefix")
	if spi >= 0 and spi + 1 < args.size():
		sheet_prefix = args[spi + 1]
	var contact_prefix := "level"
	var ci := args.find("--contact-prefix")
	if ci >= 0 and ci + 1 < args.size():
		contact_prefix = args[ci + 1]
	DirAccess.make_dir_recursive_absolute(out_dir)
	var f := FileAccess.open(csv_path, FileAccess.READ)
	if f == null:
		push_error("cannot open " + csv_path)
		quit(2)
		return
	var sheets: Dictionary = {}
	var by_sheet: Dictionary = {}
	var header := true
	var count := 0
	while not f.eof_reached():
		var line := f.get_line().strip_edges()
		if header:
			header = false
			continue
		if line == "":
			continue
		var p := line.split(",")
		if p.size() < 5:
			push_warning("bad csv line: " + line)
			continue
		var sheet_no := int(p[0])
		var row := int(p[1]) - 1
		var col := int(p[2]) - 1
		var word := p[3].strip_edges()
		var level := int(p[5]) if p.size() > 5 else sheet_no
		if not sheets.has(sheet_no):
			var img := Image.load_from_file("res://assets/source/%s%d.png" % [sheet_prefix, sheet_no])
			if img == null:
				push_error("cannot load sheet %d" % sheet_no)
				quit(3)
				return
			sheets[sheet_no] = img
		var img: Image = sheets[sheet_no]
		var cell_w := float(img.get_width()) / float(COLS)
		var cell_h := float(img.get_height()) / float(ROWS)
		var region := Rect2i(int(round(col * cell_w)), int(round(row * cell_h)),
			int(round(cell_w)), int(round(cell_h)))
		var box := _bbox(img, region)
		if box.size.x == 0:
			push_warning("empty cell for word: " + word)
			continue
		box = box.grow(4).intersection(Rect2i(0, 0, img.get_width(), img.get_height()))
		var crop := img.get_region(box)
		var slug := word.to_lower().replace(" ", "_")
		crop.save_png("%s/%s.png" % [out_dir, slug])
		if not by_sheet.has(sheet_no):
			by_sheet[sheet_no] = []
		by_sheet[sheet_no].append(crop)
		count += 1
	print("SLICED_WORDS %d" % count)
	for level in by_sheet.keys():
		var crops: Array = by_sheet[level]
		_make_contact(crops, "res://assets/preview/%s%d_contact.png" % [contact_prefix, int(level)])
		print("SHEET %d: %d words" % [int(level), crops.size()])
	quit(0)


func _make_contact(crops: Array, out_path: String) -> void:
	var cols := 10
	var rows := int(ceil(float(crops.size()) / float(cols)))
	var cell := 110
	var sheet_img := Image.create(cols * cell, rows * cell, false, Image.FORMAT_RGBA8)
	sheet_img.fill(Color(0.15, 0.16, 0.22))
	for idx in crops.size():
		var crop: Image = crops[idx]
		var scale := minf(float(cell - 10) / crop.get_width(), float(cell - 10) / crop.get_height())
		var w := int(crop.get_width() * scale)
		var h := int(crop.get_height() * scale)
		var resized := crop.duplicate()
		resized.resize(w, h, Image.INTERPOLATE_LANCZOS)
		var cx := (idx % cols) * cell + (cell - w) / 2
		var cy := (idx / cols) * cell + (cell - h) / 2
		sheet_img.blit_rect(resized, Rect2i(0, 0, w, h), Vector2i(cx, cy))
	sheet_img.save_png(out_path)


## Same component-filtered bbox as tools/slice_all_sheets.gd: keeps the
## main picture plus sizable parts, drops neighbour fragments.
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
	var comps: Array = []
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
					continue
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
