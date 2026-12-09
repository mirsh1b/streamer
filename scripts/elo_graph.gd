extends Control
const UI = preload("res://scripts/interface_ui.gd")
var language := "ru"

var values: Array[float] = []

func set_values(history: Array) -> void:
	values.clear()
	for i in range(maxi(0, history.size()-50), history.size()):
		var entry: Variant = history[i]
		if entry is Dictionary and (entry.get("elo") is int or entry.get("elo") is float):
			values.append(float(entry["elo"]))
	queue_redraw()

func _ready() -> void:
	custom_minimum_size = Vector2(0, 135)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(queue_redraw)

func _draw() -> void:
	var font: Font = UI.make_theme().default_font if UI.make_theme().default_font != null else ThemeDB.fallback_font
	var color := Color(0.60, 0.65, 0.71)
	if values.size() < 2:
		draw_string(font, Vector2(16, 40), UI.translate("Complete two tracked matches to see your ELO trend.",language), HORIZONTAL_ALIGNMENT_LEFT, -1, 14, color)
		return
	var low: float = floorf(float(values.min()) / 25.0) * 25.0
	var high: float = ceilf(float(values.max()) / 25.0) * 25.0
	if high <= low:
		high = low + 25.0
	var plot := Rect2(Vector2(62, 16), Vector2(maxf(1.0, size.x-86.0), maxf(1.0, size.y-45.0)))
	for j in range(5):
		var frac := float(j) / 4.0
		var y := plot.position.y + frac * plot.size.y
		draw_line(Vector2(plot.position.x, y), Vector2(plot.end.x, y), Color(0.15, 0.18, 0.22))
		draw_string(font, Vector2(5, y+5), str(roundi(lerpf(high, low, frac))), HORIZONTAL_ALIGNMENT_LEFT, -1, 12, color)
	var points := PackedVector2Array()
	for i in range(values.size()):
		var x := plot.position.x + float(i) / float(values.size()-1) * plot.size.x
		var y := plot.position.y + (high-values[i])/(high-low)*plot.size.y
		points.append(Vector2(x,y))
	draw_polyline(points, Color(0.76, 0.96, 0.28), 2.5, true)
	draw_circle(points[points.size()-1], 4.0, Color(0.76, 0.96, 0.28))
	draw_string(font, Vector2(plot.position.x, size.y-5), UI.translate("EARLIER",language), HORIZONTAL_ALIGNMENT_LEFT, -1, 11, color)
	draw_string(font, Vector2(plot.end.x-38, size.y-5), UI.translate("NOW",language), HORIZONTAL_ALIGNMENT_LEFT, -1, 11, color)
