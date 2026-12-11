extends RefCounted

const ViewportFit = preload("res://scripts/ui_viewport_fit.gd")
const Identity = preload("res://scripts/dm_visual_identity.gd")
const LoadoutArt = preload("res://scripts/dm_loadout_art.gd")
const ProfileHover = preload("res://scripts/profile_hover.gd")

const AgeUI = preload("res://scripts/player_age_ui.gd")
const World = preload("res://scripts/faceit_world.gd")
const UISizes = preload("res://scripts/interface_ui.gd")
const LevelBadge = preload("res://scripts/faceit_level_badge.gd")
const DM = preload("res://scripts/cybershoke.gd")
const DuelStats = preload("res://scripts/dm_duel_stats.gd")
const ProgressUI = preload("res://scripts/dm_progress_ui.gd")
const CareerDM = preload("res://scripts/dm_career.gd")
const Moderation = preload("res://scripts/faceit_moderation.gd")
const Dates = preload("res://scripts/career_dates.gd")
const CareerChart = preload("res://scripts/dm_progress_chart.gd")
const SharedSkin = preload("res://scripts/interface_ui.gd")
const Art = preload("res://scripts/visual_assets.gd")
const Rules = preload("res://scripts/faceit_rules.gd")
const Calendar = preload("res://scripts/career_calendar.gd")
const Attributes = preload("res://scripts/player_attributes.gd")
const Form = preload("res://scripts/player_form.gd")
const Contracts = preload("res://scripts/career_contract_data.gd")
const BG := Color("#090e1b")
const PANEL := Color("#0e1728")
const ALT := Color("#1b263b")
const EDGE := Color("#34445f")
const PURPLE := Color("#c59bff")
const WHITE := Color("#f3f6ff")
const MUTED := Color("#b5c2d5")
const GREEN := Color("#25efcf")
static var cached_theme: Theme

static func localize(ui, ru: String, en: String) -> String:
	return ru if ui.ui_language=="ru" else en

static func style(fill: Color, edge: Color = EDGE, pad: int = 8) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = fill
	s.border_color = edge
	s.set_border_width_all(1)
	s.set_corner_radius_all(7)
	s.content_margin_left = pad
	s.content_margin_right = pad
	s.content_margin_top = pad
	s.content_margin_bottom = pad
	return s

static func platform_theme() -> Theme:
	if cached_theme!=null:
		return cached_theme
	var t := Theme.new()
	t.default_font_size = UISizes.FONT_BODY
	t.default_font = UISizes.make_theme().default_font
	SharedSkin.apply_control_skin(t,BG,ALT,EDGE,PURPLE,WHITE,MUTED)
	for kind in ["Button","OptionButton"]:
		t.set_stylebox("normal",kind,style(ALT))
		t.set_stylebox("hover",kind,style(Color("#31283f"),PURPLE))
		t.set_stylebox("pressed",kind,style(Color("#392c55"),PURPLE))
		t.set_stylebox("disabled",kind,style(PANEL))
		t.set_color("font_color",kind,WHITE)
		t.set_color("font_disabled_color",kind,MUTED)
	t.set_color("font_color","Label",WHITE)
	t.set_stylebox("panel","PanelContainer",style(PANEL))
	t.set_stylebox("panel","Tree",style(BG,EDGE,3))
	t.set_constant("v_separation","Tree",2)
	t.set_stylebox("background","ProgressBar",style(ALT,ALT,0))
	t.set_stylebox("fill","ProgressBar",style(PURPLE,PURPLE,0))
	cached_theme = t
	return t

static func label(value: String, size: int = 14, color: Color = WHITE, wrap: bool = false) -> Label:
	var l := Label.new()
	l.text = value
	l.add_theme_font_size_override("font_size",maxi(UISizes.compact_font(size),14 if wrap else 13))
	l.add_theme_color_override("font_color",color)
	if wrap:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	else:
		l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		l.clip_text = true
		l.tooltip_text=value
	return l

static func server_strong(value: String, size: int, tint: Color=WHITE, wrap: bool=false) -> Label:
	var l := label(value,size,tint,wrap)
	l.add_theme_font_override("font",UISizes.strong_font(UISizes.make_theme().default_font))
	return l

# Cached existing vector icons, no per-frame drawing or extra asset loads.
static func server_icon(parent: Control,key: String,tint: Color,dimension: int=20) -> TextureRect:
	var icon := TextureRect.new()
	icon.texture=Art.nav_icon(key)
	icon.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.custom_minimum_size=Vector2(dimension,dimension)
	icon.size_flags_vertical=Control.SIZE_SHRINK_CENTER
	icon.modulate=tint
	icon.mouse_filter=Control.MOUSE_FILTER_IGNORE
	parent.add_child(icon)
	return icon

static func server_button_skin(b: Button,primary: bool) -> void:
	var fill := Color("#13dfc1") if primary else Color("#1a2639")
	var edge := Color("#39ffe2") if primary else Color("#394b65")
	var normal := style(fill,edge,7)
	normal.set_corner_radius_all(9)
	normal.shadow_color=Color(0.06,0.93,0.79,0.24) if primary else Color.TRANSPARENT
	normal.shadow_size=5 if primary else 0
	var hover := style(Color("#60ffe7") if primary else Color("#2a3a50"),edge.lightened(0.12),7)
	hover.set_corner_radius_all(9)
	var pressed := style(Color("#0ab89e") if primary else Color("#25354c"),edge,7)
	pressed.set_corner_radius_all(9)
	b.add_theme_stylebox_override("normal",normal)
	b.add_theme_stylebox_override("hover",hover)
	b.add_theme_stylebox_override("pressed",pressed)
	b.add_theme_stylebox_override("hover_pressed",pressed)
	b.add_theme_stylebox_override("disabled",style(Color("#141d2b"),Color("#2b384d"),7))
	for state in ["font_color","font_hover_color","font_pressed_color","font_hover_pressed_color","font_focus_color"]:
		b.add_theme_color_override(state,Color("#06211f") if primary else WHITE)
	b.add_theme_color_override("font_disabled_color",Color("#9aacc3"))
	b.add_theme_font_override("font",UISizes.strong_font(UISizes.make_theme().default_font))
	b.add_theme_font_size_override("font_size",19 if primary else 15)
	b.custom_minimum_size.y=44 if primary else 38
	b.icon=Art.nav_icon("AIM" if primary else "ROSTER")
	b.add_theme_constant_override("icon_max_width",20)
	for state in ["icon_normal_color","icon_hover_color","icon_pressed_color","icon_focus_color"]:
		b.add_theme_color_override(state,Color("#06211f") if primary else Color("#c4d2e7"))

static func stack(parent: Control, gap: int = 6) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation",gap)
	parent.add_child(v)
	return v

static func row(parent: Control, gap: int = 8) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation",gap)
	parent.add_child(h)
	return h

static func panel(parent: Control, title: String = "", edge: Color = EDGE) -> VBoxContainer:
	var box := PanelContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var card := style(PANEL,edge.lerp(PURPLE,0.22) if not title.is_empty() else edge,10)
	if not title.is_empty(): card.border_width_left=3
	box.add_theme_stylebox_override("panel",card)
	parent.add_child(box)
	var v := stack(box)
	if not title.is_empty():
		var header := HBoxContainer.new()
		header.add_theme_constant_override("separation",7)
		v.add_child(header)
		var marker := ColorRect.new()
		marker.color=edge.lerp(PURPLE,0.6)
		marker.custom_minimum_size=Vector2(7,7)
		marker.size_flags_vertical=Control.SIZE_SHRINK_CENTER
		marker.mouse_filter=Control.MOUSE_FILTER_IGNORE
		header.add_child(marker)
		var heading := label(title,17,WHITE,true)
		heading.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		header.add_child(heading)
		v.add_child(HSeparator.new())
	return v

static func action(parent: Control, title: String, callback: Callable, key: String = "", primary: bool = false) -> Button:
	var b := Button.new()
	b.name = key if not key.is_empty() else "Action"
	b.text = title
	b.custom_minimum_size.y = UISizes.BUTTON_HEIGHT
	b.clip_text = true
	b.tooltip_text = title
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if primary:
		b.add_theme_stylebox_override("normal",style(Color("#6544b0"),PURPLE))
		b.add_theme_stylebox_override("hover",style(Color("#704bc0"),PURPLE))
		var pressed := style(Color("#53368e"),PURPLE)
		b.add_theme_stylebox_override("pressed",pressed)
		b.add_theme_stylebox_override("hover_pressed",pressed)
		for state in ["font_color","font_hover_color","font_pressed_color","font_hover_pressed_color","font_focus_color"]:
			b.add_theme_color_override(state,WHITE)
	b.pressed.connect(callback)
	parent.add_child(b)
	return b

static func style_name(ui, style_id: String) -> String:
	return str({"BALANCED":localize(ui,"Смешанный","Balanced"),"TAP":localize(ui,"Тапы / HS","Taps / HS"),"SPRAY":localize(ui,"Контроль спрея","Spray control"),"FLICK":localize(ui,"Флики / реакция","Flicks / reaction"),"MOVEMENT":localize(ui,"Стрейф / стоп","Strafe / stop")}.get(style_id,style_id))

static func skill_name(ui, key: String) -> String:
	return str({"aim":localize(ui,"Аим","Aim"),"reaction":localize(ui,"Реакция","Reaction"),"spray":localize(ui,"Спрей","Spray"),"movement":localize(ui,"Движение","Movement"),"crosshair":localize(ui,"Прицел","Crosshair")}.get(key,key))

static func _why(ui, reason: String) -> String:
	return str({"ENERGY":localize(ui,"Нет энергии. Нужен отдых.","No energy. Rest first."),"FATIGUE":localize(ui,"Слишком высокая усталость.","Too fatigued. Rest first."),"CLUB":localize(ui,"Скоро матч клуба.","Club match soon."),"INJURED":localize(ui,"Травма. Нужен отдых.","Injured. Rest first.")}.get(reason,""))

static func membership_color(plan: String) -> Color:
	match plan:
		"PREMIUM": return Color("#bda2ff")
		"ELITE": return Color("#ffcf83")
		"PRO": return Color("#72e4cf")
	return Color("#a4a8ba")

static func membership_fill(plan: String) -> Color:
	match plan:
		"PREMIUM": return Color("#312344")
		"ELITE": return Color("#3d2c19")
		"PRO": return Color("#123b37")
	return Color("#282a34")

static func membership_badge(parent: Control,plan: String) -> Label:
	var badge := label("CYBERSHOKE  "+plan,20,membership_color(plan))
	badge.name="DMBadge_"+plan
	badge.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	badge.add_theme_stylebox_override("normal",style(membership_fill(plan),membership_color(plan),5))
	parent.add_child(badge)
	return badge

static func build(ui,sync_roster: bool = true) -> void:
	var c: Dictionary = ui.career
	var s := DM.state(c)
	if sync_roster: DM.sync(c,DM.stamp(c),ui.party_ids)
	var root: VBoxContainer = ui.page_container
	root.theme = platform_theme()
	# One wrapping platform header, like the reference. All existing routes remain.
	var top := HFlowContainer.new()
	top.name="DMPlatformHeader"
	top.add_theme_constant_override("h_separation",10)
	top.add_theme_constant_override("v_separation",5)
	root.add_child(top)
	var brand := row(top,7)
	brand.size_flags_vertical=Control.SIZE_SHRINK_CENTER
	Identity.mark(brand)
	var title := server_strong("CYBERSHOKE",22,WHITE)
	title.clip_text=false
	title.text_overrun_behavior=TextServer.OVERRUN_NO_TRIMMING
	brand.add_child(title)
	var items := [["SERVERS",localize(ui,"Серверы","Servers")],["RECORDS",localize(ui,"Рекорды","Records")],["PERSONAL",localize(ui,"Моя статистика","My stats")],["ANALYTICS",localize(ui,"Аналитика","Analytics")],["PROFILES",localize(ui,"Профили DM","DM profiles")],["SEASON",localize(ui,"Рейтинг","Ranking")],["COACH","COACH"],["SUBSCRIPTIONS",localize(ui,"Подписки","Subscriptions")]]
	for info in items:
		var b := _nav_button(ui,top,info)
		b.disabled=ui.activity_busy
	var development := action(top,localize(ui,"Навыки и форма ↗","Skills & condition ↗"),Callable(ui,"_open_career_page").bind("TRAINING"),"DMDevelopment")
	development.disabled=ui.activity_busy or ui.match_busy
	var plan := server_strong("",14,membership_color(DM.status(c)))
	plan.name = "DMPlan"
	plan.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	plan.custom_minimum_size.x = 195
	plan.size_flags_vertical=Control.SIZE_SHRINK_CENTER
	plan.add_theme_stylebox_override("normal",style(membership_fill(DM.status(c)),membership_color(DM.status(c)),5))
	top.add_child(plan)
	root.add_child(HSeparator.new())
	if ui.dm_tab=="PROFILES":
		_build_platform_profile(ui,root,s)
	elif ui.dm_tab=="SEASON":
		_build_season(ui,root,s)
	elif ui.dm_tab=="COACH":
		_build_coach(ui,root,s)
	elif ui.dm_tab=="RECORDS":
		_build_records(ui,root)
	elif ui.dm_tab=="PERSONAL":
		_build_personal(ui,root,s)
	elif ui.dm_tab=="ANALYTICS":
		_build_duel_analytics(ui,root)
	elif ui.dm_tab=="SUBSCRIPTIONS":
		_build_subscriptions(ui,root)
	else:
		_build_servers(ui,root,s)
	refresh(ui)

static func _nav_button(ui,parent: Control,info: Array) -> Button:
	var selected: bool=ui.dm_tab==info[0]
	var b := action(parent,str(info[1]),Callable(ui,"_dm_tab").bind(str(info[0])),"DMTab_"+str(info[0]))
	b.size_flags_horizontal=Control.SIZE_FILL
	b.custom_minimum_size.y=36
	b.add_theme_font_size_override("font_size",15)
	b.add_theme_font_override("font",UISizes.strong_font(UISizes.make_theme().default_font))
	var key: String={"SERVERS":"AIM","RECORDS":"LADDER","PERSONAL":"STATS","ANALYTICS":"STATS","PROFILES":"ROSTER","SEASON":"LADDER","COACH":"TRAINING","SUBSCRIPTIONS":"CAREER"}.get(str(info[0]),"AIM")
	b.icon=Art.nav_icon(key,selected)
	b.add_theme_constant_override("icon_max_width",18)
	b.add_theme_constant_override("h_separation",5)
	var font := b.get_theme_font("font")
	b.custom_minimum_size.x=ceili(font.get_string_size(b.text,HORIZONTAL_ALIGNMENT_LEFT,-1,15).x+42)
	var skin := style(Color("#30234f") if selected else Color("#090e1b"),Color("#7952c0") if selected else Color("#090e1b"),5)
	skin.border_width_bottom=2 if selected else 0
	skin.set_corner_radius_all(8)
	if selected:
		skin.shadow_color=Color(0.49,0.26,0.95,0.28)
		skin.shadow_size=3
	b.add_theme_stylebox_override("normal",skin)
	b.add_theme_stylebox_override("hover",style(Color("#25243d"),PURPLE,5))
	b.add_theme_color_override("font_color",WHITE if selected else MUTED)
	b.add_theme_color_override("icon_normal_color",PURPLE if selected else MUTED)
	return b

