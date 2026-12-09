extends "res://scripts/main_menu.gd"
## Launch screen only; the established career, settings and recovery pages stay intact.

const BRAND_NAME := "From faceit to legend"
const BRAND_RED := Color("#ff3038")
const BRAND_WHITE := Color("#f5f2f1")
var brand_top: Control
var brand_sidebar: Control
var brand_footer: Control

func _build_shell() -> void:
	super._build_shell()
	var frame := menu_shell.get_child(0).get_child(0)
	brand_top = frame.get_child(0) as Control
	brand_sidebar = frame.get_child(1).get_child(0) as Control
	brand_footer = frame.get_child(2) as Control
	get_window().title = BRAND_NAME

func _show_view(view: String) -> void:
	super._show_view(view)
	var home := current_view == "HOME"
	for control in [brand_top, brand_sidebar, brand_footer]:
		if is_instance_valid(control):
			control.visible = not home
	queue_redraw()

func _brand_font() -> FontVariation:
	var font := FontVariation.new()
	font.base_font = ThemeDB.fallback_font
	font.variation_embolden = 1.15
	font.variation_transform = Transform2D(Vector2(1, 0.18), Vector2(0, 1), Vector2.ZERO)
	return font

func _brand_title(value: String, pixels: int, tint: Color) -> Label:
	var title := Label.new()
	title.text = value
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	title.add_theme_font_override("font", _brand_font())
	title.add_theme_font_size_override("font_size", pixels)
	title.add_theme_color_override("font_color", tint)
	return title

func _brand_style(fill: Color, edge: Color, primary: bool) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = edge
	style.set_border_width_all(2)
	style.border_width_left = 4
	style.border_width_right = 5
	style.skew = Vector2(0.19, 0)
	style.content_margin_left = 33
	style.content_margin_right = 25
	style.content_margin_top = 8
	style.content_margin_bottom = 8
	if primary:
		style.shadow_color = Color(0.9, 0.05, 0.02, 0.33)
		style.shadow_size = 12
	return style

func _brand_action(value: String, action: Callable, primary: bool = false) -> Button:
	var button := Button.new()
	button.text = value
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.custom_minimum_size = Vector2(0, 88 if primary else 72)
	button.add_theme_font_override("font", _brand_font())
	button.add_theme_font_size_override("font_size", 34 if primary else 27)
	for state in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		button.add_theme_color_override(state, BRAND_WHITE)
	button.add_theme_color_override("font_disabled_color", Color("#847475"))
	button.add_theme_stylebox_override("normal", _brand_style(Color("#cc1018") if primary else Color("#1b1114"), Color("#ff6655") if primary else Color("#8b2932"), primary))
	button.add_theme_stylebox_override("hover", _brand_style(Color("#f02126") if primary else Color("#39171b"), Color("#ff9b72"), primary))
	button.add_theme_stylebox_override("pressed", _brand_style(Color("#890912"), BRAND_RED, false))
	button.add_theme_stylebox_override("disabled", _brand_style(Color("#20191a"), Color("#544044"), false))
	var focus := _brand_style(Color.TRANSPARENT, Color("#ffd5ba"), false)
	button.add_theme_stylebox_override("focus", focus)
	button.pressed.connect(action)
	return button

func _build_home() -> void:
	var margin := MarginContainer.new()
	margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	margin.size_flags_vertical = Control.SIZE_EXPAND_FILL
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 46 if side == "left" else 24)
	content.add_child(margin)
	var split := HBoxContainer.new()
	margin.add_child(split)
	var left := VBoxContainer.new()
	left.custom_minimum_size.x = 620
	left.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	left.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left.add_theme_constant_override("separation", 10)
	split.add_child(left)
	var top_gap := Control.new()
	top_gap.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left.add_child(top_gap)
	left.add_child(_brand_title("FROM FACEIT", 76, BRAND_WHITE))
	left.add_child(_brand_title("TO LEGEND", 100, BRAND_RED))
	var subtitle := _label("ПУТЬ КИБЕРСПОРТСМЕНА" if ui_language == "ru" else "THE ROAD TO PRO", 17, Color("#c5aeb0"))
	left.add_child(subtitle)
	var gap := Control.new()
	gap.custom_minimum_size.y = 25
	left.add_child(gap)
	var play := _brand_action("▶   ИГРАТЬ" if ui_language == "ru" else "▶   PLAY", _show_view.bind("SLOTS"), true)
	play.name = "PrimaryCareerAction"
	play.disabled = menu_boot_pending
	left.add_child(play)
	var settings := _brand_action("⚙   НАСТРОЙКИ" if ui_language == "ru" else "⚙   SETTINGS", _show_view.bind("SETTINGS"))
	settings.name = "BrandHomeSettings"
	settings.disabled = menu_boot_pending
	left.add_child(settings)
	var exit := _brand_action("⏻   ВЫХОД" if ui_language == "ru" else "⏻   EXIT", _quit_prompt)
	exit.name = "BrandHomeExit"
	left.add_child(exit)
	var info := _label("Локальные карьеры • Прогресс сохраняется на ПК" if ui_language == "ru" else "Local careers • Progress saved on this PC", 13, Color("#b5a2a3"), true)
	left.add_child(info)
	var bottom_gap := Control.new()
	bottom_gap.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left.add_child(bottom_gap)
	var bottom := HBoxContainer.new()
	left.add_child(bottom)
	var about := Button.new()
	about.text = "Об игре" if ui_language == "ru" else "About"
	about.flat = true
	about.disabled = menu_boot_pending
	about.pressed.connect(_show_view.bind("ABOUT"))
	bottom.add_child(about)
	var build := _label(BuildInfo.diagnostic(), 12, Color("#978486"), true)
	build.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bottom.add_child(build)
	var blank := Control.new()
	blank.mouse_filter = Control.MOUSE_FILTER_IGNORE
	blank.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	split.add_child(blank)

