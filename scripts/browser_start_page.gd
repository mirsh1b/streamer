extends RefCounted

const Art = preload("res://scripts/browser_site_art.gd")
const UI = preload("res://scripts/interface_ui.gd")
const INK := Color("#e8f0fa")
const MUTED := Color("#a5b6ca")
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

static func _label(parent: Control, value: String, extent: int, tint: Color, strong: bool=false) -> Label:
	var item := Label.new()
	item.text=value
	item.add_theme_font_size_override("font_size",extent)
	item.add_theme_color_override("font_color",tint)
	if strong: item.add_theme_font_override("font",UI.strong_font(UI.make_theme().default_font))
	item.mouse_filter=Control.MOUSE_FILTER_IGNORE
	parent.add_child(item)
	return item

static func _skin(accent: Color, hover: bool=false, down: bool=false) -> StyleBoxFlat:
	var skin := UI.surface(Color("#15212f").lerp(accent,0.12 if down else 0.075 if hover else 0.025),accent.darkened(0.35 if hover or down else 0.70),10)
	skin.border_width_top=2
	skin.set_content_margin_all(0)
	skin.shadow_color=Color(0,0,0,0.16)
	skin.shadow_size=3
	skin.shadow_offset=Vector2(0,2)
	return skin

static func _tile(ui,parent: Control,entry: Array,primary: bool,width: float) -> void:
	var site := str(entry[0])
	var ru: bool=ui.ui_language=="ru"
	var accent := Art.accent(site)
	var tile := Button.new()
	tile.name="StartSite_"+site
	tile.custom_minimum_size=Vector2(width,148 if primary else 102)
	tile.tooltip_text=str(entry[1])+" · "+str(entry[2] if ru else entry[3])
	tile.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
	tile.pressed.connect(Callable(ui.browser_shell,"open_site").bind(site))
	tile.add_theme_stylebox_override("normal",_skin(accent))
	tile.add_theme_stylebox_override("hover",_skin(accent,true))
	tile.add_theme_stylebox_override("pressed",_skin(accent,true,true))
	tile.add_theme_stylebox_override("hover_pressed",_skin(accent,true,true))
	var focus := UI.surface(Color.TRANSPARENT,accent,10)
	focus.draw_center=false
	focus.set_border_width_all(2)
	tile.add_theme_stylebox_override("focus",focus)
	parent.add_child(tile)
	var margin := MarginContainer.new()
	margin.mouse_filter=Control.MOUSE_FILTER_IGNORE
	tile.add_child(margin)
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for edge in ["left","right","top","bottom"]: margin.add_theme_constant_override("margin_"+edge,13)
	var content := VBoxContainer.new()
	content.mouse_filter=Control.MOUSE_FILTER_IGNORE
	content.add_theme_constant_override("separation",7 if primary else 3)
	margin.add_child(content)
	var line := HBoxContainer.new()
	line.mouse_filter=Control.MOUSE_FILTER_IGNORE
	line.add_theme_constant_override("separation",10)
	content.add_child(line)
	var mark := TextureRect.new()
	mark.texture=Art.icon(site,56 if primary else 40)
	mark.custom_minimum_size=Vector2(48,48) if primary else Vector2(34,34)
	mark.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	mark.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	mark.mouse_filter=Control.MOUSE_FILTER_IGNORE
	line.add_child(mark)
	var wordmark := _label(line,str(entry[1]),24 if primary else 18,INK,true)
	wordmark.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	wordmark.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	wordmark.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
	var arrow := _label(line,"↗",20,accent,true)
	arrow.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	if primary:
		_label(content,str(entry[4] if ru else entry[5]).to_upper(),13,accent,true)
	var desc := _label(content,str(entry[2] if ru else entry[3]),17 if primary else 16,MUTED)
	desc.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	# Signal-driven minimum sizing accounts for wrapped localized captions.
	UI.fit_anchored_button(tile,content,Vector2(26,26))
	wordmark.text_overrun_behavior=TextServer.OVERRUN_NO_TRIMMING

static func _flow(parent: Control) -> HFlowContainer:
	var flow := HFlowContainer.new()
	flow.alignment=FlowContainer.ALIGNMENT_CENTER
	flow.add_theme_constant_override("h_separation",12)
	flow.add_theme_constant_override("v_separation",12)
	parent.add_child(flow)
	return flow

static func build(ui,parent: Control) -> void:
	var ru: bool=ui.ui_language=="ru"
	var root := VBoxContainer.new()
	root.name="BrowserStartPage"
	root.add_theme_constant_override("separation",20)
	parent.add_child(root)
	var intro := VBoxContainer.new()
	intro.add_theme_constant_override("separation",5)
	root.add_child(intro)
	var kicker := _label(intro,"NEXT ROUND  /  BROWSER",15,Color("#819ab7"),true)
	kicker.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	var title := _label(intro,"Новая вкладка" if ru else "New tab",40,INK,true)
	title.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	var hint := _label(intro,"Выбери площадку, чтобы продолжить." if ru else "Choose a site to continue.",19,MUTED)
	hint.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	var main_heading := _label(root,"ПЛОЩАДКИ" if ru else "PLATFORMS",15,MUTED,true)
	main_heading.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	var primary := _flow(root)
	for entry in PRIMARY: _tile(ui,primary,entry,true,310)
	var line := HSeparator.new()
	line.add_theme_stylebox_override("separator",UI.surface(Color("#263749"),Color("#263749"),0))
	root.add_child(line)
	var secondary_heading := _label(root,"СЕРВИСЫ" if ru else "SERVICES",15,MUTED,true)
	secondary_heading.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	var secondary := _flow(root)
	for entry in SECONDARY: _tile(ui,secondary,entry,false,264)
	var tools := _flow(root)
	for entry in [["CALENDAR","Календарь","Calendar"],["MENU","Настройки","Settings"]]:
		var button: Button=ui._button(str(entry[1] if ru else entry[2]),Callable(ui,"_open_career_page").bind(str(entry[0])),false)
		button.custom_minimum_size=Vector2(150,38)
		button.add_theme_font_size_override("font_size",17)
		tools.add_child(button)