static func _build_servers(ui,root: Control,s: Dictionary) -> void:
	var active: Dictionary = s["session"]
	var connected := not active.is_empty()
	var available_width: float=ui.page_scroll.size.x-32.0 if is_instance_valid(ui.page_scroll) and ui.page_scroll.size.x>100.0 else ui.get_viewport_rect().size.x
	var server_row: BoxContainer=HBoxContainer.new() if available_width>=880.0 else VBoxContainer.new()
	server_row.add_theme_constant_override("separation",8)
	root.add_child(server_row)
	for i in range(DM.MAPS.size()):
		var selected: bool = ui.dm_server==i
		var card := studio_panel(server_row,Color("#233041") if selected else PANEL,GREEN if selected else EDGE,6)
		card.add_theme_constant_override("separation",3)
		var frame := card.get_parent() as PanelContainer
		var tile_skin := style(Color("#0c2731") if selected else Color("#10192b"),Color("#21e6d3") if selected else Color("#364761"),7)
		tile_skin.set_corner_radius_all(9)
		tile_skin.border_width_left=2 if selected else 1
		frame.add_theme_stylebox_override("panel",tile_skin)
		var tile := row(card,8)
		if available_width>=1220.0 or server_row is VBoxContainer:
			var thumbnail := Identity.plate(tile,str(DM.MAPS[i]),selected)
			var map_texture := Art.map_art(str(DM.MAPS[i]))
			if map_texture!=null:
				thumbnail.texture=map_texture
				thumbnail.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_COVERED
			thumbnail.custom_minimum_size=Vector2(100,65)
		var body := stack(tile,3)
		var headline := row(body,4)
		var map_title := server_strong(str(DM.MAPS[i]).capitalize(),20,WHITE)
		map_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		map_title.custom_minimum_size.x=ceili(map_title.get_theme_font("font").get_string_size(map_title.text,HORIZONTAL_ALIGNMENT_LEFT,-1,20).x+4.0)
		headline.add_child(map_title)
		var count := label("",15,GREEN)
		count.name = "DMCount%d"%i
		count.custom_minimum_size.x = 114
		count.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		headline.add_child(count)
		var seats := row(body,2)
		seats.name = "DMSeats%d"%i
		seats.tooltip_text = localize(ui,"18 обычных + 2 резервных места","18 public + 2 reserve seats")
		for slot in range(DM.CAPACITY):
			var cell := ColorRect.new()
			cell.custom_minimum_size = Vector2(0,3)
			cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			cell.mouse_filter = Control.MOUSE_FILTER_IGNORE
			seats.add_child(cell)
		var access := label("",14,Color("#bfcee0"),false)
		access.mouse_filter=Control.MOUSE_FILTER_STOP
		access.name = "DMAccess%d"%i
		var metrics := label("",14,Color("#bfcee0"),false)
		metrics.name = "DMMetrics%d"%i
		metrics.mouse_filter=Control.MOUSE_FILTER_STOP
		body.add_child(metrics)
		var footer := row(body,4)
		access.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		footer.add_child(access)
		var b := action(footer,localize(ui,"✓ Выбран","✓ Selected") if selected else localize(ui,"Открыть ›","Open ›"),Callable(ui,"_dm_select").bind(i),"DMServer%d"%i,selected)
		b.size_flags_horizontal=Control.SIZE_FILL
		b.custom_minimum_size.x=100
		b.custom_minimum_size.y = 30
		b.add_theme_font_size_override("font_size",14)
		var tile_button := style(Color("#12372d") if selected else ALT,Color("#21f47b") if selected else EDGE,3)
		tile_button.set_corner_radius_all(14)
		b.add_theme_stylebox_override("normal",tile_button)
		b.add_theme_stylebox_override("disabled",tile_button)
		b.add_theme_color_override("font_disabled_color",Color("#b2ffd0") if selected else MUTED)
		b.disabled = ui.activity_busy or selected
	var columns: BoxContainer = HBoxContainer.new() if available_width>=1250.0 else VBoxContainer.new()
	columns.add_theme_constant_override("separation",10)
	columns.name = "DMMainColumns"
	root.add_child(columns)
	var roster := panel(columns)
	(roster.get_parent() as Control).size_flags_stretch_ratio = 1.73
	var roster_skin := style(Color("#0b1220"),Color("#354661"),8)
	roster_skin.set_corner_radius_all(12)
	(roster.get_parent() as PanelContainer).add_theme_stylebox_override("panel",roster_skin)
	roster.add_theme_constant_override("separation",3)
	var roster_header := row(roster,6)
	var roster_title := server_strong(str(DM.MAPS[ui.dm_server]).to_upper()+"  /  "+("LIVE" if connected else localize(ui,"СОСТАВ","ROSTER")),17,WHITE)
	roster_title.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	roster_header.add_child(roster_title)
	if connected:
		var live_chip := label(localize(ui,"● В ИГРЕ","● LIVE"),11,Color("#4deba6"))
		live_chip.add_theme_stylebox_override("normal",style(Color("#102f2d"),Color("#1c6b59"),3))
		roster_header.add_child(live_chip)
	var roster_spacer := Control.new()
	roster_spacer.custom_minimum_size.x=4
	roster_header.add_child(roster_spacer)
	var sorting := OptionButton.new()
	sorting.name = "DMRosterSort"
	sorting.add_item(localize(ui,"Убийства / K","Kills / K"))
	sorting.add_item(localize(ui,"ELO ↓","ELO ↓"))
	sorting.add_item(localize(ui,"ELO ↑","ELO ↑"))
	sorting.add_item("K/D ↓")
	sorting.add_item("K/D ↑")
	sorting.set_item_disabled(3,not connected)
	sorting.set_item_disabled(4,not connected)
	sorting.select(clampi(int(ui.get_meta("dm_roster_sort",1)),0,4))
	sorting.add_theme_font_size_override("font_size",15)
	for kind in ["normal","hover","pressed"]:
		sorting.add_theme_stylebox_override(kind,style(ALT,EDGE,3))
	roster_header.add_child(sorting)
	sorting.item_selected.connect(func(index: int):
		ui.set_meta("dm_roster_sort",index)
		refresh(ui))
	# Stable column IDs: rank, player, weapon, ELO, level, live metrics, membership.
	var tree := _table(roster,["#",localize(ui,"Игрок","Player"),localize(ui,"Оружие","Weapon"),"ELO",localize(ui,"Ур.","Lvl")]+(["K","D","K/D","HS%"] if connected else [])+[localize(ui,"Статус","Status")],"DMScoreboard",0)
	tree.add_theme_font_size_override("font_size",16)
	tree.add_theme_font_size_override("title_button_font_size",15)
	tree.add_theme_font_override("title_button_font",UISizes.strong_font(UISizes.make_theme().default_font))
	tree.add_theme_constant_override("v_separation",4)
	tree.add_theme_constant_override("h_separation",5)
	tree.add_theme_color_override("title_button_color",Color("#cfdef0"))
	var table_skin := style(Color("#0b1220"),EDGE,2)
	table_skin.set_border_width_all(0)
	tree.add_theme_stylebox_override("panel",table_skin)
	var header_skin := style(Color("#1c293f"),Color("#314564"),5)
	header_skin.set_border_width_all(0)
	header_skin.set_corner_radius_all(2)
	for kind in ["title_button_normal","title_button_hover","title_button_pressed"]:
		tree.add_theme_stylebox_override(kind,header_skin)
	tree.add_theme_constant_override("draw_guides",0)
	# Size for the maximum roster, not the current occupancy. The board
	# never jumps when someone joins or leaves the server.
	var line_height := maxi(29,ceili(tree.get_theme_font("font").get_height(16)))
	# Reserve a stable 16-row viewport; remaining seats are accessible by scrolling.
	# This avoids pushing training controls below the fold on small screens.
	var visible_rows := mini(DM.CAPACITY,clampi(floori((ui.page_scroll.size.y*0.58-32.0)/float(line_height+4)),6,16))
	tree.custom_minimum_size.y = visible_rows*(line_height+4)+32
	tree.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	tree.set_column_title_alignment(1,HORIZONTAL_ALIGNMENT_LEFT)
	tree.set_column_title_alignment(2,HORIZONTAL_ALIGNMENT_LEFT)
	# Keep room for the larger artwork and full weapon name at 720p too.
	tree.set_column_custom_minimum_width(2,146 if ui.get_viewport_rect().size.x>=1450 else 126)
	tree.select_mode=Tree.SELECT_ROW
	ProfileHover.attach_tree(tree,1,GREEN,true)
	tree.item_mouse_selected.connect(func(_position: Vector2, mouse_button: int):
		if mouse_button!=MOUSE_BUTTON_LEFT: return
		var selected := tree.get_selected()
		if selected!=null:
			ui.call_deferred("_dm_open_platform_profile",str(selected.get_metadata(0))))
	tree.item_activated.connect(func():
		var selected := tree.get_selected()
		if selected!=null: ui.call_deferred("_dm_open_platform_profile",str(selected.get_metadata(0))))
	tree.column_title_clicked.connect(func(column: int, mouse_button: int):
		if mouse_button!=MOUSE_BUTTON_LEFT: return
		if column==3:
			var mode := 2 if int(ui.get_meta("dm_roster_sort",1))==1 else 1
			ui.set_meta("dm_roster_sort",mode)
			sorting.select(mode)
			refresh(ui)
		elif connected and column==5:
			ui.set_meta("dm_roster_sort",0)
			sorting.select(0)
			refresh(ui)
		elif connected and column==7:
			var mode := 4 if int(ui.get_meta("dm_roster_sort",1))==3 else 3
			ui.set_meta("dm_roster_sort",mode)
			sorting.select(mode)
			refresh(ui))
	var wide: bool = available_width>=1450.0
	for i in range(tree.columns):
		tree.set_column_expand(i,i==1)
		var width := 36
		if i==0: width=58 if wide else 48
		elif i==1: width=152 if wide else 106
		elif i==2: width=154 if wide else 112
		elif i==3: width=64 if wide else 56
		elif i==4: width=38 if wide else 34
		elif i==tree.columns-1: width=86 if wide else 74
		elif i==7 or i==8: width=55 if wide else 48
		tree.set_column_custom_minimum_width(i,width)
	var info := label("",14,Color("#bfcee0"),true)
	info.name = "DMRosterInfo"
	roster.add_child(info)
	var control := panel(columns)
	(control.get_parent() as Control).size_flags_stretch_ratio = 1.0
	var training_skin := style(Color("#0c1525"),Color("#5c568e"),10)
	training_skin.set_corner_radius_all(12)
	training_skin.shadow_size=4
	training_skin.shadow_color=Color(0.46,0.3,0.93,0.16)
	(control.get_parent() as PanelContainer).add_theme_stylebox_override("panel",training_skin)
	control.add_theme_constant_override("separation",6)
	var training_header := row(control,8)
	server_icon(training_header,"AIM",PURPLE,25)
	var heading := server_strong(localize(ui,"ТРЕНИРОВКА / СНАРЯЖЕНИЕ","TRAINING / LOADOUT"),20,WHITE,true)
	heading.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	training_header.add_child(heading)
	control.add_child(HSeparator.new())
	var status := server_strong("",17,GREEN,true)
	status.name = "DMStatus"
	control.add_child(status)
	var loadout := stack(control,4)
	var showcase := PanelContainer.new()
	showcase.name="DMWeaponShowcase"
	showcase.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	var showcase_skin := style(Color("#0a2530"),Color("#1cb7a9"),8)
	showcase_skin.set_corner_radius_all(8)
	showcase.add_theme_stylebox_override("panel",showcase_skin)
	loadout.add_child(showcase)
	var lighting := TextureRect.new()
	lighting.name="DMWeaponGlow"
	lighting.texture=LoadoutArt.glow(ui.dm_weapon)
	lighting.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	lighting.stretch_mode=TextureRect.STRETCH_SCALE
	lighting.mouse_filter=Control.MOUSE_FILTER_IGNORE
	showcase.add_child(lighting)
	var exhibit := row(showcase,6)
	var identity := VBoxContainer.new()
	identity.custom_minimum_size.x=118
	identity.size_flags_vertical=Control.SIZE_SHRINK_CENTER
	identity.add_theme_constant_override("separation",2)
	exhibit.add_child(identity)
	identity.add_child(label("LOADOUT / DM",13,Color("#bfcee0")))
	var category := label("",14,GREEN)
	category.name="DMWeaponCategory"
	identity.add_child(category)
	var display_name := server_strong(ui.dm_weapon,27,WHITE,true)
	display_name.name="DMWeaponName"
	identity.add_child(display_name)
	var preview := TextureRect.new()
	preview.name="DMWeaponPreview"
	preview.texture=LoadoutArt.texture(ui.dm_weapon)
	preview.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	preview.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	preview.custom_minimum_size=Vector2(0,100)
	preview.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	preview.mouse_filter=Control.MOUSE_FILTER_IGNORE
	exhibit.add_child(preview)
	var selectors := row(loadout,5)
	var weapon := OptionButton.new()
	weapon.clip_text = true
	weapon.name = "DMWeapon"
	weapon.custom_minimum_size.y=34
	weapon.add_theme_font_size_override("font_size",15)
	weapon.add_theme_constant_override("icon_max_width",38)
	weapon.get_popup().add_theme_constant_override("icon_max_width",56)
	weapon.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for w in DM.WEAPONS:
		weapon.add_icon_item(LoadoutArt.icon(str(w)),str(w))
	weapon.select(DM.WEAPONS.find(ui.dm_weapon))
	weapon.item_selected.connect(Callable(ui,"_dm_weapon_changed"))
	selectors.add_child(weapon)
	var style_picker := OptionButton.new()
	style_picker.clip_text = true
	style_picker.name = "DMStyle"
	style_picker.custom_minimum_size.y=34
	style_picker.add_theme_font_size_override("font_size",15)
	style_picker.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var choices := DM.styles(ui.dm_weapon)
	for x in choices:
		style_picker.add_item(style_name(ui,str(x)))
	style_picker.select(maxi(0,choices.find(ui.dm_style)))
	style_picker.item_selected.connect(Callable(ui,"_dm_style_changed"))
	selectors.add_child(style_picker)
	weapon.disabled = ui.dm_waiting
	style_picker.disabled = ui.dm_waiting
	ProgressUI.duration(ui,control,connected)
	var condition_row := row(control,10)
	var energy_column := stack(condition_row,3)
	var fatigue_column := stack(condition_row,3)
	var energy_header := row(energy_column,5)
	server_icon(energy_header,"TRAINING",GREEN,16)
	var energy := server_strong("",15,GREEN)
	energy.name = "DMEnergy"
	energy.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	energy_header.add_child(energy)
	var fatigue_header := row(fatigue_column,5)
	server_icon(fatigue_header,"STATS",Color("#ffb06c"),16)
	var fatigue := server_strong("",15,Color("#ffb06c"))
	fatigue.name="DMFatigue"
	fatigue.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	fatigue_header.add_child(fatigue)
	var bar := ProgressBar.new()
	bar.name = "DMEnergyBar"
	bar.max_value = 100
	bar.show_percentage = false
	bar.custom_minimum_size.y = 8
	bar.add_theme_stylebox_override("fill",style(GREEN,GREEN,0))
	energy_column.add_child(bar)
	var fatigue_bar := ProgressBar.new()
	fatigue_bar.name="DMFatigueBar"
	fatigue_bar.max_value=100
	fatigue_bar.step=0.0
	fatigue_bar.show_percentage=false
	fatigue_bar.custom_minimum_size.y=8
	fatigue_bar.add_theme_stylebox_override("fill",style(Color("#e9ad83"),Color("#e9ad83"),0))
	fatigue_column.add_child(fatigue_bar)
	var session_box := studio_panel(control,Color("#101a2d"),Color("#40516c"),9)
	var session_skin := (session_box.get_parent() as PanelContainer).get_theme_stylebox("panel") as StyleBoxFlat
	if session_skin!=null: session_skin.set_corner_radius_all(10)
	var stats := label("",15,Color("#c5d5e8"),true)
	stats.name = "DMSessionStats"
	session_box.add_child(stats)
	var numbers := row(session_box,6)
	for key in ["K","D","K/D","HS%"]:
		var cell := stack(numbers,1)
		cell.add_child(label(key,14,Color("#bfcee0")))
		var value := server_strong("—",28,GREEN if key=="K/D" else WHITE)
		value.name="DMLiveValue"+key.replace("/","").replace("%","")
		cell.add_child(value)
	var rhythm_line := row(control,6)
	rhythm_line.name="DMRhythmLine"
	server_icon(rhythm_line,"FACEIT",Color("#ff8b9b"),16)
	var rhythm := server_strong("",14,Color("#d0baff"),true)
	rhythm.name = "DMRhythm"
	rhythm.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	rhythm_line.add_child(rhythm)
	var warmup_line := row(control,6)
	server_icon(warmup_line,"TRAINING",GREEN,16)
	var readiness := server_strong("",14,GREEN,true)
	readiness.name = "DMWarmup"
	readiness.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	warmup_line.add_child(readiness)
	var skill_row := row(control,5)
	for i in range(3):
		var cell := PanelContainer.new()
		cell.name="DMSkillCell%d"%i
		cell.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		var skin := style(Color("#0b252a"),Color("#206e68"),7)
		skin.set_corner_radius_all(9)
		cell.add_theme_stylebox_override("panel",skin)
		skill_row.add_child(cell)
		var skill_line := row(cell,6)
		server_icon(skill_line,["AIM","STATS","FACEIT"][i],GREEN,20)
		var inner := stack(skill_line,1)
		var skill := label("",14,Color("#bfcee0"))
		skill.name="DMSkillTitle%d"%i
		inner.add_child(skill)
		var value := server_strong("",21,GREEN)
		value.name="DMSkillValue%d"%i
		inner.add_child(value)
	var gains_line := row(control,6)
	server_icon(gains_line,"STATS",Color("#bfcee0"),16)
	var gains := label("",14,Color("#bfcee0"),true)
	gains.name = "DMGains"
	gains.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	gains_line.add_child(gains)
	var notice := label(str(ui.dm_notice),14,Color("#bfcee0"),true)
	notice.name = "DMNotice"
	control.add_child(notice)
	if connected or ui.dm_waiting:
		var leave := studio_button(control,localize(ui,"Покинуть сервер","Leave server") if connected else localize(ui,"Отменить очередь","Cancel queue"),Callable(ui,"_dm_leave"),"DMLeave",true)
		server_button_skin(leave,true)
	else:
		var play := studio_button(control,localize(ui,"Подключиться","Connect"),Callable(ui,"_dm_enter").bind(false),"DMJoin",true)
		server_button_skin(play,true)
		play.disabled = not DM.reason(ui.career).is_empty() or ui.match_busy
		SharedSkin.set_button_hint(play,ui._t("Finish the current activity first.") if ui.match_busy else _why(ui,DM.reason(ui.career)))
		var pro := action(control,localize(ui,"К про-игроку · ELITE","Join a pro · ELITE"),Callable(ui,"_dm_enter").bind(true),"DMJoinPro")
		server_button_skin(pro,false)
		pro.disabled = DM.tier(ui.career)!="ELITE" or not DM.reason(ui.career).is_empty() or ui.match_busy
		SharedSkin.set_button_hint(pro,ui._t("Finish the current activity first.") if ui.match_busy else localize(ui,"Требуется тариф ELITE.","ELITE membership required.") if DM.tier(ui.career)!="ELITE" else _why(ui,DM.reason(ui.career)))
	# Optional drill details belong below the full roster, never above it.
	_program_card(ui,root,s)

static func _table(parent: Control,headers: Array,key: String,height: int) -> Tree:
	var tree := Tree.new()
	tree.name = key
	tree.columns = headers.size()
	tree.column_titles_visible = true
	tree.hide_root = true
	tree.custom_minimum_size.y = height
	tree.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for i in range(headers.size()):
		tree.set_column_title(i,str(headers[i]))
		tree.set_column_title_alignment(i,HORIZONTAL_ALIGNMENT_LEFT if i==0 else HORIZONTAL_ALIGNMENT_CENTER)
	parent.add_child(tree)
	return tree

# No kills means no observed headshot percentage; do not imply zero accuracy.
static func _live_hs(stat: Dictionary) -> String:
	var kills := maxi(0,int(stat.get("k",0)))
	if kills==0: return "—"
	return "%d%%"%roundi(100.0*float(clampi(int(stat.get("hs",0)),0,kills))/float(kills))

static func _cell(item: TreeItem,col: int,value: String,tint: Color = WHITE) -> void:
	item.set_text(col,value)
	item.set_custom_color(col,tint)
	if col>0:
		item.set_text_alignment(col,HORIZONTAL_ALIGNMENT_CENTER)
	item.set_selectable(col,false)

static func _record_picker(parent: Control,values: Array,key: String,selected: int) -> OptionButton:
	var picker := OptionButton.new()
	picker.name = key
	picker.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	picker.clip_text = true
	for value in values:
		picker.add_item(str(value))
	picker.select(clampi(selected,0,values.size()-1))
	parent.add_child(picker)
	return picker

static func _build_records(ui,root: Control) -> void:
	# The outer ScrollContainer supplies the viewport height. Let only the
	# records card and its native Tree consume the remaining space.
	var box := studio_panel(root)
	var frame := box.get_parent() as PanelContainer
	frame.size_flags_vertical=Control.SIZE_EXPAND_FILL
	box.size_flags_vertical=Control.SIZE_EXPAND_FILL
	studio_kicker(box,"DEATHMATCH / RECORD BOOK")
	box.add_child(label(localize(ui,"Лучшие 15 минут каждого игрока · минимум 6 участников · сортировка K, затем D","Best 15 minutes per player · at least 6 participants · ranked by K, then D"),13,MUTED,true))
	var filters := row(box,5)
	var saved: Array = ui.get_meta("dm_record_filters",[0,0,0,0])
	var map_picker := _record_picker(filters,[localize(ui,"Все карты","All maps")]+Array(DM.MAPS),"DMRecordMap",int(saved[0]))
	var weapon_picker := _record_picker(filters,[localize(ui,"Всё оружие","All weapons")]+Array(DM.WEAPONS),"DMRecordWeapon",int(saved[1]))
	var period_picker := _record_picker(filters,[localize(ui,"Новые правила · всё время","Current rules · all time"),localize(ui,"Сегодня","Today"),localize(ui,"7 дней","7 days"),localize(ui,"30 дней","30 days"),localize(ui,"Архив до ребаланса","Pre-rebalance archive")],"DMRecordPeriod",int(saved[2]))
	var levels := [localize(ui,"Все уровни","All levels")]
	for i in range(1,11):
		levels.append(localize(ui,"Уровень %d","Level %d")%i)
	var level_picker := _record_picker(filters,levels,"DMRecordLevel",int(saved[3]))
	var tree := _table(box,[localize(ui,"Игрок","Player"),"ELO",localize(ui,"Карта","Map"),localize(ui,"Оружие","Weapon"),"K","D","K/D","HS%",localize(ui,"День","Day")],"DMRecords",180)
	tree.size_flags_vertical=Control.SIZE_EXPAND_FILL
	studio_tree(tree)
	tree.select_mode=Tree.SELECT_ROW
	ProfileHover.attach_tree(tree,0,GREEN,false)
	tree.set_column_expand_ratio(0,3)
	for col in range(1,tree.columns): tree.set_column_expand_ratio(col,1)
	var summary := label("",14,PURPLE,true)
	summary.name="DMRecordsSummary"
	box.add_child(summary)
	box.add_child(label(localize(ui,"Ник — профиль DM. Другие столбцы — сравнение с вашим рекордом за 30 дней.","Nickname opens DM profile. Other columns compare your 30-day personal best."),13,MUTED,true))
	var comparison := label("",15,WHITE,true)
	comparison.name = "DMComparison"
	comparison.custom_minimum_size.y = 0
	comparison.hide()
	box.add_child(comparison)
	var update := func(_index: int):
		var indices := [map_picker.selected,weapon_picker.selected,period_picker.selected,level_picker.selected]
		ui.set_meta("dm_record_filters",indices)
		_render_records(ui,tree,summary,indices)
	for picker in [map_picker,weapon_picker,period_picker,level_picker]:
		picker.item_selected.connect(update)
	_render_records(ui,tree,summary,[map_picker.selected,weapon_picker.selected,period_picker.selected,level_picker.selected])

static func refresh_records(ui) -> bool:
	var tree := ui.page_container.find_child("DMRecords",true,false) as Tree
	var summary := ui.page_container.find_child("DMRecordsSummary",true,false) as Label
	if not is_instance_valid(tree) or not is_instance_valid(summary): return false
	var indices: Array=ui.get_meta("dm_record_filters",[0,0,0,0])
	_render_records(ui,tree,summary,indices)
	return true

