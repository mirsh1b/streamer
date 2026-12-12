extends RefCounted

const Summary = preload("res://scripts/start_page_summary.gd")
const LevelBadge = preload("res://scripts/faceit_level_badge.gd")
const Visuals = preload("res://scripts/visual_assets.gd")
const Art = preload("res://scripts/browser_site_art.gd")
const UI = preload("res://scripts/interface_ui.gd")
const INK := Color("#edf3fa")
const MUTED := Color("#a8b8ca")
const FAINT := Color("#7f94aa")
const ACCENT := Color("#ff925c")

# Large, quiet brand illustrations behind the card content. Each destination
# has its own visual language; the shared grid is only the navigation frame.
class BrandArtwork extends Control:
	var site_id: String = ""
	var accent: Color = Color.WHITE
	var secondary: Color = Color.WHITE
	var surface: Color = Color("#132133")
	var hover_mix: float = 0.0:
		set(value):
			hover_mix = value
			queue_redraw()
	var _hover_tween: Tween

	func configure(site: String, main_color: Color, second_color: Color, base_color: Color) -> void:
		site_id = site
		accent = main_color
		secondary = second_color
		surface = base_color
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		clip_contents = true
		queue_redraw()

	func set_hovered(value: bool) -> void:
		if is_instance_valid(_hover_tween):
			_hover_tween.kill()
		_hover_tween = create_tween()
		_hover_tween.set_trans(Tween.TRANS_CUBIC)
		_hover_tween.set_ease(Tween.EASE_OUT)
		_hover_tween.tween_property(self, "hover_mix", 1.0 if value else 0.0, 0.22)

	func _tone(color: Color, alpha: float) -> Color:
		return Color(color.r, color.g, color.b, alpha)

	func _draw() -> void:
		var w := size.x
		var h := size.y
		if w < 80.0 or h < 80.0:
			return
		draw_rect(Rect2(0, 0, w, h), _tone(surface, 0.20), true)
		var glow := Vector2(w * 0.80, h * 0.69)
		for i in range(6):
			draw_circle(glow, minf(w, h) * (0.36 - float(i) * 0.045), _tone(accent, 0.012 + hover_mix * 0.012))
		for i in range(7):
			var x := w * 0.60 + float(i) * 21.0
			draw_line(Vector2(x, h * 0.18), Vector2(x - 70.0, h * 1.04), _tone(accent, 0.026 + hover_mix * 0.025), 1.0, true)
		match site_id:
			"messages": _draw_messages(w, h)
			"faceit": _draw_faceit(w, h)
			"scene": _draw_scene(w, h)
			"aim": _draw_aim(w, h)
			"cybershoke": _draw_cyber(w, h)
			"mail": _draw_mail(w, h)
			"cs-updates": _draw_updates(w, h)
			"skins": _draw_skins(w, h)
			"darknet": _draw_darknet(w, h)

	func _draw_messages(w: float, h: float) -> void:
		var bubble := Rect2(w * 0.59, h * 0.53, w * 0.29, h * 0.19)
		draw_rect(bubble, _tone(accent, 0.08 + hover_mix * 0.03), true)
		draw_rect(bubble, _tone(accent, 0.36 + hover_mix * 0.25), false, 2.0, true)
		draw_polyline(PackedVector2Array([Vector2(bubble.position.x + 22, bubble.end.y), Vector2(bubble.position.x + 12, bubble.end.y + 13), Vector2(bubble.position.x + 39, bubble.end.y - 1)]), _tone(accent, 0.42), 2.0, true)
		for i in range(3):
			draw_line(Vector2(bubble.position.x + 18, bubble.position.y + 22 + i * 13), Vector2(bubble.position.x + bubble.size.x * (0.72 if i == 0 else 0.54), bubble.position.y + 22 + i * 13), _tone(secondary, 0.52), 2.0, true)
		var small := Rect2(w * 0.76, h * 0.77, w * 0.18, h * 0.105)
		draw_rect(small, _tone(secondary, 0.10), true)
		draw_rect(small, _tone(secondary, 0.40), false, 2.0, true)
		draw_circle(Vector2(w * 0.70, h * 0.78), 12.0, _tone(accent, 0.50))
		draw_circle(Vector2(w * 0.70, h * 0.78), 5.0, _tone(surface, 0.75))

	func _draw_faceit(w: float, h: float) -> void:
		for i in range(7):
			var x := w * 0.56 + float(i) * 29.0
			draw_line(Vector2(x, h * 0.18), Vector2(x - 100.0, h * 0.96), _tone(accent, 0.075 + hover_mix * 0.055), 5.0 + hover_mix * 2.0, true)
		var c := Vector2(w * 0.79, h * 0.64)
		draw_colored_polygon(PackedVector2Array([c + Vector2(-30, -40), c + Vector2(30, -40), c + Vector2(20, 12), c + Vector2(0, 32), c + Vector2(-20, 12)]), _tone(accent, 0.10 + hover_mix * 0.05))
		draw_polyline(PackedVector2Array([c + Vector2(-29, -39), c + Vector2(-23, -5), c + Vector2(-9, 12), c + Vector2(9, 12), c + Vector2(23, -5), c + Vector2(29, -39)]), _tone(secondary, 0.65), 3.0, true)
		draw_arc(c + Vector2(-28, -22), 17.0, PI * 0.48, PI * 1.55, 24, _tone(accent, 0.55), 3.0, true)
		draw_arc(c + Vector2(28, -22), 17.0, -PI * 0.55, PI * 0.52, 24, _tone(accent, 0.55), 3.0, true)
		draw_line(c + Vector2(-9, 15), c + Vector2(-13, 33), _tone(secondary, 0.62), 3.0, true)
		draw_line(c + Vector2(9, 15), c + Vector2(13, 33), _tone(secondary, 0.62), 3.0, true)
		draw_line(c + Vector2(-22, 36), c + Vector2(22, 36), _tone(secondary, 0.62), 3.0, true)

	func _draw_scene(w: float, h: float) -> void:
		var stage := Vector2(w * 0.76, h * 0.58)
		draw_colored_polygon(PackedVector2Array([Vector2(w * 0.54, h * 0.05), Vector2(w * 0.66, h * 0.05), stage + Vector2(5, 65), stage + Vector2(-45, 65)]), _tone(accent, 0.055))
		draw_colored_polygon(PackedVector2Array([Vector2(w * 0.92, h * 0.02), Vector2(w * 0.99, h * 0.02), stage + Vector2(52, 65), stage + Vector2(15, 65)]), _tone(secondary, 0.07))
		var screen := Rect2(w * 0.65, h * 0.38, w * 0.26, h * 0.19)
		draw_rect(screen, _tone(accent, 0.07), true)
		draw_rect(screen, _tone(accent, 0.48 + hover_mix * 0.20), false, 2.0, true)
		draw_line(Vector2(screen.position.x + 14, screen.position.y + 17), Vector2(screen.end.x - 14, screen.position.y + 17), _tone(secondary, 0.70), 2.0, true)
		draw_circle(Vector2(screen.position.x + 27, screen.position.y + 42), 4.0, _tone(secondary, 0.65))
		draw_line(Vector2(w * 0.55, h * 0.88), Vector2(w * 0.98, h * 0.88), _tone(accent, 0.30), 2.0, true)
		for i in range(12):
			var x := w * 0.57 + float(i) * w * 0.035
			var y := h * 0.90 + float(i % 3) * 5.0
			draw_circle(Vector2(x, y), 5.0 + float(i % 2) * 2.0, _tone(secondary, 0.28))

	func _draw_aim(w: float, h: float) -> void:
		var c := Vector2(w * 0.79, h * 0.67)
		for i in range(4):
			draw_arc(c, 58.0 - float(i) * 13.0, 0.0, TAU, 56, _tone(accent if i % 2 == 0 else secondary, 0.28 + hover_mix * 0.22), 2.0 if i > 0 else 3.0, true)
		draw_line(Vector2(c.x - 78, c.y), Vector2(c.x + 78, c.y), _tone(accent, 0.34), 1.5, true)
		draw_line(Vector2(c.x, c.y - 78), Vector2(c.x, c.y + 78), _tone(accent, 0.34), 1.5, true)
		draw_circle(c, 5.0, _tone(secondary, 0.85))
		for i in range(3):
			var angle := float(i) * TAU / 3.0
			draw_circle(c + Vector2(cos(angle), sin(angle)) * 83.0, 3.0, _tone(accent, 0.70))

	func _draw_cyber(w: float, h: float) -> void:
		var rack := Rect2(w * 0.76, h * 0.43, w * 0.17, h * 0.40)
		draw_rect(rack, _tone(accent, 0.06), true)
		draw_rect(rack, _tone(accent, 0.48 + hover_mix * 0.20), false, 2.0, true)
		for i in range(3):
			var slot := Rect2(rack.position.x + 8, rack.position.y + 9 + i * 31, rack.size.x - 16, 23)
			draw_rect(slot, _tone(secondary, 0.10), true)
			draw_rect(slot, _tone(secondary, 0.30), false, 1.0, true)
			for j in range(3):
				draw_circle(Vector2(slot.position.x + 9 + j * 9, slot.position.y + 11), 2.0, _tone(accent if j == 0 else secondary, 0.82))
		var wave := PackedVector2Array()
		for i in range(17):
			var x := w * 0.52 + float(i) * w * 0.029
			var y := h * 0.77 + sin(float(i) * 0.82) * (11.0 if i % 4 == 0 else 4.0)
			wave.append(Vector2(x, y))
		draw_polyline(wave, _tone(accent, 0.82), 2.4 + hover_mix, true)

	func _draw_mail(w: float, h: float) -> void:
		var envelope := Rect2(w * 0.63, h * 0.55, w * 0.29, h * 0.22)
		draw_rect(envelope, _tone(accent, 0.10), true)
		draw_rect(envelope, _tone(accent, 0.62 + hover_mix * 0.18), false, 2.6, true)
		draw_polyline(PackedVector2Array([envelope.position, Vector2(envelope.position.x + envelope.size.x * 0.5, envelope.position.y + envelope.size.y * 0.55), Vector2(envelope.end.x, envelope.position.y)]), _tone(secondary, 0.76), 2.4, true)
		draw_line(Vector2(envelope.position.x, envelope.end.y), Vector2(envelope.position.x + envelope.size.x * 0.37, envelope.position.y + envelope.size.y * 0.60), _tone(accent, 0.55), 1.7, true)
		draw_line(Vector2(envelope.end.x, envelope.end.y), Vector2(envelope.end.x - envelope.size.x * 0.37, envelope.position.y + envelope.size.y * 0.60), _tone(accent, 0.55), 1.7, true)
		for i in range(3):
			var y := h * 0.50 + i * 17.0
			draw_line(Vector2(w * 0.52, y), Vector2(w * 0.62, y), _tone(secondary, 0.42), 3.0, true)
		draw_circle(Vector2(w * 0.91, h * 0.52), 11.0, _tone(secondary, 0.88))

	func _draw_updates(w: float, h: float) -> void:
		for i in range(5):
			var x := w * 0.60 + float(i) * 31.0
			draw_line(Vector2(x, h * 0.18), Vector2(x - 65.0, h * 0.88), _tone(accent, 0.06 + hover_mix * 0.03), 4.0, true)
		var note := Rect2(w * 0.68, h * 0.48, w * 0.23, h * 0.34)
		draw_rect(note, _tone(accent, 0.09), true)
		draw_rect(note, _tone(accent, 0.52), false, 2.0, true)
		draw_line(Vector2(note.position.x + 13, note.position.y + 19), Vector2(note.end.x - 13, note.position.y + 19), _tone(secondary, 0.82), 3.0, true)
		for i in range(4):
			var y := note.position.y + 39 + i * 17
			draw_circle(Vector2(note.position.x + 15, y), 2.5, _tone(accent, 0.85))
			draw_line(Vector2(note.position.x + 25, y), Vector2(note.end.x - 13 - (i % 2) * 16, y), _tone(secondary, 0.54), 2.0, true)

	func _draw_skins(w: float, h: float) -> void:
		var c := Vector2(w * 0.78, h * 0.64)
		var top := PackedVector2Array([c + Vector2(0, -57), c + Vector2(56, -28), c + Vector2(0, 1), c + Vector2(-56, -28)])
		draw_colored_polygon(top, _tone(accent, 0.13))
		draw_polyline(PackedVector2Array([top[0], top[1], top[2], top[3], top[0]]), _tone(accent, 0.78), 2.6, true)
		draw_polyline(PackedVector2Array([c + Vector2(-56, -28), c + Vector2(-56, 35), c, c + Vector2(0, 1)]), _tone(secondary, 0.72), 2.2, true)
		draw_polyline(PackedVector2Array([c + Vector2(56, -28), c + Vector2(56, 35), c, c + Vector2(0, 1)]), _tone(accent, 0.72), 2.2, true)
		draw_line(c + Vector2(0, 1), c + Vector2(0, 63), _tone(secondary, 0.70), 2.2, true)
		draw_line(c + Vector2(-56, 35), c, _tone(secondary, 0.70), 2.2, true)
		draw_line(c + Vector2(56, 35), c, _tone(accent, 0.70), 2.2, true)
		for i in range(3):
			draw_rect(Rect2(w * 0.55 + i * 22, h * 0.83, 16, 12), _tone(accent, 0.12), true)
			draw_rect(Rect2(w * 0.55 + i * 22, h * 0.83, 16, 12), _tone(secondary, 0.42), false, 1.0, true)

	func _draw_darknet(w: float, h: float) -> void:
		var c := Vector2(w * 0.79, h * 0.66)
		draw_arc(c + Vector2(0, -6), 66.0, PI * 1.08, PI * 1.92, 48, _tone(secondary, 0.20), 8.0, true)
		draw_colored_polygon(PackedVector2Array([c + Vector2(-52, 45), c + Vector2(-48, -12), c + Vector2(-31, -48), c + Vector2(0, -62), c + Vector2(31, -48), c + Vector2(48, -12), c + Vector2(52, 45), c + Vector2(29, 65), c + Vector2(-29, 65)]), _tone(accent, 0.11 + hover_mix * 0.04))
		draw_polyline(PackedVector2Array([c + Vector2(-52, 45), c + Vector2(-48, -12), c + Vector2(-31, -48), c + Vector2(0, -62), c + Vector2(31, -48), c + Vector2(48, -12), c + Vector2(52, 45)]), _tone(accent, 0.46 + hover_mix * 0.18), 2.0, true)
		draw_rect(Rect2(c.x - 32, c.y - 6, 64, 29), _tone(surface, 0.82), true)
		draw_line(Vector2(c.x - 23, c.y + 3), Vector2(c.x - 10, c.y + 3), _tone(secondary, 0.95), 3.0, true)
		draw_line(Vector2(c.x + 10, c.y + 3), Vector2(c.x + 23, c.y + 3), _tone(secondary, 0.95), 3.0, true)
		for i in range(6):
			var y := h * 0.42 + i * 17.0
			draw_line(Vector2(w * 0.55, y), Vector2(w * 0.97, y), _tone(accent, 0.045 + hover_mix * 0.03), 1.0, true)
		draw_rect(Rect2(w * 0.58, h * 0.84, w * 0.34, 3), _tone(secondary, 0.72), true)

