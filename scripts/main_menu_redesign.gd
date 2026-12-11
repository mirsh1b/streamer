extends "res://scripts/main_menu_polish.gd"
## Native Godot implementation of approved launch-menu designs 01–05.
## Presentation only: existing save, settings and world task callbacks remain authoritative.

const MENU_ACCENT := Color("#ff9563")
const MENU_BG := Color("#10151f")
const MENU_CARD := Color("#191e28")
const MENU_EDGE := Color("#354153")
const MENU_MUTED := Color("#aebacc")
const MENU_INK := Color("#eef2f8")

func _editorial_box(fill: Color, edge: Color, padding: int = 12) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = fill
	box.border_color = edge
	box.set_border_width_all(1)
	box.set_corner_radius_all(8)
	for side in [SIDE_LEFT, SIDE_RIGHT, SIDE_TOP, SIDE_BOTTOM]:
		box.set_content_margin(side, padding)
	return box

func _build_shell() -> void:
	super._build_shell()
	InterfaceUI.apply_control_skin(theme, MENU_BG, MENU_CARD, MENU_EDGE, MENU_ACCENT, MENU_INK, MENU_MUTED)
	var frame := menu_shell.get_child(0).get_child(0) as VBoxContainer
	frame.add_theme_constant_override("separation", 14)
	var top := brand_top as HBoxContainer
	var mark := top.get_child(0) as Control
	mark.custom_minimum_size = Vector2(90, 45)
	var title := top.get_child(1) as Label
	title.text = "NEXT / ROUND   ·   FROM FACEIT TO LEGEND"
	title.add_theme_color_override("font_color", MENU_INK)
	var badge := top.get_child(top.get_child_count()-1) as Label
	badge.text = _local("●  ОФЛАЙН-КАРЬЕРА", "●  OFFLINE CAREER")
	badge.add_theme_color_override("font_color", Color("#85c9a7"))
	brand_sidebar.custom_minimum_size.x = 205
	for key in nav:
		var button: Button = nav[key]
		button.custom_minimum_size.y = 49
	content.add_theme_constant_override("separation", 12)

func _show_view(view: String) -> void:
	super._show_view(view)
	# Keep navigation visible on the home screen too; base boot guards stay intact.
	for control in [brand_top, brand_sidebar, brand_footer]:
		if is_instance_valid(control):
			control.show()
	for key in nav:
		var item: Button = nav[key]
		var active: bool = key == current_view or (key == "SLOTS" and current_view == "CREATE")
		item.add_theme_stylebox_override("normal", _editorial_box(Color("#352a29") if active else MENU_CARD, MENU_ACCENT if active else MENU_EDGE, 10))
		item.add_theme_color_override("font_color", MENU_ACCENT if active else MENU_INK)
	if is_instance_valid(menu_shell):
		menu_shell.scroll_vertical = 0

func _button(value: String, action: Callable, primary: bool = false) -> Button:
	var item := super._button(value, action, primary)
	item.custom_minimum_size.y = 44
	item.add_theme_stylebox_override("normal", _editorial_box(MENU_ACCENT if primary else MENU_CARD, MENU_ACCENT if primary else MENU_EDGE, 10))
	item.add_theme_stylebox_override("hover", _editorial_box(Color("#ffb18b") if primary else Color("#283344"), MENU_ACCENT, 10))
	item.add_theme_stylebox_override("pressed", _editorial_box(Color("#e77b4c") if primary else Color("#352a29"), MENU_ACCENT, 10))
	item.add_theme_stylebox_override("focus", _editorial_box(Color.TRANSPARENT, MENU_ACCENT, 0))
	item.add_theme_stylebox_override("disabled", _editorial_box(Color("#242a34"), MENU_EDGE, 10))
	for state in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		item.add_theme_color_override(state, MENU_BG if primary else MENU_INK)
	item.add_theme_color_override("font_disabled_color", MENU_MUTED)
	return item

func _panel(parent: Control, min_height: float = 0) -> VBoxContainer:
	var column := super._panel(parent, min_height)
	var panel := column.get_parent().get_parent() as PanelContainer
	panel.add_theme_stylebox_override("panel", _editorial_box(MENU_CARD, MENU_EDGE, 2))
	column.add_theme_constant_override("separation", 9)
	return column

func _page_heading(kicker: String, title: String, description: String) -> void:
	content.add_child(_label(kicker, 14, MENU_ACCENT))
	content.add_child(_label(title, 36, MENU_INK, true))
	content.add_child(_label(description, 17, MENU_MUTED, true))