static func _render_records(ui,tree: Tree,summary: Label,indices: Array) -> void:
	var map_filter := str(DM.MAPS[int(indices[0])-1]) if int(indices[0])>0 else ""
	var weapon_filter := str(DM.WEAPONS[int(indices[1])-1]) if int(indices[1])>0 else ""
	var days := int([0,1,7,30,-1][clampi(int(indices[2]),0,4)])
	var best := DM.records(ui.career,map_filter,weapon_filter,days,int(indices[3]))
	var revision := hash([indices,best])
	if tree.has_meta("dm_records_revision") and int(tree.get_meta("dm_records_revision"))==revision: return
	tree.set_meta("dm_records_revision",revision)
	var selected_id := ""
	var previous_selection := tree.get_selected()
	if previous_selection!=null and previous_selection.get_metadata(0) is Dictionary:
		selected_id=str(previous_selection.get_metadata(0).get("id",""))
	var comparison := summary.get_parent().get_node_or_null("DMComparison") as Label
	if is_instance_valid(comparison):
		comparison.text=""
		comparison.hide()
	var scroll: VScrollBar
	for child in tree.get_children(true):
		if child is VScrollBar: scroll=child; break
	var old_scroll := scroll.value if is_instance_valid(scroll) else 0.0
	tree.clear()
	var head := tree.create_item()
	var rank := 0
	for i in range(best.size()):
		if str(best[i].get("id",""))=="you":
			rank = i+1
			break
	for i in range(mini(100,best.size())):
		var p: Dictionary = best[i]
		var item := tree.create_item(head)
		var own: bool = p.get("id","")=="you"
		var data := ["%02d  %s"%[i+1,str(p.get("name",""))+(" · DM LEGEND" if bool(p.get("legend",false)) else "")],str(int(p.get("elo",0))),str(p.get("map","")),str(p.get("weapon","")),str(int(p.get("k",0))),str(int(p.get("d",0))),"%.2f"%(float(p.get("k",0))/maxf(1.0,float(p.get("d",0)))),"%d%%"%roundi(100.0*float(p.get("hs",0))/maxf(1.0,float(p.get("k",0)))),str(int(p.get("day",0)))]
		for j in range(data.size()):
			_cell(item,j,str(data[j]),PURPLE if own else WHITE)
	summary.text = localize(ui,"Нет результатов для выбранных фильтров.","No results for the selected filters.") if best.is_empty() else localize(ui,"Игроков: %d · Твоё место: %s","Players: %d · Your rank: %s")%[best.size(),"#%d"%rank if rank>0 else "—"]
	box_record_note(ui,summary)
	if days==-1:
		summary.text += " · "+localize(ui,"Архив старых правил","Historical rules archive")
	# Select a public record to compare it with your own matching best.
	for item in head.get_children():
		var rank_index := item.get_index()
		var record: Dictionary = best[rank_index]
		for col in range(tree.columns): item.set_selectable(col,str(record.get("id",""))!="you")
		item.set_icon(0,Art.account_avatar(ui.career,str(record.get("id",""))))
		item.set_icon_max_width(0,22)
		if rank_index<3 or str(record.get("id",""))=="you":
			for col in range(tree.columns): item.set_custom_bg_color(col,Color("#283649"))
		item.set_metadata(0,record)
		item.set_tooltip_text(0,localize(ui,"Нажми: профиль и сравнение рекордов","Click: player card and record comparison"))
		if not selected_id.is_empty() and str(record.get("id",""))==selected_id and str(record.get("id",""))!="you":
			item.select(0)
	if is_instance_valid(scroll): scroll.set_deferred("value",old_scroll)
	if not tree.has_meta("dm_compare_connected"):
		tree.set_meta("dm_compare_connected",true)
		# Keep comparison available on selection; clicking the name opens a
		# read-only card with a full-profile action without losing the filters.
		tree.item_mouse_selected.connect(func(position: Vector2,mouse_button: int):
			if mouse_button!=MOUSE_BUTTON_LEFT or tree.get_column_at_position(position)!=0: return
			var selected := tree.get_selected()
			if selected!=null:
				var record: Dictionary = selected.get_metadata(0)
				ui.call_deferred("_dm_open_platform_profile",str(record.get("id",""))))
		tree.item_activated.connect(func():
			var selected := tree.get_selected()
			if selected!=null:
				var record: Dictionary = selected.get_metadata(0)
				ui.call_deferred("_dm_open_platform_profile",str(record.get("id",""))))
		tree.item_selected.connect(func():
			var selected := tree.get_selected()
			if selected==null or not is_instance_valid(comparison): return
			var record: Dictionary = selected.get_metadata(0)
			comparison.show()
			if int(record.get("combat_version",0))<2:
				comparison.text = localize(ui,"Архивный рекорд: сравнение с новыми правилами недоступно.","Historical record: comparison with current rules is unavailable.")
				return
			var result := DM.compare_records(ui.career,str(record.get("id","")),str(record.get("map","")),str(record.get("weapon","")),Rules.level(int(record.get("elo",0))))
			if result.is_empty():
				comparison.text = str(record.get("name",""))+" · "+localize(ui,"Нет сопоставимого личного рекорда за 30 дней.","No comparable personal best in the last 30 days.")
				return
			var own: Dictionary = result["player"]
			var rival: Dictionary = result["npc"]
			comparison.text = localize(ui,"Вы / ","You / ")+str(record.get("name",""))+" · "+str(result["map"])+" · "+str(result["weapon"])+" · "+localize(ui,"Ур. ","Lvl ")+str(result["level"])+"\nK/D %.2f / %.2f · HS %.1f%% / %.1f%% · K/min %.2f / %.2f"%[own["kd"],rival["kd"],own["hs_percent"],rival["hs_percent"],own["kpm"],rival["kpm"]])

static func box_record_note(ui,summary: Label) -> void:
	summary.tooltip_text = localize(ui,"Рекорды прежней боевой модели сохранены в архиве. Новые результаты учитываются отдельно.","Records from the previous combat model are preserved in the archive. New results are tracked separately.")

static func _build_subscriptions(ui,root: Control) -> void:
	var c: Dictionary=ui.career
	var current := DM.tier(c)
	var top := row(root,8)
	var heading := stack(top,3)
	studio_kicker(heading,"CYBERSHOKE / MEMBERSHIP")
	heading.add_child(label(localize(ui,"Выберите свой тариф","Choose your membership"),25,WHITE))
	var funds := stack(top,2)
	funds.add_child(label(localize(ui,"Игровой баланс","Career balance"),12,MUTED))
	funds.add_child(label("$%.2f"%(float(DM.wallet_cents(c))/100.0),24,GREEN))
	root.add_child(label(localize(ui,"30 игровых дней · без автопродления · без бонусов к навыкам","30 career days · no auto-renewal · no skill bonuses"),13,MUTED))
	var plans := row(root,8)
	for plan in DM.TIERS:
		var selected: bool=current==plan
		var tint := membership_color(plan)
		var card := studio_panel(plans,Color("#202837") if selected else PANEL,tint if selected else EDGE,12)
		studio_kicker(card,"CYBERSHOKE",tint)
		card.add_child(label(plan,28,tint))
		card.add_child(label("$0" if plan=="FREE" else DM.price_label(plan),34,WHITE))
		card.add_child(label(localize(ui,"Бессрочно","No expiry") if plan=="FREE" else localize(ui,"За 30 игровых дней","Per 30 career days"),12,MUTED))
		studio_rule(card)
		var features := [localize(ui,"Обычные слоты и очередь","Public seats and queue"),localize(ui,"Базовая статистика","Basic statistics")] if plan=="FREE" else [localize(ui,"2 резервных места","2 reserve seats"),localize(ui,"Расширенная статистика оружия","Advanced weapon statistics")]
		if plan=="ELITE": features.append_array([localize(ui,"Шанс получить скин за DM","Chance of DM skin gifts"),localize(ui,"Уведомления о Tier 1–3","Tier 1–3 online alerts")])
		for feature in features: card.add_child(label("+  "+str(feature),14,WHITE,true))
		var spacer := Control.new()
		spacer.size_flags_vertical=Control.SIZE_EXPAND_FILL
		card.add_child(spacer)
		if selected: card.add_child(label(localize(ui,"БАЗОВЫЙ ТАРИФ" if DM.player_pro(c) else "ВАШ ТАРИФ","BASE PLAN" if DM.player_pro(c) else "YOUR PLAN"),12,GREEN))
		if plan!="FREE":
			var cost := DM.purchase_cost(c,plan)
			var title := localize(ui,"Продлить","Renew") if selected else localize(ui,"Купить / улучшить","Buy / upgrade")
			if cost>=0: title+=" · $%.2f"%(float(cost)/100.0)
			var buy := studio_button(card,title,Callable(ui,"_dm_buy").bind(plan),"DMPlan_"+plan,true)
			buy.disabled=cost<0 or DM.wallet_cents(c)<cost or ui.activity_busy or ui.match_busy
			SharedSkin.set_button_hint(buy,ui._t("Finish the current activity first.") if ui.activity_busy or ui.match_busy else localize(ui,"Этот тариф ниже текущего.","This plan is below your current tier.") if cost<0 else localize(ui,"Недостаточно средств для оплаты.","Insufficient funds for this purchase."))
	var lower := studio_layout(ui,root)
	var verified := studio_panel(lower,Color("#172e30"),membership_color("PRO"),12)
	studio_kicker(verified,"TIER 1 / VERIFIED",membership_color("PRO"))
	verified.add_child(label("CYBERSHOKE PRO",24,membership_color("PRO")))
	verified.add_child(label(localize(ui,"Бесплатно при действующем контракте Tier 1. Два резервных места. При уходе из Tier 1 оплаченный тариф сохраняется.","Free with an active Tier 1 contract. Two reserved seats. Paid plan remains when leaving Tier 1."),13,WHITE,true))
	verified.add_child(label(localize(ui,"ПОДТВЕРЖДЁН" if DM.player_pro(c) else "Требуется контракт Tier 1","VERIFIED" if DM.player_pro(c) else "Tier 1 contract required"),13,GREEN if DM.player_pro(c) else MUTED))
	var community := studio_panel(lower,PANEL,EDGE,12)
	studio_kicker(community,localize(ui,"СООБЩЕСТВО / ЖИВОЙ МИР","COMMUNITY / LIVING WORLD"))
	var counts := {"FREE":0,"PREMIUM":0,"ELITE":0,"PRO":0}
	var now := DM.stamp(c)
	for npc in c.get("faceit_players",[]):
		if not npc is Dictionary or npc.has("retired_day"): continue
		var member := DM.npc_status(c,npc,now)
		counts[member]=int(counts[member])+1
	var total := 0
	for value in counts.values(): total+=int(value)
	var segments := row(community,2)
	var distribution := row(community,6)
	for kind in ["FREE","PREMIUM","ELITE","PRO"]:
		var cell := stack(distribution,2)
		cell.add_child(label(kind,12,membership_color(kind)))
		cell.add_child(label(str(counts[kind]),23,WHITE))
		if int(counts[kind])>0:
			var block := ColorRect.new()
			block.color=membership_color(kind)
			block.custom_minimum_size.y=7
			block.size_flags_horizontal=Control.SIZE_EXPAND_FILL
			block.size_flags_stretch_ratio=float(counts[kind])/maxf(1.0,float(total))
			segments.add_child(block)
	community.add_child(label(localize(ui,"%d NPC · покупки из собственных кошельков","%d NPCs · purchases from their own wallets")%total,12,MUTED,true))
	if current=="ELITE":
		var alerts := CheckButton.new()
		alerts.name="DMProAlerts"
		alerts.text=localize(ui,"Уведомления о профи онлайн","Pro online alerts")
		alerts.button_pressed=bool(DM.state(c).get("pro_alerts",true))
		alerts.toggled.connect(Callable(ui,"_dm_alerts"))
		community.add_child(alerts)
	var coach := studio_panel(root,Color("#182b35"),EDGE,9)
	var coach_row := row(coach,10)
	var coach_copy := stack(coach_row,2)
	studio_kicker(coach_copy,"CYBERSHOKE COACH")
	coach_copy.add_child(label(localize(ui,"Три тарифа · от $50 / 30 дней","Three plans · from $50 / 30 days"),14,WHITE))
	var link := studio_button(coach_row,localize(ui,"Открыть COACH  ›","Open COACH  ›"),Callable(ui,"_dm_tab").bind("COACH"),"DMCoachLink")
	link.size_flags_horizontal=Control.SIZE_FILL
	root.add_child(label(localize(ui,"При 20/20 никто не выкидывается. Подарки ELITE не гарантированы.","Nobody is kicked at 20/20. ELITE gifts are not guaranteed."),12,MUTED,true))
	var credit := int(DM.state(c)["credit_cents"])
	if credit>0: root.add_child(label(localize(ui,"Включая сдачу CYBERSHOKE: $","Includes CYBERSHOKE change: $")+"%.2f"%(float(credit)/100.0),12,MUTED,true))
	if not str(ui.dm_notice).is_empty(): root.add_child(label(str(ui.dm_notice),14,GREEN,true))