const PRIMARY := [
	["messages","LINK","Личный профиль и общение","Identity and social life","Социальная сеть","Social network"],
	["faceit","FACEIT","Матчи 5×5, рейтинг и LIVE","5v5 matches, ranking and live","Матчмейкинг","Matchmaking"],
	["scene","HLTV","Команды, контракты и турниры","Teams, contracts and tournaments","Про-сцена","Pro scene"],
	["aim","AIM HUB","Дуэли, кубки и развитие","Duels, cups and development","Тренировки","Practice"],
	["cybershoke","CYBERSHOKE","DM, серверы и аналитика","DM, servers and analytics","Тренировки","Practice"]
]
const SECONDARY := [
	["mail","MAIL","Письма и уведомления","Mail and notifications","ПОЧТА И СВЯЗЬ","MESSAGING"],
	["cs-updates","CS 2","Обновления игры","Game updates","ПАТЧИ И НОВОСТИ","PATCH NOTES"],
	["skins","SKIN MARKET","Скины и инвентарь","Skins and inventory","ИНВЕНТАРЬ","INVENTORY"],
	["darknet","DARKNET","Закрытая площадка","Private marketplace","ЗАКРЫТЫЙ РЫНОК","PRIVATE MARKET"]
]


static func _label(parent: Control, value: String, extent: int, tint: Color, strong: bool=false, wrap: bool=false) -> Label:
	var item := Label.new()
	item.text = value
	item.add_theme_font_size_override("font_size", extent)
	item.add_theme_color_override("font_color", tint)
	var base_font: Font = UI.make_theme().default_font
	if base_font == null:
		base_font = ThemeDB.fallback_font
	item.add_theme_font_override("font", UI.strong_font(base_font) if strong else base_font)
	item.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if wrap:
		item.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	# Styling does not put a Control into the scene tree. Keep this explicit:
	# every caption must be attached or it will silently disappear at runtime.
	parent.add_child(item)
	return item

