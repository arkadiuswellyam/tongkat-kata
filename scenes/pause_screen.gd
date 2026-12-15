class_name PauseScreen
extends CanvasLayer
## Pause overlay: resume, restart the round, sound toggles, or quit
## back to the main menu. Shown over the game screen.

signal resume_requested
signal restart_requested
signal menu_requested

var _music_btn: Button
var _sfx_btn: Button


func _ready() -> void:
	layer = 30
	var dim := ColorRect.new()
	dim.color = Color(0.08, 0.06, 0.04, 0.5)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(520, 0)
	var style := UiTheme.make_card_style(UiTheme.GOLD, 5)
	style.content_margin_left = 40
	style.content_margin_right = 40
	style.content_margin_top = 30
	style.content_margin_bottom = 30
	panel.add_theme_stylebox_override("panel", style)
	center.add_child(panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 16)
	panel.add_child(vbox)
	vbox.add_child(UiTheme.make_label("Jeda Dulu", 46, Color(0.72, 0.42, 0.08)))

	var resume_btn := UiTheme.make_button("Lanjutkan Bermain", 29)
	resume_btn.custom_minimum_size = Vector2(0, 62)
	vbox.add_child(resume_btn)
	resume_btn.pressed.connect(func() -> void:
		hide_pause()
		resume_requested.emit())

	var restart_btn := UiTheme.make_button("Ulangi Ronde Ini", 29, UiTheme.PAPER, Color(0.55, 0.38, 0.18))
	restart_btn.custom_minimum_size = Vector2(0, 62)
	vbox.add_child(restart_btn)
	restart_btn.pressed.connect(func() -> void:
		hide_pause()
		restart_requested.emit())

	_music_btn = UiTheme.make_button("Musik: Aktif", 26, UiTheme.PAPER, Color(0.55, 0.38, 0.18))
	_music_btn.custom_minimum_size = Vector2(0, 56)
	vbox.add_child(_music_btn)
	_music_btn.pressed.connect(func() -> void:
		GameSettings.set_music(not GameSettings.music_on)
		_refresh_toggles())

	_sfx_btn = UiTheme.make_button("Suara: Aktif", 26, UiTheme.PAPER, Color(0.55, 0.38, 0.18))
	_sfx_btn.custom_minimum_size = Vector2(0, 56)
	vbox.add_child(_sfx_btn)
	_sfx_btn.pressed.connect(func() -> void:
		GameSettings.set_sfx(not GameSettings.sfx_on)
		_refresh_toggles())

	var menu_btn := UiTheme.make_button("Menu Utama", 29, Color(0.96, 0.72, 0.62), Color(0.72, 0.38, 0.30))
	menu_btn.custom_minimum_size = Vector2(0, 62)
	vbox.add_child(menu_btn)
	menu_btn.pressed.connect(func() -> void:
		hide_pause()
		menu_requested.emit())

	visible = false


func show_pause() -> void:
	_refresh_toggles()
	visible = true


func hide_pause() -> void:
	visible = false


func _refresh_toggles() -> void:
	if _music_btn:
		_music_btn.text = "Musik: Aktif" if GameSettings.music_on else "Musik: Mati"
	if _sfx_btn:
		_sfx_btn.text = "Suara: Aktif" if GameSettings.sfx_on else "Suara: Mati"
