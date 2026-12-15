class_name CustomizeScreen
extends Node2D
## Skin picker ("Ganti Baju"): preview the witch wearing the
## equipped full-character skin and browse the skin cards. Cards are
## built once in _ready(); refresh() only updates their states
## (equipped / owned / price) — never rebuilds the grid, so buying
## or equipping from a button press can never empty the picker.
## All UI is built from code like the other screens.

signal back_requested

var _actor: CharacterActor
var _stars_label: Label
var _equipped_label: Label
var _hint_label: Label
var _grid: GridContainer
var _scroll: ScrollContainer
var _scroll_drag := false
var _scroll_press_y := 0.0
var _scroll_press_value := 0.0
var _cards: Dictionary = {} # skin_id -> {button, state, star, price}
var _hint_tween: Tween
var _confirm_root: Control
var _confirm_panel: Panel
var _confirm_title: Label
var _confirm_info: Label
var _confirm_icon: TextureRect
var _pending_skin_id := ""


func _fit_background(bg: Sprite2D) -> void:
	# Stretch mode is "expand": the canvas fills the whole screen at
	# any aspect ratio, so cover the current viewport exactly and
	# refit whenever the window changes size.
	var vp := get_viewport_rect().size
	var tex_size := bg.texture.get_size()
	var s := maxf(vp.x / tex_size.x, vp.y / tex_size.y)
	bg.scale = Vector2.ONE * s
	bg.position = vp * 0.5


func _ready() -> void:
	var bg := Sprite2D.new()
	bg.texture = load("res://assets/background_tk.jpg")
	add_child(bg)
	_fit_background(bg)
	get_tree().root.size_changed.connect(_fit_background.bind(bg))

	var dim := ColorRect.new()
	dim.color = Color(0.08, 0.10, 0.06, 0.18)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dim)

	var title := UiTheme.make_label("Ganti Baju", 54, Color(1.0, 0.94, 0.62), 10,
			Color(0.45, 0.26, 0.08))
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	title.position = Vector2(60, 18)
	title.size = Vector2(520, 72)
	add_child(title)

	_build_stars_panel()
	_build_preview()
	_build_grid()
	_build_bottom()
	_build_confirm()

	refresh()


func _build_stars_panel() -> void:
	var panel := Panel.new()
	panel.position = Vector2(950, 22)
	panel.size = Vector2(270, 58)
	panel.add_theme_stylebox_override("panel",
			UiTheme.style_box(Color(1, 0.97, 0.88, 0.95), Color(0.55, 0.38, 0.18), 3, 29))
	add_child(panel)
	var star := StarDisplay.new(true, 36.0)
	star.position = Vector2(18, 11)
	star.size = Vector2(36, 36)
	panel.add_child(star)
	_stars_label = UiTheme.make_label("0", 30, UiTheme.INK)
	_stars_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_stars_label.position = Vector2(62, 0)
	_stars_label.size = Vector2(120, 58)
	_stars_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	panel.add_child(_stars_label)
	var lbl := UiTheme.make_label("bintang", 20, Color(0.55, 0.42, 0.25))
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	lbl.position = Vector2(150, 0)
	lbl.size = Vector2(110, 58)
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	panel.add_child(lbl)


func _build_preview() -> void:
	var panel := Panel.new()
	panel.position = Vector2(60, 110)
	panel.size = Vector2(430, 470)
	panel.add_theme_stylebox_override("panel",
			UiTheme.make_card_style(Color(0.35, 0.62, 0.30), 5))
	add_child(panel)
	_actor = CharacterActor.new()
	_actor.position = Vector2(275, 562)
	_actor.target_height = 395.0
	add_child(_actor)
	_actor.set_pose("idle")
	_equipped_label = UiTheme.make_label("", 22, UiTheme.INK)
	_equipped_label.position = Vector2(60, 588)
	_equipped_label.size = Vector2(430, 40)
	add_child(_equipped_label)


func _build_grid() -> void:
	_scroll = ScrollContainer.new()
	_scroll.position = Vector2(540, 150)
	_scroll.size = Vector2(686, 520)
	add_child(_scroll)
	_grid = GridContainer.new()
	_grid.columns = 5
	_grid.add_theme_constant_override("h_separation", 12)
	_grid.add_theme_constant_override("v_separation", 12)
	_grid.size_flags_horizontal = Control.SIZE_FILL
	_grid.custom_minimum_size.x = 678.0
	_scroll.add_child(_grid)
	for id in SkinCatalog.SKIN_ORDER:
		_grid.add_child(_make_skin_button(id))


