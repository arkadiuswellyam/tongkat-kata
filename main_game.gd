extends Node2D
## Tongkat Kata: a reading game for kids. Five pictures appear on the
## left and five words on the right; the witch draws a magic trail from
## each picture to the word that matches it.
##
## This root is the composition root: it builds the game and menu
## screens plus the pause overlay, wires their signals, and routes
## navigation between them. All UI is built from code.
##
## Smoke test: run with `--autotest` (add `--screenshot` to also save
## shot_*.png frames of menu, selection, and round-complete states).

var _game: GameScreen
var _menu: MenuScreen
var _pause: PauseScreen
var _customize: CustomizeScreen
var _rotate_prompt: Control
var _rotate_panel: Panel


func _ready() -> void:
	_game = GameScreen.new()
	add_child(_game)

	_menu = MenuScreen.new()
	add_child(_menu)

	_pause = PauseScreen.new()
	add_child(_pause)

	_customize = CustomizeScreen.new()
	add_child(_customize)
	_customize.visible = false

	_game.visible = false
	_game.exit_to_menu.connect(_show_menu)
	_game.pause_requested.connect(func() -> void:
		_game.set_paused(true)
		_pause.show_pause())
	_menu.play_requested.connect(_show_game)
	_pause.resume_requested.connect(func() -> void: _game.set_paused(false))
	_pause.restart_requested.connect(func() -> void:
		_game.set_paused(false)
		_game.restart_round())
	_pause.menu_requested.connect(_show_menu)
	_menu.customize_requested.connect(_show_customize)
	_customize.back_requested.connect(_show_menu)

	_build_rotate_prompt()
	get_tree().root.size_changed.connect(_update_rotate_prompt)
	_update_rotate_prompt()
	_try_lock_landscape()

	if OS.get_cmdline_user_args().has("--autotest"):
		_run_autotest.call_deferred()


func _show_game() -> void:
	_menu.visible = false
	_customize.visible = false
	_game.visible = true
	_game.set_paused(false)
	_game.start_game()


func _show_menu() -> void:
	_game.set_paused(false)
	_pause.hide_pause()
	_game.visible = false
	_customize.visible = false
	_menu.visible = true
	_menu.refresh()


func _show_customize() -> void:
	_menu.visible = false
	_game.visible = false
	_customize.visible = true
	_customize.refresh()


# ------------------------------------------------- Rotate prompt (web/tablet)

func _build_rotate_prompt() -> void:
	# Shown automatically while the screen is portrait: the browser
	# cannot always force a landscape lock (iPad Safari has no
	# Screen Orientation API at all), so the kids are told to rotate.
	var layer := CanvasLayer.new()
	layer.layer = 100
	add_child(layer)
	_rotate_prompt = Control.new()
	_rotate_prompt.set_anchors_preset(Control.PRESET_FULL_RECT)
	_rotate_prompt.visible = false
	layer.add_child(_rotate_prompt)
	var dim := ColorRect.new()
	dim.color = Color(0.10, 0.08, 0.05, 0.55)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_rotate_prompt.add_child(dim)
	_rotate_panel = Panel.new()
	_rotate_panel.set_anchors_preset(Control.PRESET_CENTER)
	_rotate_panel.add_theme_stylebox_override("panel",
		UiTheme.style_box(Color(1, 0.97, 0.88, 0.98), Color(0.72, 0.42, 0.08), 4, 24))
	_rotate_prompt.add_child(_rotate_panel)
	var title := UiTheme.make_label("Putar tabletnya ya!", 44, Color(0.72, 0.42, 0.08))
	title.anchor_right = 1.0
	title.offset_left = 16
	title.offset_right = -16
	title.offset_top = 26
	title.offset_bottom = 90
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rotate_panel.add_child(title)
	var sub := UiTheme.make_label("Balik layarnya menyamping dulu,\nbaru kita main gambar dan kata!", 26, UiTheme.INK)
	sub.anchor_right = 1.0
	sub.offset_left = 16
	sub.offset_right = -16
	sub.offset_top = 100
	sub.offset_bottom = 200
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rotate_panel.add_child(sub)


func _update_rotate_prompt() -> void:
	if _rotate_prompt == null:
		return
	var vp := get_viewport_rect().size
	_rotate_prompt.visible = vp.y > vp.x
	var w := minf(vp.x - 32.0, 580.0)
	var h := minf(vp.y - 32.0, 220.0)
	_rotate_panel.offset_left = -w * 0.5
	_rotate_panel.offset_right = w * 0.5
	_rotate_panel.offset_top = -h * 0.5
	_rotate_panel.offset_bottom = h * 0.5


func _try_lock_landscape() -> void:
	# Web only: ask the browser to lock the screen landscape. This
	# needs fullscreen (itch's "Click to launch in fullscreen"
	# provides it) and is silently rejected where unsupported; the
	# rotate prompt above is the fallback for those cases.
	if not OS.has_feature("web"):
		return
	if not Engine.has_singleton("JavaScriptBridge"):
		return
	var js = Engine.get_singleton("JavaScriptBridge")
	js.call("eval", "(function(){try{if(screen.orientation&&screen.orientation.lock){screen.orientation.lock('landscape').catch(function(){});return true;}}catch(e){}return false;})()")