func _section(parent: Control, title: String, detail: String) -> void:
	parent.add_child(_label(title, 21, MENU_INK, true))
	parent.add_child(_label(detail, 14, MENU_MUTED, true))

func _flow(parent: Control) -> HFlowContainer:
	var flow := HFlowContainer.new()
	flow.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	flow.add_theme_constant_override("h_separation", 14)
	flow.add_theme_constant_override("v_separation", 14)
	parent.add_child(flow)
	return flow

func _column(parent: Control, width: float) -> VBoxContainer:
	var column := VBoxContainer.new()
	column.custom_minimum_size.x = width
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.add_theme_constant_override("separation", 12)
	parent.add_child(column)
	return column

func _gap(parent: Control, height: float = 8) -> void:
	var gap := Control.new()
	gap.custom_minimum_size.y = height
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(gap)

func _build_about() -> void:
	_page_heading("04 / FROM FACEIT TO LEGEND",_local("От новичка до легенды","From rookie to legend"),_local("Одиночный симулятор карьеры киберспортсмена.","A single-player esports career simulator."))
	var path := _panel(content)
	path.add_child(_label(_local("КАРЬЕРНЫЙ ПУТЬ","CAREER PATH"),14,MENU_ACCENT))
	var stages := _flow(path)
	for stage in ["FACEIT","T3","T2","T1"]:
		var tile := _panel(stages)
		(tile.get_parent().get_parent() as PanelContainer).custom_minimum_size.x=125
		var stage_title := _label(stage,34,MENU_INK)
		stage_title.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
		tile.add_child(stage_title)
	path.add_child(_label(_local("Развивай навыки, поднимай рейтинг и находи команду.","Build skills, climb the ladder and find a team."),18,MENU_MUTED,true))
	var sections := _flow(content)
	var offline := _column(sections,310)
	var privacy := _panel(offline)
	_section(privacy,_local("Локальная игра","Offline game"),_local("Все соперники симулируются. Реальный аккаунт FACEIT и интернет не нужны.","Opponents are simulated. No live FACEIT account or internet required."))
	privacy.add_child(_label(_local("Сохранения остаются на твоём ПК.","Saves stay on your PC."),17,MENU_INK,true))
	var build_column := _column(sections,310)
	var version := _panel(build_column)
	_section(version,_local("Версия игры","Game version"),BuildInfo.diagnostic())