func _build_bottom() -> void:
	var back_btn := UiTheme.make_button("Kembali", 27, UiTheme.PAPER,
			Color(0.55, 0.38, 0.18))
	back_btn.position = Vector2(60, 640)
	back_btn.size = Vector2(190, 56)
	add_child(back_btn)
	back_btn.pressed.connect(func() -> void: back_requested.emit())
	_hint_label = UiTheme.make_label("", 24, Color(1.0, 0.97, 0.88), 6,
			Color(0.30, 0.20, 0.08))
	_hint_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_hint_label.position = Vector2(285, 646)
	_hint_label.size = Vector2(935, 44)
	_hint_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	add_child(_hint_label)


func refresh() -> void:
	if _stars_label:
		_stars_label.text = str(GameSettings.total_stars)
	if _equipped_label:
		_equipped_label.text = "Baju yang dipakai: %s" % SkinCatalog.name_of(GameSettings.equipped_skin())
	for id in _cards:
		_update_card(str(id))


func _make_skin_button(id: String) -> Button:
	var b := Button.new()
	b.custom_minimum_size = Vector2(126, 214)
	b.text = ""
	var skin_id := id

	var icon := TextureRect.new()
	icon.texture = load(SkinCatalog.pose_path(id, "idle"))
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon.position = Vector2(9, 10)
	icon.size = Vector2(108, 124)
	b.add_child(icon)

	var name_lbl := UiTheme.make_label(SkinCatalog.name_of(id), 17, UiTheme.INK)
	name_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	name_lbl.position = Vector2(3, 140)
	name_lbl.size = Vector2(120, 24)
	b.add_child(name_lbl)

	var state_lbl := UiTheme.make_label("", 18, UiTheme.INK)
	state_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	state_lbl.position = Vector2(3, 170)
	state_lbl.size = Vector2(120, 26)
	state_lbl.visible = false
	b.add_child(state_lbl)

	var star := StarDisplay.new(true, 20.0)
	star.position = Vector2(28, 172)
	star.size = Vector2(20, 20)
	star.visible = false
	b.add_child(star)

	var price_lbl := UiTheme.make_label("", 20, UiTheme.INK)
	price_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	price_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	price_lbl.position = Vector2(54, 168)
	price_lbl.size = Vector2(56, 28)
	price_lbl.visible = false
	b.add_child(price_lbl)

	_cards[id] = {"button": b, "state": state_lbl, "star": star, "price": price_lbl}
	b.pressed.connect(func() -> void: _on_skin_pressed(skin_id))
	return b


func _update_card(id: String) -> void:
	var card: Dictionary = _cards[id]
	var b: Button = card["button"]
	var state_lbl: Label = card["state"]
	var star: StarDisplay = card["star"]
	var price_lbl: Label = card["price"]
	var equipped := GameSettings.equipped_skin() == id
	var owned := GameSettings.owns_skin(id)
	var afford := SkinCatalog.price_of(id) <= GameSettings.total_stars
	var bg := UiTheme.GOLD if equipped else UiTheme.PAPER
	var border := Color(0.72, 0.48, 0.10) if equipped else Color(0.55, 0.38, 0.18)
	b.add_theme_stylebox_override("normal", UiTheme.style_box(bg, border, 4, 18))
	b.add_theme_stylebox_override("hover", UiTheme.style_box(bg.lightened(0.07), border, 4, 18))
	b.add_theme_stylebox_override("pressed", UiTheme.style_box(bg.darkened(0.08), border, 4, 18))
	b.add_theme_stylebox_override("focus", UiTheme.style_box(Color(0, 0, 0, 0), Color(0, 0, 0, 0), 0, 18))
	state_lbl.visible = owned
	if equipped:
		state_lbl.text = "Dipakai"
		state_lbl.add_theme_color_override("font_color", Color(0.45, 0.28, 0.05))
	elif owned:
		state_lbl.text = "Punya"
		state_lbl.add_theme_color_override("font_color", Color(0.30, 0.55, 0.25))
	star.visible = not owned
	price_lbl.visible = not owned
	if not owned:
		price_lbl.text = str(SkinCatalog.price_of(id))
		var price_col := Color(0.30, 0.55, 0.25) if afford else UiTheme.ROSE
		price_lbl.add_theme_color_override("font_color", price_col)


func _on_skin_pressed(id: String) -> void:
	AudioManager.play_click()
	if GameSettings.equipped_skin() == id:
		return
	if GameSettings.owns_skin(id):
		GameSettings.equip_skin(id)
		refresh()
	elif SkinCatalog.price_of(id) <= GameSettings.total_stars:
		_show_buy_confirm(id)
	else:
		_show_hint("Bintang belum cukup. Selesaikan ronde untuk dapat bintang!")


