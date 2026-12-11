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
	if strong:
		item.add_theme_font_override("font", UI.strong_font(UI.make_theme().default_font))
	item.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if wrap:
		item.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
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


static func _flow(parent: Control, horizontal_gap: int=12, vertical_gap: int=12) -> HFlowContainer:
	var flow := HFlowContainer.new()
	flow.alignment = FlowContainer.ALIGNMENT_CENTER
	flow.add_theme_constant_override("h_separation", horizontal_gap)
	flow.add_theme_constant_override("v_separation", vertical_gap)
	parent.add_child(flow)
	return flow


static func _metric(parent: Control, value: String, caption: String, accent: Color) -> void:
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(104, 78)
	panel.add_theme_stylebox_override("panel", _surface(Color("#101e2c"), Color("#344b62"), 10, 0.10, 2.0))
	parent.add_child(panel)
	var column := VBoxContainer.new()
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_theme_constant_override("separation", 1)
	panel.add_child(column)
	var number := _label(column, value, 27, accent, true)
	number.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var title := _label(column, caption, 10, MUTED, true)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER


static func _hero(parent: Control, ru: bool) -> void:
	var hero := PanelContainer.new()
	hero.name = "StartPageHero"
	hero.custom_minimum_size = Vector2(0, 154)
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
		margin.add_theme_constant_override("margin_" + edge, 20 if edge in ["left", "right"] else 16)
	margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	frame.add_child(margin)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 18)
	margin.add_child(row)

	var copy := VBoxContainer.new()
	copy.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	copy.alignment = BoxContainer.ALIGNMENT_CENTER
	copy.add_theme_constant_override("separation", 5)
	row.add_child(copy)

	_label(copy, "NEXT ROUND  /  FROM FACEIT TO LEGEND", 12, ACCENT, true)
	var headline := _label(copy,
		"Твоя киберспортивная жизнь — здесь" if ru else "Your competitive world starts here",
		32, INK, true, true)
	headline.custom_minimum_size.y = 39
	var subtitle := _label(copy,
		"Матчи, тренировки, профессиональная сцена и общение — в одной вселенной." if ru else "Matches, practice, the pro scene and your community in one universe.",
		15, MUTED, false, true)
	subtitle.custom_minimum_size.y = 22

	var metrics := HBoxContainer.new()
	metrics.alignment = BoxContainer.ALIGNMENT_END
	metrics.add_theme_constant_override("separation", 8)
	metrics.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(metrics)
	_metric(metrics, "05", "ПЛОЩАДОК" if ru else "PLATFORMS", Color("#ff925c"))
	_metric(metrics, "04", "СЕРВИСА" if ru else "SERVICES", Color("#9fc5ff"))
	_metric(metrics, "01", "ТВОЙ МИР" if ru else "YOUR WORLD", Color("#b5e18a"))


static func _section_heading(parent: Control, number: String, title: String, detail: String) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 9)
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(row)
	_label(row, number, 13, ACCENT, true)
	_label(row, title, 17, INK, true)
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(spacer)
	_label(row, detail, 11, FAINT, true)


