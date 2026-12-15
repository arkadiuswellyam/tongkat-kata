class_name GameScreen
extends Node2D
## Core gameplay: five picture cards on the left, five word cards on
## the right. The witch connects each picture to its word by dragging a
## magic trail (or tap-tap: select picture, then tap word). Correct
## matches lock a rainbow trail and celebrate; wrong tries fizzle out
## gently with a hint pulse after the second miss on the same picture.

signal exit_to_menu
signal pause_requested

const PAIR_COUNT := 5
const CARD_H := 102.0
const PIC_W := 196.0
const WORD_W := 230.0
const COL_X := 40.0
const ROW_Y := 142.0
const ROW_STEP := 112.0
const TRAIL_COLORS := [
	Color(0.96, 0.45, 0.55), Color(0.99, 0.72, 0.25), Color(0.45, 0.85, 0.55),
	Color(0.40, 0.65, 0.95), Color(0.72, 0.55, 0.95),
]

var _actor: CharacterActor
var _burst_a: CPUParticles2D
var _burst_b: CPUParticles2D
var _pic_cards: Array = []
var _word_cards: Array = []
var _round_words: Array = []
var _matched: Array = []
var _wrong_per_pic: Dictionary = {}
var _wrong_count := 0
var _round_number := 1
var _prev_ids: Array = []

var _selected_id := ""
var _dragging := false
var _drag_moved := false
var _drag_start := Vector2.ZERO
var _active_points := PackedVector2Array()
var _completed_trails: Array = []
var _fading_trails: Array = []
var _interactive := false
var _paused := false
var _pose_token := 0
var _round_finishing := false
var _round_token := 0

# Level progression: the level rises every 4 completed rounds and words
# never repeat within a session until the level's deck is exhausted.
var _level := 1
var _rounds_at_level := 0
var _pending_level_up := false
var _seen_ids: Array = []
var _deck: Array = []
var _last_round_ids: Array = []

var _trails: TrailDrawer
var _instruction_label: Label
var _round_label: Label
var _stars_label: Label
var _complete_overlay: Control
var _complete_stars: Array = []
var _complete_message: Label
var _score_panel: Panel
var _pill: Panel
var _complete_panel: Panel
var _feet_y := 698.0


# --------------------------------------------------------------- Cards