static func refresh(ui) -> void:
	if ui.active_page!="CYBERSHOKE":
		return
	var c: Dictionary = ui.career
	var s := DM.state(c)
	var root: Control = ui.page_container
	var plan := root.find_child("DMPlan",true,false) as Label
	if is_instance_valid(plan):
		var member := DM.status(c)
		plan.text = "CYBERSHOKE  "+member+(" · %dd"%ceili(float(int(s["expires"])-DM.stamp(c))/1440.0) if member in ["PREMIUM","ELITE"] else "")
		# The badge's appearance depends only on membership, not on the clock.
		if str(plan.get_meta("dm_rendered_membership",""))!=member:
			plan.add_theme_color_override("font_color",membership_color(member))
			plan.add_theme_stylebox_override("normal",style(membership_fill(member),membership_color(member),5))
			plan.set_meta("dm_rendered_membership",member)
	if ui.dm_tab=="COACH":
		var enabled := CareerDM.active(Contracts.state(c),DM.stamp(c))
		if bool(root.get_meta("dm_coach_rendered",false))!=enabled and not ui.activity_busy and not ui.match_busy and not ui.planner_running:
			ui.call_deferred("_dm_refresh_coach")
	if ui.dm_tab!="SERVERS":
		return
	for i in range(DM.MAPS.size()):
		var count := root.find_child("DMCount%d"%i,true,false) as Label
		if is_instance_valid(count):
			var metrics := DM.server_summary(c,i)
			var pros := int(metrics["verified_pros"])
			count.text = "%d/%d  ·  PRO %d"%[s["servers"][i]["rows"].size(),DM.CAPACITY,pros]
			var occupancy: int = s["servers"][i]["rows"].size()
			count.modulate = Color(1.0,0.78,0.50) if occupancy>=DM.PUBLIC_CAPACITY else Color.WHITE
			var seats := root.find_child("DMSeats%d"%i,true,false) as HBoxContainer
			if is_instance_valid(seats):
				for slot in range(seats.get_child_count()):
					var cell := seats.get_child(slot) as ColorRect
					cell.color = (PURPLE if slot>=DM.PUBLIC_CAPACITY else GREEN) if slot<occupancy else (Color("#3a304c") if slot>=DM.PUBLIC_CAPACITY else EDGE)
			var line := root.find_child("DMMetrics%d"%i,true,false) as Label
			if is_instance_valid(line):
				var eta := int(metrics["eta"])
				var wait := "≈%dм"%eta if eta>0 and ui.ui_language=="ru" else ("≈%dm"%eta if eta>0 else ("—" if eta<0 else "0"))
				line.text = "ELO %s  ·  ⏱ %s"%[str(metrics["avg_elo"]) if int(metrics["avg_elo"])>=0 else "—",wait]
				line.tooltip_text = localize(ui,"Средний ELO · механика /100 без формы · среднее время на сервере (мин) · ожидаемая очередь для вашего тарифа. Прогноз по текущим выходам, не гарантия.","Mean Elo · mechanics /100 without form · mean elapsed session (min) · estimated queue for your plan. Based on scheduled departures, not guaranteed.")
				line.tooltip_text += "\n"+localize(ui,"Механика: %.0f · Средняя сессия: %d мин","Mechanics: %.0f · Mean session: %d min")%[float(metrics["mechanics"]),int(metrics["avg_minutes"])] if float(metrics["mechanics"])>=0 and int(metrics["avg_minutes"])>=0 else ""
				if not metrics["groups"].is_empty(): line.tooltip_text += "\n"+localize(ui,"Одноклубники онлайн: ","Clubmates online: ")+", ".join(metrics["groups"])
			var access := root.find_child("DMAccess%d"%i,true,false) as Label
			if is_instance_valid(access):
				if occupancy>=DM.CAPACITY:
					access.text = localize(ui,"Очередь","Queue")
					access.tooltip_text=localize(ui,"Сервер заполнен: очередь для всех тарифов.","Server full: all plans wait.")
				elif occupancy>=DM.PUBLIC_CAPACITY:
					access.text = localize(ui,"Резерв","Reserved")
					access.tooltip_text=localize(ui,"FREE: очередь. Платные тарифы и PRO могут войти через резерв.","FREE: queue. Paid plans and PRO may use reserved seats.")
				else:
					access.text = localize(ui,"Свободно: %d","Open: %d")%(DM.PUBLIC_CAPACITY-occupancy)
					access.tooltip_text=localize(ui,"Свободные обычные места.","Available public seats.")
				if not metrics["groups"].is_empty():
					access.text += " · "+(localize(ui,"Сбор ","Camp ")+str(metrics["camp_groups"][0]) if not metrics["camp_groups"].is_empty() else str(metrics["groups"][0]))
					access.tooltip_text += "\n"+localize(ui,"Реально присутствующие одноклубники: ","Clubmates actually present: ")+", ".join(metrics["groups"])
	var active: Dictionary = s["session"]
	var connected := not active.is_empty()
	var rows: Array = s["servers"][ui.dm_server]["rows"].duplicate()
	var tree := root.find_child("DMScoreboard",true,false) as Tree
	if not is_instance_valid(tree):
		return
	var scrollbar: VScrollBar
	for child in tree.get_children(true):
		if child is VScrollBar:
			scrollbar = child
			break
	var scroll := scrollbar.value if is_instance_valid(scrollbar) else 0.0
	var sort_mode := clampi(int(ui.get_meta("dm_roster_sort",1)),0,4)
	# Live K/D is intentionally unavailable before joining a server.
	if not connected and sort_mode in [3,4]:
		sort_mode = 1
		ui.set_meta("dm_roster_sort",sort_mode)
	var sorting := root.find_child("DMRosterSort",true,false) as OptionButton
	if is_instance_valid(sorting):
		sorting.set_item_disabled(3,not connected)
		sorting.set_item_disabled(4,not connected)
		sorting.select(sort_mode)
	if sort_mode in [1,2]:
		rows.sort_custom(func(a: Dictionary,b: Dictionary) -> bool:
			var ea := int(a["elo"])
			var eb := int(b["elo"])
			if ea==eb: return str(a["id"])<str(b["id"])
			return ea>eb if sort_mode==1 else ea<eb)
	elif connected:
		rows.sort_custom(func(a: Dictionary,b: Dictionary) -> bool:
			if sort_mode in [3,4]:
				# Compare the same K/max(1,D) ratio shown in the scoreboard,
				# without rounding or dividing by zero.
				var ka := int(a["k"])*maxi(1,int(b["d"]))
				var kb := int(b["k"])*maxi(1,int(a["d"]))
				if ka!=kb: return ka>kb if sort_mode==3 else ka<kb
			if int(a["k"])!=int(b["k"]): return int(a["k"])>int(b["k"])
			if int(a["d"])!=int(b["d"]): return int(a["d"])<int(b["d"])
			return str(a["id"])<str(b["id"]))
	# Keep existing TreeItems when the visible identity order is unchanged.
	# Every live cell and tooltip is still updated below, even within a minute.
	var head := tree.get_root()
	var existing: Array[TreeItem] = []
	if head!=null:
		var child := head.get_first_child()
		while child!=null:
			existing.append(child)
			child=child.get_next()
	var reuse := head!=null and existing.size()==rows.size() and int(tree.get_meta("dm_rendered_columns",-1))==tree.columns
	if reuse:
		for i in range(rows.size()):
			if str(existing[i].get_metadata(0))!=str(rows[i]["id"]):
				reuse=false
				break
	if not reuse:
		tree.clear()
		existing.clear()
		head=tree.create_item()
		tree.set_meta("dm_rendered_columns",tree.columns)
	var stripe := 0
	var strong := UISizes.strong_font(tree.get_theme_font("font"))
	for p in rows:
		var item: TreeItem = existing[stripe] if reuse else tree.create_item(head)
		for col in range(tree.columns-1):
			item.set_custom_bg_color(col,Color("#152137") if stripe%2==1 else Color("#0b1220"))
		stripe+=1
		var own: bool = p["id"]=="you"
		var tint := PURPLE if own else (GREEN if bool(p.get("pro",false)) or s["legends"].has(str(p["id"])) else WHITE)
		var tag := " · DM LEGEND" if s["legends"].has(str(p["id"])) else (" · DM" if bool(p.get("specialist",false)) else "")
		var person: Dictionary = c if own else World.profile(c,str(p["id"]))
		var nickname := str(p["name"])+(localize(ui," (вы)"," (you)") if own else tag)
		var weapon := str(p.get("weapon","—"))
		var data := [str(stripe),AgeUI.append_caption(nickname,person,int(c.get("day",1)),ui.ui_language),"Deagle" if weapon=="Desert Eagle" else weapon,str(int(p["elo"])),str(LevelBadge.level(int(p["elo"])))]
		if connected:
			data.append_array([str(int(p["k"])),str(int(p["d"])),"%.2f"%(float(p["k"])/maxf(1.0,float(p["d"]))),_live_hs(p)])
		var member := DM.status(c) if own else DM.npc_status(c,person,DM.stamp(c))
		data.append(member)
		for j in range(data.size()):
			var value := str(data[j])
			var ink := membership_color(member) if j==data.size()-1 else tint
			if not reuse:
				_cell(item,j,value,ink)
			else:
				if item.get_text(j)!=value: item.set_text(j,value)
				# Reset base colors: weapon and HS exceptions are applied below.
				item.set_custom_color(j,ink)
		item.set_custom_bg_color(data.size()-1,membership_fill(member))
		if not reuse:
			for col in [1,3,data.size()-1]: item.set_custom_font(col,strong)
		item.set_tooltip_text(data.size()-1,"CYBERSHOKE "+member)
		var weapon_col := 2
		if weapon in DM.WEAPONS:
			item.set_icon(weapon_col,LoadoutArt.scoreboard_icon(weapon))
			item.set_icon_max_width(weapon_col,LoadoutArt.scoreboard_width(ui.get_viewport_rect().size.x>=1450))
			item.set_custom_color(weapon_col,LoadoutArt.scoreboard_tint(weapon))
		elif reuse:
			item.set_icon(weapon_col,null)
		item.set_text_alignment(weapon_col,HORIZONTAL_ALIGNMENT_LEFT)
		item.set_tooltip_text(weapon_col,weapon+" · "+localize(ui,"Текущее оружие","Current weapon"))
		if connected:
			var hs_hint := localize(ui,"HS за всё пребывание: ","HS for entire visit: ")+_live_hs(p)
			if own:
				var selected_stat: Dictionary = active.get("weapon_stats",{}).get(weapon,{})
				hs_hint += "\n"+weapon+" · HS "+_live_hs(selected_stat)+" · K "+str(int(selected_stat.get("k",0)))
				item.set_tooltip_text(weapon_col,hs_hint)
			item.set_tooltip_text(8,hs_hint)
			if int(p["k"])==0: item.set_custom_color(8,MUTED)
		item.set_icon(0,LevelBadge.texture(int(p["elo"])))
		item.set_icon_max_width(0,29)
		item.set_text_alignment(0,HORIZONTAL_ALIGNMENT_LEFT)
		item.set_text_alignment(1,HORIZONTAL_ALIGNMENT_LEFT)
		item.set_icon(1,Art.account_avatar(c,str(p["id"])))
		item.set_icon_max_width(1,26)
		item.set_metadata(0,str(p["id"]))
		if not reuse:
			for col in range(tree.columns): item.set_selectable(col,true)
		if own:
			for col in range(tree.columns): item.set_custom_bg_color(col,Color("#342552"))
		var hint := localize(ui,"Открыть профиль","Open profile")
		var age_hint := AgeUI.hint(person,int(c.get("day",1)),ui.ui_language)
		if not age_hint.is_empty(): hint+="\n"+age_hint
		if connected and not own and p.has("joined_at"):
			hint+="\n"+localize(ui,"На сервере: %d мин","On server: %d min")%maxi(0,DM.stamp(c)-int(p["joined_at"]))
		if connected and not own and p.get("rhythm") is Dictionary:
			if not hint.is_empty(): hint+="\n"
			hint+=_rhythm_text(ui,p["rhythm"])
		if not own and not str(p.get("habit","")).is_empty():
			hint+="\n"+localize(ui,"Привычка: ","Habit: ")+_habit_name(ui,str(p["habit"]))
		if not own and str(p.get("training_focus","")) in ["OPENING","MECHANICS"]:
			if not hint.is_empty(): hint+="\n"
			hint+=localize(ui,"План: первые дуэли","Plan: opening duels") if p["training_focus"]=="OPENING" else localize(ui,"План: слабая механика","Plan: weak mechanics")
		if not own and not str(p.get("club","")).is_empty():
			if not hint.is_empty(): hint+="\n"
			hint+=localize(ui,"Команда: ","Club: ")+str(p["club"])
		if bool(p.get("pro",false)) and not own:
			var profile := Rules.contact_profile(c,str(p["id"]))
			if not profile.is_empty():
				var window := DM.pro_window(c,profile,int(c.get("day",1)))
				if not hint.is_empty(): hint+="\n"
				hint+=localize(ui,"Обычное игровое время DM: ","Usual career DM time: ")+Calendar.clock_text(window.x)+"–"+Calendar.clock_text(window.y)
		if not hint.is_empty():
			item.set_tooltip_text(0,hint)
			item.set_tooltip_text(1,hint)
	if not reuse and is_instance_valid(scrollbar):
		scrollbar.set_deferred("value",scroll)
	var info := root.find_child("DMRosterInfo",true,false) as Label
	info.text = ("%d/%d · " % [rows.size(),DM.CAPACITY])+ (localize(ui,"K/D и HS% после входа","K/D and HS% after joining") if not connected else localize(ui,"LIVE · обновление каждые 3 мин","LIVE · updates every 3 min"))
	var status := root.find_child("DMStatus",true,false) as Label
	status.text = localize(ui,"● В ИГРЕ","● CONNECTED") if connected else (localize(ui,"● ОЖИДАНИЕ СЛОТА","● WAITING FOR SLOT") if ui.dm_waiting else localize(ui,"Без ограничений ELO · FFA","Any ELO · FFA"))
	var preview := root.find_child("DMWeaponPreview",true,false) as TextureRect
	if is_instance_valid(preview): preview.texture=LoadoutArt.texture(ui.dm_weapon)
	var lighting := root.find_child("DMWeaponGlow",true,false) as TextureRect
	if is_instance_valid(lighting): lighting.texture=LoadoutArt.glow(ui.dm_weapon)
	var weapon_name := root.find_child("DMWeaponName",true,false) as Label
	if is_instance_valid(weapon_name): weapon_name.text=ui.dm_weapon
	var category := root.find_child("DMWeaponCategory",true,false) as Label
	if is_instance_valid(category):
		var kind := LoadoutArt.category(ui.dm_weapon)
		category.add_theme_color_override("font_color",LoadoutArt.tint(ui.dm_weapon))
		category.text=localize(ui,"ВИНТОВКА","RIFLE") if kind=="RIFLE" else (localize(ui,"СНАЙПЕР","SNIPER") if kind=="SNIPER" else localize(ui,"ПИСТОЛЕТ","PISTOL"))
		category.tooltip_text=""
		if connected:
			var selected_stat: Dictionary = active.get("weapon_stats",{}).get(ui.dm_weapon,{})
			category.text += " · HS "+_live_hs(selected_stat)
			category.tooltip_text=localize(ui,"HS только с этим оружием за текущую сессию","HS only with this weapon in the current session")
	var energy := root.find_child("DMEnergy",true,false) as Label
	energy.text = localize(ui,"Энергия %d / 100","Energy %d / 100")%int(Calendar.state(c)["energy"])
	var fatigue_label := root.find_child("DMFatigue",true,false) as Label
	if is_instance_valid(fatigue_label):
		var fatigue_value := float(Form.ensure(c)["fatigue"])
		fatigue_label.text=localize(ui,"Усталость %.0f/100","Fatigue %.0f/100")%fatigue_value
		var fatigue_bar := root.find_child("DMFatigueBar",true,false) as ProgressBar
		if is_instance_valid(fatigue_bar): fatigue_bar.value=fatigue_value
		fatigue_label.add_theme_color_override("font_color",Color("#ffad6e") if fatigue_value>=35.0 else Color("#e6bc92"))
	(root.find_child("DMEnergyBar",true,false) as ProgressBar).value = float(Calendar.state(c)["energy"])
	var stat := root.find_child("DMSessionStats",true,false) as Label
	var summary: Dictionary = active if connected else s["last_session"]
	stat.text = localize(ui,"Новая сессия","New session") if summary.is_empty() else (localize(ui,"LIVE · Текущая сессия","LIVE · Current session") if connected else localize(ui,"Последняя сессия","Last session"))+"  ·  %d min"%int(summary["minutes"])
	var session_values := [str(int(summary.get("k",0))),str(int(summary.get("d",0))),"%.2f"%(float(summary.get("k",0))/maxf(1.0,float(summary.get("d",0)))),_live_hs(summary)]
	for i in range(4):
		var value := root.find_child("DMLiveValue"+["K","D","KD","HS"][i],true,false) as Label
		if is_instance_valid(value):
			value.text="—" if summary.is_empty() else session_values[i]
			if i==2:
				value.add_theme_color_override("font_color",MUTED if summary.is_empty() else (GREEN if float(summary.get("k",0))>=maxf(1.0,float(summary.get("d",0))) else Color("#ff8b9b")))
			if i==3: value.tooltip_text=localize(ui,"HS за всю сессию, включая смену оружия","HS for the whole session, including weapon changes")
	if connected and int(active.get("target_minutes",0))>0:
		stat.text += "\n"+localize(ui,"Осталось %d мин","%d min remaining")%maxi(0,int(active["target_minutes"])-int(active["minutes"]))
	var rhythm_label := root.find_child("DMRhythm",true,false) as Label
	if is_instance_valid(rhythm_label):
		var rhythm: Dictionary = summary.get("rhythm",{}) if summary.get("rhythm",{}) is Dictionary else {}
		rhythm_label.visible = connected or not rhythm.is_empty()
		var rhythm_line := root.find_child("DMRhythmLine",true,false) as Control
		if is_instance_valid(rhythm_line): rhythm_line.visible=rhythm_label.visible
		rhythm_label.text = localize(ui,"Форма: ожидание первой перестрелки","Rhythm: waiting for first encounter") if rhythm.is_empty() else _rhythm_text(ui,rhythm)
		if not rhythm.is_empty():
			rhythm_label.modulate=Color.WHITE
		rhythm_label.add_theme_color_override("font_color",Color("#ff8b9b") if rhythm.get("phase")=="FADING" else Color("#c59bff"))
	var warmup := root.find_child("DMWarmup",true,false) as Label
	if is_instance_valid(warmup):
		var bonus := Form.dm_warmup_bonus(c)
		var remaining := maxi(0,Form.RoundV4.WARMUP_WINDOW-(Form.dm_clock(c)-int(Form.ensure(c).get("dm_warmup",{}).get("end",-10000))))
		warmup.text = localize(ui,"Разминка +%.2f / +%.2f · осталось %d мин · следующий матч","Warm-up +%.2f / +%.2f · %d min left · next match")%[bonus,Form.RoundV4.WARMUP_MAX,remaining] if bonus>0.0 else localize(ui,"Разминка до +%.2f · %d мин · 9–30 мин DM","Warm-up up to +%.2f · %d min · 9–30 min DM")%[Form.RoundV4.WARMUP_MAX,Form.RoundV4.WARMUP_WINDOW]
	var gains := root.find_child("DMGains",true,false) as Label
	var keys := DM.focus(ui.dm_weapon,ui.dm_style)
	var lines: Array[String] = []
	for key in keys:
		var value := float(active.get("gain",{}).get(key,0.0)) if connected else 0.0
		lines.append(skill_name(ui,str(key))+(" +%.3f"%value if connected else ""))
	gains.text = localize(ui,"Лимит обучения: %.2f ед. осталось","Learning budget: %.2f left")%Attributes.remaining_practice(c)
	gains.tooltip_text=localize(ui,"Развиваем: ","Training: ")+" · ".join(lines)
	var attributes: Dictionary=Attributes.ensure(c)["attributes"]
	for i in range(3):
		var cell := root.find_child("DMSkillCell%d"%i,true,false) as PanelContainer
		if not is_instance_valid(cell): continue
		cell.visible=i<keys.size()
		if i>=keys.size(): continue
		var key := str(keys[i])
		var skill := cell.find_child("DMSkillTitle%d"%i,true,false) as Label
		var value := cell.find_child("DMSkillValue%d"%i,true,false) as Label
		skill.text=skill_name(ui,key)
		value.text="+%.3f"%float(active.get("gain",{}).get(key,0.0)) if connected else "%.1f"%float(attributes.get(key,0.0))
		cell.tooltip_text=localize(ui,"Прирост за текущую сессию","Gain in this session") if connected else localize(ui,"Текущий уровень навыка","Current skill value")
	var notice := root.find_child("DMNotice",true,false) as Label
	notice.text = str(ui.dm_notice) if not str(ui.dm_notice).is_empty() else (_why(ui,DM.reason(c)) if not DM.reason(c).is_empty() else localize(ui,"−1 энергия / 3 мин. Чем меньше игроков, тем ниже отдача.","−1 energy / 3 min. Sparse servers yield less practice."))
	var join := root.find_child("DMJoin",true,false) as Button
	if is_instance_valid(join):
		join.text = localize(ui,"Подключиться","Connect") if DM.can_join(c,ui.dm_server) else localize(ui,"Встать в очередь","Join queue")
		join.disabled = not DM.reason(c).is_empty() or ui.match_busy
		SharedSkin.set_button_hint(join,ui._t("Finish the current activity first.") if ui.match_busy else _why(ui,DM.reason(c)))

static func _habit_name(ui,key: String) -> String:
	var ru: String = {"REGULAR":"Обычная тренировка","HARDWORKER":"Хардворкер","SNIPER":"Снайпер","PERFECTIONIST":"Перфекционист","TILT":"Эмоциональный","RECORD_HUNTER":"Охотник за рекордами","PRO_WARMUP":"Короткая разминка PRO"}.get(key,key)
	var en: String = {"REGULAR":"Regular","HARDWORKER":"Hardworker","SNIPER":"Sniper","PERFECTIONIST":"Perfectionist","TILT":"Emotional","RECORD_HUNTER":"Record hunter","PRO_WARMUP":"Pro warm-up"}.get(key,key)
	return localize(ui,ru,en)

static func _group_name(ui,key: String) -> String:
	var ru: String = {"AGGRESSIVE":"Агрессивные","SNIPER":"Снайперы (AWP)","PASSIVE":"Позиционные / пассивные","PRO":"Профессионалы","PEER":"Близкий ELO (±200)"}.get(key,key)
	var en: String = {"AGGRESSIVE":"Aggressive","SNIPER":"Snipers (AWP)","PASSIVE":"Positional / passive","PRO":"Professionals","PEER":"Similar Elo (±200)"}.get(key,key)
	return localize(ui,ru,en)

static func _build_duel_analytics(ui,root: Control) -> void:
	var totals := DM.opponent_analysis(ui.career)
	var layout := studio_layout(ui,root)
	var box := studio_side(layout,440)
	studio_kicker(box,"DEATHMATCH / MATCHUPS")
	box.add_child(label(localize(ui,"Эффективность","Matchup performance"),24,WHITE,true))
	box.name="DMOpponentAnalysis"
	var all: Array = totals.get("ALL",[0,0])
	var summary := row(box,8)
	var duels := stack(summary,2)
	duels.add_child(label(localize(ui,"Дуэлей","Duels"),12,MUTED))
	duels.add_child(label(str(int(all[0])+int(all[1])),27,WHITE))
	var ratio := stack(summary,2)
	ratio.add_child(label("K/D",12,MUTED))
	ratio.add_child(label(DuelStats.kd(all) if int(all[0])+int(all[1])>0 else "—",27,GREEN))
	studio_rule(box)
	var note := label(localize(ui,"Группы пересекаются · ELO на момент дуэли","Overlapping groups · Elo at time of duel"),12,MUTED,true)
	note.tooltip_text=localize(ui,"С игрового дня %s. Тип соперника фиксируется в момент перестрелки.","Since career day %s. Opponent style captured at the time of each duel.")%str(totals.get("since","—"))
	box.add_child(note)
	for key in DuelStats.GROUPS:
		var pair: Array = totals.get(key,[0,0])
		var n := int(pair[0])+int(pair[1])
		var line := row(box,8)
		var title := label(_group_name(ui,key),14)
		title.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		line.add_child(title)
		var tint := MUTED if n<60 else (GREEN if int(pair[0])>=int(pair[1]) else Color("#e8a579"))
		var value := label("%d / %d · %s"%[int(pair[0]),int(pair[1]),DuelStats.kd(pair)] if n>0 else "—",13,tint)
		value.custom_minimum_size.x=132
		value.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
		line.add_child(value)
		var bar := ProgressBar.new()
		bar.max_value=100
		bar.value=100.0*float(pair[0])/maxi(1,n)
		bar.tooltip_text=localize(ui,"Доля выигранных очных перестрелок: %.1f%%","Share of direct duels won: %.1f%%")%bar.value if n>0 else localize(ui,"Нет измерений","No samples")
		bar.show_percentage=false
		bar.custom_minimum_size.y=5
		bar.step=0.0
		bar.add_theme_stylebox_override("fill",style(tint,tint,0))
		box.add_child(bar)
		if n<60: title.tooltip_text=localize(ui,"Мало данных (%d/60)","Small sample (%d/60)")%n
		if n<60: title.text+=" *"
	box.add_child(label(localize(ui,"* Менее 60 дуэлей — малая выборка","* Under 60 duels — small sample"),11,MUTED,true))
	var rec := DuelStats.recommendation(totals)
	if rec.is_empty():
		box.add_child(label(localize(ui,"Пока нет устойчиво слабой группы с достаточной выборкой.","No consistently weak group with enough data yet."),13,MUTED,true))
	else:
		var advice := localize(ui,"Проверь реакцию и постановку прицела против AWP.","Practice reaction and crosshair placement against AWP.") if rec=="SNIPER" else localize(ui,"Попробуй точность первого выстрела и движение; сравни следующие сессии.","Try first-shot precision and movement; compare future sessions.")
		box.add_child(label(localize(ui,"Цель для проверки: ","Target to investigate: ")+_group_name(ui,rec)+" · "+advice,13,GREEN,true))
	var rivals := DM.rivalries(ui.career)
	var rival_box := studio_panel(layout)
	studio_kicker(rival_box,"DEATHMATCH / RIVALRIES",PURPLE)
	rival_box.add_child(label(localize(ui,"Личные противостояния","Head-to-head rivalries"),24,WHITE,true))
	rival_box.name="DMRivalries"
	rival_box.add_child(label(localize(ui,"Только ваши очные перестрелки. Встреча — сессия с ≥8 дуэлями. Для сравнения нужны 10 встреч без пересечения выборок.","Only direct duels. A meeting is a session with ≥8 duels. Ten meetings are needed for non-overlapping trend samples."),12,MUTED,true))
	var ids: Array = rivals.keys()
	ids=ids.filter(func(id): return int(rivals[id].get("meetings",0))>=2)
	ids.sort_custom(func(a,b): return int(rivals[a]["meetings"])>int(rivals[b]["meetings"]))
	var search := LineEdit.new()
	search.name="DMRivalSearch"
	search.placeholder_text=localize(ui,"Никнейм соперника","Opponent nickname")
	var filters := row(rival_box,6)
	search.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	filters.add_child(search)
	var picker := OptionButton.new()
	picker.name="DMRivalPicker"
	picker.clip_text=true
	picker.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	filters.add_child(picker)
	var duel_card := studio_panel(rival_box,Color("#121823"),EDGE,10)
	var matchup := row(duel_card,16)
	matchup.alignment=BoxContainer.ALIGNMENT_CENTER
	var own_avatar := studio_portrait(matchup,ui.career,"you",68)
	var center := stack(matchup,4)
	center.size_flags_horizontal=Control.SIZE_FILL
	center.custom_minimum_size.x=245
	var title := label("",18,PURPLE,true)
	title.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	center.add_child(title)
	var score := label("",34,WHITE,true)
	score.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	center.add_child(score)
	var kd_label := label("",15,GREEN)
	kd_label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	center.add_child(kd_label)
	var enemy := TextureRect.new()
	enemy.name="DMRivalAvatar"
	enemy.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	enemy.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	enemy.custom_minimum_size=Vector2(68,68)
	matchup.add_child(enemy)
	var trend := label("",14,MUTED,true)
	trend.name="DMRivalTrend"
	rival_box.add_child(trend)
	var detail := label("",14,MUTED,true)
	detail.name="DMRivalDelta"
	rival_box.add_child(detail)
	var share := ProgressBar.new()
	share.name="DMRivalWinShare"
	share.max_value=100
	share.step=0.0
	share.show_percentage=false
	share.custom_minimum_size.y=8
	share.add_theme_stylebox_override("fill",style(GREEN,GREEN,0))
	duel_card.add_child(share)
	studio_kicker(rival_box,localize(ui,"ПОСЛЕДНИЕ ВСТРЕЧИ","RECENT MEETINGS"),PURPLE)
	var recent_table := _table(rival_box,[localize(ui,"Дата","Date"),"K","D","K/D"],"DMRivalRecent",164)
	studio_tree(recent_table)
	recent_table.add_theme_constant_override("v_separation",1)
	var open_profile := func():
		if picker.selected>=0: ui.call_deferred("_dm_open_platform_profile",str(picker.get_item_metadata(picker.selected)))
	var profile_button := studio_button(rival_box,localize(ui,"Профиль соперника  ›","Opponent profile  ›"),open_profile,"DMRivalProfile")
	var render := func(i: int):
		if i<0 or i>=picker.item_count: return
		var id := str(picker.get_item_metadata(i))
		var r: Dictionary = rivals[id]
		own_avatar.show()
		enemy.show()
		enemy.texture=Art.account_avatar(ui.career,id)
		title.text=localize(ui,"Вы  VS  ","You  VS  ")+str(r["name"])
		score.text="%d : %d"%[int(r["k"]),int(r["d"])]
		kd_label.text=DuelStats.kd([r["k"],r["d"]])+" K/D"
		var encounters := int(r["k"])+int(r["d"])
		share.value=100.0*float(r["k"])/maxi(1,encounters)
		trend.text=localize(ui,"Встреч: %d · Дуэлей: %d · Победы: %.1f%% · Последняя: %s","Meetings: %d · Duels: %d · Won: %.1f%% · Last: %s")%[int(r["meetings"]),encounters,share.value,Calendar.date_text(int(r.get("last_day",1)))]
		profile_button.disabled=Rules.contact_profile(ui.career,id).is_empty()
		recent_table.clear()
		var recent_root := recent_table.create_item()
		var recent_rows: Array=r.get("recent",[])
		for j in range(recent_rows.size()-1,-1,-1):
			var sample: Array=recent_rows[j]
			var item := recent_table.create_item(recent_root)
			var cells := [Calendar.date_text(int(sample[2])),str(int(sample[0])),str(int(sample[1])),DuelStats.kd(sample)]
			for col in range(cells.size()): _cell(item,col,cells[col])
		detail.add_theme_color_override("font_color",MUTED)
		if int(r["meetings"])>=10:
			var first := DuelStats.sample_sum(r["early"])
			var recent := DuelStats.sample_sum(r["recent"])
			var before := float(first[0])/maxi(1,int(first[0])+int(first[1]))
			var after := float(recent[0])/maxi(1,int(recent[0])+int(recent[1]))
			detail.text=localize(ui,"Первые 5 / последние 5: ","First 5 / last 5: ")+DuelStats.kd(first)+" → "+DuelStats.kd(recent)
			if not is_equal_approx(before,after):
				detail.add_theme_color_override("font_color",GREEN if after>before else Color("#e8a579"))
		else:
			detail.text=localize(ui,"Динамика появится после 10 встреч.","Trend unlocks after ten meetings.")
	var fill := func(query: String):
		picker.clear()
		var needle := query.to_lower().strip_edges()
		for id in ids:
			var r: Dictionary = rivals[id]
			if not needle.is_empty() and not str(r["name"]).to_lower().contains(needle): continue
			picker.add_item("%s · %d"%[r["name"],r["meetings"]])
			picker.set_item_metadata(picker.item_count-1,id)
			if picker.item_count>=60: break
		picker.disabled=picker.item_count==0
		if picker.item_count>0:
			picker.select(0)
			render.call(0)
		else:
			title.text=localize(ui,"Пока нет повторных встреч","No repeated meetings yet") if ids.is_empty() else localize(ui,"Соперник не найден","No matching opponent")
			score.text="—"
			kd_label.text=""
			enemy.texture=null
			own_avatar.hide()
			enemy.hide()
			trend.text=localize(ui,"Тренируйтесь с одними и теми же игроками.","Train with the same players over time.") if ids.is_empty() else localize(ui,"Попробуйте другой никнейм.","Try another nickname.")
			detail.text=""
			share.value=0
			recent_table.clear()
			profile_button.disabled=true
	search.text_changed.connect(fill)
	picker.item_selected.connect(render)
	fill.call("")

