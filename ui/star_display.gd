class_name StarDisplay
extends Control
## A small drawn star used for scores and rewards (avoids relying on
## emoji/star glyphs in the default font).

var filled := true
var star_color := Color(0.99, 0.76, 0.25)
var empty_color := Color(0.82, 0.78, 0.68)


func _init(p_filled := true, p_size := 28.0) -> void:
	filled = p_filled
	custom_minimum_size = Vector2(p_size, p_size)
	mouse_filter = MOUSE_FILTER_IGNORE


func _draw() -> void:
	var c := size * 0.5
	var r := minf(size.x, size.y) * 0.48
	var pts := PackedVector2Array()
	for i in 10:
		var rad := r if i % 2 == 0 else r * 0.5
		var a := -PI / 2.0 + float(i) * PI / 5.0
		pts.append(c + Vector2(cos(a), sin(a)) * rad)
	if filled:
		draw_colored_polygon(pts, star_color)
	else:
		draw_colored_polygon(pts, empty_color)
	var outline := PackedVector2Array(pts)
	outline.append(pts[0])
	draw_polyline(outline, Color(0.62, 0.42, 0.10), 2.0, true)