static func _surface(fill: Color, edge: Color, radius: int=12, shadow: float=0.16, lift: float=3.0) -> StyleBoxFlat:
	var skin := UI.surface(fill, edge, radius)
	skin.set_border_width_all(1)
	skin.shadow_color = Color(0.0, 0.0, 0.0, shadow)
	skin.shadow_size = int(lift * 2.0)
	skin.shadow_offset = Vector2(0.0, lift)
	return skin


static func _tile_skin(accent: Color, brand_surface: Color, hover: bool=false, down: bool=false) -> StyleBoxFlat:
	var tint := 0.07
	if hover:
		tint = 0.13
	if down:
		tint = 0.18
	var fill := Color("#0d1724").lerp(brand_surface, 0.72).lerp(accent, tint)
	var edge := Color("#34485c").lerp(accent, 0.36 if hover else 0.27)
	if down:
		edge = accent
	var skin := _surface(fill, edge, 14, 0.10 if hover else 0.035, 5.0 if hover else 2.5)
	skin.bg_color = fill
	skin.border_color = edge
	skin.border_width_top = 3
	skin.border_width_left = 2
	skin.border_width_bottom = 2
	skin.shadow_color = Color(accent.r, accent.g, accent.b, 0.14 if hover else 0.035)
	skin.shadow_size = 9 if hover else 3
	return skin