static func _rhythm_text(ui,rhythm: Dictionary) -> String:
	var phase := str(rhythm.get("phase","IDLE"))
	var ru: String = {"COLD":"Холодный старт","WARMING":"Разогрев","PEAK":"Пик","FADING":"Спад концентрации","IDLE":"Нет соперников"}.get(phase,"—")
	var en: String = {"COLD":"Cold start","WARMING":"Warming up","PEAK":"Peak","FADING":"Focus fading","IDLE":"No opponents"}.get(phase,"—")
	return localize(ui,ru,en)+" · "+localize(ui,"Фокус %.0f%%","Focus %.0f%%")%float(rhythm.get("focus",0.0))+" · %+.1f"%float(rhythm.get("modifier",0.0))

static func _session_rhythm(ui,root: Control,s: Dictionary) -> void:
	var last: Dictionary = s["last_session"]
	var timeline: Array = last.get("timeline",[]) if last.get("timeline",[]) is Array else []
	if timeline.is_empty():
		return
	var box := panel(root,localize(ui,"Динамика последней тренировки","Last session rhythm"))
	box.add_child(label(localize(ui,"Фактические 6-минутные отрезки · K/D зависит и от состава сервера","Measured 6-minute intervals · K/D also depends on opponents"),12,MUTED,true))
	var table := _table(box,[localize(ui,"Мин.","Min"),"K / D","K/D","HS%",localize(ui,"Фокус","Focus"),localize(ui,"Соп.","Opp."),localize(ui,"Фаза","Phase")],"DMRhythmHistory",mini(220,48+timeline.size()*24))
	var head := table.create_item()
	for part in timeline:
		if not part is Dictionary or int(part.get("minutes",0))<=0:
			continue
		var duration := int(part["minutes"])
		var k := int(part["k"])
		var d := int(part["d"])
		var hs := int(part["hs"])
		var item := table.create_item(head)
		var phase := _rhythm_text(ui,{"phase":part.get("phase","IDLE"),"focus":float(part["focus_sum"])/duration,"modifier":float(part["modifier_sum"])/duration}).split(" · ")[0]
		var data := ["%d–%d"%[int(part["start"]),int(part["start"])+duration],"%d / %d"%[k,d],"%.2f"%(float(k)/d) if d>0 else ("∞" if k>0 else "—"),"%d%%"%roundi(100.0*float(hs)/k) if k>0 else "—","%.0f%%"%(float(part["focus_sum"])/duration),"%.1f"%(float(part["opponents_sum"])/duration),phase]
		for j in range(data.size()):
			_cell(item,j,str(data[j]),PURPLE if j==4 else WHITE)
	# Show a compact actual kills/min chart, including empty intervals.
	var bars := row(box,4)
	var max_rate := 1.0
	var start := maxi(0,timeline.size()-12)
	for i in range(start,timeline.size()):
		var part: Dictionary = timeline[i]
		max_rate = maxf(max_rate,float(part.get("k",0))/maxf(1.0,float(part.get("minutes",0))))
	for i in range(start,timeline.size()):
		var part: Dictionary = timeline[i]
		var rate := float(part.get("k",0))/maxf(1.0,float(part.get("minutes",0)))
		var col := stack(bars,2)
		col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		col.add_child(label("%.1f"%rate,11,PURPLE))
		var bar := ProgressBar.new()
		bar.max_value = max_rate
		bar.value = rate
		bar.show_percentage = false
		bar.custom_minimum_size.y = 7
		col.add_child(bar)
		col.add_child(label(str(int(part.get("start",0))+int(part.get("minutes",0))),11,MUTED))
	box.add_child(label(localize(ui,"Убийств в минуту · последние 12 отрезков","Kills/min · last 12 intervals"),11,MUTED,true))

static func _build_personal(ui,root: Control,s: Dictionary) -> void:
	# The personal page was more than two screens tall. Keep every statistic
	# but place it in an explicit viewport-sized section with local scrolling.
	var views := ViewportFit.tabs(ui,root,"DMPersonalView",[
		localize(ui,"Динамика","Progress"),localize(ui,"История","History"),
		localize(ui,"Подготовка","Preparation"),localize(ui,"Сравнение","Compare"),
		localize(ui,"Игроки DM","DM players")])
	ProgressUI.build(ui,views[0],s)
	var box := studio_panel(views[1])
	var header := row(box,8)
	var heading := label(localize(ui,"ВСЯ КАРЬЕРА / DEATHMATCH","LIFETIME / DEATHMATCH"),15,PURPLE)
	heading.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	header.add_child(heading)
	var profile_link := studio_button(header,localize(ui,"Мой профиль DM  ›","My DM profile  ›"),Callable(ui,"_dm_open_platform_profile").bind("you"),"DMOwnProfileLink")
	profile_link.size_flags_horizontal=Control.SIZE_FILL
	var total := DM.personal(ui.career)
	var metrics := row(box)
	for value in [[localize(ui,"Сессии","Sessions"),str(total["sessions"])],[localize(ui,"Время, мин","Minutes"),str(total["minutes"])],["K / D","%d / %d"%[total["k"],total["d"]]],["K/D",DuelStats.kd([total["k"],total["d"]])],["HS%","%d%%"%roundi(100.0*float(total["hs"])/maxf(1.0,float(total["k"])))]]:
		var metric := studio_panel(metrics,BG,EDGE,8)
		metric.add_child(label(str(value[0]),12,MUTED))
		metric.add_child(label(str(value[1]),25,PURPLE))
	var gains: Dictionary = total["gain"]
	var gain_line: Array[String] = []
	for key in Attributes.MECHANICS:
		gain_line.append("%s +%.3f"%[skill_name(ui,key),float(gains.get(key,0.0))])
	box.add_child(label(localize(ui,"Развитие: ","Skill gains: ")+" · ".join(gain_line),13,GREEN,true))
	box.add_child(label(localize(ui,"Учитываются сохранённые сессии. Последние 20 тренировок — ниже.","Totals cover recorded sessions. Last 20 sessions below."),12,MUTED,true))
	var history := _table(box,[localize(ui,"День","Day"),localize(ui,"Карта","Map"),localize(ui,"Оружие","Weapon"),localize(ui,"Мин.","Min"),"K","D","K/D","HS%"],"DMHistory",220)
	studio_tree(history)
	var head := history.create_item()
	for session in s["history"]:
		if not session is Dictionary:
			continue
		var index := int(session.get("server",-1))
		var map_name := str(session.get("map",DM.MAPS[index] if index>=0 and index<DM.MAPS.size() else "—"))
		var item := history.create_item(head)
		var data := [Calendar.date_text(int(session["day"])) if int(session.get("day",0))>0 else "—",map_name,str(session.get("weapon","—")),str(session.get("minutes",0)),str(session.get("k",0)),str(session.get("d",0)),"%.2f"%(float(session.get("k",0))/maxf(1.0,float(session.get("d",0)))),"%d%%"%roundi(100.0*float(session.get("hs",0))/maxf(1.0,float(session.get("k",0))))]
		for j in range(data.size()):
			_cell(item,j,str(data[j]),GREEN if j==6 and int(session.get("k",0))>int(session.get("d",0)) else WHITE)
	if s["history"].is_empty():
		box.add_child(label(localize(ui,"Проведите первую тренировку.","Complete your first session."),14,MUTED,true))
	_session_rhythm(ui,views[2],s)
	if DM.tier(ui.career)!="FREE":
		var breakdown := panel(views[1],localize(ui,"Оружие · последние 20 сессий","Weapons · last 20 sessions"))
		var totals := DM.weapon_history(ui.career)
		for w in totals:
			var stat: Dictionary = totals[w]
			breakdown.add_child(label("%s · %d min · %d/%d · %.2f K/D · %.1f K/min · %d%% HS"%[w,int(stat["minutes"]),int(stat["k"]),int(stat["d"]),float(stat["k"])/maxf(1.0,float(stat["d"])),float(stat["k"])/maxf(1.0,float(stat["minutes"])),roundi(100.0*float(stat["hs"])/maxf(1.0,float(stat["k"])))],13,WHITE,true))
		if totals.is_empty():
			breakdown.add_child(label(localize(ui,"Разбивка появится после новых тренировок.","Weapon breakdown appears after new sessions."),13,MUTED))
	_program_card(ui,views[2],s)
	_comparison_card(ui,views[3],s)
	_legends_card(ui,views[4],s)
	var contacts: Dictionary = Rules.social(ui.career).get("dm_encounters",{})
	var known := []
	for id in contacts:
		if int(contacts[id].get("days",0))>=2:
			known.append(str(id))
	known.sort_custom(func(a,b): return int(contacts[a]["last_day"])>int(contacts[b]["last_day"]))
	if not known.is_empty():
		var people := panel(views[4],localize(ui,"Знакомые по DM","Familiar faces from DM"))
		for i in range(mini(6,known.size())):
			var id: String = known[i]
			var contact: Dictionary = contacts[id]
			var profile := Rules.contact_profile(ui.career,id)
			if profile.is_empty():
				continue
			var line := row(people)
			var person: Button = ui._nickname_button(id,str(profile.get("name",id))+" · "+localize(ui,"%d дней встреч","%d days encountered")%int(contact["days"]),14,GREEN)
			if bool(profile.get("retired",false))==false:
				var habit := DM.pro_window(ui.career,profile,int(ui.career.get("day",1)))
				if not str(profile.get("career_life",{}).get("club","")).is_empty():
					person.tooltip_text = localize(ui,"Обычное окно DM: ","Usual DM window: ")+Calendar.clock_text(habit.x)+"–"+Calendar.clock_text(habit.y)
			line.add_child(person)
			action(line,localize(ui,"Профиль","Profile"),Callable(ui,"_dm_open_platform_profile").bind(id),"DMContact%d"%i)
	if views[4].get_child_count()==0:
		views[4].add_child(label(localize(ui,"Знакомые игроки и легенды появятся после тренировок.","Familiar players and legends will appear after sessions."),14,MUTED,true))

static func _program_card(ui,root: Control,s: Dictionary) -> void:
	var p: Dictionary = s.get("program",{})
	if p.is_empty():
		return
	var box := panel(root,localize(ui,"Программа · первые дуэли","Drill plan · opening duels"))
	box.name = "DMProgram"
	var before := int(p.get("baseline_w",0))+int(p.get("baseline_l",0))
	var after := int(p.get("review_w",0))+int(p.get("review_l",0))
	var baseline := 100.0*float(p.get("baseline_w",0))/maxf(1.0,float(before))
	var follow := 100.0*float(p.get("review_w",0))/maxf(1.0,float(after))
	box.add_child(label(localize(ui,"Исходный матч: %d / %d первых дуэлей (%.0f%%)","Baseline match: %d / %d opening duels (%.0f%%)")%[int(p.get("baseline_w",0)),before,baseline],13,MUTED,true))
	if p.get("status","")=="TRAINING":
		box.add_child(label(localize(ui,"AK-47 · одиночные · 15–30 мин · %d / 3 дней","AK-47 · tap · 15–30 min · %d / 3 days")%int(p.get("sessions",0)),14,GREEN,true))
		var prepare := action(box,localize(ui,"Выбрать тренировку","Prepare drill"),Callable(ui,"_open_analysis_dm").bind({}),"DMPrepareProgram")
		prepare.disabled = ui.activity_busy or ui.match_busy
	else:
		var completed := str(p.get("status",""))=="COMPLETE"
		box.add_child(label(localize(ui,"Повторная проверка: %d матчей, %d / %d дуэлей (%.0f%%)","Follow-up: %d matches, %d / %d duels (%.0f%%)")%[int(p.get("review_matches",0)),int(p.get("review_w",0)),after,follow] if after>0 else localize(ui,"Сыграйте следующие матчи FACEIT для сравнения.","Play subsequent FACEIT matches for review."),14,GREEN,true))
		box.add_child(label(localize(ui,"Наблюдаемая разница: %+.1f п.п. Это не доказательство эффекта тренировки.","Observed change: %+.1f pp. This is not proof of a causal training effect.")%(follow-baseline) if completed else localize(ui,"Нужно ≥3 матчей и ≥12 первых дуэлей после программы.","Need ≥3 matches and ≥12 opening duels after the plan."),12,MUTED,true))

static func _comparison_card(ui,root: Control,s: Dictionary) -> void:
	var box := panel(root,localize(ui,"Сравнить с игроком","Compare with a player"))
	box.name = "DMCompare"
	box.add_child(label(localize(ui,"Реальные 15-минутные отрезки: та же карта, оружие, плотность и близкая сила соперников. Минимум 2 отрезка у каждого.","Real 15-minute windows: same map, weapon, population band and similar opponent strength. At least two windows each."),12,MUTED,true))
	var controls := row(box,5)
	var search := LineEdit.new()
	search.name = "DMCompareSearch"
	search.placeholder_text = localize(ui,"Никнейм NPC","NPC nickname")
	search.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	controls.add_child(search)
	var picker := OptionButton.new()
	picker.name = "DMComparePlayer"
	picker.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	picker.clip_text = true
	controls.add_child(picker)
	var output := label("",14,WHITE,true)
	output.name = "DMCompareResult"
	box.add_child(output)
	var render := func(i: int):
		if i<0 or i>=picker.item_count:
			return
		var id := str(picker.get_item_metadata(i))
		var r := DM.comparison(ui.career,id)
		if r.is_empty():
			output.text = localize(ui,"Пока нет достаточных сопоставимых отрезков. Старые рекорды не подставляются.","Not enough comparable windows yet. Old records are not substituted.")
			return
		var a: Dictionary = r["own"]
		var b: Dictionary = r["npc"]
		var e: Dictionary = r["early"]
		var l: Dictionary = r["late"]
		var density := str(["6–9","10–14","15–20"][int(r["density"])])
		output.text = "%s · %s · %s players · %d–%d strength\n"%[r["map"],r["weapon"],density,int(r["opposition"])*15,mini(100,int(r["opposition"])*15+14)]
		output.text += localize(ui,"Вы / NPC · %d / %d отрезков","You / NPC · %d / %d windows")%[a["windows"],b["windows"]]+"\n"
		output.text += "K/D %.2f / %.2f · HS %.1f%% / %.1f%% · K/min %.2f / %.2f\n"%[a["kd"],b["kd"],a["hs_pct"],b["hs_pct"],a["kpm"],b["kpm"]]
		output.text += localize(ui,"Ваша динамика (раньше → позже): ","Your trend (earlier → later): ")+"K/D %.2f → %.2f · HS %.1f%% → %.1f%% · K/min %.2f → %.2f"%[e["kd"],l["kd"],e["hs_pct"],l["hs_pct"],e["kpm"],l["kpm"]]
	var fill := func(query: String):
		picker.clear()
		var needle := query.strip_edges().to_lower()
		for p in ui.career.get("faceit_players",[]):
			if not p is Dictionary:
				continue
			var id := str(p.get("id",""))
			var name := str(p.get("name",id))
			if not needle.is_empty() and not name.to_lower().contains(needle) and not id.to_lower().contains(needle):
				continue
			if needle.is_empty() and not s["comparison_samples"].has(id):
				continue
			picker.add_item(name)
			picker.set_item_metadata(picker.item_count-1,id)
			if picker.item_count>=30:
				break
		if picker.item_count>0:
			picker.select(0)
			render.call(0)
		else:
			output.text = localize(ui,"Введите никнейм игрока. Сопоставимые данные появляются после тренировок.","Enter a player's nickname. Comparable data fills after training.")
	search.text_changed.connect(fill)
	picker.item_selected.connect(render)
	fill.call("")

static func _legends_card(ui,root: Control,s: Dictionary) -> void:
	var legends: Dictionary = s.get("legends",{})
	if legends.is_empty():
		return
	var box := panel(root,localize(ui,"Легенды Deathmatch","Deathmatch legends"))
	box.name = "DMLegends"
	box.add_child(label(localize(ui,"Репутация заработана результатами DM, а не официальным рейтингом.","Reputation earned through DM results, not official rating."),12,MUTED,true))
	var ids := legends.keys()
	ids.sort_custom(func(a,b): return float(legends[a]["k"])/maxf(1.0,float(legends[a]["d"]))>float(legends[b]["k"])/maxf(1.0,float(legends[b]["d"])))
	for i in range(mini(6,ids.size())):
		var id := str(ids[i])
		var r: Dictionary = legends[id]
		var line := row(box)
		line.add_child(ui._nickname_button(id,"%s · %.2f K/D · %d×15 min"%[r["name"],float(r["k"])/maxf(1.0,float(r["d"])),int(r["windows"])],14,GREEN))
		if not Rules.contact_profile(ui.career,id).is_empty():
			action(line,localize(ui,"Профиль","Profile"),Callable(ui,"_dm_open_platform_profile").bind(id),"DMLegend%d"%i)

# Platform profiles and seasonal rankings share exact recorded combat totals.
# Career workspace: handcrafted, native Godot controls, not raster mockups.
const STUDIO_SURFACE := Color("#171c27")
const STUDIO_EDGE := Color("#30384a")
const STUDIO_INK := Color("#dbe1ef")
const STUDIO_MUTE := Color("#a0abc1")
const STUDIO_VIOLET := Color("#b39aff")
const STUDIO_MINT := Color("#74e3cf")

static func studio_panel(parent: Control, fill: Color = STUDIO_SURFACE, accent: Color = STUDIO_EDGE, pad: int = 13) -> VBoxContainer:
	var frame := PanelContainer.new()
	frame.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	var skin := style(fill,accent,pad)
	skin.set_corner_radius_all(10)
	frame.add_theme_stylebox_override("panel",skin)
	parent.add_child(frame)
	return stack(frame,6)