func _input(event: InputEvent) -> void:
	if not OS.has_feature("web"):
		return
	var is_press := false
	if event is InputEventMouseButton and (event as InputEventMouseButton).pressed:
		is_press = true
	elif event is InputEventScreenTouch and (event as InputEventScreenTouch).pressed:
		is_press = true
	if is_press:
		_try_lock_landscape()


# ------------------------------------------------------------- Autotest

func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func _screenshot(name: String) -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	if img != null:
		img.save_png("res://%s" % name)
		print("TK_SHOT " + name)


func _run_autotest() -> void:
	var args := OS.get_cmdline_user_args()
	var want_shots := args.has("--screenshot")
	print("TK_AUTOTEST_START")
	if want_shots:
		await _wait(1.2)
		await _screenshot("shot_01_menu.png")
		_menu._help_overlay.visible = true
		await _wait(0.4)
		await _screenshot("shot_01b_help.png")
		_menu._help_overlay.visible = false
		_show_customize()
		await _wait(0.5)
		if want_shots:
			await _screenshot("shot_01c_customize.png")
		if GameSettings.total_stars >= SkinCatalog.price_of("skin_fairy"):
			_customize._on_skin_pressed("skin_fairy")
			await _wait(0.4)
			if want_shots:
				await _screenshot("shot_01d_buyconfirm.png")
			_customize._cancel_buy()
		_show_menu()

	_show_game()
	await _wait(0.8)
	var ids: Array = _game.debug_round_ids()
	print("TK_ROUND_WORDS %s" % [ids])
	if ids.size() != 5:
		print("TK_AUTOTEST_FAIL bad round ids")
		get_tree().quit(1)
		return

	# One deliberate wrong try: picture 0 pointed at another word.
	_game.debug_tap_select(ids[0])
	await _wait(0.3)
	if want_shots:
		await _screenshot("shot_02_selected.png")
	_game.debug_choose_word(ids[1])
	await _wait(0.7)
	print("TK_WRONG_COUNT %d (expect 1)" % _game.debug_wrong_count())
	if _game.debug_wrong_count() != 1:
		print("TK_AUTOTEST_FAIL wrong attempt not counted")
		get_tree().quit(1)
		return

	# Pause overlay round-trip.
	_game.set_paused(true)
	_pause.show_pause()
	await _wait(0.4)
	if want_shots:
		await _screenshot("shot_04_pause.png")
	_pause.hide_pause()
	_game.set_paused(false)
	await _wait(0.2)

	# Now connect every picture correctly. The first pair goes through
	# the real press-move-release drag path with synthetic input events.
	var pic_pos: Vector2 = _game.debug_card_center("pic", ids[0])
	var word_pos: Vector2 = _game.debug_card_center("word", ids[0])
	var press := InputEventMouseButton.new()
	press.button_index = MOUSE_BUTTON_LEFT
	press.pressed = true
	press.position = pic_pos
	_game._input(press)
	await _wait(0.15)
	for step in 6:
		var move := InputEventMouseMotion.new()
		move.position = pic_pos.lerp(word_pos, float(step + 1) / 6.0) + Vector2(0, -30)
		_game._input(move)
		await _wait(0.05)
	if want_shots:
		await _screenshot("shot_02_drag.png")
	var release := InputEventMouseButton.new()
	release.button_index = MOUSE_BUTTON_LEFT
	release.pressed = false
	release.position = word_pos
	_game._input(release)
	await _wait(0.7)
	print("TK_DRAG_MATCHED %d (expect 1)" % _game.debug_matched_count())
	for i in range(1, 5):
		_game.debug_tap_select(ids[i])
		await _wait(0.25)
		_game.debug_choose_word(ids[i])
		await _wait(0.7)
	print("TK_MATCHED %d (expect 5)" % _game.debug_matched_count())
	print("TK_VOICE_FILE %s (expect true)" % str(AudioManager.has_voice(str(ids[0]))))
	AudioManager.speak_word("baju", "baju")
	await _wait(0.15)
	print("TK_VOICE_PLAYING %s (expect true)" % str(AudioManager._voice_player.playing))

	await _wait(2.4)
	if want_shots:
		await _screenshot("shot_03_complete.png")

	var ok := _game.debug_matched_count() == 5 and _game.debug_complete_visible()
	ok = ok and _game._complete_stars.size() == 5

	# Next round: new cards must come with ZERO leftover trails.
	_game.debug_next_round()
	await _wait(0.6)
	print("TK_ROUND2_TRAILS %d (expect 0)" % _game.debug_completed_trail_count())
	ok = ok and _game.debug_completed_trail_count() == 0
	if want_shots:
		await _screenshot("shot_05_round2.png")

	# Keep completing rounds until the level rises (every 4 rounds):
	# the first Level 2 round must be all Level 2 and must not repeat
	# any word seen in the Level 1 rounds before it.
	var seen_before := ids.duplicate()
	var played := 0
	while _game.debug_level() < 2 and played < 8:
		played += 1
		var cur_ids: Array = _game.debug_round_ids()
		seen_before.append_array(cur_ids)
		for id in cur_ids:
			_game.debug_tap_select(id)
			await _wait(0.15)
			_game.debug_choose_word(id)
			await _wait(0.5)
		await _wait(2.4)
		_game.debug_next_round()
		await _wait(0.5)
	var ids3: Array = _game.debug_round_ids()
	var disjoint := true
	for id in ids3:
		if seen_before.has(id) or int(_game.word_for_id(id).get("level", 0)) != 2:
			disjoint = false
	print("TK_LEVEL %d (expect 2) rounds_played=%d all_level2_disjoint=%s trails=%d ids3=%s" % [
		_game.debug_level(), played, str(disjoint), _game.debug_completed_trail_count(), str(ids3)])
	ok = ok and _game.debug_level() == 2 and disjoint and _game.debug_completed_trail_count() == 0
	if want_shots:
		await _screenshot("shot_06_level2.png")
	# Skin shop: buy/equip/persist with stars, actor textures follow.
	var saved_stars := GameSettings.total_stars
	var saved_owned: Array = GameSettings.owned_skins.duplicate()
	var saved_skin := GameSettings.eq_skin
	GameSettings.total_stars = 60
	GameSettings.changed.emit()
	var skin_ok := GameSettings.buy_skin("skin_fairy")
	skin_ok = skin_ok and GameSettings.owns_skin("skin_fairy")
	skin_ok = skin_ok and GameSettings.equipped_skin() == "skin_fairy"
	skin_ok = skin_ok and GameSettings.total_stars == 30
	skin_ok = skin_ok and _menu._actor.debug_skin_id() == "skin_fairy"
	skin_ok = skin_ok and _game._actor.debug_skin_id() == "skin_fairy"
	skin_ok = skin_ok and _game._actor.debug_texture("idle") != null
	GameSettings.equip_skin("default")
	skin_ok = skin_ok and GameSettings.equipped_skin() == "default"
	# UI regression: pressing a card must never empty the picker grid.
	skin_ok = skin_ok and _customize._grid.get_child_count() == SkinCatalog.SKIN_ORDER.size()
	# Buying now asks first: popup appears, Batal keeps stars, Ya buys.
	_customize._on_skin_pressed("skin_pink")
	skin_ok = skin_ok and _customize._confirm_root.visible
	skin_ok = skin_ok and GameSettings.equipped_skin() == "default"
	_customize._cancel_buy()
	skin_ok = skin_ok and not _customize._confirm_root.visible
	skin_ok = skin_ok and GameSettings.equipped_skin() == "default"
	_customize._on_skin_pressed("skin_pink")
	_customize._confirm_buy()
	skin_ok = skin_ok and GameSettings.equipped_skin() == "skin_pink"
	skin_ok = skin_ok and _customize._grid.get_child_count() == SkinCatalog.SKIN_ORDER.size()
	# Dragging on the grid area itself scrolls it (not just the scrollbar).
	_customize.visible = true
	_customize._scroll.scroll_vertical = 0
	var grid_press := InputEventMouseButton.new()
	grid_press.button_index = MOUSE_BUTTON_LEFT
	grid_press.pressed = true
	grid_press.position = Vector2(800, 300)
	_customize._input(grid_press)
	var grid_drag := InputEventMouseMotion.new()
	grid_drag.position = Vector2(800, 120)
	_customize._input(grid_drag)
	skin_ok = skin_ok and _customize._scroll.scroll_vertical > 0
	var grid_release := InputEventMouseButton.new()
	grid_release.button_index = MOUSE_BUTTON_LEFT
	grid_release.pressed = false
	grid_release.position = Vector2(800, 120)
	_customize._input(grid_release)
	_customize.visible = false
	GameSettings.equip_skin("default")
	GameSettings.save()
	GameSettings.load_settings()
	skin_ok = skin_ok and GameSettings.owns_skin("skin_fairy")
	GameSettings.total_stars = 0
	GameSettings.changed.emit()
	skin_ok = skin_ok and not GameSettings.buy_skin("skin_mage")
	skin_ok = skin_ok and not GameSettings.owns_skin("skin_mage") and GameSettings.total_stars == 0
	print("TK_SKIN_%s eq=%s stars=%d" % [
		"PASS" if skin_ok else "FAIL", GameSettings.equipped_skin(), GameSettings.total_stars])
	# Restore the player's real save data.
	GameSettings.total_stars = saved_stars
	GameSettings.owned_skins = saved_owned
	GameSettings.eq_skin = saved_skin
	GameSettings.changed.emit()
	ok = ok and skin_ok
	print("TK_AUTOTEST_%s stars=%d complete_visible=%s" % [
		"PASS" if ok else "FAIL", GameSettings.total_stars, str(_game.debug_complete_visible())])
	get_tree().quit(0 if ok else 1)