static func _tile(ui, parent: Control, entry: Array, primary: bool, width: float) -> void:
	var site := str(entry[0])
	var ru: bool = ui.ui_language == "ru"
	var accent := Art.accent(site)
	var tile := Button.new()
	tile.name = "StartSite_" + site
	tile.text = ""
	tile.custom_minimum_size = Vector2(width, 202 if primary else 136)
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
		margin.add_theme_constant_override("margin_" + edge, 16 if primary else 13)
	tile.add_child(margin)

	var content := VBoxContainer.new()
	content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	content.add_theme_constant_override("separation", 7 if primary else 5)
	margin.add_child(content)

	var head := HBoxContainer.new()
	head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	head.add_theme_constant_override("separation", 10)
	content.add_child(head)

	var mark := TextureRect.new()
	mark.name = "StartSiteIcon"
	mark.texture = Art.icon(site, 64 if primary else 48)
	mark.custom_minimum_size = Vector2(60, 60) if primary else Vector2(46, 46)
	mark.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	mark.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	head.add_child(mark)

	var wordmark := _label(head, str(entry[1]), 23 if primary else 18, INK, true)
	wordmark.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	wordmark.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	wordmark.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	wordmark.tooltip_text = str(entry[1])
	var arrow := _label(head, "↗", 22 if primary else 18, accent, true)
	arrow.vertical_alignment = VERTICAL_ALIGNMENT_CENTER

	if primary:
		_label(content, str(entry[4] if ru else entry[5]).to_upper(), 12, accent, true)
	var description := _label(content, str(entry[2] if ru else entry[3]), 16 if primary else 14, MUTED, false, true)
	description.custom_minimum_size.y = 34 if primary else 29

	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	content.add_child(spacer)

	var separator := HSeparator.new()
	separator.add_theme_stylebox_override("separator", UI.surface(Color("#314358"), Color("#314358"), 0))
	content.add_child(separator)

	var footer := HBoxContainer.new()
	footer.add_theme_constant_override("separation", 5)
	content.add_child(footer)
	var action := _label(footer,
		("ОТКРЫТЬ ПЛОЩАДКУ" if ru else "OPEN PLATFORM") if primary else ("ОТКРЫТЬ СЕРВИС" if ru else "OPEN SERVICE"),
		10, FAINT, true)
	action.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_label(footer, "→", 16, accent, true)

	# Keep the original route IDs and a signal-driven fit for translated captions.
	UI.fit_anchored_button(tile, content, Vector2(32, 32))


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
	button.custom_minimum_size = Vector2(174, 42)
	button.alignment = HORIZONTAL_ALIGNMENT_CENTER
	button.add_theme_font_size_override("font_size", 14)
	button.add_theme_stylebox_override("normal", _utility_skin())
	button.add_theme_stylebox_override("hover", _utility_skin(true))
	button.add_theme_stylebox_override("pressed", _utility_skin(true, true))
	button.add_theme_stylebox_override("hover_pressed", _utility_skin(true, true))
	button.add_theme_color_override("font_color", INK)
	button.add_theme_color_override("font_hover_color", Color("#ffffff"))
	parent.add_child(button)


static func build(ui, parent: Control) -> void:
	var ru: bool = ui.ui_language == "ru"
	var root := VBoxContainer.new()
	root.name = "BrowserStartPage"
	root.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root.add_theme_constant_override("separation", 16)
	parent.add_child(root)

	_hero(root, ru)

	_section_heading(root, "01", "ПЛОЩАДКИ" if ru else "PLATFORMS", "05  /  ОСНОВНЫЕ" if ru else "05  /  CORE")
	var primary := _flow(root, 12, 12)
	for entry in PRIMARY:
		_tile(ui, primary, entry, true, 310)

	_section_heading(root, "02", "СЕРВИСЫ" if ru else "SERVICES", "04  /  ДОПОЛНИТЕЛЬНЫЕ" if ru else "04  /  EXTRA")
	var secondary := _flow(root, 12, 12)
	for entry in SECONDARY:
		_tile(ui, secondary, entry, false, 264)

	var tools := PanelContainer.new()
	tools.name = "StartPageQuickAccess"
	tools.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tools.add_theme_stylebox_override("panel", _surface(Color("#111e2c"), Color("#2d4359"), 10, 0.10, 2.0))
	root.add_child(tools)

	var tools_margin := MarginContainer.new()
	for edge in ["left", "right", "top", "bottom"]:
		tools_margin.add_theme_constant_override("margin_" + edge, 10 if edge in ["left", "right"] else 7)
	tools.add_child(tools_margin)

	var tools_row := HBoxContainer.new()
	tools_row.add_theme_constant_override("separation", 10)
	tools_margin.add_child(tools_row)

	var tools_copy := VBoxContainer.new()
	tools_copy.alignment = BoxContainer.ALIGNMENT_CENTER
	tools_copy.add_theme_constant_override("separation", 1)
	tools_row.add_child(tools_copy)
	_label(tools_copy, "БЫСТРЫЙ ДОСТУП" if ru else "QUICK ACCESS", 11, FAINT, true)
	_label(tools_copy, "Календарь и настройки" if ru else "Calendar and settings", 13, MUTED)
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tools_row.add_child(spacer)
	_utility_button(ui, tools_row, "▦  КАЛЕНДАРЬ" if ru else "▦  CALENDAR", "CALENDAR", "StartUtility_CALENDAR")
	_utility_button(ui, tools_row, "⚙  НАСТРОЙКИ" if ru else "⚙  SETTINGS", "MENU", "StartUtility_SETTINGS")

	var footer := HBoxContainer.new()
	footer.add_theme_constant_override("separation", 8)
	root.add_child(footer)
	var brand := _label(footer, "FROM FACEIT TO LEGEND", 10, Color("#6f849b"), true)
	brand.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_label(footer, "ОДНА КАРЬЕРА  ·  ДЕВЯТЬ ТОЧЕК ВХОДА" if ru else "ONE CAREER  ·  NINE DESTINATIONS", 10, Color("#6f849b"), true)