func _build_home() -> void:
	_gap(content, 48)
	var split := _flow(content)
	var left := _column(split, 360)
	var right := _column(split, 440)
	_gap(left, 34)
	left.add_child(_label(_local("СЕЗОН 01 / КАРЬЕРНЫЙ СИМУЛЯТОР", "SEASON 01 / CAREER SIMULATOR"), 14, MENU_ACCENT, true))
	var headline := VBoxContainer.new()
	headline.add_theme_constant_override("separation", 0)
	left.add_child(headline)
	headline.add_child(_label(_local("Путь к", "The road to"), 54, MENU_INK, true))
	headline.add_child(_label(_local("вершине.", "the top."), 60, MENU_ACCENT, true))
	left.add_child(_label(_local("Начни с первого матча. Заработай имя, место в команде и шанс выйти на мировую сцену.", "Start with your first match. Earn a name, a place on a team and a shot at the world stage."), 19, MENU_MUTED, true))
	_gap(left, 10)
	var latest := 0
	var occupied := 0
	if not menu_boot_pending:
		latest = SaveManager.latest_slot()
		for slot in range(1, SaveManager.SLOT_COUNT + 1):
			if bool(SaveManager.slot_info(slot).get("occupied", false)):
				occupied += 1
	if latest > 0:
		var resume := _button(_local("Продолжить карьеру   →", "Continue career   →"), _open_slot.bind(latest), true)
		resume.name = "HomeContinueCareer"
		resume.custom_minimum_size.y = 58
		left.add_child(resume)
	var careers := _button(_local("Карьеры и сохранения", "Careers and saves") if occupied > 0 else _local("Начать карьеру   →", "Start career   →"), _show_view.bind("SLOTS"), latest == 0)
	careers.name = "PrimaryCareerAction"
	careers.disabled = menu_boot_pending
	careers.custom_minimum_size.y = 54
	left.add_child(careers)
	_gap(left, 14)
	var recent := _panel(left)
	recent.add_child(_label(_local("ТВОЯ ПОСЛЕДНЯЯ КАРЬЕРА", "LAST PLAYED"), 13, MENU_ACCENT))
	if menu_boot_pending:
		recent.add_child(_label(_local("Читаем сохранения…", "Reading saves…"), 19, MENU_INK, true))
	elif latest > 0:
		var info := SaveManager.slot_info(latest)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 12)
		recent.add_child(row)
		var portrait := TextureRect.new()
		portrait.texture = Portraits.texture(int(info.get("player_portrait", 0)))
		portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		portrait.custom_minimum_size = Vector2(76, 76)
		row.add_child(portrait)
		var details := _column(row, 0)
		details.add_child(_label(str(info.get("name", "ROOKIE")), 24, MENU_INK, true))
		details.add_child(_label(_local("Слот %02d · День %d · %d ELO · Матчей: %d", "Slot %02d · Day %d · %d ELO · Matches: %d") % [latest, int(info.get("day", 1)), int(info.get("elo", 650)), int(info.get("matches", 0))], 15, MENU_MUTED, true))
	else:
		recent.add_child(_label(_local("Нет доступной карьеры", "No available career") if occupied > 0 else _local("Твоя история ещё не началась", "Your story starts here"), 21, MENU_INK, true))
		recent.add_child(_label(_local("Открой слоты для восстановления сохранения.", "Open slots to recover a save.") if occupied > 0 else _local("Создай игрока и начни с 650 Elo.", "Create a player and start at 650 Elo."), 15, MENU_MUTED, true))
	if not menu_boot_pending:
		recent.add_child(_label(_local("Занято слотов: %d / %d", "Slots used: %d / %d") % [occupied, SaveManager.SLOT_COUNT], 13, MENU_MUTED))
	var hero := _panel(right)
	hero.add_child(_label("FROM FACEIT TO LEGEND", 14, MENU_ACCENT))
	var art := GameBrand.view(Vector2(0, 360), true, "HomeBrand")
	art.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hero.add_child(art)
	hero.add_child(HSeparator.new())
	hero.add_child(_label(_local("ТВОЙ ПУТЬ", "YOUR JOURNEY"), 13, MENU_ACCENT))
	hero.add_child(_label(_local("FACEIT  →  КОМАНДА  →  PRO", "FACEIT  →  TEAM  →  PRO"), 26, MENU_INK, true))

func _build_slots() -> void:
	_page_heading(_local("02 / СОХРАНЕНИЯ", "02 / SAVES"), _local("Выбери свою карьеру", "Choose your career"), _local("Каждый слот — отдельный игрок, свой рейтинг и история матчей.", "Each slot has its own player, rating and match history."))
	var latest := SaveManager.latest_slot()
	var used := 0
	var cards := _flow(content)
	for slot in range(1, SaveManager.SLOT_COUNT + 1):
		var info := SaveManager.slot_info(slot)
		var occupied := bool(info.get("occupied", false))
		var damaged := bool(info.get("damaged", false))
		if occupied:
			used += 1
		var card := _panel(cards)
		var surface := card.get_parent().get_parent() as PanelContainer
		surface.custom_minimum_size = Vector2(280, 350)
		surface.size_flags_vertical = Control.SIZE_EXPAND_FILL
		card.add_child(_label(_local("СЛОТ %02d", "SLOT %02d") % slot, 15, MENU_ACCENT))
		card.add_child(_label(_local("ПОВРЕЖДЁН", "DAMAGED") if damaged else (_local("ПОСЛЕДНЯЯ КАРЬЕРА", "LAST PLAYED") if occupied and latest == slot else (_local("ЗАНЯТ", "OCCUPIED") if occupied else _local("СВОБОДЕН", "AVAILABLE"))), 13, RED if damaged else MENU_MUTED, true))
		if occupied and not damaged:
			var portrait := _button("", _pick_slot_portrait.bind(slot, int(info.get("player_portrait", 0))))
			portrait.name = "MenuSlotPortrait%d" % slot
			portrait.icon = Portraits.texture(int(info.get("player_portrait", 0)))
			portrait.expand_icon = true
			portrait.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
			portrait.custom_minimum_size = Vector2(0, 112)
			portrait.add_theme_constant_override("icon_max_width", 104)
			portrait.tooltip_text = _local("Изменить портрет", "Change portrait")
			card.add_child(portrait)
			card.add_child(_label(str(info["name"]), 25, MENU_INK, true))
			card.add_child(_label(_t("%d ELO  /  DAY %d  /  %d MATCHES") % [info["elo"], info["day"], info["matches"]], 16, MENU_MUTED, true))
		else:
			var glyph := _label("!" if damaged else "+", 72, RED if damaged else Color("#596779"))
			glyph.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			glyph.custom_minimum_size.y = 112
			card.add_child(glyph)
			card.add_child(_label("SAVE UNREADABLE" if damaged else "EMPTY SLOT", 23, MENU_INK, true))
			card.add_child(_label("No valid backup found." if damaged else "Start a new career at 650 Elo.", 16, MENU_MUTED, true))
		var spacer := Control.new()
		spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
		card.add_child(spacer)
		if occupied:
			if not damaged:
				var resume := _button("LOAD   →", _open_slot.bind(slot), true)
				resume.name = "MenuLoadSlot" + str(slot)
				card.add_child(resume)
			var erase := _button("DELETE", _delete_prompt.bind(slot))
			erase.name = "MenuDeleteSlot" + str(slot)
			card.add_child(erase)
		else:
			var create := _button("CREATE   +", _start_create.bind(slot), true)
			create.name = "MenuCreateSlot" + str(slot)
			card.add_child(create)
	var local := _panel(content)
	local.add_child(_label(_local("Локальные сохранения · %d / %d занято", "Local saves · %d / %d used") % [used, SaveManager.SLOT_COUNT], 19, MENU_INK, true))
	local.add_child(_label(_local("Интернет и реальный аккаунт FACEIT не нужны.", "No internet or real FACEIT account required."), 15, MENU_MUTED, true))

