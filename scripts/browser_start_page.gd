extends RefCounted

const Summary = preload("res://scripts/start_page_summary.gd")
const LevelBadge = preload("res://scripts/faceit_level_badge.gd")
const Art = preload("res://scripts/browser_site_art.gd")
const UI = preload("res://scripts/interface_ui.gd")
const INK := Color("#edf1f7")
const MUTED := Color("#95a2b5")
const FAINT := Color("#95a2b5")
const ACCENT := Color("#ff925b")
const BG := Color("#0d1118")
const PANEL := Color("#181e28")
const EDGE := Color("#2b3443")

# This compact layout follows the approved Godot start-page reference.
const START_COLORS := {"messages":"#ad92ff","faceit":"#ff8b4b","scene":"#70b5ff","aim":"#db86ef","cybershoke":"#43dcc8","mail":"#57cbe9","cs-updates":"#efb763","skins":"#a6d960","darknet":"#ec77a3","twitch":"#bb91ff"}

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


# The approved start page has a deliberately larger card typography.
# This is a local layout density, NOT compensation for the window UI scale.
static func _density(parent: Control) -> float:
	var node: Node=parent
	while node!=null:
		if node.has_meta("start_page_density"):
			return float(node.get_meta("start_page_density"))
		node=node.get_parent()
	return 1.0

static func _px(parent: Control, extent: float) -> int:
	return roundi(extent*_density(parent))

static func _label(parent: Control, value: String, extent: int, tint: Color, strong: bool=false, wrap: bool=false) -> Label:
	var item := Label.new()
	item.text = value
	item.add_theme_font_size_override("font_size", _px(parent,extent))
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
	var skin := UI.surface(PANEL.lerp(accent,0.16 if down else (0.08 if hover else 0.0)),accent if hover or down else EDGE.lerp(accent,0.29),10)
	skin.set_border_width_all(1)
	skin.border_width_top=2
	skin.set_content_margin_all(0)
	return skin

static func _hero_skin() -> StyleBoxFlat:
	var skin := UI.surface(Color("#1b2432"),Color("#39465b"),10)
	skin.set_content_margin_all(0)
	return skin

static func _grid(parent: Control, columns: int, horizontal_gap: int=14, vertical_gap: int=14) -> GridContainer:
	var grid := GridContainer.new()
	grid.columns = maxi(1, columns)
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", _px(parent,horizontal_gap))
	grid.add_theme_constant_override("v_separation", _px(parent,vertical_gap))
	parent.add_child(grid)
	return grid

static func _metric(parent: Control, caption: String, accent: Color, compact: bool) -> Dictionary:
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(_px(parent,102 if compact else 156),_px(parent,88))
	panel.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	var skin := UI.surface(Color("#121923"),EDGE,10)
	skin.set_content_margin_all(0)
	panel.add_theme_stylebox_override("panel",skin)
	parent.add_child(panel)
	var inset := MarginContainer.new()
	for edge in ["left","right","top","bottom"]: inset.add_theme_constant_override("margin_"+edge,_px(parent,10 if compact else 13))
	panel.add_child(inset)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation",_px(parent,5))
	inset.add_child(column)
	_label(column,caption,11,MUTED,true)
	var number := _label(column,"—",24 if compact else 30,accent,true)
	var track := ProgressBar.new()
	track.show_percentage=false
	track.custom_minimum_size.y=_px(parent,5)
	track.mouse_filter=Control.MOUSE_FILTER_IGNORE
	for state in ["background","fill"]:
		var ink := Color("#293344") if state=="background" else accent
		var bar_skin := UI.surface(ink,ink,3)
		bar_skin.set_content_margin_all(0)
		track.add_theme_stylebox_override(state,bar_skin)
	column.add_child(track)
	return {"value":number,"bar":track}

static func _open_current_letter(ui, fields: Dictionary) -> void:
	if ui.active_page != "OVERVIEW" or ui.browser_shell._busy(): return
	var id := int(fields.letter.get_meta("letter",0))
	if id <= 0 or Summary.snapshot(ui.career).letter != id: return
	ui.browser_shell.open_inbox()
	if ui.active_page == "INBOX": ui._mail_open(id)