static func studio_side(parent: Control, width: int = 335) -> VBoxContainer:
	var body := studio_panel(parent,Color("#1b2130"))
	var frame := body.get_parent() as PanelContainer
	frame.custom_minimum_size.x=width if parent is HBoxContainer else 0
	frame.size_flags_horizontal=Control.SIZE_FILL if parent is HBoxContainer else Control.SIZE_EXPAND_FILL
	return body

static func studio_layout(ui,parent: Control) -> BoxContainer:
	var layout: BoxContainer=HBoxContainer.new() if ui.get_viewport_rect().size.x>=1150 else VBoxContainer.new()
	layout.add_theme_constant_override("separation",9)
	parent.add_child(layout)
	return layout

static func studio_kicker(parent: Control, value: String, tint: Color = STUDIO_MINT) -> void:
	parent.add_child(label(value,13,tint))

static func studio_rule(parent: Control) -> void:
	var line := ColorRect.new()
	line.color=STUDIO_EDGE
	line.custom_minimum_size.y=1
	line.mouse_filter=Control.MOUSE_FILTER_IGNORE
	parent.add_child(line)

static func studio_button(parent: Control, value: String, cb: Callable, key: String, primary: bool = false) -> Button:
	var button := action(parent,value,cb,key)
	button.custom_minimum_size.y=39
	button.add_theme_font_size_override("font_size",15)
	if primary:
		button.add_theme_stylebox_override("normal",style(STUDIO_MINT,STUDIO_MINT,9))
		button.add_theme_stylebox_override("hover",style(Color("#a0f4e3"),STUDIO_MINT,9))
		var pressed := style(Color("#52c3b0"),STUDIO_MINT,9)
		button.add_theme_stylebox_override("pressed",pressed)
		button.add_theme_stylebox_override("hover_pressed",pressed)
		for key_name in ["font_color","font_hover_color","font_pressed_color","font_hover_pressed_color","font_focus_color"]:
			button.add_theme_color_override(key_name,Color("#102420"))
	return button

static func studio_portrait(parent: Control, c: Dictionary, id: String, dimension: int) -> TextureRect:
	var avatar := TextureRect.new()
	avatar.texture=Art.account_avatar(c,id)
	avatar.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	avatar.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	avatar.custom_minimum_size=Vector2(dimension,dimension)
	parent.add_child(avatar)
	return avatar

static func studio_bar(parent: Control, fraction: float, tint: Color = STUDIO_MINT) -> ProgressBar:
	var bar := ProgressBar.new()
	bar.max_value=1.0
	bar.step=0.0
	bar.value=clampf(fraction,0.0,1.0)
	bar.show_percentage=false
	bar.custom_minimum_size.y=7
	bar.add_theme_stylebox_override("background",style(Color("#293243"),Color("#293243"),0))
	bar.add_theme_stylebox_override("fill",style(tint,tint,0))
	parent.add_child(bar)
	return bar

static func studio_illustration(parent: Control) -> void:
	# Original vector geometry. No external images, labels or generated mockups.
	var svg := '<svg xmlns="http://www.w3.org/2000/svg" width="360" height="240" viewBox="0 0 360 240"><defs><linearGradient id="g" x1="0" y1="0" x2="1" y2="1"><stop stop-color="#b39aff" stop-opacity=".36"/><stop offset="1" stop-color="#74e3cf" stop-opacity=".05"/></linearGradient></defs><path d="M26 40H302L340 78V199L312 226H26L8 208V58Z" fill="#141c2b" stroke="#394459"/><g stroke="#344056" stroke-width="1" opacity=".55">'
	for x in range(32,340,24): svg+='<path d="M%d 40V226"/>'%x
	for y in range(40,227,24): svg+='<path d="M12 %dH340"/>'%y
	svg+='</g><path d="M180 31L265 80V178L180 227L95 178V80Z" fill="url(#g)" stroke="#7c69af" stroke-width="2"/><circle cx="180" cy="129" r="68" fill="#131e2d" stroke="#74e3cf" stroke-width="2" stroke-dasharray="19 8"/><circle cx="180" cy="129" r="45" fill="none" stroke="#4c647c"/><circle cx="180" cy="129" r="22" fill="#233847" stroke="#74e3cf" stroke-width="2"/><path d="M180 86V110M180 148V172M137 129H161M199 129H223" stroke="#d5fff3" stroke-width="3"/><circle cx="180" cy="129" r="5" fill="#d5fff3"/><g fill="#74e3cf"><rect x="29" y="56" width="32" height="5"/><rect x="29" y="67" width="19" height="3"/><rect x="287" y="197" width="31" height="5"/></g><path d="M32 177L51 160L68 168L87 139M273 91L289 75H318" fill="none" stroke="#b39aff" stroke-width="2"/><g fill="#b39aff"><circle cx="32" cy="177" r="3"/><circle cx="87" cy="139" r="3"/><circle cx="273" cy="91" r="3"/></g></svg>'
	var image := Image.new()
	var illustration: Texture2D
	if image.load_svg_from_string(svg)==OK: illustration=ImageTexture.create_from_image(image)
	var visual := TextureRect.new()
	visual.texture=illustration
	visual.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	visual.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	visual.custom_minimum_size=Vector2(210,205)
	visual.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	visual.mouse_filter=Control.MOUSE_FILTER_IGNORE
	parent.add_child(visual)

static func studio_tree(tree: Tree) -> void:
	tree.add_theme_font_size_override("font_size",15)
	tree.add_theme_font_size_override("title_button_font_size",13)
	tree.add_theme_constant_override("v_separation",3)
	tree.add_theme_stylebox_override("panel",style(Color("#111722"),STUDIO_EDGE,4))
	for key in ["title_button_normal","title_button_hover","title_button_pressed"]:
		tree.add_theme_stylebox_override(key,style(Color("#222b3b"),STUDIO_EDGE,6))

static func _summary_values(parent: Control,ui,a: Array) -> void:
	var metrics := row(parent,6)
	for entry in [["K/D","%.2f"%(float(a[1])/maxf(1.0,float(a[2])))],["HS%","%.1f%%"%(100.0*float(a[3])/maxf(1.0,float(a[1])))],["K/min","%.2f"%(float(a[1])/maxf(1.0,float(a[0])))],[localize(ui,"Часы","Hours"),"%.1f"%(float(a[0])/60.0)]]:
		var cell := studio_panel(metrics,Color("#121823"),STUDIO_EDGE,8)
		cell.add_child(label(str(entry[0]),13,STUDIO_MUTE))
		cell.add_child(label(str(entry[1]) if int(a[0])>0 else "—",29,STUDIO_VIOLET))

# Use the same recorded career ledger as the profile's weapon bars, not
# session counts or the bounded recent history. No estimated legacy minutes.
static func profile_weapon_share(minutes: int,total_minutes: int) -> float:
	return clampf(100.0*float(minutes)/float(total_minutes),0.0,100.0) if total_minutes>0 else 0.0

# Stable colors by weapon: distribution and row accents agree on every profile.
static func weapon_share_color(weapon: String) -> Color:
	match weapon:
		"AWP": return Color("#8be9a6")
		"AK-47": return Color("#ffc079")
		"M4A1-S": return Color("#6fe1df")
		"M4A4": return Color("#81afff")
		"Desert Eagle": return Color("#f0d47a")
		"USP-S": return Color("#ee9bbf")
		"Glock-18": return Color("#bca4ff")
		_: return Color("#9eb6d0")

static func _weapon_distribution(ui,parent: Control,group: Dictionary,keys: Array,total: int) -> void:
	if total<=0 or keys.is_empty(): return
	var tracked := 0
	for key in keys: tracked+=maxi(0,int(group[key][0]))
	# Do not draw a misleading 100% stack if an inconsistent old ledger
	# contains more weapon minutes than its recorded total.
	if tracked<=0 or tracked>total: return
	var top := row(parent,5)
	var caption := label(localize(ui,"Время с оружием","Weapon usage"),12,STUDIO_MUTE)
	caption.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	top.add_child(caption)
	var duration := label(localize(ui,"%d мин.","%d min")%total,13,STUDIO_INK)
	duration.custom_minimum_size.x=65
	duration.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
	top.add_child(duration)
	var track := PanelContainer.new()
	track.name="DMWeaponDistribution"
	track.custom_minimum_size.y=12
	track.clip_contents=true
	var skin := style(Color("#101c2c"),Color("#34455e"),2)
	skin.set_corner_radius_all(4)
	track.add_theme_stylebox_override("panel",skin)
	parent.add_child(track)
	var segments := row(track,0)
	for key in keys:
		var minutes := maxi(0,int(group[key][0]))
		if minutes==0: continue
		var segment := ColorRect.new()
		segment.color=weapon_share_color(str(key))
		segment.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		segment.size_flags_stretch_ratio=float(minutes)
		segment.mouse_filter=Control.MOUSE_FILTER_STOP
		segment.tooltip_text="%s · %.1f%% · %d min"%[str(key),profile_weapon_share(minutes,total),minutes]
		segments.add_child(segment)
	if tracked<total:
		var rest := ColorRect.new()
		rest.color=Color("#40516c")
		rest.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		rest.size_flags_stretch_ratio=float(total-tracked)
		rest.tooltip_text=localize(ui,"Без разбивки: %d мин.","Unclassified: %d min")%(total-tracked)
		segments.add_child(rest)

static func _weapon_profile_row(ui,parent: Control,weapon: String,a: Array,total: int,leading: bool) -> void:
	var tint := weapon_share_color(weapon)
	var frame := PanelContainer.new()
	var skin := style(Color("#111e2e").lerp(tint,0.07 if leading else 0.025),tint.darkened(0.52) if leading else Color("#30415a"),5)
	skin.border_width_left=3 if leading else 1
	frame.add_theme_stylebox_override("panel",skin)
	parent.add_child(frame)
	var body := stack(frame,3)
	var line := row(body,4)
	var art := LoadoutArt.scoreboard_icon(weapon)
	if art!=null:
		var icon := Art.view(art,Vector2(42,19))
		line.add_child(icon)
	var title := label(weapon,15,WHITE)
	title.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	title.tooltip_text=weapon
	line.add_child(title)
	var percentage := profile_weapon_share(int(a[0]),total)
	var share := label("%.1f%%"%percentage if total>0 else "—",17,tint)
	share.name="DMProfileWeaponShare"
	share.set_meta("weapon",weapon)
	share.set_meta("percentage",percentage)
	share.custom_minimum_size.x=64
	share.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
	share.tooltip_text=localize(ui,"Доля записанного времени DM","Share of recorded DM time")
	line.add_child(share)
	var details := row(body,4)
	var performance := label("%.2f K/D · %.0f%% HS"%[float(a[1])/maxf(1.0,float(a[2])),100.0*float(a[3])/maxf(1.0,float(a[1]))],12,STUDIO_INK)
	performance.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	performance.tooltip_text=performance.text
	details.add_child(performance)
	var duration := label(localize(ui,"%d мин.","%d min")%int(a[0]),12,STUDIO_MUTE)
	duration.custom_minimum_size.x=65
	duration.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
	details.add_child(duration)
	studio_bar(body,percentage/100.0,tint)
	if leading:
		frame.tooltip_text=localize(ui,"Самое используемое оружие по времени DM","Most-used weapon by DM time")

static func _build_platform_profile(ui,root: Control,s: Dictionary) -> void:
	var c: Dictionary=ui.career
	var directory := studio_panel(root,Color("#181e2a"),STUDIO_EDGE,7)
	var controls := row(directory,12)
	var back := studio_button(controls,localize(ui,"‹ Назад","‹ Back"),Callable(ui,"_dm_back_from_platform_profile"),"DMProfileBack")
	back.size_flags_horizontal=Control.SIZE_FILL
	var directory_title := label(localize(ui,"БАЗА ИГРОКОВ","PLAYER DIRECTORY"),16,STUDIO_MINT)
	directory_title.custom_minimum_size.x=158
	controls.add_child(directory_title)
	var search := LineEdit.new()
	search.name="DMProfileSearch"
	search.placeholder_text=localize(ui,"Поиск по никнейму","Search nickname")
	search.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	search.clear_button_enabled=true
	search.tooltip_text=localize(ui,"Введите никнейм. Enter открывает первое совпадение.","Type a nickname. Enter opens the first match.")
	controls.add_child(search)
	var mine := studio_button(controls,localize(ui,"Мой профиль","My profile"),Callable(ui,"_dm_open_platform_profile").bind("you"),"DMProfileMine")
	mine.size_flags_horizontal=Control.SIZE_FILL
	mine.custom_minimum_size.x=130
	# Inline suggestions exist only during a search; no full-directory popup.
	var results_note := label("",12,STUDIO_MUTE,true)
	results_note.name="DMProfileSearchHint"
	results_note.hide()
	directory.add_child(results_note)
	var results := ItemList.new()
	results.name="DMProfileSearchResults"
	results.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	results.add_theme_font_size_override("font_size",14)
	results.add_theme_constant_override("v_separation",5)
	results.add_theme_stylebox_override("panel",style(Color("#111722"),STUDIO_EDGE,5))
	results.hide()
	directory.add_child(results)
	var selected := str(ui.get_meta("dm_platform_profile","you"))
	var content := stack(root)
	var render := func(id: String):
		for child in content.get_children():
			content.remove_child(child)
			child.queue_free()
		ui.set_meta("dm_platform_profile",id)
		var person: Dictionary=c if id=="you" else World.profile(c,id)
		if person.is_empty() or id.begins_with("npc_alt_") or bool(person.get("is_alias",false)):
			content.add_child(label(localize(ui,"Этот профиль недоступен.","This profile is unavailable."),14,MUTED,true))
			return
		var ledger: Dictionary=s.get("career_profiles",{}).get(id,{})
		var layout := studio_layout(ui,content)
		var identity := studio_side(layout,302)
		studio_kicker(identity,"PLAYER DOSSIER / DM")
		var header := row(identity,12)
		studio_portrait(header,c,id,70)
		var name_block := stack(header,4)
		var name := str(World.player_profile(c).get("name","You")) if id=="you" else str(person.get("name",id))
		name_block.add_child(label(name,26,WHITE))
		var club := str(c.get("pro_career",{}).get("contract",{}).get("tag","")) if id=="you" else str(person.get("career_life",{}).get("club",""))
		name_block.add_child(label(localize(ui,"Игрок Deathmatch","Deathmatch player") if club.is_empty() else club,14,STUDIO_MUTE,true))
		var member := DM.status(c) if id=="you" else DM.npc_status(c,person,DM.stamp(c))
		var badge := membership_badge(identity,member)
		badge.add_theme_font_size_override("font_size",16)
		studio_rule(identity)
		var hero := studio_panel(layout)
		studio_kicker(hero,localize(ui,"ПРОИЗВОДИТЕЛЬНОСТЬ / ВСЯ КАРЬЕРА","PERFORMANCE / CAREER"),STUDIO_VIOLET)
		var legacy: Dictionary=DM.personal(c) if id=="you" else s.get("npc_totals",{}).get(id,{})
		var all_time := [int(legacy.get("minutes",0)),int(legacy.get("k",0)),int(legacy.get("d",0)),int(legacy.get("hs",0))]
		_summary_values(hero,ui,all_time)
		hero.add_child(label(localize(ui,"Убийства / смерти: ","Kills / deaths: ")+"%d / %d"%[all_time[1],all_time[2]],14,STUDIO_MUTE))
		var detailed: Array=ledger.get("total",[0,0,0,0])
		identity.add_child(label(localize(ui,"Сессии: %d · записано %d мин.","Visits: %d · %d min recorded")%[int(ledger.get("sessions",0)),int(detailed[0])],13,STUDIO_MUTE,true))
		if ledger.is_empty(): hero.add_child(label(localize(ui,"Подробная история появится после новых тренировок.","Detailed history fills after new sessions."),13,MUTED,true))
		var first := Dates.month_bounds(int(c.get("day",1))).x
		var ladder := CareerDM.ladder(s,first,c)
		var rank := 0
		for i in range(ladder.size()):
			if str(ladder[i]["id"])==id: rank=i+1; break
		studio_kicker(identity,localize(ui,"ПОЗИЦИЯ СЕЗОНА","SEASON POSITION"))
		var rank_line := row(identity,9)
		var rank_label := label("#%d"%rank if rank>0 else "—",34,STUDIO_MINT)
		rank_label.custom_minimum_size.x=65
		rank_line.add_child(rank_label)
		var season_link := studio_button(rank_line,Dates.month_title(int(c.get("day",1)),ui.ui_language)+" ›",Callable(ui,"_dm_tab").bind("SEASON"),"DMProfileSeason")
		season_link.tooltip_text=localize(ui,"Открыть сезонный рейтинг","Open season ranking")
		var global := studio_button(identity,localize(ui,"Профиль LINK  ›","LINK profile  ›"),Callable(ui,"_open_link_identity").bind(id),"DMGlobalProfile")
		global.disabled=ui.activity_busy
		var lower := studio_layout(ui,content)
		var detail := studio_side(lower,302)
		for pair in [["maps",localize(ui,"Карты","Maps")],["weapons",localize(ui,"Оружие","Weapons")]]:
			var card := stack(detail,4)
			studio_kicker(card,str(pair[1]).to_upper(),STUDIO_VIOLET)
			var is_weapon: bool=pair[0]=="weapons"
			var tracked_minutes := int(detailed[0])
			var group: Dictionary=ledger.get(pair[0],{})
			var keys := group.keys()
			keys.sort_custom(func(a,b):
				var first_minutes := int(group[a][0])
				var second_minutes := int(group[b][0])
				return first_minutes>second_minutes if first_minutes!=second_minutes else str(a)<str(b))
			if is_weapon:
				_weapon_distribution(ui,card,group,keys,tracked_minutes)
				if not keys.is_empty() and int(group[keys[0]][0])>0:
					var favorite := label(localize(ui,"Основное: ","Most played: ")+str(keys[0]),13,weapon_share_color(str(keys[0])))
					favorite.name="DMFavoriteWeapon"
					favorite.tooltip_text=localize(ui,"По записанным минутам DM, не по выбранной роли.","Based on recorded DM minutes, not selected role.")
					card.add_child(favorite)
				for key in keys:
					_weapon_profile_row(ui,card,str(key),group[key],tracked_minutes,key==keys[0] and int(group[key][0])>0)
				if tracked_minutes>0:
					var caption := label(localize(ui,"По записанному времени DM","Recorded DM time"),12,STUDIO_MUTE)
					caption.tooltip_text=localize(ui,"Минуты с оружием / все минуты подробной истории DM. Старые тренировки без разбивки не учитываются.","Weapon minutes / all minutes in the detailed DM ledger. Older sessions without a breakdown are excluded.")
					card.add_child(caption)
			else:
				for key in keys:
					var a: Array=group[key]
					var line := row(card,4)
					var key_label := label(str(key),15,WHITE)
					key_label.size_flags_horizontal=Control.SIZE_EXPAND_FILL
					line.add_child(key_label)
					var amount := label("%d min"%int(a[0]),13,STUDIO_MUTE)
					amount.custom_minimum_size.x=65
					amount.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
					line.add_child(amount)
					card.add_child(label("%.2f K/D   ·   %.0f%% HS"%[float(a[1])/maxf(1.0,float(a[2])),100.0*float(a[3])/maxf(1.0,float(a[1]))],13,STUDIO_INK))
					studio_bar(card,profile_weapon_share(int(a[0]),tracked_minutes)/100.0,STUDIO_VIOLET)
			if keys.is_empty(): card.add_child(label("—",14,MUTED))
		studio_rule(hero)
		var chart_card := stack(hero,4)
		var chart_header := row(chart_card,8)
		var chart_title := label(localize(ui,"ДИНАМИКА","PERFORMANCE TREND"),13,STUDIO_MINT)
		chart_title.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		chart_header.add_child(chart_title)
		var metric := OptionButton.new()
		metric.name="DMProfileMetric"
		for value in ["K/min","HS%",localize(ui,"Минуты","Minutes")]: metric.add_item(value)
		metric.custom_minimum_size.x=105
		chart_header.add_child(metric)
		var period := OptionButton.new()
		period.name="DMProfilePeriod"
		for value in [7,30,90]: period.add_item(localize(ui,"%d дн.","%d days")%value)
		period.custom_minimum_size.x=105
		chart_header.add_child(period)
		var history_days: Dictionary=s.get("profile_days",{}).get(id,{}).get("days",{})
		var today := int(c.get("day",1))
		var chart := CareerChart.new()
		chart.name="DMProfileChart"
		chart_card.add_child(chart)
		chart.studio_mode=true
		var redraw := func():
			var points := []
			var length: int=[7,30,90][period.selected]
			for d in range(maxi(1,today-length+1),today+1):
				var v := [0,0,0,0]
				for a in history_days.get(str(d),{}).get("weapons",{}).values():
					for j in range(4): v[j]+=int(a[j])
				points.append({"day":d,"label":Calendar.date_text(d).substr(0,5),"known":v[0]>0,"minutes":v[0],"k":v[1],"hs":v[3]})
			chart.configure(points,[1,2,0][metric.selected],"%" if metric.selected==1 else "")
			chart.custom_minimum_size.y=106
		metric.select(0)
		period.select(0)
		metric.item_selected.connect(func(_i): redraw.call())
		period.item_selected.connect(func(_i): redraw.call())
		redraw.call()
		chart_card.add_child(label(localize(ui,"Дни без данных — пропуски на графике.","Missing days are gaps, not zeros."),12,MUTED,true))
		var recent := studio_panel(lower)
		studio_kicker(recent,localize(ui,"ИСТОРИЯ / ПОСЛЕДНИЕ 7 АКТИВНЫХ ДНЕЙ","HISTORY / LAST 7 ACTIVE DAYS"))
		var tree := _table(recent,[localize(ui,"Дата","Date"),localize(ui,"Оружие","Weapon"),"min","K","D","K/D","HS%"],"DMProfileHistory",193)
		studio_tree(tree)
		tree.set_column_expand_ratio(0,2)
		tree.set_column_expand_ratio(1,2)
		tree.set_column_custom_minimum_width(0,94)
		tree.set_column_custom_minimum_width(1,88)
		var head := tree.create_item()
		var days: Dictionary=s.get("profile_days",{}).get(id,{}).get("days",{})
		var keys := days.keys()
		keys.sort_custom(func(a,b): return int(a)>int(b))
		var active_days := 0
		for key in keys:
			var weapons: Dictionary=days[key].get("weapons",{})
			var weapon_keys := weapons.keys()
			weapon_keys.sort_custom(func(left,right):
				var left_minutes := int(weapons[left][0])
				var right_minutes := int(weapons[right][0])
				return left_minutes>right_minutes if left_minutes!=right_minutes else str(left)<str(right))
			var has_activity := false
			# The ledger is grouped by day and weapon, not by individual visits.
			for weapon in weapon_keys:
				var a: Array=weapons[weapon]
				if int(a[0])<=0: continue
				has_activity=true
				var item := tree.create_item(head)
				var weapon_name := str(weapon).strip_edges()
				var values := [Calendar.date_text(int(key)),weapon_name if not weapon_name.is_empty() else "—",a[0],a[1],a[2],"%.2f"%(float(a[1])/maxf(1.0,float(a[2]))),_live_hs({"k":a[1],"hs":a[3]})]
				for j in range(values.size()): _cell(item,j,str(values[j]),STUDIO_VIOLET if j==1 else WHITE)
			if has_activity: active_days+=1
			if active_days>=7: break
		if active_days==0: recent.add_child(label(localize(ui,"Пока нет истории тренировок.","No recorded practice yet."),13,MUTED))
		else: recent.add_child(label(localize(ui,"Статистика по каждому оружию за день. Несколько тренировок с одной пушкой суммируются.","Per-weapon daily stats. Multiple visits with the same weapon are combined."),12,STUDIO_MUTE,true))
	var fill := func(query: String):
		results.clear()
		results.hide()
		results_note.hide()
		var needle := query.strip_edges().to_lower()
		if needle.is_empty(): return
		var matches: Array[Dictionary] = []
		var seen := {}
		for person in c.get("faceit_players",[]):
			var id := str(person.get("id",""))
			if id.is_empty() or id=="you" or seen.has(id): continue
			var nickname := str(person.get("name",id))
			var key := nickname.to_lower()
			if not key.contains(needle): continue
			seen[id]=true
			var rank := 0 if key==needle else (1 if key.begins_with(needle) else 2)
			matches.append({"id":id,"name":nickname,"key":key,"rank":rank})
		results_note.show()
		if matches.is_empty():
			results_note.text=localize(ui,"Никнейм не найден. Уточните запрос.","No matching nickname. Refine your search.")
			return
		matches.sort_custom(func(a: Dictionary,b: Dictionary) -> bool:
			if int(a["rank"])!=int(b["rank"]): return int(a["rank"])<int(b["rank"])
			if str(a["key"])!=str(b["key"]): return str(a["key"])<str(b["key"])
			return str(a["id"])<str(b["id"]))
		var visible_count := mini(6,matches.size())
		results_note.text=localize(ui,"Найдено: %d · показано: %d","Matches: %d · showing: %d")%[matches.size(),visible_count]
		if matches.size()>visible_count:
			results_note.text+=" · "+localize(ui,"Уточните никнейм","Refine nickname")
		for i in range(visible_count):
			results.add_item(str(matches[i]["name"]))
			results.set_item_metadata(i,str(matches[i]["id"]))
			results.set_item_tooltip(i,str(matches[i]["name"])+" · "+str(matches[i]["id"]))
		results.custom_minimum_size.y=visible_count*(ceili(results.get_theme_font("font").get_height(14))+10)+14
		results.show()
	var open_result := func(index: int):
		if index<0 or index>=results.item_count: return
		var id := str(results.get_item_metadata(index))
		search.clear()
		fill.call("")
		# Use the same route as nickname links; records browser history and
		# plays the platform animation. Defer so the result widget can finish.
		ui.call_deferred("_dm_open_platform_profile",id)
	search.text_changed.connect(fill)
	search.text_submitted.connect(func(_query: String):
		if results.item_count>0: open_result.call(0))
	results.item_selected.connect(open_result)
	# An obsolete saved route must not silently change the target to "you".
	render.call(selected)