static func _hero_skin() -> StyleBoxFlat:
	var skin := _surface(Color("#17283a"), Color("#3a526b"), 15, 0.25, 6.0)
	skin.set_content_margin_all(0)
	return skin


static func _grid(parent: Control, columns: int, horizontal_gap: int=14, vertical_gap: int=14) -> GridContainer:
	var grid := GridContainer.new()
	grid.columns = maxi(1, columns)
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", horizontal_gap)
	grid.add_theme_constant_override("v_separation", vertical_gap)
	parent.add_child(grid)
	return grid

static func _metric(parent: Control, value: String, caption: String, accent: Color) -> Label:
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(116, 88)
	panel.add_theme_stylebox_override("panel", _surface(Color("#101e2c"), Color("#344b62"), 10, 0.10, 2.0))
	parent.add_child(panel)
	var column := VBoxContainer.new()
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_theme_constant_override("separation", 1)
	panel.add_child(column)
	var number := _label(column, value, 28, accent, true)
	number.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var title := _label(column, caption, 13, MUTED, true)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return number


static func _open_current_letter(ui, fields: Dictionary) -> void:
	if ui.active_page != "OVERVIEW" or ui.browser_shell._busy(): return
	var id := int(fields.letter.get_meta("letter",0))
	if id <= 0 or Summary.snapshot(ui.career).letter != id: return
	ui.browser_shell.open_inbox()
	if ui.active_page == "INBOX": ui._mail_open(id)

