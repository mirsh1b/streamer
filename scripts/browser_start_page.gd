extends RefCounted

const Art = preload("res://scripts/browser_site_art.gd")
const UI = preload("res://scripts/interface_ui.gd")
const INK := Color("#edf3fa")
const MUTED := Color("#a8b8ca")
const FAINT := Color("#7f94aa")
const ACCENT := Color("#ff925c")
const PRIMARY := [
	["messages","LINK","Личный профиль и общение","Identity and social life","Социальная сеть","Social network"],
	["faceit","FACEIT","Матчи 5×5, рейтинг и LIVE","5v5 matches, ranking and live","Матчмейкинг","Matchmaking"],
	["scene","HLTV","Команды, контракты и турниры","Teams, contracts and tournaments","Про-сцена","Pro scene"],
	["aim","AIM HUB","Дуэли, кубки и развитие","Duels, cups and development","Тренировки","Practice"],
	["cybershoke","CYBERSHOKE","DM, серверы и аналитика","DM, servers and analytics","Тренировки","Practice"]
]
const SECONDARY := [
	["mail","MAIL","Письма и уведомления","Mail and notifications"],
	["cs-updates","CS 2","Обновления игры","Game updates"],
	["skins","SKIN MARKET","Скины и инвентарь","Skins and inventory"],
	["darknet","DARKNET","Закрытая площадка","Private marketplace"]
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


static func _tile_skin(accent: Color, hover: bool=false, down: bool=false) -> StyleBoxFlat:
	var tint := 0.055
	if hover:
		tint = 0.12
	if down:
		tint = 0.17
	var fill := Color("#142234").lerp(accent, tint)
	var edge := Color("#354b61").lerp(accent, 0.36 if hover else 0.22)
	if down:
		edge = accent
	var skin := _surface(fill, edge, 12, 0.22 if hover else 0.14, 5.0 if hover else 3.0)
	skin.border_width_top = 3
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

static func _metric(parent: Control, value: String, caption: String, accent: Color) -> void:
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


static func _hero(parent: Control, ru: bool, height: float, compact: bool=false) -> void:
	var hero := PanelContainer.new()
	hero.name = "StartPageHero"
	hero.custom_minimum_size = Vector2(0, height)
	hero.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hero.add_theme_stylebox_override("panel", _hero_skin())
	parent.add_child(hero)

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

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 18)
	margin.add_child(row)

	var copy := VBoxContainer.new()
	copy.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	copy.alignment = BoxContainer.ALIGNMENT_CENTER
	copy.add_theme_constant_override("separation", 7)
	row.add_child(copy)

	_label(copy, "NEXT ROUND  /  FROM FACEIT TO LEGEND", 12, ACCENT, true)
	var headline := _label(copy,
		"Твоя киберспортивная жизнь — здесь" if ru else "Your competitive world starts here",
		34, INK, true, true)
	headline.custom_minimum_size.y = 39
	var subtitle := _label(copy,
		"Матчи, тренировки, профессиональная сцена и общение — в одной вселенной." if ru else "Matches, practice, the pro scene and your community in one universe.",
		16, MUTED, false, true)
	subtitle.custom_minimum_size.y = 24

	if not compact:
		var metrics := HBoxContainer.new()
		metrics.alignment = BoxContainer.ALIGNMENT_END
		metrics.add_theme_constant_override("separation", 8)
		metrics.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(metrics)
		_metric(metrics, "05", "ПЛОЩАДОК" if ru else "PLATFORMS", Color("#ff925c"))
		_metric(metrics, "04", "СЕРВИСА" if ru else "SERVICES", Color("#9fc5ff"))
		_metric(metrics, "01", "ТВОЙ МИР" if ru else "YOUR WORLD", Color("#b5e18a"))
	else:
		var compact_mark := _label(row, "09  /  " + ("ПЛОЩАДОК" if ru else "PLATFORMS"), 13, ACCENT, true)
		compact_mark.vertical_alignment = VERTICAL_ALIGNMENT_CENTER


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

