class_name MenuScreen
extends Node2D
## Main menu: title, a small picture-to-word demo, difficulty picker,
## sound toggles, and the big MAIN button. The witch celebrates on the
## right side, bouncing over the garden path.

signal play_requested
signal customize_requested

var _actor: CharacterActor
var _stars_count_label: Label
var _diff_buttons: Array = []
var _music_btn: Button
var _sfx_btn: Button
var _fs_btn: Button
var _help_overlay: Control


func _ready() -> void:
	var bg := Sprite2D.new()
	bg.texture = load("res://assets/background_tk.jpg")
	add_child(bg)
	_fit_background(bg)
	get_tree().root.size_changed.connect(_fit_background.bind(bg))

	var trails := TrailDrawer.new()
	trails.painter = Callable(self, "_paint_demo_trail")
	add_child(trails)

	_actor = CharacterActor.new()
	_actor.position = Vector2(1040, 668)
	_actor.target_height = 330.0
	add_child(_actor)
	_actor.set_pose("celebrate")
	var tw := create_tween().set_loops()
	tw.tween_property(_actor, "position:y", 628.0, 0.75).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(_actor, "position:y", 668.0, 0.85).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)

	var title := UiTheme.make_label("Tongkat Kata", 88, Color(1.0, 0.94, 0.62), 16, Color(0.45, 0.26, 0.08))
	title.position = Vector2(40, 16)
	title.size = Vector2(800, 116)
	add_child(title)

	var pill := Panel.new()
	pill.position = Vector2(170, 136)
	pill.size = Vector2(540, 50)
	pill.add_theme_stylebox_override("panel",
		UiTheme.style_box(Color(1, 0.97, 0.88, 0.95), Color(0.55, 0.38, 0.18), 3, 25))
	add_child(pill)
	var sub := UiTheme.make_label("Belajar membaca dengan tongkat ajaib!", 26, UiTheme.INK)
	sub.position = Vector2(10, 0)
	sub.size = Vector2(520, 50)
	sub.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	pill.add_child(sub)

	_build_demo()
	_build_stars_panel()

	var play_btn := UiTheme.make_button("MAIN SEKARANG", 38)
	play_btn.position = Vector2(84, 438)
	play_btn.size = Vector2(436, 78)
	add_child(play_btn)
	play_btn.pressed.connect(func() -> void: play_requested.emit())

	var dress_btn := UiTheme.make_button("Ganti Baju", 30)
	dress_btn.position = Vector2(548, 438)
	dress_btn.size = Vector2(250, 78)
	add_child(dress_btn)
	dress_btn.pressed.connect(func() -> void: customize_requested.emit())

	var diff_label := UiTheme.make_label("Mulai dari (naik tiap 4 ronde):", 25, Color(1, 1, 1), 8, Color(0.30, 0.20, 0.08))
	diff_label.position = Vector2(84, 532)
	diff_label.size = Vector2(436, 36)
	diff_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	add_child(diff_label)

	var diff_names := ["Level 1", "Level 2", "Level 3"]
	var diff_xs := [84.0, 296.0, 508.0]
	var diff_ws := [200.0, 200.0, 228.0]
	for i in 3:
		var b := UiTheme.make_button(diff_names[i], 24, UiTheme.PAPER, Color(0.55, 0.38, 0.18))
		b.position = Vector2(diff_xs[i], 572)
		b.size = Vector2(diff_ws[i], 56)
		add_child(b)
		_diff_buttons.append(b)
		var idx := i
		b.pressed.connect(func() -> void:
			GameSettings.set_difficulty(idx)
			refresh())

	_music_btn = UiTheme.make_button("Musik: Aktif", 24, UiTheme.PAPER, Color(0.55, 0.38, 0.18))
	_music_btn.position = Vector2(84, 640)
	_music_btn.size = Vector2(200, 54)
	add_child(_music_btn)
	_music_btn.pressed.connect(func() -> void:
		GameSettings.set_music(not GameSettings.music_on)
		refresh())

	_sfx_btn = UiTheme.make_button("Suara: Aktif", 24, UiTheme.PAPER, Color(0.55, 0.38, 0.18))
	_sfx_btn.position = Vector2(296, 640)
	_sfx_btn.size = Vector2(200, 54)
	add_child(_sfx_btn)
	_sfx_btn.pressed.connect(func() -> void:
		GameSettings.set_sfx(not GameSettings.sfx_on)
		refresh())

	var help_btn := UiTheme.make_button("Cara Bermain", 24, UiTheme.PAPER, Color(0.55, 0.38, 0.18))
	help_btn.position = Vector2(508, 640)
	help_btn.size = Vector2(228, 54)
	add_child(help_btn)
	help_btn.pressed.connect(func() -> void: _help_overlay.visible = true)

	# Web only: toggle browser fullscreen (itch.io embed or direct open).
	_fs_btn = UiTheme.make_button("Layar Penuh", 24, UiTheme.PAPER, Color(0.55, 0.38, 0.18))
	_fs_btn.position = Vector2(1054, 16)
	_fs_btn.size = Vector2(210, 54)
	_fs_btn.visible = OS.has_feature("web")
	add_child(_fs_btn)
	_fs_btn.pressed.connect(_toggle_fullscreen)

	_build_help_overlay()
	refresh()