func _build_settings() -> void:
	super._build_settings()
	# Keep all original control instances, values, callbacks and music widget.
	var columns := content.get_child(3) as HBoxContainer
	if columns != null:
		columns.add_theme_constant_override("separation", 16)
		for child in columns.get_children():
			var column := child as VBoxContainer
			if column != null:
				column.add_theme_constant_override("separation", 14)
	for option in [display_options, resolution_options, fps_options, language_option]:
		option.add_theme_stylebox_override("normal", _editorial_box(MENU_BG, MENU_EDGE, 8))
		option.add_theme_stylebox_override("hover", _editorial_box(MENU_CARD, MENU_ACCENT, 8))
		option.add_theme_stylebox_override("focus", _editorial_box(Color.TRANSPARENT, MENU_ACCENT, 0))
	volume_slider.add_theme_stylebox_override("slider", _editorial_box(MENU_EDGE, MENU_EDGE, 5))
	volume_slider.add_theme_stylebox_override("grabber_area", _editorial_box(MENU_ACCENT, MENU_ACCENT, 5))
	volume_slider.add_theme_stylebox_override("grabber_area_highlight", _editorial_box(MENU_ACCENT.lightened(0.15), MENU_ACCENT, 5))

func _build_create() -> void:
	super._build_create()
	# Reparent the existing form controls, not their data or their callbacks.
	var old_surface := content.get_child(3) as PanelContainer
	if old_surface == null:
		return
	var form := old_surface.get_child(0).get_child(0) as VBoxContainer
	if form == null:
		return
	var nodes := form.get_children()
	# Nickname title, detail, input, hint; world picker; role label, picker, description;
	# portrait label, gallery; action row. The original implementation owns all signals.
	if nodes.size() != 11:
		return
	var split := _flow(content)
	content.move_child(split, 3)
	var left := _column(split, 360)
	var right := _column(split, 510)
	var identity := _panel(left)
	for index in [0, 1, 2, 3, 5, 6, 7]:
		nodes[index].reparent(identity)
	name_input.custom_minimum_size.y = 44
	nodes[4].reparent(left)
	var gallery := _panel(right)
	nodes[8].reparent(gallery)
	(nodes[5] as Label).add_theme_color_override("font_color", MENU_ACCENT)
	(nodes[8] as Label).add_theme_color_override("font_color", MENU_ACCENT)
	nodes[9].reparent(gallery)
	var preview := gallery.find_child("PlayerPortraitPreview", true, false) as TextureRect
	if preview != null:
		preview.custom_minimum_size = Vector2(144, 144)
		var preview_panel := preview.get_parent().get_parent() as PanelContainer
		preview_panel.custom_minimum_size.x = 164
		var caption := preview.get_parent().get_child(0) as Label
		caption.add_theme_color_override("font_color", MENU_ACCENT)
	var scroll := gallery.find_child("PlayerPortraitScroll", true, false) as ScrollContainer
	if scroll != null:
		scroll.custom_minimum_size.y = 350
	var portrait_grid := gallery.find_child("PlayerPortraitGrid", true, false) as GridContainer
	if portrait_grid != null:
		for tile in portrait_grid.get_children():
			if tile is Button:
				Portraits.style_button(tile, MENU_ACCENT)
	for series in range(3):
		var tab := gallery.find_child("PlayerPortraitSeries%d" % series, true, false) as Button
		if tab != null:
			Portraits.style_button(tab, MENU_ACCENT)
	var journey_surface := content.get_child(content.get_child_count()-1) as PanelContainer
	var actions := _panel(content)
	var action_row := HBoxContainer.new()
	action_row.add_theme_constant_override("separation", 12)
	actions.add_child(action_row)
	var path := _column(action_row, 0)
	path.add_child(_label(_local("ТВОЙ ПУТЬ", "YOUR JOURNEY"), 13, MENU_ACCENT))
	path.add_child(_label("650 ELO  →  FACEIT  →  PRO", 19, MENU_INK, true))
	nodes[10].reparent(action_row)
	content.remove_child(old_surface)
	old_surface.queue_free()
	if journey_surface != null:
		content.remove_child(journey_surface)
		journey_surface.queue_free()
	# Footer stays in document flow; narrow windows retain the outer scrollbar.