static func _hero(ui,parent: Control,height: float,fields: Dictionary,width: float) -> void:
	var hero := PanelContainer.new()
	hero.name="StartPageHero"
	hero.custom_minimum_size.y=height
	hero.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	hero.add_theme_stylebox_override("panel",_hero_skin())
	parent.add_child(hero)
	var inset := MarginContainer.new()
	for edge in ["left","right","top","bottom"]: inset.add_theme_constant_override("margin_"+edge,_px(parent,22 if edge in ["left","right"] else 18))
	hero.add_child(inset)
	var compact := width<1100.0
	var row: BoxContainer=VBoxContainer.new() if width<760.0 else HBoxContainer.new()
	row.add_theme_constant_override("separation",_px(parent,12))
	inset.add_child(row)
	var copy := VBoxContainer.new()
	copy.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	copy.add_theme_constant_override("separation",_px(parent,5))
	row.add_child(copy)
	fields.day=_label(copy,"",12,ACCENT,true)
	fields.heading=_label(copy,"",27 if compact else 33,INK,true,true)
	fields.detail=_label(copy,"",15,MUTED,false,true)
	var controls := HFlowContainer.new()
	controls.add_theme_constant_override("h_separation",_px(parent,8))
	copy.add_child(controls)
	var letter: Button=ui._button("Открыть письмо",_open_current_letter.bind(ui,fields),true)
	letter.name="StartOpenLetter"
	letter.custom_minimum_size.y=_px(parent,34)
	letter.add_theme_font_size_override("font_size",_px(parent,13))
	controls.add_child(letter)
	fields.letter=letter
	var calendar: Button=ui._button("Открыть календарь  →",Callable(ui,"_open_career_page").bind("CALENDAR"),false)
	calendar.name="StartCalendar"
	calendar.custom_minimum_size.y=_px(parent,34)
	calendar.add_theme_font_size_override("font_size",_px(parent,13))
	for state in ["normal","hover","pressed"]:
		var calendar_skin := UI.surface(BG.lerp(ACCENT,0.16 if state=="normal" else 0.26),ACCENT.darkened(0.35),6)
		calendar_skin.content_margin_left=_px(parent,12)
		calendar_skin.content_margin_right=_px(parent,12)
		calendar.add_theme_stylebox_override(state,calendar_skin)
	calendar.add_theme_color_override("font_color",ACCENT)
	controls.add_child(calendar)
	fields.calendar=calendar
	var metrics := HBoxContainer.new()
	metrics.add_theme_constant_override("separation",_px(parent,12))
	row.add_child(metrics)
	for spec in [["energy","ЭНЕРГИЯ",Color("#addb8b")],["form","ФОРМА",Color("#83b9ff")],["fatigue","УСТАЛОСТЬ",ACCENT]]:
		var metric := _metric(metrics,str(spec[1]),spec[2],compact)
		fields[spec[0]]=metric.value
		fields.bars[spec[0]]=metric.bar

static func _refresh(ui,root: Control,fields: Dictionary) -> void:
	if root.is_queued_for_deletion() or not root.is_inside_tree(): return
	var data := Summary.snapshot(ui.career)
	fields.badge.visible=data.elo>=0
	if fields.badge.visible: LevelBadge.refresh_rating(fields.badge,data.elo)
	for key in ["day","heading","detail","energy","form","fatigue"]:
		var caption: Label=fields[key]
		if caption.text!=data[key]: caption.text=data[key]
	for key in fields.bars:
		var track: ProgressBar=fields.bars[key]
		var value := str(data[key]).trim_suffix("%")
		track.visible=value.is_valid_float()
		if track.visible: track.value=clampf(float(value),0.0,100.0)
	fields.letter.visible=data.letter>0
	fields.letter.set_meta("letter",data.letter)
	fields.letter.disabled=ui.browser_shell._busy()
	fields.calendar.disabled=fields.letter.disabled
	for site in fields.tiles:
		var description: Label=fields.tiles[site]
		var line: String=data.tiles.get(site,description.get_meta("default_text"))
		if fields.values.has(site):
			var value_label: Label=fields.values[site]
			var pair: Array=data.metrics.get(site,["—",line])
			if value_label.text!=str(pair[0]): value_label.text=str(pair[0])
			value_label.tooltip_text=str(pair[0])
			line=str(pair[1])
		if description.text!=line: description.text=line

static func _section_heading(parent: Control, number: String, title: String, detail: String) -> void:
	var row := HBoxContainer.new()
	row.custom_minimum_size.y = _px(parent,24)
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_theme_constant_override("separation", _px(parent,10))
	parent.add_child(row)
	_label(row, number, 14, ACCENT, true)
	_label(row, title, 19, INK, true)
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(spacer)
	_label(row, detail, 13, FAINT, true)

static func _mark(parent: Control,site: String,accent: Color,extent: int) -> void:
	var frame := PanelContainer.new()
	var mark_size := _px(parent,extent)
	frame.custom_minimum_size=Vector2(mark_size,mark_size)
	frame.size_flags_vertical=Control.SIZE_SHRINK_CENTER
	var skin := UI.surface(BG.lerp(accent,0.12),EDGE.lerp(accent,0.4),9)
	skin.set_content_margin_all(0)
	frame.add_theme_stylebox_override("panel",skin)
	parent.add_child(frame)
	var mark := TextureRect.new()
	mark.name="TextureRect"
	mark.texture=Art.icon(site,64)
	mark.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	mark.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	mark.custom_minimum_size=Vector2(mark_size,mark_size)
	frame.add_child(mark)