static func _hero(ui, parent: Control, height: float, fields: Dictionary) -> void:
	var hero := PanelContainer.new()
	hero.name = "StartPageHero"
	hero.custom_minimum_size = Vector2(0, height)
	hero.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hero.add_theme_stylebox_override("panel", _hero_skin())
	parent.add_child(hero)

	var scene := TextureRect.new()
	scene.texture = Visuals.optional_webp("res://assets/maps/mirage.webp","MIRAGE")
	scene.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	scene.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	scene.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hero.add_child(scene)
	var shade := GradientTexture2D.new()
	shade.gradient = Gradient.new()
	shade.gradient.offsets = PackedFloat32Array([0.0,0.38,0.67,1.0])
	shade.gradient.colors = PackedColorArray([Color("#101e2c"),Color("#101e2cf5"),Color("#101e2c75"),Color("#101e2ceb")])
	var wash := TextureRect.new()
	wash.texture = shade
	wash.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	wash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hero.add_child(wash)

	var frame := HBoxContainer.new()
	frame.add_theme_constant_override("separation", 0)
	hero.add_child(frame)
	var rail := ColorRect.new()
	rail.custom_minimum_size.x = 4
	rail.color = ACCENT
	rail.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.add_child(rail)

	var margin := MarginContainer.new()
	for edge in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + edge, 24 if edge in ["left", "right"] else 18)
	margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	frame.add_child(margin)

	var row: BoxContainer = VBoxContainer.new() if ui.get_viewport_rect().size.x < 970 else HBoxContainer.new()
	row.add_theme_constant_override("separation", 18)
	margin.add_child(row)

	var copy := VBoxContainer.new()
	copy.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	copy.alignment = BoxContainer.ALIGNMENT_CENTER
	copy.add_theme_constant_override("separation", 7)
	row.add_child(copy)

	var day_line:=HBoxContainer.new()
	day_line.add_theme_constant_override("separation",8)
	copy.add_child(day_line)
	if ui.get_viewport_rect().size.x>=1150.0: preload("res://scripts/ui_workspace_art.gd").place(day_line,"OVERVIEW",Vector2(50,30))
	fields.day = _label(day_line, "", 15, ACCENT, true)
	fields.heading = _label(copy, "", 32, INK, true, true)
	fields.detail = _label(copy, "", 19, MUTED, false, true)
	var controls := HFlowContainer.new()
	controls.add_theme_constant_override("h_separation",10)
	copy.add_child(controls)
	var letter: Button = ui._button("Открыть письмо",_open_current_letter.bind(ui,fields),true)
	letter.name = "StartOpenLetter"
	letter.custom_minimum_size = Vector2(188,38)
	controls.add_child(letter)
	fields.letter = letter
	var calendar: Button = ui._button("Открыть календарь",Callable(ui,"_open_career_page").bind("CALENDAR"),false)
	calendar.name = "StartCalendar"
	calendar.custom_minimum_size = Vector2(218,38)
	controls.add_child(calendar)
	fields.calendar = calendar

	var metrics := HBoxContainer.new()
	metrics.alignment = BoxContainer.ALIGNMENT_END
	metrics.add_theme_constant_override("separation", 8)
	metrics.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(metrics)
	fields.energy = _metric(metrics, "", "ЭНЕРГИЯ", Color("#b5e18a"))
	fields.form = _metric(metrics, "", "ФОРМА", Color("#9fc5ff"))
	fields.fatigue = _metric(metrics, "", "УСТАЛОСТЬ", Color("#ff925c"))