static func _build_season(ui,root: Control,s: Dictionary) -> void:
	var day := int(ui.career.get("day",1))
	var first := Dates.month_bounds(day).x
	var layout := studio_layout(ui,root)
	var side := studio_side(layout,290)
	studio_kicker(side,"CYBERSHOKE / COMPETITION")
	side.add_child(label(localize(ui,"Сезон DM","DM season"),29,WHITE))
	var filters := stack(side,8)
	var card := studio_panel(layout)
	studio_kicker(card,localize(ui,"ТОП ИГРОКОВ / DEATHMATCH","TOP PLAYERS / DEATHMATCH"),STUDIO_VIOLET)
	var picker := OptionButton.new()
	picker.name="DMSeasonPicker"
	picker.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	filters.add_child(picker)
	var award_book := CareerDM.award_state(s,day)
	var archive: Dictionary=award_book["archive"]
	var months: Array = s.get("career_seasons",{}).keys()
	for key in archive:
		if not key in months: months.append(key)
	if not str(first) in months: months.append(str(first))
	months.sort_custom(func(a,b): return int(a)>int(b))
	for key in months:
		picker.add_item(Dates.month_title(int(key),ui.ui_language))
		picker.set_item_metadata(picker.item_count-1,int(key))
	var legacy_months: Array=s.get("legacy_career_seasons",{}).keys()
	legacy_months.sort_custom(func(a,b): return int(a)>int(b))
	for key in legacy_months:
		picker.add_item(Dates.month_title(int(key),ui.ui_language)+" · "+localize(ui,"старые правила","legacy rules"))
		picker.set_item_metadata(picker.item_count-1,-int(key))
	var search := LineEdit.new()
	search.name="DMSeasonSearch"
	search.placeholder_text=localize(ui,"Найти игрока","Find player")
	search.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	card.add_child(search)
	var rules := label("",13,STUDIO_MUTE,true)
	rules.tooltip_text=localize(ui,"Очки: результат относительно ожидаемой эффективности оружия против реальных соперников, с поправкой на стабильность. За день нужны 15 мин. и 20 контактов. Активный бан исключает из призового рейтинга.","Points: performance relative to expected weapon efficiency against actual opponents, adjusted for stability. A day requires 15 min and 20 contacts. Active bans exclude players from cash ranking.")
	rules.mouse_filter=Control.MOUSE_FILTER_STOP
	side.add_child(rules)
	var fund_card := studio_panel(side,Color("#242638"),Color("#746244"),10)
	studio_kicker(fund_card,localize(ui,"ПРИЗОВОЙ ФОНД","PRIZE POOL"),Color("#ffcf83"))
	var fund_value := label("",32,Color("#ffcf83"))
	fund_card.add_child(fund_value)
	var fund_note := label("",12,STUDIO_MUTE,true)
	fund_card.add_child(fund_note)
	var prize_strip := row(fund_card,3)
	var pool_labels: Array[Label]=[]
	for i in range(CareerDM.PRIZES.size()):
		var slot := studio_panel(prize_strip,Color("#191f2a"),Color("#594d3b") if i==0 else STUDIO_EDGE,4)
		var prize_label := label("#%d\n$%d"%[i+1,CareerDM.prize(i+1)],12,Color("#ffcf83") if i==0 else STUDIO_INK)
		prize_label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
		slot.add_child(prize_label)
		pool_labels.append(prize_label)
	var earned := label("",13,STUDIO_MINT,true)
	fund_card.add_child(earned)
	var podium := row(card)
	var leaders: Array[Button]=[]
	var leader_scores: Array[Label]=[]
	var leader_prizes: Array[Label]=[]
	for i in range(3):
		var place := studio_panel(podium,Color("#30283a") if i==0 else Color("#202838"),Color("#aa8e58") if i==0 else STUDIO_EDGE,12)
		place.add_child(label("#%02d  /  %s"%[i+1,"LEADER" if i==0 else "TOP 3"],14,Color("#ffcf83") if i==0 else STUDIO_MUTE))
		var leader := studio_button(place,"—",func(): pass,"DMSeasonLeader%d"%i)
		leader.add_theme_font_size_override("font_size",21)
		leader.alignment=HORIZONTAL_ALIGNMENT_LEFT
		ProfileHover.button(leader,STUDIO_MINT)
		leader.pressed.connect(func():
			var id := str(leader.get_meta("profile_id",""))
			if not id.is_empty(): ui.call_deferred("_dm_open_platform_profile",id))
		leaders.append(leader)
		var score := label("—",14,STUDIO_MINT)
		place.add_child(score)
		leader_scores.append(score)
		var reward := label("—",20,Color("#ffcf83") if i==0 else STUDIO_MINT)
		place.add_child(reward)
		leader_prizes.append(reward)
	studio_rule(side)
	studio_kicker(side,localize(ui,"МОЯ ПОЗИЦИЯ","MY POSITION"))
	var note := label("",21,STUDIO_MINT,true)
	note.name="DMSeasonSummary"
	side.add_child(note)
	var qualifying := label("",14,STUDIO_MUTE,true)
	side.add_child(qualifying)
	var qualify_bar := studio_bar(side,0.0)
	studio_rule(side)
	var season_dates := label("",15,STUDIO_MUTE,true)
	side.add_child(season_dates)
	var month_bar := studio_bar(side,0.0,STUDIO_VIOLET)
	var tree := _table(card,["#",localize(ui,"Игрок","Player"),localize(ui,"Статус","Status"),"min","K/D","HS%",localize(ui,"Очки","Points"),localize(ui,"Призовые","Prize")],"DMSeasonBoard",360)
	studio_tree(tree)
	tree.select_mode=Tree.SELECT_ROW
	ProfileHover.attach_tree(tree,1,STUDIO_MINT,true)
	tree.set_column_expand(0,false)
	tree.set_column_custom_minimum_width(0,44)
	for col in [2,3,4,5,6,7]:
		tree.set_column_expand(col,true)
		tree.set_column_custom_minimum_width(col,86 if col==2 else 62)
		tree.set_column_expand_ratio(col,1)
	tree.set_column_expand_ratio(1,3)
	tree.set_column_title_alignment(1,HORIZONTAL_ALIGNMENT_LEFT)
	var footer := row(card,7)
	var page_info := label("",13,STUDIO_MUTE)
	page_info.name="DMSeasonPage"
	page_info.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	footer.add_child(page_info)
	var prev := studio_button(footer,"‹",func(): pass,"DMSeasonPrev")
	var next := studio_button(footer,"›",func(): pass,"DMSeasonNext")
	for button in [prev,next]:
		button.custom_minimum_size.x=42
		button.size_flags_horizontal=Control.SIZE_FILL
	var mine := studio_button(side,localize(ui,"Найти себя","Find me"),func(): pass,"DMSeasonMine")
	var pager := {"page":int(ui.get_meta("dm_season_page",0)),"pages":1,"rank":0}
	var page_size := 30
	# Local to this view: compare the full source, not a hash or a clock stamp.
	# Rebuild after any real scoring change, month change, or archive transition.
	var ranking_cache := {"month":-1,"source":{},"bans":{},"rows":[]}
	var render := func():
		var selected_key := int(picker.get_item_metadata(picker.selected))
		var legacy := selected_key<0
		var key := absi(selected_key)
		ui.set_meta("dm_season_month",selected_key)
		ui.set_meta("dm_season_query",search.text)
		var snapshot: Dictionary=CareerDM.legacy_snapshot(s,key) if legacy else archive.get(str(key),{})
		var closed := not snapshot.is_empty()
		var version := int(snapshot.get("ranking_version",1)) if closed else CareerDM.RANK_VERSION
		var ladder: Array
		if closed:
			ladder=snapshot.get("rows",[])
			ranking_cache["month"]=-1
		else:
			var source: Dictionary=s.get("career_seasons",{}).get(str(key),{})
			var bans: Dictionary=ui.career.get("faceit_moderation",{}).get("bans",{})
			if int(ranking_cache["month"])!=key or ranking_cache["source"]!=source or ranking_cache["bans"]!=bans:
				ranking_cache["month"]=key
				ranking_cache["source"]=source.duplicate(true)
				ranking_cache["bans"]=bans.duplicate(true)
				ranking_cache["rows"]=CareerDM.ladder(s,key,ui.career)
			ladder=ranking_cache["rows"]
		rules.text=localize(ui,"300 мин. · 500 контактов · 7 дней · 6+ игроков","300 min · 500 contacts · 7 days · 6+ players") if version>=2 else localize(ui,"Старые правила · 120 мин. · 100 контактов","Legacy rules · 120 min · 100 contacts")
		var prize_season := not legacy and (closed or (key==first and key>=int(award_book["first"])))
		var amounts: Dictionary=snapshot.get("awards",{})
		var paid: Dictionary=snapshot.get("paid_days",{})
		var paid_total := 0
		var awarded_total := 0
		for id in amounts: awarded_total+=int(amounts[id])
		for id in paid: paid_total+=int(amounts.get(id,0))
		fund_value.text="$%d"%int(snapshot.get("fund",CareerDM.PRIZE_FUND)) if prize_season else "—"
		prize_strip.visible=prize_season
		for i in range(pool_labels.size()):
			pool_labels[i].text="#%d\n$%d"%[i+1,CareerDM.prize(i+1)] if not closed else "#%d\n$%d"%[i+1,int(amounts.get(str(ladder[i]["id"]),0)) if i<ladder.size() else 0]
		fund_note.text=localize(ui,"5 мест · по итогам месяца","5 places · month-end payout") if prize_season else localize(ui,"Сезон до введения призовых","Season before prize program")
		if closed: fund_note.text=localize(ui,"Выплачено $%d · ожидает $%d","Paid $%d · pending $%d")%[paid_total,awarded_total-paid_total]
		if legacy: fund_note.text=localize(ui,"Архив до ребаланса · без новых выплат","Pre-rebalance archive · no new payouts")
		earned.text=localize(ui,"За карьеру получено: $%d","Career prizes received: $%d")%int(award_book["earned"].get("you",0))
		for i in range(3):
			leaders[i].text=str(ladder[i]["name"]) if i<ladder.size() else "—"
			leaders[i].set_meta("profile_id",str(ladder[i]["id"]) if i<ladder.size() else "")
			leaders[i].disabled=i>=ladder.size()
			leaders[i].tooltip_text=localize(ui,"Открыть профиль DM","Open DM profile") if i<ladder.size() else ""
			leader_scores[i].text=localize(ui,"%d очков","%d points")%int(ladder[i]["points"]) if i<ladder.size() else "—"
			var amount := (int(amounts.get(str(ladder[i]["id"]),0)) if closed else (CareerDM.prize(i+1) if prize_season else 0)) if i<ladder.size() else 0
			var paid_here := closed and i<ladder.size() and paid.has(str(ladder[i]["id"]))
			leader_prizes[i].text=("$%d"%amount+(" ✓" if paid_here else " · "+localize(ui,"ожидает","pending") if closed else "")) if amount>0 else "—"
			leader_prizes[i].tooltip_text=localize(ui,"Начислено","Paid") if closed and i<ladder.size() and paid.has(str(ladder[i]["id"])) else (localize(ui,"Ожидает выплаты","Pending payout") if closed else localize(ui,"Приз при сохранении места","Projected prize"))
		tree.clear()
		var head := tree.create_item()
		var rank := 0
		var matched := []
		var needle := search.text.strip_edges().to_lower()
		for i in range(ladder.size()):
			var r: Dictionary=ladder[i]
			var id := str(r["id"])
			if id=="you": rank=i+1
			if not needle.is_empty() and not str(r["name"]).to_lower().contains(needle) and not id.to_lower().contains(needle): continue
			matched.append(i)
		pager["pages"]=maxi(1,ceili(float(matched.size())/page_size))
		pager["page"]=clampi(int(pager["page"]),0,int(pager["pages"])-1)
		ui.set_meta("dm_season_page",pager["page"])
		var offset := int(pager["page"])*page_size
		for i in matched.slice(offset,offset+page_size):
			var r: Dictionary=ladder[i]
			var id := str(r["id"])
			var a: Array=r["total"]
			var member := DM.status(ui.career) if id=="you" else DM.npc_status(ui.career,World.profile(ui.career,id),DM.stamp(ui.career))
			var item := tree.create_item(head)
			var amount := int(amounts.get(id,0)) if closed else (CareerDM.prize(i+1) if prize_season else 0)
			var reward_text := ("$%d"%amount+(" ✓" if paid.has(id) else " …" if closed else "")) if amount>0 else "—"
			var values := [i+1,r["name"],member,int(a[0]),"%.2f"%(float(a[1])/maxf(1.0,float(a[2]))),"%.0f%%"%(100.0*float(a[3])/maxf(1.0,float(a[1]))),r["points"],reward_text]
			for j in range(values.size()): _cell(item,j,str(values[j]),membership_color(member) if j==2 else (PURPLE if id=="you" else WHITE))
			item.set_metadata(0,id)
			for col in range(tree.columns): item.set_selectable(col,true)
			item.set_tooltip_text(1,localize(ui,"Открыть профиль DM","Open DM profile"))
			item.set_text_alignment(1,HORIZONTAL_ALIGNMENT_LEFT)
			item.set_icon(1,Art.account_avatar(ui.career,id))
			item.set_icon_max_width(1,25)
			item.set_custom_color(6,STUDIO_MINT)
			item.set_custom_color(7,STUDIO_MINT if amount>0 and closed and paid.has(id) else (Color("#ffcf83") if amount>0 else STUDIO_MUTE))
			if amount>0:
				item.set_tooltip_text(7,localize(ui,"Начислено","Paid") if closed and paid.has(id) else (localize(ui,"Ожидает выплаты","Pending payout") if closed else localize(ui,"Прогноз, выплата в конце месяца","Projected, paid at month end")))
			if amount>0 or i<3 or id=="you":
				for col in range(tree.columns): item.set_custom_bg_color(col,Color("#293047") if id=="you" else (Color("#30293a") if i==0 and amount>0 else Color("#202939")))
				if amount>0: item.set_custom_color(0,Color("#ffcf83"))
		page_info.text=localize(ui,"%d–%d из %d · клик: профиль DM","%d–%d of %d · click: DM profile")%[offset+1 if not matched.is_empty() else 0,mini(offset+page_size,matched.size()),matched.size()]
		prev.disabled=int(pager["page"])==0
		next.disabled=int(pager["page"])>=int(pager["pages"])-1
		pager["rank"]=rank
		mine.disabled=rank==0
		note.text=("#%d"%rank if rank>0 else "—")+"\n"+localize(ui,"Участников: %d","Ranked players: %d")%ladder.size()
		var own: Dictionary=s.get("career_seasons",{}).get(str(key),{}).get("you",{})
		var total: Array=snapshot.get("own_total",[0,0,0,0]) if closed else own.get("total",[0,0,0,0])
		var own_amount := int(amounts.get("you",0)) if closed else (CareerDM.prize(rank) if prize_season else 0)
		if own_amount>0:
			note.text+="\n"+(localize(ui,"Получено: $%d","Received: $%d") if closed and paid.has("you") else (localize(ui,"Ожидается: $%d","Pending: $%d") if closed else localize(ui,"Текущий приз: $%d","Projected prize: $%d")))%own_amount
		var min_minutes := CareerDM.MIN_RANK_MINUTES if version>=2 else 120
		var min_contacts := CareerDM.MIN_RANK_ENCOUNTERS if version>=2 else 100
		var rank_days := int(snapshot.get("own_rank_days",0)) if closed else int(own.get("rank_days",0))
		qualifying.text=localize(ui,"Квалификация\n%d / %d мин. · %d / %d контактов","Qualification\n%d / %d min · %d / %d contacts")%[total[0],min_minutes,int(total[1])+int(total[2]),min_contacts]
		var progress := minf(float(total[0])/float(min_minutes),float(int(total[1])+int(total[2]))/float(min_contacts))
		if version>=2:
			qualifying.text+="\n"+localize(ui,"%d / %d игровых дней","%d / %d active days")%[rank_days,CareerDM.MIN_RANK_DAYS]
			progress=minf(progress,float(rank_days)/float(CareerDM.MIN_RANK_DAYS))
		if not closed and Moderation.banned(ui.career,"you"):
			qualifying.text+="\n"+localize(ui,"Дисквалификация: активный бан","Disqualified: active ban")
			progress=0.0
		qualify_bar.value=clampf(progress,0.0,1.0)
		var bounds := Dates.month_bounds(key)
		season_dates.text=Calendar.date_text(bounds.x)+" — "+Calendar.date_text(bounds.y)+"\n"+(localize(ui,"Дней до конца: %d","Days remaining: %d")%maxi(0,bounds.y-day+1) if day<=bounds.y else localize(ui,"Сезон завершён","Season complete"))
		month_bar.value=clampf(float(day-bounds.x+1)/float(bounds.y-bounds.x+1),0.0,1.0)
		if legacy:
			season_dates.text+="\n"+localize(ui,"Архив до ребаланса","Pre-rebalance archive")
		elif version>=2:
			var tracked := int(snapshot.get("tracked_from",key)) if closed else maxi(key,int(s.get("ranking_started_day",key)))
			if tracked>key: season_dates.text+="\n"+localize(ui,"Новые правила с %s","New rules from %s")%Calendar.date_text(tracked)
		if ladder.is_empty(): note.text+=" · "+localize(ui,"Недостаточно новых данных","Not enough new data")
	picker.select(0)
	for i in range(picker.item_count):
		if int(picker.get_item_metadata(i))==int(ui.get_meta("dm_season_month",first)):
			picker.select(i)
			break
	search.text=str(ui.get_meta("dm_season_query",""))
	picker.item_selected.connect(func(_i):
		pager["page"]=0
		render.call())
	search.text_changed.connect(func(_q):
		pager["page"]=0
		render.call())
	prev.pressed.connect(func():
		pager["page"]=int(pager["page"])-1
		render.call())
	next.pressed.connect(func():
		pager["page"]=int(pager["page"])+1
		render.call())
	mine.pressed.connect(func():
		search.text=""
		pager["page"]=floori(float(int(pager["rank"])-1)/page_size)
		render.call()
		var item := tree.get_root().get_first_child()
		while item!=null:
			if str(item.get_metadata(0))=="you":
				item.select(0)
				tree.scroll_to_item(item,true)
				break
			item=item.get_next())
	var open_selected := func():
		var item := tree.get_selected()
		if item!=null: ui.call_deferred("_dm_open_platform_profile",str(item.get_metadata(0)))
	tree.item_mouse_selected.connect(func(_position: Vector2,mouse_button: int):
		if mouse_button==MOUSE_BUTTON_LEFT: open_selected.call())
	tree.item_activated.connect(open_selected)
	render.call()