func _fit_background(bg: Sprite2D) -> void:
	# Stretch mode is "expand": the canvas fills the whole screen at
	# any aspect ratio, so cover the current viewport exactly and
	# refit whenever the window changes size.
	var vp := get_viewport_rect().size
	var tex_size := bg.texture.get_size()
	var s := maxf(vp.x / tex_size.x, vp.y / tex_size.y)
	bg.scale = Vector2.ONE * s
	bg.position = vp * 0.5


func _build_demo() -> void:
	var pic_panel := Panel.new()
	pic_panel.position = Vector2(84, 210)
	pic_panel.size = Vector2(168, 132)
	pic_panel.add_theme_stylebox_override("panel", UiTheme.make_card_style(Color(0.35, 0.62, 0.30), 5))
	add_child(pic_panel)
	var icon := TextureRect.new()
	icon.texture = load("res://assets/words/apel.png")
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.position = Vector2(24, 11)
	icon.size = Vector2(120, 110)
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pic_panel.add_child(icon)

	var word_panel := Panel.new()
	word_panel.position = Vector2(336, 222)
	word_panel.size = Vector2(190, 108)
	word_panel.add_theme_stylebox_override("panel", UiTheme.make_card_style(Color(0.35, 0.62, 0.30), 5))
	add_child(word_panel)
	var w := UiTheme.make_label("apel", 44, UiTheme.INK)
	w.position = Vector2(8, 18)
	w.size = Vector2(174, 56)
	word_panel.add_child(w)
	var s := UiTheme.make_label("A-PEL", 19, Color(0.55, 0.42, 0.25))
	s.position = Vector2(8, 74)
	s.size = Vector2(174, 26)
	word_panel.add_child(s)
	var badge := StarDisplay.new(true, 44.0)
	badge.size = Vector2(44, 44)
	badge.position = Vector2(500, 200)
	add_child(badge)


func _build_stars_panel() -> void:
	var panel := Panel.new()
	panel.position = Vector2(84, 372)
	panel.size = Vector2(436, 54)
	panel.add_theme_stylebox_override("panel",
		UiTheme.style_box(Color(1, 0.97, 0.88, 0.95), Color(0.55, 0.38, 0.18), 3, 27))
	add_child(panel)
	var lbl := UiTheme.make_label("Bintang terkumpul", 25, UiTheme.INK)
	lbl.position = Vector2(20, 0)
	lbl.size = Vector2(240, 54)
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	panel.add_child(lbl)
	var star := StarDisplay.new(true, 36.0)
	star.position = Vector2(272, 9)
	star.size = Vector2(36, 36)
	panel.add_child(star)
	_stars_count_label = UiTheme.make_label("0", 28, UiTheme.INK)
	_stars_count_label.position = Vector2(316, 0)
	_stars_count_label.size = Vector2(100, 54)
	_stars_count_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_stars_count_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	panel.add_child(_stars_count_label)


