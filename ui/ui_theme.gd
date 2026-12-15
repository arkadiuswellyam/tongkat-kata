class_name UiTheme
extends RefCounted
## Shared kid-friendly widget factory: chunky rounded buttons, parchment
## cards and outlined display labels. All screens build their UI from code
## using these helpers so styling stays consistent.

const INK := Color(0.24, 0.16, 0.08)
const PAPER := Color(1.0, 0.97, 0.88)
const PAPER_DARK := Color(0.96, 0.89, 0.72)
const GOLD := Color(0.98, 0.72, 0.22)
const LEAF := Color(0.35, 0.65, 0.32)
const SKY := Color(0.35, 0.62, 0.88)
const ROSE := Color(0.92, 0.45, 0.45)


static func style_box(bg: Color, border: Color, border_w := 3, radius := 18,
		shadow := Color(0, 0, 0, 0.22)) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(border_w)
	s.set_corner_radius_all(radius)
	s.shadow_color = shadow
	s.shadow_size = 5
	s.shadow_offset = Vector2(0, 3)
	s.content_margin_left = 16
	s.content_margin_right = 16
	s.content_margin_top = 10
	s.content_margin_bottom = 10
	return s


static func make_button(text: String, font_size := 30,
		bg := Color(0.98, 0.72, 0.22), border := Color(0.72, 0.48, 0.10)) -> Button:
	var b := Button.new()
	b.text = text
	b.add_theme_font_size_override("font_size", font_size)
	b.add_theme_color_override("font_color", Color(0.32, 0.20, 0.05))
	b.add_theme_color_override("font_hover_color", Color(0.32, 0.20, 0.05))
	b.add_theme_color_override("font_pressed_color", Color(0.32, 0.20, 0.05))
	b.add_theme_stylebox_override("normal", style_box(bg, border, 3, 20))
	var hover_bg := bg.lightened(0.08)
	b.add_theme_stylebox_override("hover", style_box(hover_bg, border, 3, 20))
	b.add_theme_stylebox_override("pressed", style_box(bg.darkened(0.10), border, 3, 20))
	b.add_theme_stylebox_override("focus", style_box(Color(0, 0, 0, 0), Color(0, 0, 0, 0), 0, 20))
	b.custom_minimum_size = Vector2(0, 58)
	b.pressed.connect(func() -> void: AudioManager.play_click())
	return b


static func make_card_style(border: Color, border_w := 4) -> StyleBoxFlat:
	return style_box(PAPER, border, border_w, 22)


static func make_label(text: String, font_size := 28, color := INK,
		outline := 0, outline_color := Color(0, 0, 0, 0)) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", color)
	if outline > 0:
		l.add_theme_constant_override("outline_size", outline)
		l.add_theme_color_override("font_outline_color", outline_color)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return l


static func star_points(radius: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in 10:
		var r := radius if i % 2 == 0 else radius * 0.48
		var a := -PI / 2.0 + float(i) * PI / 5.0
		pts.append(Vector2(cos(a), sin(a)) * r)
	return pts