## Buy confirmation popup: kept to the fewest possible words for
## young readers — skin name, stars spent, stars left, Ya / Batal.
func _build_confirm() -> void:
	_confirm_root = Control.new()
	_confirm_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_confirm_root.mouse_filter = Control.MOUSE_FILTER_STOP
	_confirm_root.visible = false
	add_child(_confirm_root)
	var dim := ColorRect.new()
	dim.color = Color(0.10, 0.08, 0.05, 0.5)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_confirm_root.add_child(dim)
	var panel := Panel.new()
	panel.size = Vector2(480, 312)
	panel.add_theme_stylebox_override("panel",
			UiTheme.make_card_style(UiTheme.GOLD, 5))
	_confirm_root.add_child(panel)
	_confirm_panel = panel
	_confirm_title = UiTheme.make_label("", 34, Color(0.72, 0.42, 0.08))
	_confirm_title.position = Vector2(24, 14)
	_confirm_title.size = Vector2(432, 48)
	panel.add_child(_confirm_title)
	_confirm_icon = TextureRect.new()
	_confirm_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_confirm_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_confirm_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_confirm_icon.position = Vector2(192, 66)
	_confirm_icon.size = Vector2(96, 96)
	panel.add_child(_confirm_icon)
	_confirm_info = UiTheme.make_label("", 27, UiTheme.INK)
	_confirm_info.position = Vector2(24, 166)
	_confirm_info.size = Vector2(432, 72)
	panel.add_child(_confirm_info)
	var yes_btn := UiTheme.make_button("Ya", 28,
			Color(0.55, 0.80, 0.45), Color(0.30, 0.55, 0.25))
	yes_btn.position = Vector2(56, 238)
	yes_btn.size = Vector2(170, 56)
	panel.add_child(yes_btn)
	yes_btn.pressed.connect(_confirm_buy)
	var no_btn := UiTheme.make_button("Batal", 28, UiTheme.PAPER,
			Color(0.55, 0.38, 0.18))
	no_btn.position = Vector2(254, 238)
	no_btn.size = Vector2(170, 56)
	panel.add_child(no_btn)
	no_btn.pressed.connect(_cancel_buy)


func _show_buy_confirm(id: String) -> void:
	_pending_skin_id = id
	var price := SkinCatalog.price_of(id)
	_confirm_title.text = "Beli %s?" % SkinCatalog.name_of(id)
	_confirm_icon.texture = load(SkinCatalog.pose_path(id, "idle"))
	_confirm_info.text = "Pakai %d bintang\nSisa %d bintang" % [
			price, GameSettings.total_stars - price]
	var vp := get_viewport_rect().size
	_confirm_panel.position = Vector2(
			(vp.x - _confirm_panel.size.x) * 0.5,
			(vp.y - _confirm_panel.size.y) * 0.5)
	_confirm_root.visible = true


func _confirm_buy() -> void:
	var id := _pending_skin_id
	_pending_skin_id = ""
	_confirm_root.visible = false
	if id == "":
		return
	AudioManager.play_click()
	if GameSettings.buy_skin(id):
		_show_hint("Skin baru: %s!" % SkinCatalog.name_of(id))
		refresh()


func _cancel_buy() -> void:
	_pending_skin_id = ""
	_confirm_root.visible = false
	AudioManager.play_click()


func _input(event: InputEvent) -> void:
	# Drag-to-scroll anywhere on the grid area: the card buttons
	# eat plain presses, so scrolling engages only after a clear
	# drag (taps still activate cards normally).
	if not visible or _scroll == null:
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		var mb := event as InputEventMouseButton
		if mb.pressed:
			if _scroll.get_global_rect().has_point(mb.position):
				_scroll_drag = true
				_scroll_press_y = mb.position.y
				_scroll_press_value = _scroll.scroll_vertical
		else:
			_scroll_drag = false
	elif event is InputEventMouseMotion and _scroll_drag:
		var mm := event as InputEventMouseMotion
		var dy := mm.position.y - _scroll_press_y
		if absf(dy) > 18.0:
			var bar := _scroll.get_v_scroll_bar()
			_scroll.scroll_vertical = int(clampf(
					float(_scroll_press_value) - dy, 0.0, bar.max_value - bar.page))
			get_viewport().set_input_as_handled()


func _show_hint(text: String) -> void:
	_hint_label.text = text
	_hint_label.modulate = Color(1, 1, 1, 1)
	if _hint_tween:
		_hint_tween.kill()
	_hint_tween = create_tween()
	_hint_tween.tween_interval(2.4)
	_hint_tween.tween_property(_hint_label, "modulate:a", 0.0, 0.6)