static func _refresh(ui, root: Control, fields: Dictionary) -> void:
	if root.is_queued_for_deletion() or not root.is_inside_tree(): return
	var data := Summary.snapshot(ui.career)
	fields.badge.visible = data.elo >= 0
	if fields.badge.visible: LevelBadge.refresh_rating(fields.badge,data.elo)
	for key in ["day","heading","detail","energy","form","fatigue"]:
		var label: Label = fields[key]
		if label.text != data[key]: label.text = data[key]
	fields.letter.visible = data.letter > 0
	fields.letter.set_meta("letter",data.letter)
	fields.letter.disabled = ui.browser_shell._busy()
	fields.calendar.disabled = fields.letter.disabled
	for site in fields.tiles:
		var label: Label = fields.tiles[site]
		var line: String = data.tiles.get(site,label.get_meta("default_text"))
		if label.text != line: label.text = line


static func _section_heading(parent: Control, number: String, title: String, detail: String) -> void:
	var row := HBoxContainer.new()
	row.custom_minimum_size.y = 30
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_theme_constant_override("separation", 10)
	parent.add_child(row)
	_label(row, number, 14, ACCENT, true)
	_label(row, title, 19, INK, true)
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(spacer)
	_label(row, detail, 13, FAINT, true)

static func _brand_chip_skin(accent: Color) -> StyleBoxFlat:
	var skin := _surface(Color(accent.r, accent.g, accent.b, 0.11), Color(accent.r, accent.g, accent.b, 0.48), 6, 0.0, 0.0)
	skin.bg_color = Color(accent.r, accent.g, accent.b, 0.11)
	skin.border_color = Color(accent.r, accent.g, accent.b, 0.42)
	skin.content_margin_left = 9
	skin.content_margin_right = 9
	skin.content_margin_top = 3
	skin.content_margin_bottom = 3
	return skin


static func _eyebrow(parent: Control, value: String, accent: Color) -> void:
	var chip := PanelContainer.new()
	chip.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	chip.add_theme_stylebox_override("panel", _brand_chip_skin(accent))
	parent.add_child(chip)
	_label(chip, value, 12, accent.lightened(0.20), true)


static func _brand_rail(parent: Control, accent: Color, secondary: Color) -> void:
	var rail := HBoxContainer.new()
	rail.custom_minimum_size.y = 3
	rail.add_theme_constant_override("separation", 0)
	parent.add_child(rail)
	var main := ColorRect.new()
	main.color = accent
	main.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	main.size_flags_stretch_ratio = 2.8
	rail.add_child(main)
	var side := ColorRect.new()
	side.color = secondary
	side.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	side.size_flags_stretch_ratio = 1.0
	rail.add_child(side)