static func _build_coach(ui,root: Control,s: Dictionary) -> void:
	var c: Dictionary=ui.career
	var wallet := Contracts.state(c)
	var now := DM.stamp(c)
	var enabled := CareerDM.active(wallet,now)
	root.set_meta("dm_coach_rendered",enabled)
	var plan := CareerDM.tier(wallet,now)
	var layout := studio_layout(ui,root)
	var lab := studio_panel(layout,Color("#172333"),Color("#39516a"),16)
	var side := studio_side(layout,330)
	if not enabled:
		studio_kicker(lab,"CYBERSHOKE  /  PERFORMANCE LAB")
		var banner := row(lab,18)
		var copy := stack(banner,8)
		copy.add_child(label("COACH",48,WHITE))
		copy.add_child(label(localize(ui,"Тренируйся с целью.","Train with purpose."),26,STUDIO_MINT,true))
		copy.add_child(label(localize(ui,"Персональный анализ FACEIT и DM. Узнай, где теряешь эффективность, и получи план следующей тренировки.","Personal FACEIT and DM analysis. Find where you lose efficiency and prepare your next drill."),17,STUDIO_INK,true))
		studio_illustration(banner)
		studio_rule(lab)
		for feature in [["01 / FACEIT",localize(ui,"До 20 последних матчей: рейтинг, первые дуэли.","Up to 20 recent matches: rating and opening duels.")],["02 / DM",localize(ui,"Сравнение реальной эффективности оружия.","Recorded weapon performance.")],["03 / PLAN",localize(ui,"Оружие, стиль и длительность новой тренировки.","Recommended weapon, style and session duration.")]]:
			var entry := row(lab,12)
			var key := label(str(feature[0]),15,STUDIO_VIOLET)
			key.custom_minimum_size.x=125
			entry.add_child(key)
			var desc := label(str(feature[1]),15,STUDIO_INK,true)
			desc.size_flags_horizontal=Control.SIZE_EXPAND_FILL
			entry.add_child(desc)
		studio_kicker(side,localize(ui,"ВАШ БАЛАНС","YOUR BALANCE"))
		side.add_child(label("$%d"%int(wallet["balance"]),40,STUDIO_MINT))
		studio_rule(side)
		side.add_child(label(localize(ui,"Выберите уровень анализа ниже. Лицензия на 30 игровых дней, без автопродления.","Choose your analysis level below. 30 career days, no auto-renewal."),16,STUDIO_INK,true))
		side.add_child(label(localize(ui,"Не даёт скрытых бонусов к навыкам и не гарантирует победы.","No hidden skill boosts or guaranteed wins."),13,STUDIO_MUTE,true))
		if not str(ui.dm_notice).is_empty(): side.add_child(label(str(ui.dm_notice),14,STUDIO_MUTE,true))
		_coach_plans(ui,root,wallet,now)
		return
	studio_kicker(lab,"COACH  /  PERFORMANCE LAB")
	var title := row(lab,10)
	var heading := stack(title,3)
	heading.add_child(label(str(CareerDM.PLAN_NAMES[plan])+" / "+localize(ui,"Диагностика формы","Performance diagnostics"),28,WHITE,true))
	heading.add_child(label(localize(ui,"Данные за последние 30 дней","Evidence from the last 30 days"),14,STUDIO_MUTE))
	var days := ceili(float(int(wallet["dm_coach_until"])-now)/1440.0)
	var license := label(localize(ui,"АКТИВЕН · %d ДН.","ACTIVE · %d DAYS")%days,14,STUDIO_MINT)
	license.add_theme_stylebox_override("normal",style(Color("#1c3c39"),Color("#396c63"),8))
	license.custom_minimum_size.x=180
	license.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	license.size_flags_vertical=Control.SIZE_SHRINK_CENTER
	title.add_child(license)
	var r := CareerDM.report(c,s,"you",int(c.get("day",1)),plan)
	var a: Array=r["dm"]
	var reason := str(r["reason"])
	studio_rule(lab)
	var face := row(lab,12)
	var results := stack(face,4)
	studio_kicker(results,"FACEIT",STUDIO_VIOLET)
	results.add_child(label(localize(ui,"Матчей: %d","Matches: %d")%int(r["matches"]),17,STUDIO_INK))
	results.add_child(label("%.2f"%float(r["rating"]) if int(r["matches"])>0 else "—",36,WHITE))
	results.add_child(label(localize(ui,"Средний рейтинг","Average rating"),13,STUDIO_MUTE))
	var duels := stack(face,4)
	studio_kicker(duels,localize(ui,"ПЕРВЫЕ ДУЭЛИ","OPENING DUELS"),STUDIO_VIOLET)
	var total := int(r["ow"])+int(r["ol"])
	var rate := float(r["ow"])/maxf(1.0,float(total))
	duels.add_child(label("%.0f%%"%(rate*100.0) if total>0 else "—",36,Color("#ffb19a") if total>=8 and rate<0.45 else STUDIO_MINT))
	duels.add_child(label("%d / %d"%[r["ow"],total],15,STUDIO_INK))
	studio_bar(duels,rate,Color("#ffb19a") if total>=8 and rate<0.45 else STUDIO_MINT)
	studio_rule(lab)
	studio_kicker(lab,"DEATHMATCH",STUDIO_VIOLET)
	_summary_values(lab,ui,a)
	lab.add_child(label(localize(ui,"Записано: %d минут · %d убийств / %d смертей","Recorded: %d min · %d kills / %d deaths")%[a[0],a[1],a[2]],13,STUDIO_MUTE,true))
	studio_kicker(side,localize(ui,"СЛЕДУЮЩАЯ ТРЕНИРОВКА","NEXT DRILL"))
	studio_bar(side,float(int(wallet["dm_coach_until"])-now)/float(CareerDM.TERM),STUDIO_MINT)
	side.add_child(label(localize(ui,"Лицензия: %d из 30 дней","License: %d of 30 days")%days,13,STUDIO_MUTE))
	var messages := {"INSUFFICIENT":localize(ui,"Недостаточно данных","Not enough evidence"),"OPENING":localize(ui,"Первые перестрелки","Opening duels"),"WEAPON":localize(ui,"Контроль оружия","Weapon control"),"MAINTAIN":localize(ui,"Поддержание формы","Maintain form")}
	side.add_child(label(str(messages[reason]),26,WHITE,true))
	if reason=="INSUFFICIENT":
		side.add_child(label(localize(ui,"Сыграйте 5 матчей FACEIT или проведите 60 минут DM. Рекомендации появятся после достаточной выборки.","Play 5 FACEIT matches or 60 minutes DM. Advice appears after enough evidence."),16,STUDIO_MUTE,true))
	else:
		studio_rule(side)
		side.add_child(label(str(r["weapon"]),31,STUDIO_VIOLET))
		side.add_child(label(style_name(ui,str(r["style"]))+"  /  %d min"%int(r["duration"]),17,STUDIO_INK,true))
		var prepare := studio_button(side,localize(ui,"Подготовить тренировку  ›","Prepare drill  ›"),Callable(ui,"_dm_coach_prepare"),"DMCoachPrepare",true)
		prepare.disabled=ui.activity_busy or ui.match_busy or ui.planner_running
		side.add_child(label(localize(ui,"План основан на записанных результатах, без гарантии улучшения.","Plan based on recorded results, with no guaranteed improvement."),14,STUDIO_MUTE,true))
	if not str(ui.dm_notice).is_empty(): side.add_child(label(str(ui.dm_notice),13,STUDIO_MUTE,true))
	if plan>=2: _coach_diagnostics(ui,root,r)
	if plan>=3: _coach_programme(ui,root,r)
	if plan<3: _coach_plans(ui,root,wallet,now)



# Shared storefront for new licences and pro-rated upgrades.
static func _coach_plans(ui,root: Control,wallet: Dictionary,now: int) -> void:
	var current := CareerDM.tier(wallet,now)
	var panel := studio_panel(root)
	studio_kicker(panel,localize(ui,"ТАРИФЫ / 30 ИГРОВЫХ ДНЕЙ","PLANS / 30 CAREER DAYS"),STUDIO_MINT)
	var cards := studio_layout(ui,panel)
	var descriptions := [
		[localize(ui,"Диагностика и следующий шаг","Diagnostics & next step"),localize(ui,"До 20 последних матчей FACEIT","Up to 20 recent FACEIT matches"),localize(ui,"Первые дуэли и общая статистика DM","Opening duels and DM totals"),localize(ui,"Оружие, стиль и план тренировки","Weapon, style and drill")],
		[localize(ui,"Разбор слабых сторон","Identify weak points"),localize(ui,"Всё из BASIC","Everything in BASIC"),localize(ui,"Таблица эффективности каждого оружия","Performance by weapon"),localize(ui,"Последние 7 дней против предыдущих 7","Last 7 days vs previous 7"),localize(ui,"Выбор слабой пушки по свежей выборке","Recent evidence-based weapon focus")],
		[localize(ui,"Персональная программа","Personal programme"),localize(ui,"Всё из PRO","Everything in PRO"),localize(ui,"План на 7 дней с восстановлением","7-day plan with recovery"),localize(ui,"Длительность с учётом нагрузки","Duration based on recent workload"),localize(ui,"FACEIT с разминкой и без неё","FACEIT warm-up comparison")]
	]
	for level in range(1,4):
		var accent: Color=[STUDIO_MINT,STUDIO_VIOLET,Color("#efc27d")][level-1]
		var card := studio_panel(cards,Color("#172333") if level==2 else STUDIO_SURFACE,accent,12)
		studio_kicker(card,"0%d / "%level+str(CareerDM.PLAN_NAMES[level]),accent)
		card.add_child(label("$%d"%CareerDM.price(level),36,WHITE))
		card.add_child(label(localize(ui,"за 30 дней","per 30 days"),13,STUDIO_MUTE))
		studio_rule(card)
		card.add_child(label(str(descriptions[level-1][0]),19,accent,true))
		for feature in descriptions[level-1].slice(1):
			card.add_child(label("• "+str(feature),14,STUDIO_INK,true))
		var gap := Control.new()
		gap.size_flags_vertical=Control.SIZE_EXPAND_FILL
		card.add_child(gap)
		var cost := CareerDM.quote(wallet,now,level)
		if current==level:
			card.add_child(label(localize(ui,"ТЕКУЩИЙ ТАРИФ","CURRENT PLAN"),15,accent,true))
		elif cost>=0:
			var key := "DMCoachBuy" if level==1 else "DMCoachBuy%d"%level
			var action := localize(ui,"Активировать · $%d","Activate · $%d")%cost if current==0 else localize(ui,"Повысить · $%d","Upgrade · $%d")%cost
			var button := studio_button(card,action,Callable(ui,"_dm_coach_buy").bind(level),key,true)
			button.disabled=int(wallet.get("balance",0))<cost or ui.activity_busy or ui.match_busy or ui.planner_running
			card.add_child(label(localize(ui,"После покупки: $%d","After purchase: $%d")%(int(wallet["balance"])-cost) if int(wallet["balance"])>=cost else localize(ui,"Недостаточно средств","Insufficient funds"),13,STUDIO_MUTE,true))
		else:
			card.add_child(label(localize(ui,"Доступен после окончания лицензии","Available when licence expires"),13,STUDIO_MUTE,true))
	if current>0: panel.add_child(label(localize(ui,"Доплата за повышение рассчитывается по оставшимся дням. Дата окончания не меняется.","Upgrade cost is proportional to remaining time. Expiry is unchanged."),13,STUDIO_MUTE,true))

static func _coach_diagnostics(ui,root: Control,r: Dictionary) -> void:
	var section := studio_panel(root)
	studio_kicker(section,"PRO / "+localize(ui,"ДИНАМИКА И ОРУЖИЕ","TREND & WEAPONS"),STUDIO_VIOLET)
	var comparison := studio_layout(ui,section)
	for key in ["recent","previous"]:
		var window: Dictionary=r[key]
		var a: Array=window["total"]
		var box := studio_panel(comparison,Color("#121823"))
		studio_kicker(box,localize(ui,"ПОСЛЕДНИЕ 7 ДНЕЙ","LAST 7 DAYS") if key=="recent" else localize(ui,"ПРЕДЫДУЩИЕ 7 ДНЕЙ","PREVIOUS 7 DAYS"))
		_summary_values(box,ui,a)
		box.add_child(label(localize(ui,"%d активных дней · %d мин. записано","%d active days · %d min recorded")%[window["active_days"],a[0]],13,STUDIO_MUTE,true))
		if int(a[0])<30: box.add_child(label(localize(ui,"Малая выборка — сравнение ненадёжно","Small sample — comparison is uncertain"),13,Color("#efc27d"),true))
	var table := _table(section,[localize(ui,"Оружие","Weapon"),"min","K/D","K/min","HS%",localize(ui,"Выборка","Sample")],"DMCoachWeapons",194)
	studio_tree(table)
	table.set_column_expand_ratio(0,2)
	table.set_column_expand_ratio(5,2)
	var head := table.create_item()
	var weapons: Dictionary=r["weapons"]
	var keys := weapons.keys()
	keys.sort_custom(func(a,b): return int(weapons[a][0])>int(weapons[b][0]) if int(weapons[a][0])!=int(weapons[b][0]) else str(a)<str(b))
	for w in keys:
		var a: Array=weapons[w]
		if int(a[0])<=0: continue
		var sufficient := int(a[0])>=30 and int(a[1])+int(a[2])>=50
		var focus: bool = str(r["weapon"])==str(w) and str(r["reason"])=="WEAPON"
		var item := table.create_item(head)
		var values := [str(w),a[0],"%.2f"%(float(a[1])/maxf(1.0,float(a[2]))),"%.2f"%(float(a[1])/float(a[0])),_live_hs({"k":a[1],"hs":a[3]}),localize(ui,"Мало данных","Low sample") if not sufficient else (localize(ui,"Приоритет","Focus") if focus else localize(ui,"Достаточно","Sufficient"))]
		for j in range(values.size()): _cell(item,j,str(values[j]),STUDIO_VIOLET if focus else WHITE)
	section.add_child(label(localize(ui,"Оружие: последние 30 дней. Минимум для оценки — 30 минут и 50 убийств/смертей. Сравнение не учитывает все различия между серверами.","Weapons: last 30 days. Minimum evidence: 30 minutes and 50 kills/deaths. Server conditions can affect comparisons."),13,STUDIO_MUTE,true))

static func _coach_programme(ui,root: Control,r: Dictionary) -> void:
	var panel := studio_panel(root,Color("#1c2230"),Color("#806848"),12)
	studio_kicker(panel,"ELITE / "+localize(ui,"ПЛАН И ВОССТАНОВЛЕНИЕ","PROGRAMME & RECOVERY"),Color("#efc27d"))
	if r["reason"]=="INSUFFICIENT":
		panel.add_child(label(localize(ui,"Сначала соберите данные для персонального плана.","Collect evidence before starting a personalised programme."),15,STUDIO_MUTE,true))
	else:
		var week := _table(panel,[localize(ui,"День","Day"),localize(ui,"Задача","Task"),localize(ui,"Оружие","Weapon"),"min"],"DMCoachWeek",225)
		studio_tree(week)
		week.set_column_expand_ratio(1,3)
		var head := week.create_item()
		var programme: Array=r["programme"]
		for i in range(programme.size()):
			var duration := int(programme[i])
			var item := week.create_item(head)
			var values := [localize(ui,"Сегодня","Today") if i==0 else "+%d"%i,localize(ui,"Восстановление","Recovery") if duration==0 else style_name(ui,str(r["style"])),str(r["weapon"]) if duration>0 else "—",str(duration) if duration>0 else "—"]
			for j in range(values.size()): _cell(item,j,str(values[j]),STUDIO_MINT if duration>0 and i==0 else WHITE)
		panel.add_child(label(localize(ui,"План пересчитывается по последним данным. Нагрузку можно уменьшить; отдых и тренировки не запускаются автоматически.","Rolling plan adapts to recorded data. Reduce load if needed; drills and recovery never run automatically."),13,STUDIO_MUTE,true))
	var warmup: Dictionary=r.get("warmup",{})
	studio_rule(panel)
	studio_kicker(panel,localize(ui,"FACEIT / ВЛИЯНИЕ РАЗМИНКИ","FACEIT / WARM-UP COMPARISON"),Color("#efc27d"))
	var cards := studio_layout(ui,panel)
	for key in ["warm","none"]:
		var data: Dictionary=warmup.get(key,{})
		var n := int(data.get("matches",0))
		var card := studio_panel(cards,Color("#121823"))
		studio_kicker(card,localize(ui,"С РАЗМИНКОЙ","WITH WARM-UP") if key=="warm" else localize(ui,"БЕЗ РАЗМИНКИ","WITHOUT WARM-UP"))
		card.add_child(label("%.2f"%(float(data.get("rating",0.0))/float(n)) if n>0 else "—",32,WHITE))
		card.add_child(label(localize(ui,"Средний рейтинг · %d матчей","Average rating · %d matches")%n,13,STUDIO_MUTE,true))
		card.add_child(label(localize(ui,"Победы: %.0f%%","Win rate: %.0f%%")%(100.0*float(data.get("wins",0))/float(n)) if n>0 else "—",16,STUDIO_INK,true))
		if n<5: card.add_child(label(localize(ui,"Недостаточно матчей для вывода","Not enough matches for a conclusion"),13,Color("#efc27d"),true))
	panel.add_child(label(localize(ui,"Последние 30 дней, только записанные матчи. Разница рейтинга не доказывает причинный эффект разминки.","Last 30 days, recorded matches only. Rating differences do not prove a causal warm-up effect."),13,STUDIO_MUTE,true))