static func _tile(ui, parent: Control, entry: Array, primary: bool, card_size: Vector2) -> void:
	var site := str(entry[0])
	var ru: bool = ui.ui_language == "ru"
	var accent := Art.accent(site)
	var tile := Button.new()
	tile.name = "StartSite_" + site
	tile.text = ""
	tile.custom_minimum_size = card_size
	tile.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tile.size_flags_vertical = Control.SIZE_EXPAND_FILL
	tile.tooltip_text = str(entry[1]) + " · " + str(entry[2] if ru else entry[3])
	tile.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	tile.pressed.connect(Callable(ui.browser_shell, "open_site").bind(site))
	tile.add_theme_stylebox_override("normal", _tile_skin(accent))
	tile.add_theme_stylebox_override("hover", _tile_skin(accent, true))
	tile.add_theme_stylebox_override("pressed", _tile_skin(accent, true, true))
	tile.add_theme_stylebox_override("hover_pressed", _tile_skin(accent, true, true))
	var focus := UI.surface(Color.TRANSPARENT, accent, 12)
	focus.draw_center = false
	focus.set_border_width_all(2)
	tile.add_theme_stylebox_override("focus", focus)
	parent.add_child(tile)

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

	var wordmark := _label(head, str(entry[1]), 25 if primary else 21, accent.lightened(0.20), true)
	wordmark.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	wordmark.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	wordmark.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	wordmark.tooltip_text = str(entry[1])
	var arrow := _label(head, "↗", 24 if primary else 21, accent, true)
	arrow.vertical_alignment = VERTICAL_ALIGNMENT_CENTER

	if primary:
		_label(content, str(entry[4] if ru else entry[5]).to_upper(), 13, accent, true)
	var description := _label(content, str(entry[2] if ru else entry[3]), 17 if primary else 15, MUTED, false, true)
	description.custom_minimum_size.y = 44 if primary else 36

	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	content.add_child(spacer)

	var separator := HSeparator.new()
	separator.add_theme_stylebox_override("separator", UI.surface(Color("#314358"), Color("#314358"), 0))
	content.add_child(separator)

	var footer := HBoxContainer.new()
	footer.add_theme_constant_override("separation", 6)
	content.add_child(footer)
	var action := _label(footer,
		("ОТКРЫТЬ ПЛОЩАДКУ" if ru else "OPEN PLATFORM") if primary else ("ОТКРЫТЬ СЕРВИС" if ru else "OPEN SERVICE"),
		13 if primary else 12, FAINT, true)
	action.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_label(footer, "→", 18, accent, true)

	# Preserve the button's hit target while keeping the authored full-card layout.
	UI.fit_anchored_button(tile, content, Vector2(36, 36))

static func _utility_skin(hover: bool=false, down: bool=false) -> StyleBoxFlat:
	var fill := Color("#142234")
	var edge := Color("#354b61")
	if hover:
		fill = Color("#1b3045")
		edge = Color("#6885a4")
	if down:
		fill = Color("#223b50")
		edge = Color("#8aa9c9")
	return _surface(fill, edge, 9, 0.10, 2.0)


static func _utility_button(ui, parent: Control, title: String, page: String, node_name: String) -> void:
	var button: Button = ui._button(title, Callable(ui, "_open_career_page").bind(page), false)
	button.name = node_name
	button.custom_minimum_size = Vector2(142 if ui.get_viewport_rect().size.x < 720.0 else 194, 44)
	button.alignment = HORIZONTAL_ALIGNMENT_CENTER
	button.add_theme_font_size_override("font_size", 16)
	var base_font: Font = UI.make_theme().default_font
	if base_font == null:
		base_font = ThemeDB.fallback_font
	button.add_theme_font_override("font", UI.strong_font(base_font))
	button.add_theme_stylebox_override("normal", _utility_skin())
	button.add_theme_stylebox_override("hover", _utility_skin(true))
	button.add_theme_stylebox_override("pressed", _utility_skin(true, true))
	button.add_theme_stylebox_override("hover_pressed", _utility_skin(true, true))
	button.add_theme_color_override("font_color", INK)
	button.add_theme_color_override("font_hover_color", Color("#ffffff"))
	parent.add_child(button)