func _build_help_overlay() -> void:
	_help_overlay = Control.new()
	_help_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_help_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	var dim := ColorRect.new()
	dim.color = Color(0.10, 0.08, 0.05, 0.45)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_help_overlay.add_child(dim)
	var panel := PanelContainer.new()
	panel.position = Vector2(290, 168)
	panel.size = Vector2(700, 384)
	var style := UiTheme.make_card_style(UiTheme.GOLD, 5)
	style.content_margin_left = 40
	style.content_margin_right = 40
	style.content_margin_top = 30
	style.content_margin_bottom = 30
	panel.add_theme_stylebox_override("panel", style)
	_help_overlay.add_child(panel)
	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 18)
	panel.add_child(vbox)
	vbox.add_child(UiTheme.make_label("Cara Bermain", 44, Color(0.72, 0.42, 0.08)))
	var body := UiTheme.make_label(
		"1. Lihat gambar di sebelah kiri.\n" +
		"2. Tarik garis ajaib dari gambar ke kata yang tepat di kanan.\n" +
		"3. Atau ketuk gambar dulu, lalu ketuk kata yang cocok.\n\n" +
		"Kata yang sudah muncul tidak berulang lagi di ronde berikutnya.\n" +
		"Level naik setiap 4 ronde — kata makin panjang dan menantang!\n\n" +
		"Hubungkan 5 gambar dalam satu ronde. Semakin sedikit salah,\nsemakin banyak bintang yang kamu dapat!", 26, UiTheme.INK)
	body.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	body.autowrap_mode = TextServer.AUTOWRAP_OFF
	vbox.add_child(body)
	var ok_btn := UiTheme.make_button("Mengerti!", 28)
	ok_btn.custom_minimum_size = Vector2(220, 60)
	vbox.add_child(ok_btn)
	ok_btn.pressed.connect(func() -> void: _help_overlay.visible = false)
	_help_overlay.visible = false
	add_child(_help_overlay)


func _toggle_fullscreen() -> void:
	AudioManager.play_click()
	if DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	else:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)


func refresh() -> void:
	if _stars_count_label:
		_stars_count_label.text = str(GameSettings.total_stars)
	if _music_btn:
		_music_btn.text = "Musik: Aktif" if GameSettings.music_on else "Musik: Mati"
	if _sfx_btn:
		_sfx_btn.text = "Suara: Aktif" if GameSettings.sfx_on else "Suara: Mati"
	for i in _diff_buttons.size():
		var b: Button = _diff_buttons[i]
		var selected := i == GameSettings.difficulty
		var bg := UiTheme.GOLD if selected else UiTheme.PAPER
		var border := Color(0.72, 0.48, 0.10) if selected else Color(0.55, 0.38, 0.18)
		b.add_theme_stylebox_override("normal", UiTheme.style_box(bg, border, 3, 20))
		b.add_theme_stylebox_override("hover", UiTheme.style_box(bg.lightened(0.07), border, 3, 20))
		b.add_theme_stylebox_override("pressed", UiTheme.style_box(bg.darkened(0.10), border, 3, 20))


func _paint_demo_trail(d: CanvasItem) -> void:
	# Dotted rainbow demo trail between the sample cards.
	var from := Vector2(256, 276)
	var to := Vector2(332, 276)
	var cols := [Color(0.96, 0.45, 0.55), Color(0.99, 0.72, 0.25), Color(0.45, 0.85, 0.55), Color(0.40, 0.65, 0.95)]
	for i in 9:
		var p := from.lerp(to, float(i + 1) / 10.0)
		p.y += sin(float(i + 1) / 10.0 * PI) * -14.0
		d.draw_circle(p, 5.0, cols[i % cols.size()])