func _build_world_history_picker(parent: Control, ru: bool) -> void:
	var panel := _panel(parent)
	panel.add_theme_constant_override("separation", 6)
	panel.add_child(_label(_local("02 / ИСТОРИЯ МИРА", "02 / WORLD HISTORY"), 15, MENU_ACCENT))
	panel.add_child(_label(_local("Сколько дней проживёт мир до твоего появления?", "How many days will the world live before your arrival?"), 17, MENU_INK, true))
	var group := ButtonGroup.new()
	var options := GridContainer.new()
	options.columns = 3
	options.name = "MenuWorldDays"
	options.add_theme_constant_override("h_separation", 6)
	options.add_theme_constant_override("v_separation", 6)
	panel.add_child(options)
	var day_label := _label("", 17, MENU_INK, true)
	day_label.name = "MenuWorldStartDay"
	var detail := _label("", 13, MENU_MUTED, true)
	var timeline := ProgressBar.new()
	timeline.max_value = 360
	timeline.show_percentage = false
	timeline.custom_minimum_size.y = 7
	timeline.add_theme_stylebox_override("background", _editorial_box(MENU_BG, MENU_EDGE, 0))
	timeline.add_theme_stylebox_override("fill", _editorial_box(MENU_ACCENT, MENU_ACCENT, 0))
	var refresh := func():
		day_label.text = _local("Начало карьеры: день %d", "Career begins: day %d") % (creation_world_days + 1)
		timeline.value = creation_world_days
		detail.text = _local("NPC проживут %d дн. · Стартовый рейтинг 650 ELO", "NPCs will live %d days · Starting rating 650 ELO") % creation_world_days
	var names_ru := ["Мин. история", "Быстрый старт", "Стандарт", "Месяц", "Сезон", "Полный год"]
	var names_en := ["Minimal history", "Quick start", "Standard", "Month", "Season", "Full year"]
	for i in range(WorldTask.DAY_OPTIONS.size()):
		var days: int = WorldTask.DAY_OPTIONS[i]
		var item := Button.new()
		item.name = "WorldDays%d" % days
		item.text = (_local("1 день", "1 day") if days == 1 else (_local("%d дней", "%d days") % days)) + "\n" + (names_ru[i] if ru else names_en[i])
		item.tooltip_text = _local("%d дней реальной симуляции", "%d days of real simulation") % days
		item.custom_minimum_size.y = 56
		item.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		item.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		item.toggle_mode = true
		item.button_group = group
		item.add_theme_font_size_override("font_size", 14)
		item.add_theme_stylebox_override("normal", _editorial_box(MENU_BG, MENU_EDGE, 6))
		item.add_theme_stylebox_override("hover", _editorial_box(MENU_CARD, MENU_ACCENT, 6))
		var selected := _editorial_box(Color("#352a29"), MENU_ACCENT, 6)
		selected.set_border_width_all(2)
		item.add_theme_stylebox_override("pressed", selected)
		item.add_theme_stylebox_override("hover_pressed", selected)
		item.add_theme_color_override("font_pressed_color", MENU_ACCENT)
		item.add_theme_color_override("font_hover_pressed_color", MENU_ACCENT)
		options.add_child(item)
		item.set_pressed_no_signal(days == creation_world_days)
		item.pressed.connect(func():
			creation_world_days = days
			refresh.call())
	panel.add_child(day_label)
	panel.add_child(detail)
	panel.add_child(timeline)
	panel.add_child(_label(_local("90 и 360 дней требуют больше времени и места на диске.", "90 and 360 days require more time and disk space."), 13, MENU_MUTED, true))
	refresh.call()

