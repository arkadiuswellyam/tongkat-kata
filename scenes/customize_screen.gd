class_name CustomizeScreen
extends Node2D
## Dress-up shop: preview the witch wearing the equipped hat, outfit,
## and shoes; browse items per slot; buy locked ones with stars and
## equip owned ones. All UI is built from code like the other screens.

signal back_requested

const SLOT_TITLES := {"hat": "Kepala", "body": "Baju", "shoes": "Sepatu"}

var _actor: CharacterActor
var _stars_label: Label
var _equipped_label: Label
var _hint_label: Label
var _grid: GridContainer
var _tab_buttons: Dictionary = {}
var _slot := "hat"
var _hint_tween: Tween


func _ready() -> void:
	var bg := Sprite2D.new()
	bg.texture = load("res://assets/background_tk.jpg")
	bg.position = Vector2(640, 360)
	bg.scale = Vector2.ONE * (1920.0 / bg.texture.get_width())
	add_child(bg)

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
	_build_tabs()
	_build_grid()
	_build_bottom()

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
	_equipped_label = UiTheme.make_label("", 21, UiTheme.INK)
	_equipped_label.position = Vector2(60, 588)
	_equipped_label.size = Vector2(430, 40)
	add_child(_equipped_label)


func _build_tabs() -> void:
	var xs := [540.0, 765.0, 990.0]
	for slot in CostumeCatalog.SLOT_ORDER:
		var idx := CostumeCatalog.SLOT_ORDER.find(slot)
		var b := UiTheme.make_button(SLOT_TITLES[slot], 27)
		b.position = Vector2(xs[idx], 110)
		b.size = Vector2(210, 58)
		add_child(b)
		_tab_buttons[slot] = b
		var s: String = str(slot)
		b.pressed.connect(func() -> void:
			_slot = s
			refresh())


func _build_grid() -> void:
	var scroll := ScrollContainer.new()
	scroll.position = Vector2(540, 182)
	scroll.size = Vector2(686, 458)
	add_child(scroll)
	_grid = GridContainer.new()
	_grid.columns = 4
	_grid.add_theme_constant_override("h_separation", 12)
	_grid.add_theme_constant_override("v_separation", 12)
	_grid.size_flags_horizontal = Control.SIZE_FILL
	_grid.custom_minimum_size.x = 668.0
	scroll.add_child(_grid)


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
		_equipped_label.text = "%s | %s | %s" % [
			CostumeCatalog.name_of(GameSettings.equipped_costume("hat")),
			CostumeCatalog.name_of(GameSettings.equipped_costume("body")),
			CostumeCatalog.name_of(GameSettings.equipped_costume("shoes"))]
	for key in _tab_buttons:
		var slot := str(key)
		var b: Button = _tab_buttons[key]
		var selected: bool = slot == _slot
		var bg := UiTheme.GOLD if selected else UiTheme.PAPER
		var border := Color(0.72, 0.48, 0.10) if selected else Color(0.55, 0.38, 0.18)
		b.add_theme_stylebox_override("normal", UiTheme.style_box(bg, border, 3, 20))
		b.add_theme_stylebox_override("hover", UiTheme.style_box(bg.lightened(0.07), border, 3, 20))
		b.add_theme_stylebox_override("pressed", UiTheme.style_box(bg.darkened(0.10), border, 3, 20))
	if _grid:
		_rebuild_grid()


func _rebuild_grid() -> void:
	for c in _grid.get_children():
		_grid.remove_child(c)
		c.free()
	for id in CostumeCatalog.item_ids_for_slot(_slot):
		_grid.add_child(_make_item_button(id))


func _make_item_button(id: String) -> Button:
	var slot := CostumeCatalog.slot_of(id)
	var equipped := GameSettings.equipped_costume(slot) == id
	var owned := GameSettings.owns_costume(id)
	var price := CostumeCatalog.price_of(id)
	var afford := price <= GameSettings.total_stars
	var b := Button.new()
	b.custom_minimum_size = Vector2(158, 168)
	b.text = ""
	var bg := UiTheme.PAPER
	var border := Color(0.55, 0.38, 0.18)
	if equipped:
		bg = UiTheme.GOLD
		border = Color(0.72, 0.48, 0.10)
	b.add_theme_stylebox_override("normal", UiTheme.style_box(bg, border, 4, 18))
	b.add_theme_stylebox_override("hover", UiTheme.style_box(bg.lightened(0.07), border, 4, 18))
	b.add_theme_stylebox_override("pressed", UiTheme.style_box(bg.darkened(0.08), border, 4, 18))
	b.add_theme_stylebox_override("focus", UiTheme.style_box(Color(0, 0, 0, 0), Color(0, 0, 0, 0), 0, 18))

	var icon := TextureRect.new()
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon.position = Vector2(14, 6)
	icon.size = Vector2(130, 94)
	var tex_path := CostumeCatalog.texture_path(id, "idle")
	if tex_path != "":
		icon.texture = load(tex_path)
	elif id == "body_none":
		icon.texture = load("res://assets/char/idle.png")
	else:
		var dash := UiTheme.make_label("-", 44, Color(0.55, 0.42, 0.25))
		dash.mouse_filter = Control.MOUSE_FILTER_IGNORE
		dash.position = Vector2(49, 26)
		dash.size = Vector2(60, 54)
		b.add_child(dash)
	b.add_child(icon)

	var name_lbl := UiTheme.make_label(CostumeCatalog.name_of(id), 19, UiTheme.INK)
	name_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	name_lbl.position = Vector2(6, 102)
	name_lbl.size = Vector2(146, 26)
	b.add_child(name_lbl)

	if equipped:
		var st := UiTheme.make_label("Dipakai", 19, Color(0.45, 0.28, 0.05))
		st.mouse_filter = Control.MOUSE_FILTER_IGNORE
		st.position = Vector2(6, 132)
		st.size = Vector2(146, 26)
		b.add_child(st)
	elif owned:
		var st := UiTheme.make_label("Punya", 19, Color(0.30, 0.55, 0.25))
		st.mouse_filter = Control.MOUSE_FILTER_IGNORE
		st.position = Vector2(6, 132)
		st.size = Vector2(146, 26)
		b.add_child(st)
	else:
		var star := StarDisplay.new(true, 22.0)
		star.position = Vector2(42, 134)
		star.size = Vector2(22, 22)
		b.add_child(star)
		var price_col := Color(0.30, 0.55, 0.25) if afford else UiTheme.ROSE
		var pl := UiTheme.make_label(str(price), 21, price_col)
		pl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		pl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pl.position = Vector2(70, 130)
		pl.size = Vector2(70, 28)
		b.add_child(pl)
	b.pressed.connect(func() -> void: _on_item_pressed(id))
	return b


func _on_item_pressed(id: String) -> void:
	AudioManager.play_click()
	if GameSettings.equipped_costume(CostumeCatalog.slot_of(id)) == id:
		return
	if GameSettings.owns_costume(id):
		GameSettings.equip_costume(id)
		refresh()
	elif GameSettings.buy_costume(id):
		_show_hint("Kostum baru: %s!" % CostumeCatalog.name_of(id))
		refresh()
	else:
		_show_hint("Bintang belum cukup. Selesaikan ronde untuk dapat bintang!")


func _show_hint(text: String) -> void:
	_hint_label.text = text
	_hint_label.modulate = Color(1, 1, 1, 1)
	if _hint_tween:
		_hint_tween.kill()
	_hint_tween = create_tween()
	_hint_tween.tween_interval(2.4)
	_hint_tween.tween_property(_hint_label, "modulate:a", 0.0, 0.6)