# Site tiles are a single native Button. Every descendant is decorative;
# containers, spacers and color rails must never intercept its pointer input.
static func _ignore_tile_decoration(node: Node) -> void:
	if node is Control:
		node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for child in node.get_children():
		_ignore_tile_decoration(child)


static func _tile(ui, parent: Control, entry: Array, primary: bool, card_size: Vector2, fields: Dictionary) -> void:
	var site := str(entry[0])
	var ru: bool = ui.ui_language == "ru"
	var accent := Art.accent(site)
	var secondary := Art.secondary(site)
	var brand_surface := Art.surface_color(site)
	var tile := Button.new()
	tile.name = "StartSite_" + site
	tile.text = ""
	tile.custom_minimum_size = card_size
	tile.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tile.size_flags_vertical = Control.SIZE_EXPAND_FILL
	tile.tooltip_text = str(entry[1]) + " · " + str(entry[2] if ru else entry[3])
	tile.mouse_filter = Control.MOUSE_FILTER_STOP
	tile.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	tile.pressed.connect(Callable(ui.browser_shell, "open_site").bind(site))
	tile.add_theme_stylebox_override("normal", _tile_skin(accent, brand_surface))
	tile.add_theme_stylebox_override("hover", _tile_skin(accent, brand_surface, true))
	tile.add_theme_stylebox_override("pressed", _tile_skin(accent, brand_surface, true, true))
	tile.add_theme_stylebox_override("hover_pressed", _tile_skin(accent, brand_surface, true, true))
	var focus := UI.surface(Color.TRANSPARENT, accent, 12)
	focus.draw_center = false
	focus.set_border_width_all(2)
	tile.add_theme_stylebox_override("focus", focus)
	parent.add_child(tile)

	var artwork := BrandArtwork.new()
	artwork.name = "BrandArtwork"
	artwork.configure(site, accent, secondary, brand_surface)
	artwork.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	tile.add_child(artwork)
	tile.mouse_entered.connect(artwork.set_hovered.bind(true))
	tile.mouse_exited.connect(artwork.set_hovered.bind(false))
	tile.focus_entered.connect(artwork.set_hovered.bind(true))
	tile.focus_exited.connect(artwork.set_hovered.bind(false))

	var margin := MarginContainer.new()
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for edge in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + edge, 18 if primary else 15)
	tile.add_child(margin)

	var content := VBoxContainer.new()
	content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	content.add_theme_constant_override("separation", 9 if primary else 7)
	margin.add_child(content)

	var head := HBoxContainer.new()
	head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	head.add_theme_constant_override("separation", 12)
	content.add_child(head)

	var mark := TextureRect.new()
	# Keep this stable node name for existing browser UI consumers.
	mark.name = "TextureRect"
	mark.texture = Art.icon(site, 72 if primary else 56)
	mark.custom_minimum_size = Vector2(68, 68) if primary else Vector2(54, 54)
	mark.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	mark.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	head.add_child(mark)

	var wordmark := _label(head, str(entry[1]), 25 if primary else 21, accent.lightened(0.22), true)
	wordmark.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	wordmark.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	wordmark.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	wordmark.tooltip_text = str(entry[1])
	var arrow := _label(head, "↗", 24 if primary else 21, secondary, true)
	arrow.vertical_alignment = VERTICAL_ALIGNMENT_CENTER

	var tag_ru := str(entry[4] if entry.size() > 4 and ru else (entry[5] if entry.size() > 5 else ""))
	if not tag_ru.is_empty():
		_eyebrow(content, tag_ru.to_upper(), accent)
	var summary_row: Control = content
	if site == "faceit":
		var rating := HBoxContainer.new()
		rating.mouse_filter = Control.MOUSE_FILTER_IGNORE
		rating.add_theme_constant_override("separation",10)
		content.add_child(rating)
		var badge := LevelBadge.make(int(ui.career.get("elo",650)),true,48)
		badge.name = "StartFaceitLevel"
		badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
		rating.add_child(badge)
		fields.badge = badge
		summary_row = rating
	var description := _label(summary_row, str(entry[2] if ru else entry[3]), 19 if primary else 17, MUTED.lerp(accent, 0.12), false, true)
	if site == "faceit":
		description.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		description.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		description.add_theme_font_size_override("font_size",22)
	fields.tiles[site] = description
	description.set_meta("default_text",description.text)
	description.custom_minimum_size.y = 44 if primary else 36

	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	content.add_child(spacer)

	_brand_rail(content, accent, secondary)

	var footer := HBoxContainer.new()
	footer.add_theme_constant_override("separation", 6)
	content.add_child(footer)
	var action := _label(footer,
		("ОТКРЫТЬ ПЛОЩАДКУ" if ru else "OPEN PLATFORM") if primary else ("ОТКРЫТЬ СЕРВИС" if ru else "OPEN SERVICE"),
		13 if primary else 12, accent.lightened(0.28), true)
	action.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_label(footer, "→", 18, secondary, true)

	# Route clicks anywhere on the card to its one native Button, including
	# the expanding spacer, artwork, rating badge, color rail and footer.
	for child in tile.get_children():
		_ignore_tile_decoration(child)
	# Preserve the button's hit target while keeping the authored full-card layout.
	UI.fit_anchored_button(tile, content, Vector2(36, 36))