# Site tiles are a single native Button. Every descendant is decorative;
# containers, spacers and color rails must never intercept its pointer input.
static func _ignore_tile_decoration(node: Node) -> void:
	if node is Control:
		node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for child in node.get_children():
		_ignore_tile_decoration(child)


static func _tile(ui,parent: Control,entry: Array,primary: bool,card_size: Vector2,fields: Dictionary) -> void:
	var site := str(entry[0])
	var ru: bool=ui.ui_language=="ru"
	var accent := Color(str(START_COLORS.get(site,"#95a2b5")))
	var tile := Button.new()
	tile.name="StartSite_"+site
	tile.custom_minimum_size=card_size
	tile.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	tile.tooltip_text=str(entry[1])+" · "+str(entry[2] if ru else entry[3])
	tile.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
	tile.pressed.connect(Callable(ui.browser_shell,"open_site").bind(site))
	tile.add_theme_stylebox_override("normal",_tile_skin(accent))
	tile.add_theme_stylebox_override("hover",_tile_skin(accent,true))
	tile.add_theme_stylebox_override("pressed",_tile_skin(accent,true,true))
	var focus := UI.surface(Color.TRANSPARENT,accent,10)
	focus.draw_center=false
	focus.set_border_width_all(2)
	tile.add_theme_stylebox_override("focus",focus)
	parent.add_child(tile)
	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for edge in ["left","right","top","bottom"]: margin.add_theme_constant_override("margin_"+edge,_px(parent,14 if edge in ["left","right"] else 12))
	tile.add_child(margin)
	var content := VBoxContainer.new()
	content.add_theme_constant_override("separation",_px(parent,8))
	margin.add_child(content)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation",_px(parent,10))
	content.add_child(top)
	_mark(top,site,accent,44 if primary else 36)
	var words := VBoxContainer.new()
	words.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	words.add_theme_constant_override("separation",_px(parent,2))
	top.add_child(words)
	var title := _label(words,str(entry[1]),19 if primary else 17,INK,true)
	title.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
	title.tooltip_text=str(entry[1])
	var tag := _label(words,str(entry[4] if ru else entry[5]).to_upper(),11,accent,true)
	tag.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
	_label(top,"↗",18,accent,true)
	if primary:
		var divider := HSeparator.new()
		var rule := UI.surface(EDGE,EDGE,0)
		rule.set_content_margin_all(0)
		divider.add_theme_stylebox_override("separator",rule)
		content.add_child(divider)
		var values := HBoxContainer.new()
		values.add_theme_constant_override("separation",_px(parent,6))
		content.add_child(values)
		if site=="faceit":
			var badge := LevelBadge.make(int(ui.career.get("elo",650)),true,_px(parent,28))
			badge.name="StartFaceitLevel"
			values.add_child(badge)
			fields.badge=badge
		var value := _label(values,"—",23,INK,true)
		value.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		value.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
		fields.values[site]=value
	var description := _label(content,str(entry[2] if ru else entry[3]),13,MUTED,false,true)
	fields.tiles[site]=description
	description.set_meta("default_text",description.text)
	if primary:
		var footer := HBoxContainer.new()
		content.add_child(footer)
		var action := _label(footer,"Открыть площадку" if ru else "Open platform",11,accent,true)
		action.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		_label(footer,"→",15,accent,true)
	for child in tile.get_children(): _ignore_tile_decoration(child)
	UI.fit_anchored_button(tile,content,Vector2(_px(parent,28),_px(parent,24)))