class GameCard extends Control:
	var card_id := ""
	var kind := "pic"
	var word_data: Dictionary = {}
	var base_pos := Vector2.ZERO
	var _panel: Panel
	var _badge: StarDisplay
	var _shake_tween: Tween

	func _init(p_id: String, p_kind: String, p_data: Dictionary, p_size: Vector2, tex: Texture2D) -> void:
		card_id = p_id
		kind = p_kind
		word_data = p_data
		size = p_size
		mouse_filter = MOUSE_FILTER_IGNORE
		_panel = Panel.new()
		_panel.size = p_size
		_panel.mouse_filter = MOUSE_FILTER_IGNORE
		_panel.add_theme_stylebox_override("panel", UiTheme.make_card_style(Color(0.55, 0.38, 0.18), 4))
		add_child(_panel)
		if p_kind == "pic":
			var rect := TextureRect.new()
			rect.texture = tex
			rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			rect.position = Vector2(10, 8)
			rect.size = p_size - Vector2(20, 16)
			rect.mouse_filter = MOUSE_FILTER_IGNORE
			add_child(rect)
		else:
			var word_text := str(p_data.get("word", ""))
			# Shrink long words (e.g. "pemanggang roti") to fit the card.
			var word_size := 42
			if word_text.length() > 13:
				word_size = 22
			elif word_text.length() > 10:
				word_size = 26
			elif word_text.length() > 8:
				word_size = 32
			elif word_text.length() > 6:
				word_size = 37
			var word := UiTheme.make_label(word_text, word_size, UiTheme.INK)
			word.position = Vector2(8, 12)
			word.size = Vector2(p_size.x - 16, 50)
			word.mouse_filter = MOUSE_FILTER_IGNORE
			add_child(word)
			var syll_size := 18 if str(p_data.get("syllables", "")).length() <= 14 else 15
			var syll := UiTheme.make_label(str(p_data.get("syllables", "")), syll_size, Color(0.55, 0.42, 0.25))
			syll.position = Vector2(8, 66)
			syll.size = Vector2(p_size.x - 16, 24)
			syll.mouse_filter = MOUSE_FILTER_IGNORE
			add_child(syll)
		_badge = StarDisplay.new(true, 36.0)
		_badge.size = Vector2(36, 36)
		_badge.position = Vector2(p_size.x - 26, -10)
		_badge.visible = false
		add_child(_badge)

	func anchor() -> Vector2:
		if kind == "pic":
			return position + Vector2(size.x, size.y * 0.5)
		return position + Vector2(0, size.y * 0.5)

	func set_selected(on: bool) -> void:
		var border := Color(0.98, 0.66, 0.15) if on else Color(0.55, 0.38, 0.18)
		_panel.add_theme_stylebox_override("panel", UiTheme.make_card_style(border, 7 if on else 4))

	func set_matched() -> void:
		_panel.add_theme_stylebox_override("panel", UiTheme.make_card_style(Color(0.35, 0.62, 0.30), 5))
		modulate.a = 0.62
		_badge.visible = true

	func punch() -> void:
		pivot_offset = size * 0.5
		scale = Vector2.ONE * 1.14
		var tw := create_tween()
		tw.tween_property(self, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

	func shake() -> void:
		if _shake_tween and _shake_tween.is_valid():
			_shake_tween.kill()
		position = base_pos
		_shake_tween = create_tween()
		for i in 3:
			_shake_tween.tween_property(self, "position:x", base_pos.x + 9, 0.055)
			_shake_tween.tween_property(self, "position:x", base_pos.x - 9, 0.055)
		_shake_tween.tween_property(self, "position:x", base_pos.x, 0.06)

	func hint_pulse() -> void:
		pivot_offset = size * 0.5
		var tw := create_tween()
		for i in 3:
			tw.tween_property(self, "scale", Vector2.ONE * 1.07, 0.18)
			tw.tween_property(self, "scale", Vector2.ONE, 0.18)


# --------------------------------------------------------------- Setup

func _fit_background(bg: Sprite2D) -> void:
	# Stretch mode is "expand": the canvas fills the whole screen at
	# any aspect ratio, so cover the current viewport exactly and
	# refit whenever the window changes size.
	var vp := get_viewport_rect().size
	var tex_size := bg.texture.get_size()
	var s := maxf(vp.x / tex_size.x, vp.y / tex_size.y)
	bg.scale = Vector2.ONE * s
	bg.position = vp * 0.5


func _word_card_x() -> float:
	# Word cards hug the right edge at any aspect ratio (expand).
	return get_viewport_rect().size.x - COL_X - WORD_W


func _apply_layout() -> void:
	# Right-side HUD and the word column stay flush with the right
	# edge, centre items stay centred — at any window size.
	var vp := get_viewport_rect().size
	_feet_y = vp.y - 22.0
	if _score_panel:
		_score_panel.position.x = vp.x - 16.0 - _score_panel.size.x
	if _pill:
		_pill.position.x = (vp.x - _pill.size.x) * 0.5
	if _actor:
		_actor.position = Vector2(vp.x * 0.5, _feet_y)
	if _complete_panel:
		# PanelContainer can grow to its content's minimum size (the
		# autowrapped message spikes it); pin the designed size.
		_complete_panel.size = Vector2(600, 368)
		_complete_panel.position = Vector2(
				(vp.x - _complete_panel.size.x) * 0.5,
				(vp.y - _complete_panel.size.y) * 0.5)
	for c in _word_cards:
		c.position.x = _word_card_x()
		c.base_pos = c.position


func _ready() -> void:
	var bg := Sprite2D.new()
	bg.texture = load("res://assets/background_tk.jpg")
	add_child(bg)
	_fit_background(bg)
	get_tree().root.size_changed.connect(_fit_background.bind(bg))
	get_tree().root.size_changed.connect(_apply_layout)

	_trails = TrailDrawer.new()
	_trails.painter = Callable(self, "_paint_trails")
	add_child(_trails)

	_actor = CharacterActor.new()
	add_child(_actor)

	_burst_a = _make_burst()
	_burst_b = _make_burst()
	add_child(_burst_a)
	add_child(_burst_b)

	_build_hud()
	_build_complete_overlay()
	_complete_overlay.visible = false
	_apply_layout()


func _make_burst() -> CPUParticles2D:
	var p := CPUParticles2D.new()
	p.amount = 26
	p.lifetime = 0.9
	p.one_shot = true
	p.explosiveness = 0.9
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 10.0
	p.direction = Vector2(0, -1)
	p.spread = 180.0
	p.gravity = Vector2(0, 60)
	p.initial_velocity_min = 60.0
	p.initial_velocity_max = 150.0
	p.scale_amount_min = 2.5
	p.scale_amount_max = 5.0
	p.color = Color(1.0, 0.82, 0.30)
	p.texture = _make_dot_texture()
	return p


func _make_dot_texture() -> ImageTexture:
	var img := Image.create(32, 32, false, Image.FORMAT_RGBA8)
	for y in 32:
		for x in 32:
			var d := Vector2(x - 15.5, y - 15.5).length() / 15.5
			var a := clampf(1.0 - d, 0.0, 1.0)
			img.set_pixel(x, y, Color(1, 1, 1, a * a))
	return ImageTexture.create_from_image(img)


func _build_hud() -> void:
	var menu_btn := UiTheme.make_button("Menu", 24, UiTheme.PAPER, Color(0.55, 0.38, 0.18))
	menu_btn.position = Vector2(16, 14)
	menu_btn.size = Vector2(102, 52)
	add_child(menu_btn)
	menu_btn.pressed.connect(func() -> void: exit_to_menu.emit())

	var pause_btn := UiTheme.make_button("Jeda", 24, UiTheme.PAPER, Color(0.55, 0.38, 0.18))
	pause_btn.position = Vector2(126, 14)
	pause_btn.size = Vector2(102, 52)
	add_child(pause_btn)
	pause_btn.pressed.connect(func() -> void:
		if _interactive:
			pause_requested.emit())

	var pill := Panel.new()
	pill.position = Vector2(336, 14)
	pill.size = Vector2(608, 52)
	_pill = pill
	pill.add_theme_stylebox_override("panel",
		UiTheme.style_box(Color(1, 0.97, 0.88, 0.94), Color(0.55, 0.38, 0.18), 3, 26))
	add_child(pill)
	_instruction_label = UiTheme.make_label("Hubungkan gambar dengan kata yang tepat!", 27, UiTheme.INK)
	_instruction_label.position = Vector2(16, 0)
	_instruction_label.size = Vector2(576, 52)
	_instruction_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_instruction_label.autowrap_mode = TextServer.AUTOWRAP_OFF
	pill.add_child(_instruction_label)

	var score_panel := Panel.new()
	score_panel.position = Vector2(1004, 14)
	score_panel.size = Vector2(260, 52)
	_score_panel = score_panel
	score_panel.add_theme_stylebox_override("panel",
		UiTheme.style_box(Color(1, 0.97, 0.88, 0.94), Color(0.55, 0.38, 0.18), 3, 26))
	add_child(score_panel)
	_round_label = UiTheme.make_label("Level 1\nRonde 1", 20, UiTheme.INK)
	_round_label.position = Vector2(14, 0)
	_round_label.size = Vector2(118, 52)
	_round_label.add_theme_constant_override("line_spacing", -5)
	_round_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_round_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	score_panel.add_child(_round_label)
	var star := StarDisplay.new(true, 36.0)
	star.position = Vector2(142, 8)
	star.size = Vector2(36, 36)
	score_panel.add_child(star)
	_stars_label = UiTheme.make_label("0", 26, UiTheme.INK)
	_stars_label.position = Vector2(184, 0)
	_stars_label.size = Vector2(64, 52)
	_stars_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_stars_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	score_panel.add_child(_stars_label)


func _build_complete_overlay() -> void:
	_complete_overlay = Control.new()
	_complete_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_complete_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	var dim := ColorRect.new()
	dim.color = Color(0.10, 0.08, 0.05, 0.45)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_complete_overlay.add_child(dim)
	# Plain Panel with manual layout: a PanelContainer grew to its
	# autowrapped content's minimum size and pushed the title and
	# stars off the top of the screen.
	var panel := Panel.new()
	panel.position = Vector2(340, 176)
	panel.size = Vector2(600, 368)
	_complete_panel = panel
	panel.add_theme_stylebox_override("panel", UiTheme.make_card_style(UiTheme.GOLD, 5))
	_complete_overlay.add_child(panel)
	var title := UiTheme.make_label("Hebat!", 58, Color(0.72, 0.42, 0.08))
	title.position = Vector2(0, 24)
	title.size = Vector2(600, 72)
	panel.add_child(title)
	var stars_row := HBoxContainer.new()
	stars_row.position = Vector2(104, 104)
	stars_row.size = Vector2(392, 64)
	stars_row.add_theme_constant_override("separation", 18)
	panel.add_child(stars_row)
	for i in 5:
		var s := StarDisplay.new(i < 3, 64.0)
		s.custom_minimum_size = Vector2(64, 64)
		stars_row.add_child(s)
		_complete_stars.append(s)
	_complete_message = UiTheme.make_label("Semua kata sudah benar!", 27, UiTheme.INK)
	_complete_message.position = Vector2(36, 172)
	_complete_message.size = Vector2(528, 104)
	_complete_message.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	panel.add_child(_complete_message)
	var next_btn := UiTheme.make_button("Ronde Berikutnya", 28)
	next_btn.position = Vector2(52, 282)
	next_btn.size = Vector2(270, 62)
	panel.add_child(next_btn)
	next_btn.pressed.connect(func() -> void: _advance_to_next_round())
	var menu_btn := UiTheme.make_button("Menu Utama", 28, UiTheme.PAPER, Color(0.55, 0.38, 0.18))
	menu_btn.position = Vector2(338, 282)
	menu_btn.size = Vector2(210, 62)
	panel.add_child(menu_btn)
	menu_btn.pressed.connect(func() -> void:
		_complete_overlay.visible = false
		exit_to_menu.emit())
	add_child(_complete_overlay)


# ------------------------------------------------------------ Game flow

func start_game() -> void:
	_round_number = 1
	_level = WordCatalog.start_level(GameSettings.difficulty)
	_rounds_at_level = 0
	_pending_level_up = false
	_seen_ids.clear()
	_deck.clear()
	_last_round_ids.clear()
	_prev_ids = []
	_new_round()


func restart_round() -> void:
	_new_round()


func set_paused(on: bool) -> void:
	_paused = on
	if on and _dragging:
		_cancel_drag(_active_points.duplicate())


func _new_round() -> void:
	_round_token += 1
	_pose_token += 1
	_complete_overlay.visible = false
	for c in _pic_cards:
		c.queue_free()
	for c in _word_cards:
		c.queue_free()
	_pic_cards.clear()
	_word_cards.clear()
	_completed_trails.clear()
	_fading_trails.clear()
	_active_points.clear()
	_matched.clear()
	_wrong_per_pic.clear()
	_wrong_count = 0
	_selected_id = ""
	_dragging = false
	_drag_moved = false
	_round_finishing = false

	_round_words = _draw_round_words()
	_last_round_ids = []
	for w in _round_words:
		_last_round_ids.append(w["id"])

	for i in mini(PAIR_COUNT, _round_words.size()):
		var w: Dictionary = _round_words[i]
		var pic := GameCard.new(w["id"], "pic", w, Vector2(PIC_W, CARD_H), load(w["texture"]))
		pic.position = Vector2(COL_X, ROW_Y + i * ROW_STEP)
		pic.base_pos = pic.position
		pic.modulate.a = 1.0
		pic.scale = Vector2.ONE
		add_child(pic)
		_pic_cards.append(pic)

	var word_order := _round_words.duplicate()
	word_order.shuffle()
	if word_order.size() >= 2 and _round_words.size() >= 2 and word_order[0]["id"] == _round_words[0]["id"] and word_order[1]["id"] == _round_words[1]["id"]:
		var tmp = word_order[0]
		word_order[0] = word_order[1]
		word_order[1] = tmp
	for i in mini(PAIR_COUNT, word_order.size()):
		var w: Dictionary = word_order[i]
		var card := GameCard.new(w["id"], "word", w, Vector2(WORD_W, CARD_H), null)
		card.position = Vector2(_word_card_x(), ROW_Y + i * ROW_STEP)
		card.base_pos = card.position
		card.modulate.a = 1.0
		card.scale = Vector2.ONE
		add_child(card)
		_word_cards.append(card)

	_apply_layout()
	_interactive = true
	_actor.set_pose("idle")
	_set_instruction("Hubungkan gambar dengan kata yang tepat!")
	_refresh_hud()
	# Force the trail layer to repaint: clearing the trail arrays alone
	# does not invalidate the canvas item, so last round's lines would
	# otherwise stay on screen over the new round.
	if _trails != null:
		_trails.queue_redraw()


func _refresh_hud() -> void:
	if _round_label:
		_round_label.text = "Level %d\nRonde %d" % [_level, _round_number]
	if _stars_label:
		_stars_label.text = str(GameSettings.total_stars)


func _set_instruction(text: String) -> void:
	if _instruction_label:
		_instruction_label.text = text


## Draws PAIR_COUNT words for the current level from a shuffled deck
## WITHOUT replacement: words already seen this session stay out until
## the level's deck runs dry, then it reshuffles (still keeping the
## last round's words out of the first deal back in).
func _draw_round_words() -> Array:
	if _deck.size() < PAIR_COUNT:
		var pool: Array = []
		for w in WordCatalog.pool_for_level(_level):
			if not _seen_ids.has(w["id"]):
				pool.append(w)
		if pool.size() < PAIR_COUNT:
			pool = []
			for w in WordCatalog.pool_for_level(_level):
				if not _last_round_ids.has(w["id"]):
					pool.append(w)
			if pool.size() < PAIR_COUNT:
				pool = WordCatalog.pool_for_level(_level)
		pool.shuffle()
		_deck = pool
	if _deck.size() < PAIR_COUNT:
		# Last-resort fallback: deal from the whole catalog so a
		# round can always be built (never crash on an empty deck).
		_deck = WordCatalog.all_words().duplicate()
		_deck.shuffle()
	var drawn: Array = _deck.slice(0, PAIR_COUNT)
	_deck = _deck.slice(PAIR_COUNT)
	for w in drawn:
		_seen_ids.append(w["id"])
	return drawn


func _advance_to_next_round() -> void:
	_complete_overlay.visible = false
	if _pending_level_up:
		_level += 1
		_rounds_at_level = 0
		_pending_level_up = false
		_deck.clear() # leftover cards belong to the previous level
	_round_number += 1
	_new_round()


func word_for_id(id: String) -> Dictionary:
	for w in _round_words:
		if w["id"] == id:
			return w
	return {}


# ---------------------------------------------------------------- Input

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and visible and not _paused and _interactive:
		if event.keycode == KEY_ESCAPE or event.keycode == KEY_P:
			pause_requested.emit()
			get_viewport().set_input_as_handled()


func _input(event: InputEvent) -> void:
	if not visible or _paused or not _interactive:
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		var pos := (event as InputEventMouseButton).position
		if event.pressed:
			_press_at(pos)
		else:
			_release_at(pos)
	elif event is InputEventMouseMotion and _dragging:
		var pos := (event as InputEventMouseMotion).position
		if pos.distance_to(_drag_start) > 26.0:
			if not _drag_moved:
				_drag_moved = true
				_actor.set_pose("reach")
		if _active_points.is_empty() or pos.distance_to(_active_points[_active_points.size() - 1]) > 9.0:
			_active_points.append(pos)
		_trails.queue_redraw()


func _press_at(pos: Vector2) -> void:
	if _selected_id != "" and not _dragging:
		var wc := _word_card_at(pos)
		if wc != null and not _matched.has(wc.card_id):
			var pic := _pic_card_by_id(_selected_id)
			if pic == null:
				_selected_id = ""
				return
			var pts := PackedVector2Array([pic.anchor(), pic.anchor().lerp(wc.anchor(), 0.5) + Vector2(0, -16), wc.anchor()])
			_evaluate(_selected_id, wc.card_id, pts)
			return
	var pc := _pic_card_at(pos)
	if pc != null and not _matched.has(pc.card_id):
		for c in _pic_cards:
			c.set_selected(c == pc)
		_selected_id = pc.card_id
		_dragging = true
		_drag_moved = false
		_drag_start = pos
		_active_points = PackedVector2Array([pc.anchor(), pos])
		_actor.set_pose("point")
		AudioManager.play_select()
		_trails.queue_redraw()


func _release_at(pos: Vector2) -> void:
	if not _dragging:
		return
	_dragging = false
	if not _drag_moved:
		# Tap-to-select: keep the picture chosen, wait for a word tap.
		_active_points.clear()
		_actor.set_pose("point")
		_set_instruction("Sekarang pilih kata yang cocok di kanan!")
		_trails.queue_redraw()
		return
	var wc := _word_card_at(pos)
	if _selected_id != "" and wc != null and not _matched.has(wc.card_id):
		var pts := _active_points.duplicate()
		pts.append(wc.anchor())
		_evaluate(_selected_id, wc.card_id, pts)
	else:
		_cancel_drag(_active_points.duplicate())


func _cancel_drag(pts: PackedVector2Array) -> void:
	if pts.size() > 1:
		_fading_trails.append({"points": pts, "alpha": 0.7})
	for c in _pic_cards:
		c.set_selected(false)
	_selected_id = ""
	_active_points.clear()
	_dragging = false
	_actor.set_pose("idle")
	_trails.queue_redraw()


func _evaluate(pic_id: String, word_id: String, pts: PackedVector2Array) -> void:
	var pic := _pic_card_by_id(pic_id)
	var wc := _word_card_by_id(word_id)
	if pic == null or wc == null:
		_selected_id = ""
		_dragging = false
		_active_points.clear()
		_trails.queue_redraw()
		return
	for c in _pic_cards:
		c.set_selected(false)
	_active_points.clear()
	_selected_id = ""
	_dragging = false
	if pic_id == word_id:
		_on_correct(pic, wc, pts)
	else:
		_on_wrong(pic, wc, pts)


func _on_correct(pic: GameCard, wc: GameCard, pts: PackedVector2Array) -> void:
	if pic == null or wc == null:
		return
	_matched.append(pic.card_id)
	_completed_trails.append(pts)
	pic.set_matched()
	wc.set_matched()
	pic.punch()
	wc.punch()
	_actor.set_pose("cast")
	AudioManager.play_magic()
	_burst_a.position = wc.anchor()
	_burst_a.restart()
	_burst_b.position = pic.anchor()
	_burst_b.restart()
	AudioManager.play_correct()
	var w := word_for_id(pic.card_id)
	if not w.is_empty():
		AudioManager.speak_word(str(w["word"]), str(w["id"]))
	_set_instruction("Hebat! Itu %s!" % str(w.get("word", "")).to_upper())
	_trails.queue_redraw()
	_pose_token += 1
	var tok := _pose_token
	await get_tree().create_timer(0.5).timeout
	if tok == _pose_token and _interactive:
		_actor.set_pose("celebrate")
		await get_tree().create_timer(0.85).timeout
		if tok == _pose_token and _interactive:
			_actor.set_pose("idle")
			_set_instruction("Hubungkan gambar dengan kata yang tepat!")
	if _matched.size() >= PAIR_COUNT and not _round_finishing:
		_round_finishing = true
		_finish_round()


func _on_wrong(pic: GameCard, wc: GameCard, pts: PackedVector2Array) -> void:
	if pic == null or wc == null:
		return
	_wrong_count += 1
	_wrong_per_pic[pic.card_id] = int(_wrong_per_pic.get(pic.card_id, 0)) + 1
	_fading_trails.append({"points": pts, "alpha": 1.0})
	_actor.set_pose("confused")
	AudioManager.play_wrong()
	wc.shake()
	pic.shake()
	_set_instruction("Belum tepat — coba lagi, kamu pasti bisa!")
	_trails.queue_redraw()
	_pose_token += 1
	var tok := _pose_token
	await get_tree().create_timer(1.05).timeout
	if tok == _pose_token and _interactive:
		_actor.set_pose("idle")
		_set_instruction("Hubungkan gambar dengan kata yang tepat!")
	if int(_wrong_per_pic.get(pic.card_id, 0)) >= 2:
		_wrong_per_pic[pic.card_id] = 0
		var correct := _word_card_by_id(pic.card_id)
		if correct != null:
			correct.hint_pulse()


func _finish_round() -> void:
	var tok := _round_token
	_interactive = false
	await get_tree().create_timer(1.15).timeout
	if tok != _round_token or not visible:
		return
	# Five pairs: earn 5 stars, minus one per mistake (min 1).
	var stars := clampi(5 - _wrong_count, 1, 5)
	GameSettings.add_stars(stars)
	_rounds_at_level += 1
	_pending_level_up = _rounds_at_level >= 4 and _level < WordCatalog.MAX_LEVEL
	_refresh_hud()
	_actor.set_pose("celebrate")
	AudioManager.play_win()
	_burst_a.position = _actor.global_position + Vector2(0, -150)
	_burst_a.restart()
	_burst_b.position = _actor.global_position + Vector2(0, -80)
	_burst_b.restart()
	var tw := create_tween().set_loops(3)
	tw.tween_property(_actor, "position:y", _feet_y - 42.0, 0.30).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(_actor, "position:y", _feet_y, 0.36).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	for i in _complete_stars.size():
		_complete_stars[i].filled = i < stars
		_complete_stars[i].queue_redraw()
	var names: Array = []
	for w in _round_words:
		names.append(str(w.get("word", "")).to_upper())
	var words_text := ", ".join(names.slice(0, names.size() - 1)) + ", dan " + str(names[names.size() - 1])
	_complete_message.text = "Kamu menghubungkan: %s.\nSemua kata sudah benar!" % words_text
	if _pending_level_up:
		_complete_message.text += "\nLevel %d! Kata berikutnya lebih menantang!" % (_level + 1)
	await get_tree().create_timer(0.7).timeout
	if tok == _round_token and is_instance_valid(_complete_overlay):
		_apply_layout()
		_complete_overlay.visible = true


# ---------------------------------------------------------------- Draw

func _process(delta: float) -> void:
	if not visible:
		return
	var dirty := false
	if not _fading_trails.is_empty():
		var alive: Array = []
		for f in _fading_trails:
			f["alpha"] = float(f["alpha"]) - delta * 1.6
			if float(f["alpha"]) > 0.0:
				alive.append(f)
		_fading_trails = alive
		dirty = true
	if _selected_id != "" and not _dragging:
		dirty = true # pulsing dotted helper line
	if dirty:
		_trails.queue_redraw()


func _paint_trails(d: CanvasItem) -> void:
	for t in _completed_trails:
		_draw_trail(d, t, 1.0, true)
	for f in _fading_trails:
		_draw_trail(d, f["points"], float(f["alpha"]), false)
	if _dragging and _active_points.size() > 1:
		_draw_trail(d, _active_points, 1.0, true)
	elif _selected_id != "" and _interactive:
		var pic := _pic_card_by_id(_selected_id)
		if pic != null and not _matched.has(_selected_id):
			var from := _actor.wand_tip()
			var to := pic.anchor()
			var pulse := 0.55 + 0.35 * sin(float(Time.get_ticks_msec()) / 160.0)
			var steps := 14
			for i in steps:
				var p := from.lerp(to, float(i + 1) / float(steps + 1))
				var col: Color = TRAIL_COLORS[i % TRAIL_COLORS.size()]
				col.a = pulse
				d.draw_circle(p, 6.5 + 1.5 * sin(float(i) * 1.3), col)


func _draw_trail(d: CanvasItem, pts: PackedVector2Array, alpha: float, locked: bool) -> void:
	if pts.size() < 2:
		return
	for i in pts.size() - 1:
		var base_col: Color = TRAIL_COLORS[i % TRAIL_COLORS.size()] if locked else Color(0.62, 0.58, 0.52)
		var soft := base_col
		soft.a = 0.42 * alpha
		d.draw_line(pts[i], pts[i + 1], soft, 16.0, true)
		var mid := base_col
		mid.a = 0.9 * alpha
		d.draw_line(pts[i], pts[i + 1], mid, 8.0, true)
		var core := Color(1, 1, 1, 0.9 * alpha)
		d.draw_line(pts[i], pts[i + 1], core, 2.5, true)
	for i in pts.size():
		var col := Color(1.0, 0.85, 0.35, 0.8 * alpha)
		d.draw_circle(pts[i], 4.0 + 1.5 * sin(float(i) * 2.1 + float(Time.get_ticks_msec()) / 300.0), col)


# ------------------------------------------------------------- Helpers

func _pic_card_by_id(id: String) -> GameCard:
	for c in _pic_cards:
		if c.card_id == id:
			return c
	return null


func _word_card_by_id(id: String) -> GameCard:
	for c in _word_cards:
		if c.card_id == id:
			return c
	return null


func _pic_card_at(pos: Vector2) -> GameCard:
	for c in _pic_cards:
		if Rect2(c.position, c.size).has_point(pos):
			return c
	return null


func _word_card_at(pos: Vector2) -> GameCard:
	for c in _word_cards:
		if Rect2(c.position, c.size).has_point(pos):
			return c
	return null


# ------------------------------------------------- Debug (for autotest)

func debug_round_ids() -> Array:
	var ids: Array = []
	for w in _round_words:
		ids.append(w["id"])
	return ids


func debug_tap_select(pic_id: String) -> void:
	var pc := _pic_card_by_id(pic_id)
	if pc == null:
		return
	for c in _pic_cards:
		c.set_selected(c == pc)
	_selected_id = pic_id
	_actor.set_pose("point")
	_set_instruction("Sekarang pilih kata yang cocok di kanan!")
	_trails.queue_redraw()


func debug_choose_word(word_id: String) -> void:
	if _selected_id == "":
		return
	var pic := _pic_card_by_id(_selected_id)
	var wc := _word_card_by_id(word_id)
	if pic == null or wc == null:
		return
	var pts := PackedVector2Array([pic.anchor(), pic.anchor().lerp(wc.anchor(), 0.5) + Vector2(0, -16), wc.anchor()])
	_evaluate(_selected_id, word_id, pts)


func debug_card_center(kind: String, id: String) -> Vector2:
	var c: GameCard = _pic_card_by_id(id) if kind == "pic" else _word_card_by_id(id)
	if c == null:
		return Vector2.ZERO
	return c.position + c.size * 0.5


func debug_wrong_count() -> int:
	return _wrong_count


func debug_matched_count() -> int:
	return _matched.size()


func debug_complete_visible() -> bool:
	return _complete_overlay.visible


func debug_completed_trail_count() -> int:
	return _completed_trails.size()


func debug_next_round() -> void:
	_advance_to_next_round()


func debug_level() -> int:
	return _level