static func build(ui, parent: Control) -> void:
	var ru: bool = ui.ui_language == "ru"

	# The start page is the only landing workspace that should stretch vertically.
	# The normal page builder resets these flags when navigating away.
	parent.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var content_margin := parent.get_parent() as Control
	if is_instance_valid(content_margin):
		content_margin.size_flags_vertical = Control.SIZE_EXPAND_FILL

	var root := VBoxContainer.new()
	root.name = "BrowserStartPage"
	root.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_theme_constant_override("separation", 12)
	parent.add_child(root)

	var viewport_width := float(ui.get_viewport_rect().size.x)
	if is_instance_valid(ui.page_scroll) and ui.page_scroll.size.x > 100.0:
		viewport_width = float(ui.page_scroll.size.x)
	var viewport_height := float(ui.get_viewport_rect().size.y)
	var available_width := maxf(560.0, viewport_width - 40.0)
	var available_height := maxf(620.0, viewport_height - 190.0)

	var primary_columns := 5 if available_width >= 1500.0 else (3 if available_width >= 900.0 else 2)
	var secondary_columns := 4 if available_width >= 1500.0 else (2 if available_width >= 850.0 else 1)
	var primary_gap := 14
	var secondary_gap := 14
	var primary_width := maxf(180.0, (available_width - float(primary_gap * (primary_columns - 1))) / float(primary_columns))
	var secondary_width := maxf(220.0, (available_width - float(secondary_gap * (secondary_columns - 1))) / float(secondary_columns))
	var height_factor := clampf(available_height / 1100.0, 0.72, 1.0)
	var hero_height := 178.0 * height_factor
	var primary_height := 340.0 * height_factor
	var secondary_height := 232.0 * height_factor

	var fields := {"tiles":{}}
	_hero(ui, root, hero_height, fields)

	_section_heading(root, "01", "ПЛОЩАДКИ" if ru else "PLATFORMS", "05  /  ОСНОВНЫЕ" if ru else "05  /  CORE")
	var primary := _grid(root, primary_columns, primary_gap, 14)
	primary.size_flags_vertical = Control.SIZE_EXPAND_FILL
	primary.size_flags_stretch_ratio = 1.15
	for entry in PRIMARY:
		_tile(ui, primary, entry, true, Vector2(primary_width, primary_height), fields)

	_section_heading(root, "02", "СЕРВИСЫ" if ru else "SERVICES", "04  /  ДОПОЛНИТЕЛЬНЫЕ" if ru else "04  /  EXTRA")
	var secondary := _grid(root, secondary_columns, secondary_gap, 14)
	secondary.size_flags_vertical = Control.SIZE_EXPAND_FILL
	secondary.size_flags_stretch_ratio = 0.85
	for entry in SECONDARY:
		_tile(ui, secondary, entry, false, Vector2(secondary_width, secondary_height), fields)

	# The timer belongs to this page. Refresh text in place without rebuilding
	# buttons, losing keyboard focus or keeping a detached page alive.
	var timer := Timer.new()
	timer.wait_time = 1.0
	timer.timeout.connect(_refresh.bind(ui,root,fields))
	root.add_child(timer)
	timer.start()
	_refresh(ui,root,fields)
