extends "res://scripts/main_menu_polish.gd"
## Native Godot implementation of approved launch-menu designs 01–05.
## Presentation only: existing save, settings and world task callbacks remain authoritative.

class HomeProgressTrack extends Control:
	const TRACK_LINE := Color("#40576b")
	const TRACK_ACCENT := Color("#ff824d")
	const TRACK_BG := Color("#152230")

	func _draw() -> void:
	if size.x <= 0.0 or size.y <= 0.0:
		return
	if current_view == "HOME":
		draw_rect(Rect2(Vector2.ZERO, size), HOME_BG)
		var arena := PackedVector2Array([
			Vector2(size.x * 0.43, 0.0),
			Vector2(size.x, 0.0),
			Vector2(size.x, size.y * 0.68),
			Vector2(size.x * 0.57, size.y * 0.68)
		])
		draw_colored_polygon(arena, Color("#101e2b"))
		for i in range(12):
			var x := size.x * 0.47 + float(i) * 78.0
			draw_line(Vector2(x, 0.0), Vector2(x - size.y * 0.40, size.y * 0.68), Color("#182938"), 2.0, true)
		var focus := Vector2(size.x * 0.80, size.y * 0.39)
		draw_arc(focus, size.y * 0.30, 0.0, TAU, 96, Color("#2a465a"), 2.0, true)
		draw_arc(focus, size.y * 0.21, 0.0, TAU, 96, Color("#294052"), 2.0, true)
		draw_line(Vector2(size.x * 0.575, size.y * 0.68), Vector2(size.x, size.y * 0.68), HOME_ACCENT, 3.0, true)
		return
	draw_rect(Rect2(Vector2.ZERO, size), MENU_BG)
	var focus := Vector2(size.x * 0.78, size.y * 0.24)
	var radius := maxf(size.x, size.y) * 0.48
	for i in range(12, 0, -1):
		draw_circle(focus, radius * float(i) / 12.0, Color(0.13, 0.20, 0.32, 0.022))
	draw_line(Vector2.ZERO, Vector2(size.x, 0.0), MENU_EDGE, 2.0)