# Reserved media entry: no browser route, signal, or gameplay implementation.
static func _media(parent: Control,width: float,ru: bool) -> void:
	var frame := PanelContainer.new()
	frame.name="StartMediaTwitch"
	frame.custom_minimum_size.y=_px(parent,94)
	frame.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	var skin := UI.surface(Color("#1c1929"),Color("#47375c"),10)
	skin.set_content_margin_all(0)
	frame.add_theme_stylebox_override("panel",skin)
	parent.add_child(frame)
	var inset := MarginContainer.new()
	for edge in ["left","right","top","bottom"]: inset.add_theme_constant_override("margin_"+edge,_px(parent,14))
	frame.add_child(inset)
	var row: BoxContainer=VBoxContainer.new() if width<560.0 else HBoxContainer.new()
	row.add_theme_constant_override("separation",_px(parent,13))
	inset.add_child(row)
	_mark(row,"twitch",Color("#bb91ff"),54)
	var copy := VBoxContainer.new()
	copy.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	copy.add_theme_constant_override("separation",_px(parent,4))
	row.add_child(copy)
	_label(copy,"Twitch",23,INK,true)
	_label(copy,"Стриминг  ·  Аудитория  ·  Медийная карьера" if ru else "Streaming · Audience · Media career",14,MUTED,false,true)
	var locked := Button.new()
	locked.name="TwitchLocked"
	locked.text="СКОРО   ·   Недоступно" if ru else "COMING SOON"
	locked.disabled=true
	locked.focus_mode=Control.FOCUS_NONE
	locked.mouse_default_cursor_shape=Control.CURSOR_ARROW
	locked.custom_minimum_size=Vector2(_px(parent,210 if width>=850 else 144),_px(parent,42))
	locked.size_flags_vertical=Control.SIZE_SHRINK_CENTER
	locked.tooltip_text="Медийная карьера пока недоступна."
	locked.add_theme_stylebox_override("disabled",UI.surface(Color("#272237"),Color("#4d4063"),7))
	locked.add_theme_color_override("font_disabled_color",Color("#b4a1cd"))
	locked.add_theme_font_size_override("font_size",_px(parent,13))
	row.add_child(locked)

# One layout calculation drives both construction and resize invalidation.
# Keep the approved larger-card proportions at Full HD independently of the
# window scale; quantize small changes so dragging a window does not thrash.
static func layout_spec(ui) -> Dictionary:
	var available := UI.workspace_size(ui,Vector2(40,150))
	var density := clampf(minf(4.0/3.0,minf(available.x/1450.0,available.y/720.0)),1.0,4.0/3.0)
	density=roundf(density*24.0)/24.0
	var design_width := available.x/density
	var primary_columns := 5 if design_width>=1300.0 else (3 if design_width>=780.0 else (2 if design_width>=460.0 else 1))
	var secondary_columns := 4 if design_width>=1100.0 else (2 if design_width>=460.0 else 1)
	return {"density":density,"width":design_width,"primary":primary_columns,"secondary":secondary_columns}

static func layout_band(ui) -> int:
	var spec := layout_spec(ui)
	var width := float(spec.width)
	var band := 0
	for boundary in [560.0,760.0,850.0,1100.0]:
		if width>=boundary: band+=1
	return roundi(float(spec.density)*24.0)*1000+int(spec.primary)*100+int(spec.secondary)*10+band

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

	var spec := layout_spec(ui)
	root.set_meta("start_page_density",float(spec.density))
	root.add_theme_constant_override("separation",_px(root,12))
	var design_width := float(spec.width)
	var primary_columns := int(spec.primary)
	var secondary_columns := int(spec.secondary)
	var primary_gap := 12
	var secondary_gap := 12
	# Let the grid distribute the real available width. Exact per-column minimums
	# computed from the viewport overflow when a scrollbar or outer margin appears.
	var primary_width := _px(root,170 if primary_columns>1 else 0)
	var secondary_width := _px(root,180 if secondary_columns>1 else 0)
	var hero_height := _px(root,158)
	var primary_height := _px(root,185)
	var secondary_height := _px(root,112)

	var fields := {"tiles":{},"values":{},"bars":{}}
	_hero(ui, root, hero_height, fields,design_width)

	_section_heading(root, "01", "Площадки" if ru else "Platforms", "05  /  ОСНОВНЫЕ" if ru else "05  /  CORE")
	var primary := _grid(root, primary_columns, primary_gap, 14)
	primary.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	for entry in PRIMARY:
		_tile(ui, primary, entry, true, Vector2(primary_width, primary_height), fields)

	_section_heading(root, "02", "Сервисы" if ru else "Services", "04  /  ДОПОЛНИТЕЛЬНЫЕ" if ru else "04  /  EXTRA")
	var secondary := _grid(root, secondary_columns, secondary_gap, 14)
	secondary.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	for entry in SECONDARY:
		_tile(ui, secondary, entry, false, Vector2(secondary_width, secondary_height), fields)

	_section_heading(root,"03","Медийность" if ru else "Media","01  /  В РАЗРАБОТКЕ" if ru else "01  /  IN DEVELOPMENT")
	_media(root,design_width,ru)
	var filler := Control.new()
	filler.size_flags_vertical=Control.SIZE_EXPAND_FILL
	root.add_child(filler)

	# The timer belongs to this page. Refresh text in place without rebuilding
	# buttons, losing keyboard focus or keeping a detached page alive.
	var timer := Timer.new()
	timer.wait_time = 1.0
	timer.timeout.connect(_refresh.bind(ui,root,fields))
	root.add_child(timer)
	timer.start()
	_refresh(ui,root,fields)