func _show_loading(nickname: String, new_world: bool) -> void:
	super._show_loading(nickname, new_world)
	if not is_instance_valid(loading_overlay):
		return
	(loading_overlay as ColorRect).color = MENU_BG
	var progress_card := loading_bar.get_parent().get_parent().get_parent() as PanelContainer
	var column := progress_card.get_parent() as VBoxContainer
	column.custom_minimum_size.x = minf(1100.0, maxf(260.0, size.x - 72.0))
	var brand := column.find_child("LoadingBrand", true, false) as Control
	if brand != null:
		brand.custom_minimum_size.y = 68
	loading_percent.add_theme_font_size_override("font_size", 54)
	loading_percent.add_theme_color_override("font_color", MENU_ACCENT)
	loading_stage.add_theme_font_size_override("font_size", 24)
	loading_counts.add_theme_font_size_override("font_size", 19)
	loading_bar.custom_minimum_size.y = 18
	loading_bar.add_theme_stylebox_override("background", _editorial_box(MENU_BG, MENU_EDGE, 0))
	loading_bar.add_theme_stylebox_override("fill", _editorial_box(MENU_ACCENT, MENU_ACCENT, 0))
	if new_world and not loading_steps.is_empty():
		var steps_card := loading_steps[0].get_parent().get_parent().get_parent() as PanelContainer
		var index := progress_card.get_index()
		var columns := _flow(column)
		column.move_child(columns, index)
		progress_card.custom_minimum_size.x = minf(420.0, column.custom_minimum_size.x)
		steps_card.custom_minimum_size.x = minf(310.0, column.custom_minimum_size.x)
		progress_card.reparent(columns)
		steps_card.reparent(columns)
		var steps_body := loading_steps[0].get_parent() as VBoxContainer
		var heading := _label(_local("ЭТАПЫ СОЗДАНИЯ", "CREATION STAGES"), 15, MENU_ACCENT)
		steps_body.add_child(heading)
		steps_body.move_child(heading, 0)
		for step in loading_steps:
			step.set_meta("original_caption", step.text)
		_update_stage_badges(str(loading_last.get("stage", "population")))

func _update_loading(data: Dictionary) -> void:
	super._update_loading(data)
	_update_stage_badges(str(loading_last.get("stage", "population")))

func _update_stage_badges(stage: String) -> void:
	# These labels mirror the engine's existing phase notifications; no fabricated ETA.
	var phase := 0
	match stage:
		"aim_history", "live_history", "live_minutes", "main_matches": phase = 1
		"aliases", "archive": phase = 2
		"validate", "save": phase = 3
		"enter": phase = 4
		"ready": phase = 5
		"failed": phase = -1
	for i in range(loading_steps.size()):
		var step := loading_steps[i]
		if not is_instance_valid(step) or not step.has_meta("original_caption"):
			continue
		var prefix := "✓  " if phase > i else ("●  " if phase == i else "○  ")
		step.text = prefix + str(step.get_meta("original_caption"))
		step.add_theme_color_override("font_color", Color("#85c9a7") if phase > i else (MENU_ACCENT if phase == i else MENU_MUTED))

func _draw() -> void:
	if size.x <= 0 or size.y <= 0:
		return
	draw_rect(Rect2(Vector2.ZERO, size), MENU_BG)
	var focus := Vector2(size.x * 0.78, size.y * 0.24)
	var radius := maxf(size.x, size.y) * 0.48
	for i in range(12, 0, -1):
		draw_circle(focus, radius * float(i) / 12.0, Color(0.13, 0.20, 0.32, 0.022))
	draw_line(Vector2.ZERO, Vector2(size.x, 0), MENU_EDGE, 2.0)