static func _quick_access(ui, parent: Control) -> void:
	var bar := PanelContainer.new()
	bar.name = "StartPageQuickAccess"
	bar.custom_minimum_size = Vector2(0, 56)
	bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.add_theme_stylebox_override("panel", _surface(Color("#111e2c"), Color("#2d4359"), 10, 0.12, 2.0))
	parent.add_child(bar)

	var margin := MarginContainer.new()
	for edge in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + edge, 14 if edge in ["left", "right"] else 6)
	bar.add_child(margin)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	margin.add_child(row)

	var copy := VBoxContainer.new()
	copy.alignment = BoxContainer.ALIGNMENT_CENTER
	copy.add_theme_constant_override("separation", 1)
	row.add_child(copy)
	_label(copy, "БЫСТРЫЕ РАЗДЕЛЫ", 13, ACCENT, true)
	_label(copy, "Планирование карьеры и настройки интерфейса", 14, MUTED)
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(spacer)

	_utility_button(ui, row, "▦  КАЛЕНДАРЬ", "CALENDAR", "StartUtility_CALENDAR")
	_utility_button(ui, row, "⚙  НАСТРОЙКИ", "MENU", "StartUtility_SETTINGS")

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
	var available_width := maxf(320.0, viewport_width - 40.0)
	var available_height := maxf(420.0, viewport_height - 190.0)

	var primary_columns := 5 if available_width >= 1500.0 else (3 if available_width >= 1000.0 else (2 if available_width >= 620.0 else 1))
	var secondary_columns := 4 if available_width >= 1500.0 else (2 if available_width >= 760.0 else 1)
	var primary_gap := 14
	var secondary_gap := 14
	var primary_width := maxf(180.0, (available_width - float(primary_gap * (primary_columns - 1))) / float(primary_columns))
	var secondary_width := maxf(220.0, (available_width - float(secondary_gap * (secondary_columns - 1))) / float(secondary_columns))
	var height_factor := clampf(available_height / 900.0, 0.68, 1.0)
	var hero_height := 178.0 * height_factor
	var primary_height := 300.0 * height_factor
	var secondary_height := 205.0 * height_factor

	# Calendar and settings stay separate from the platform cards, but are now
	# immediately available at the top instead of occupying the bottom of the page.
	_quick_access(ui, root)
	_hero(root, ru, hero_height, viewport_width < 1050.0)

	_section_heading(root, "01", "ПЛОЩАДКИ" if ru else "PLATFORMS", "05  /  ОСНОВНЫЕ" if ru else "05  /  CORE")
	var primary := _grid(root, primary_columns, primary_gap, 14)
	primary.size_flags_vertical = Control.SIZE_EXPAND_FILL
	primary.size_flags_stretch_ratio = 1.15
	for entry in PRIMARY:
		_tile(ui, primary, entry, true, Vector2(primary_width, primary_height))

	_section_heading(root, "02", "СЕРВИСЫ" if ru else "SERVICES", "04  /  ДОПОЛНИТЕЛЬНЫЕ" if ru else "04  /  EXTRA")
	var secondary := _grid(root, secondary_columns, secondary_gap, 14)
	secondary.size_flags_vertical = Control.SIZE_EXPAND_FILL
	secondary.size_flags_stretch_ratio = 0.85
	for entry in SECONDARY:
		_tile(ui, secondary, entry, false, Vector2(secondary_width, secondary_height))

	var footer := HBoxContainer.new()
	footer.add_theme_constant_override("separation", 8)
	root.add_child(footer)
	var brand := _label(footer, "FROM FACEIT TO LEGEND", 13, Color("#91a4ba"), true)
	brand.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_label(footer, "ОДНА КАРЬЕРА  ·  ДЕВЯТЬ ТОЧЕК ВХОДА", 13, Color("#91a4ba"), true)