func _draw() -> void:
	if current_view != "HOME":
		super._draw()
		return
	if size.x <= 0 or size.y <= 0:
		return
	draw_set_transform(Vector2.ZERO, 0.0, size / Vector2(1600, 900))
	draw_rect(Rect2(0, 0, 1600, 900), Color("#100b0d"))
	# Static arena lighting and a bold diagonal divider, drawn only on resize/view changes.
	for i in range(25, 0, -1):
		var radius := float(i) * 35.0
		draw_circle(Vector2(1450, 270), radius, Color(0.51, 0.015, 0.035, 0.024))
	for j in range(9):
		var y := 55.0 + j * 62.0
		draw_line(Vector2(980, y + 85), Vector2(1600, y - 100), Color(0.49, 0.07, 0.08, 0.22), 2.0)
	for j in range(11):
		var x := 990.0 + j * 61.0
		var y := 135.0 - j * 10.0
		draw_line(Vector2(x, y), Vector2(x - 45, y + 290), Color(0.55, 0.03, 0.04, 0.18), 1.5)
		for k in range(5, 0, -1):
			draw_circle(Vector2(x, y + 3), float(k) * 7.0, Color(1.0, 0.12, 0.05, 0.025))
		draw_rect(Rect2(x - 14, y, 28, 7), Color("#ff6351"))
		draw_rect(Rect2(x - 10, y + 1, 20, 3), Color("#ffd5ad"))
	for j in range(11):
		var y := 620.0 + j * 22.0
		draw_line(Vector2(795, y + 46), Vector2(1600, y - 90), Color(0.78, 0.025, 0.04, 0.12), 3.0)
	draw_colored_polygon(PackedVector2Array([Vector2(1035, 0), Vector2(1200, 0), Vector2(684, 900), Vector2(545, 900)]), Color("#270d11"))
	draw_colored_polygon(PackedVector2Array([Vector2(1074, 0), Vector2(1158, 0), Vector2(640, 900), Vector2(563, 900)]), Color("#bd111d"))
	draw_line(Vector2(1158, 0), Vector2(640, 900), Color("#ff5040"), 3.0, true)
	# Subtle broadcast LEDs and diagonal metal texture. A fixed seed prevents flicker.
	var rng := RandomNumberGenerator.new()
	rng.seed = 93231
	for j in range(1100):
		var point := Vector2(rng.randf_range(715, 1600), rng.randf_range(50, 900))
		if point.x > 1190.0 - point.y * 0.56:
			draw_circle(point, rng.randf_range(0.4, 1.4), Color(1.0, 0.19, 0.09, rng.randf_range(0.02, 0.12)))
	# An original angular F/L insignia replaces the old NR monogram.
	draw_polygon(PackedVector2Array([Vector2(1025, 365), Vector2(1175, 238), Vector2(1520, 238), Vector2(1450, 340), Vector2(1230, 340), Vector2(1175, 420), Vector2(1390, 420), Vector2(1320, 519), Vector2(1107, 519), Vector2(940, 758), Vector2(805, 758)]), PackedColorArray([Color("#de1021"), Color("#fc3331"), Color("#ff322f"), Color("#c70e19"), Color("#c70e19"), Color("#f3292e"), Color("#ec1520"), Color("#b70c1c"), Color("#d11a26"), Color("#940915"), Color("#d10f20")]))
	draw_polygon(PackedVector2Array([Vector2(1480, 380), Vector2(1600, 380), Vector2(1358, 710), Vector2(1600, 710), Vector2(1525, 810), Vector2(1185, 810)]), PackedColorArray([Color("#ee1926"), Color("#ff3038"), Color("#ac101a"), Color("#e6202a"), Color("#a30c18"), Color("#8b0813")]))
	draw_colored_polygon(PackedVector2Array([Vector2(1240, 190), Vector2(1248, 88), Vector2(1310, 139), Vector2(1412, 55), Vector2(1390, 160)]), Color("#ff3038"))
	for i in range(4):
		var x := 54.0 + i * 18.0
		draw_line(Vector2(x, 20), Vector2(x + 11, 10), BRAND_RED, 5.0, true)
	draw_line(Vector2(18, 30), Vector2(18, 870), Color("#682329"), 2.0)
	draw_line(Vector2(18, 870), Vector2(40, 890), BRAND_RED, 2.0)
	draw_line(Vector2(40, 890), Vector2(480, 890), Color("#682329"), 2.0)
	draw_line(Vector2(1582, 30), Vector2(1582, 870), Color("#682329"), 2.0)
	draw_line(Vector2(1582, 870), Vector2(1562, 890), BRAND_RED, 2.0)
	draw_set_transform(Vector2.ZERO)
