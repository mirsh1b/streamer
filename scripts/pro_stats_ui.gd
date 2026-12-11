extends RefCounted
const RoleDisplay = preload("res://scripts/role_choice.gd")
const ProfileName = preload("res://scripts/profile_name_badge.gd")

const Stats = preload("res://scripts/pro_stats.gd")
const PersonDossier = preload("res://scripts/identity_pro_dossier.gd")
const ClubReport = preload("res://scripts/identity_club_report.gd")
const Visuals = preload("res://scripts/identity_career_visuals.gd")
const ProfileLayout = preload("res://scripts/profile_layout.gd")
const World = preload("res://scripts/faceit_world.gd")
const Art = preload("res://scripts/visual_assets.gd")
const TeamBackdrops = preload("res://scripts/team_backdrops.gd")
const Calendar = preload("res://scripts/career_calendar.gd")
const BG := Color("#252e38")
const PANEL := Color("#2d3742")
const LINE := Color("#43505d")
const BLUE := Color("#8fb4d5")
const WHITE := Color("#eef4fa")
const MUTED := Color("#a5b8ca")
const GREEN := Color("#8bd59a")
const RED := Color("#ec9a9a")
const PAGE_SIZE := 8
const HISTORY_SIZE := 20

static func loc(ui,en: String,ru: String) -> String:
	return ru if str(ui.ui_language).to_lower() == "ru" else en

static func panel(ui,parent: Control,title: String = "") -> VBoxContainer:
	var outer := PanelContainer.new()
	outer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	outer.add_theme_stylebox_override("panel",ui._make_style(PANEL,LINE,4))
	parent.add_child(outer)
	var margin := MarginContainer.new()
	for edge in ["left","right","top","bottom"]:
		margin.add_theme_constant_override("margin_"+edge,10)
	outer.add_child(margin)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation",4)
	margin.add_child(box)
	if not title.is_empty():
		box.add_child(ui._label(title,14,BLUE,true))
	return box

static func build(ui) -> void:
	var root := panel(ui,ui.page_container)
	root.name = "ProStatisticsPortal"
	var header := HBoxContainer.new()
	root.add_child(header)
	var brand: Label = ui._label("From faceit to legend   |   HLTV",20,WHITE,true)
	brand.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(brand)
	header.add_child(ui._button(loc(ui,"PRO SCENE","ПРО-СЦЕНА"),Callable(ui,"_show_page").bind("SCENE"),false))
	root.add_child(ui._label(loc(ui,"Official competitive database · CS2","База официальных матчей · CS2"),12,MUTED,false))
	var opts := {"days":0,"tier":"","map":"","event":"","team":"","min":1,"query":"","sort":"rating","page":0,"view":"players","player":"","match":0,"expanded":false,"player_tab":"overview","back":[],"group":"","group_key":"","history_days":0,"history_map":"","history_outcome":"","history_order":"date","player_name":""}
	var tabs := HFlowContainer.new()
	root.add_child(tabs)
	var filter_box := panel(ui,root,loc(ui,"Match filters","Фильтры матчей"))
	filter_box.name = "HLTVListFilters"
	var filters := HFlowContainer.new()
	filters.add_theme_constant_override("h_separation",8)
	filter_box.add_child(filters)
	var body := VBoxContainer.new()
	body.name = "ProStatisticsResults"
	root.add_child(body)
	for item in [["players",loc(ui,"PLAYERS","ИГРОКИ")],["teams",loc(ui,"TEAMS","КОМАНДЫ")],["events",loc(ui,"EVENTS","ТУРНИРЫ")],["results",loc(ui,"RESULTS","РЕЗУЛЬТАТЫ")],["roster",loc(ui,"ROSTERS","СОСТАВЫ")]]:
		var tab := _action(ui,str(item[1]),_view.bind(ui,body,opts,str(item[0])),item[0]=="players")
		tab.name = "ProStatsTab_" + str(item[0])
		tabs.add_child(tab)
	var archive := Stats.filtered(ui.career)
	var event_values: Array = [""]
	var event_labels: Array = [loc(ui,"All events","Все турниры")]
	for entry in Stats.groups(archive,"event"):
		event_values.append(str(entry["name"]))
		event_labels.append(str(entry["name"]))
	_option(ui,filters,body,opts,"event",loc(ui,"Event","Турнир"),event_labels,event_values)
	var team_values: Array = [""]
	var team_labels: Array = [loc(ui,"All teams","Все команды")]
	for entry in Stats.groups(archive,"team"):
		team_values.append(str(entry["name"]))
		team_labels.append(str(entry["name"]))
	_option(ui,filters,body,opts,"team",loc(ui,"Team","Команда"),team_labels,team_values)
	_option(ui,filters,body,opts,"days",loc(ui,"Period","Период"),[loc(ui,"All recorded","Вся история"),loc(ui,"30 days","30 дней"),loc(ui,"90 days","90 дней"),loc(ui,"180 days","180 дней"),loc(ui,"365 days","365 дней")],[0,30,90,180,365])
	_option(ui,filters,body,opts,"tier",loc(ui,"Tier","Уровень"),[loc(ui,"All","Все"),"T1","T2","T3"],["","T1","T2","T3"])
	_option(ui,filters,body,opts,"map",loc(ui,"Map","Карта"),[loc(ui,"All","Все"),"Mirage","Inferno","Ancient","Nuke","Anubis"],["","MIRAGE","INFERNO","ANCIENT","NUKE","ANUBIS"])
	_option(ui,filters,body,opts,"min",loc(ui,"Minimum maps","Мин. карт"),["1","5","10","25","50","100","250"],[1,5,10,25,50,100,250])
	var search := LineEdit.new()
	search.name = "HLTVSearch"
	search.placeholder_text = loc(ui,"Search player","Поиск игрока")
	search.custom_minimum_size.x = 150
	filters.add_child(search)
	search.text_submitted.connect(_search.bind(ui,body,opts))
	filters.add_child(_action(ui,loc(ui,"SEARCH","НАЙТИ"),func(): _search(search.text,ui,body,opts)))
	_render(ui,body,opts)

static func _action(ui,title: String,callback: Callable,primary: bool = false) -> Button:
	var b: Button = ui._button(title,callback,primary)
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.add_theme_stylebox_override("normal",ui._make_style(Color("#315676") if primary else BG,LINE,3))
	b.add_theme_stylebox_override("hover",ui._make_style(Color("#3a668a"),BLUE,3))
	b.add_theme_color_override("font_color",WHITE)
	b.add_theme_color_override("font_hover_color",WHITE)
	b.add_theme_color_override("font_pressed_color",WHITE)
	b.add_theme_stylebox_override("pressed",ui._make_style(Color("#426584"),BLUE,3))
	return b

static func _option(ui,parent: Control,body: VBoxContainer,opts: Dictionary,key: String,label: String,labels: Array,values: Array) -> void:
	var group := VBoxContainer.new()
	parent.add_child(group)
	group.add_child(ui._label(label,11,MUTED,false))
	var option := OptionButton.new()
	option.name = "ProStatsFilter_" + key
	option.add_theme_stylebox_override("normal",ui._make_style(BG,LINE,3))
	option.add_theme_color_override("font_color",WHITE)
	option.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	option.fit_to_longest_item = false
	option.custom_minimum_size.x = 120
	for title in labels:
		option.add_item(str(title))
		option.get_popup().set_item_tooltip(option.item_count-1,str(title))
	group.add_child(option)
	var selected := values.find(opts.get(key))
	option.select(maxi(0,selected))
	option.tooltip_text=option.get_item_text(option.selected)
	option.item_selected.connect(func(index: int): option.tooltip_text=option.get_item_text(index))
	option.item_selected.connect(_filter.bind(ui,body,opts,key,values))

static func _filter(index: int,ui,body: VBoxContainer,opts: Dictionary,key: String,values: Array) -> void:
	if index<0 or index>=values.size(): return
	var offset: int = ui.page_scroll.scroll_vertical if key.begins_with("history_") else 0
	opts[key] = values[index]
	opts["page"] = 0
	_render(ui,body,opts)
	_scroll(ui,offset)

static func _search(value: String,ui,body: VBoxContainer,opts: Dictionary) -> void:
	opts["query"] = value.strip_edges()
	_view(ui,body,opts,"players")

static func _scroll(ui,offset: int) -> void:
	if is_instance_valid(ui.page_scroll):
		ui.page_scroll.set_deferred("scroll_vertical",offset)

static func _view(ui,body: VBoxContainer,opts: Dictionary,view: String) -> void:
	opts["back"] = []
	opts["view"] = view
	opts["page"] = 0
	if view=="roster":
		ui._initialize_career_market()
	_render(ui,body,opts)
	_scroll(ui,0)

static func _enter(ui,body: VBoxContainer,opts: Dictionary,view: String,changes: Dictionary) -> void:
	var previous := opts.duplicate()
	previous.erase("back")
	previous["scroll"] = ui.page_scroll.scroll_vertical if is_instance_valid(ui.page_scroll) else 0
	var stack: Array = opts["back"]
	stack.append(previous)
	if stack.size()>64: stack.pop_front()
	opts.merge(changes,true)
	opts["view"] = view
	opts["page"] = 0
	_render(ui,body,opts)
	_scroll(ui,0)

static func _back(ui,body: VBoxContainer,opts: Dictionary) -> void:
	var stack: Array = opts["back"]
	if stack.is_empty():
		_view(ui,body,opts,"players")
		return
	var previous: Dictionary = stack.pop_back()
	var offset := int(previous.get("scroll",0))
	previous.erase("scroll")
	opts.merge(previous,true)
	_render(ui,body,opts)
	_scroll(ui,offset)

static func _back_button(ui,body: VBoxContainer,opts: Dictionary) -> void:
	var b := _action(ui,loc(ui,"‹ BACK","‹ НАЗАД"),_back.bind(ui,body,opts))
	b.name = "HLTVBack"
	body.add_child(b)

static func _page(ui,body: VBoxContainer,opts: Dictionary,delta: int) -> void:
	opts["page"] = maxi(0,int(opts["page"])+delta)
	_render(ui,body,opts)
	_scroll(ui,0)

static func _sort(ui,body: VBoxContainer,opts: Dictionary,key: String) -> void:
	opts["sort"] = key
	opts["page"] = 0
	_render(ui,body,opts)

static func _player(ui,body: VBoxContainer,opts: Dictionary,id: String,player_name: String = "") -> void:
	_enter(ui,body,opts,"player",{"player":id,"player_name":player_name,"history_days":0,"history_map":"","history_outcome":"","history_order":"date"})

static func _match(ui,body: VBoxContainer,opts: Dictionary,id: int) -> void:
	_enter(ui,body,opts,"match",{"match":id})

static func _group(ui,body: VBoxContainer,opts: Dictionary,key: String,name: String) -> void:
	_enter(ui,body,opts,"group",{"group":name,"group_key":key})

static func _render(ui,body: VBoxContainer,opts: Dictionary) -> void:
	if not is_instance_valid(body):
		return
	body.set_meta("pro_stats_view",str(opts["view"]))
	body.set_meta("hltv_page",int(opts["page"]))
	body.set_meta("hltv_player",str(opts["player"]))
	var top_view := str(opts["view"])
	var stack: Array = opts["back"]
	if not stack.is_empty(): top_view = str(stack[0]["view"])
	for tab in body.get_parent().find_children("ProStatsTab_*","Button",true,false):
		var active := str(tab.name)=="ProStatsTab_"+top_view
		tab.add_theme_stylebox_override("normal",ui._make_style(Color("#315676") if active else BG,BLUE if active else LINE,3))
	for child in body.get_children():
		body.remove_child(child)
		child.queue_free()
	var detail := str(opts["view"]) in ["player","match","group","roster"]
	var filters := body.get_parent().find_child("HLTVListFilters",true,false) as Control
	if is_instance_valid(filters): filters.visible = not detail
	var maps := Stats.filtered(ui.career) if detail else Stats.filtered(ui.career,int(opts["days"]),str(opts["tier"]),str(opts["map"]),str(opts["event"]),str(opts["team"]))
	var state := Stats.state(ui.career)
	body.add_child(ui._label(loc(ui,"Recorded maps: %d / %d · engine rating (not official HLTV rating)","Карт в выборке: %d / %d · рейтинг движка (не официальный рейтинг HLTV)") % [maps.size(),state["maps"].size()],12,MUTED,false))
	if int(state["discarded"]) > 0:
		body.add_child(ui._label(loc(ui,"Archive retains the latest 6000 official maps.","Архив хранит последние 6000 официальных карт."),11,MUTED,false))
	if maps.is_empty() and not detail:
		var empty: Label = ui._label(loc(ui,"No recorded official maps in this filter. Play or advance the career to the next tournament. Legacy maps without scoreboards are not reconstructed.","Нет официальных карт по выбранным фильтрам. Измени фильтры или дождись новых матчей. Старые карты без протоколов недоступны."),14,WHITE,false)
		empty.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		body.add_child(empty)
		return
	match str(opts["view"]):
		"results": _results(ui,body,opts,maps)
		"teams": _groups(ui,body,opts,maps,"team")
		"events": _groups(ui,body,opts,maps,"event")
		"player": _player_view(ui,body,opts,maps)
		"match": _match_view(ui,body,opts,maps)
		"group": _group_view(ui,body,opts,maps)
		"roster": _roster_view(ui,body,opts)
		_: _players(ui,body,opts,maps)

static func _cell(ui,parent: Control,value: String,width: int,color: Color = WHITE) -> void:
	var label: Label = ui._label(value,12,color,false)
	label.custom_minimum_size.x = width
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	label.tooltip_text=value
	label.mouse_filter=Control.MOUSE_FILTER_PASS
	parent.add_child(label)

static func _line(ui,parent: Control,alternate: bool = false) -> HBoxContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel",ui._make_style(BG if alternate else Color("#323d49"),LINE,0))
	parent.add_child(p)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation",4)
	p.add_child(row)
	return row

static func _name(ui,row: Control,id: String,name: String,callback: Callable) -> void:
	var button := _action(ui,name,callback)
	button.name = "HLTVPlayer_"+id
	button.tooltip_text = name+" · "+loc(ui,"Open official profile","Открыть профиль HLTV")
	button.icon = Art.avatar(id)
	button.expand_icon = true
	button.add_theme_constant_override("icon_max_width",24)
	button.custom_minimum_size = Vector2(120,26)
	button.add_theme_stylebox_override("normal",StyleBoxEmpty.new())
	button.add_theme_color_override("font_color",BLUE)
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	row.add_child(button)

static func _pager(ui,body: VBoxContainer,opts: Dictionary,total: int,size: int = PAGE_SIZE) -> void:
	var pages := maxi(1,ceili(float(total)/size))
	var row := HBoxContainer.new()
	body.add_child(row)
	var prev := _action(ui,"‹",_page.bind(ui,body,opts,-1))
	prev.name = "HLTVPrevious"
	prev.disabled = int(opts["page"]) <= 0
	row.add_child(prev)
	row.add_child(ui._label("%d / %d" % [int(opts["page"])+1,pages],12,MUTED,true))
	var next := _action(ui,"›",_page.bind(ui,body,opts,1))
	next.name = "HLTVNext"
	next.disabled = int(opts["page"])+1 >= pages
	row.add_child(next)

static func _toggle_columns(ui,body: VBoxContainer,opts: Dictionary) -> void:
	opts["expanded"] = not bool(opts["expanded"])
	_render(ui,body,opts)

static func _players(ui,body: VBoxContainer,opts: Dictionary,maps: Array) -> void:
	var ranked := Stats.rankings(maps,int(opts["min"]),str(opts["query"]),str(opts["sort"]),str(opts["team"]))
	var table := panel(ui,body)
	var title := HBoxContainer.new()
	table.add_child(title)
	var heading: Label = ui._label(loc(ui,"Players","Игроки") + "  ·  " + str(ranked.size()),18,WHITE,true)
	heading.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.add_child(heading)
	title.add_child(_action(ui,loc(ui,"Standard","Обычная") if bool(opts["expanded"]) else loc(ui,"Detailed","Подробная"),_toggle_columns.bind(ui,body,opts)))
	var specs: Array = [[loc(ui,"Maps","Карты"),"maps",56],[loc(ui,"Rounds","Раунды"),"rounds",68],["K-D Diff","diff",72],["K/D","kd",55],["Rating","rating",64]]
	if bool(opts["expanded"]):
		specs = [[loc(ui,"Maps","Карты"),"maps",56],["K/D","kd",55],["ADR","adr",55],["KAST","kast",60],["HS%","hs_pct",55],["Rating","rating",64]]
	var header := _line(ui,table)
	var name: Label = ui._label(loc(ui,"Player","Игрок"),13,BLUE,true)
	name.custom_minimum_size.x = 120
	name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(name)
	_cell(ui,header,loc(ui,"Teams","Команды"),82,BLUE)
	for spec in specs:
		var b := _action(ui,str(spec[0]),_sort.bind(ui,body,opts,str(spec[1])),opts["sort"]==spec[1])
		b.add_theme_font_size_override("font_size",11)
		b.custom_minimum_size = Vector2(int(spec[2]),26)
		b.clip_text = true
		header.add_child(b)
	var offset := int(opts["page"])*PAGE_SIZE
	for i in range(offset,mini(ranked.size(),offset+PAGE_SIZE)):
		var p: Dictionary = ranked[i]
		var row := _line(ui,table,i%2==0)
		_name(ui,row,str(p["id"]),str(p["name"]),_player.bind(ui,body,opts,str(p["id"])))
		var teams := HBoxContainer.new()
		teams.custom_minimum_size.x = 82
		teams.alignment = BoxContainer.ALIGNMENT_CENTER
		teams.add_theme_constant_override("separation",3)
		row.add_child(teams)
		teams.tooltip_text = "/".join(PackedStringArray(p["teams"].keys()))
		for tag in p["teams"].keys().slice(0,3):
			teams.add_child(Art.view(Art.logo(str(tag)),Vector2(22,22)))
		for spec in specs:
			var key := str(spec[1])
			var value := float(p[key])
			var label := str(int(value)) if key in ["maps","rounds"] else ("%+d" % int(value) if key=="diff" else ("%.1f%%" % value if key in ["kast","hs_pct"] else ("%.0f" % value if key=="adr" else "%.2f" % value)))
			var tint := WHITE
			if key == "rating":
				tint = GREEN if value>=1.15 else (RED if value<0.90 else WHITE)
			elif key=="diff":
				tint = GREEN if value>=0 else RED
			_cell(ui,row,label,int(spec[2]),tint)
	if ranked.is_empty():
		table.add_child(ui._label(loc(ui,"No players match these filters.","Нет игроков по заданным фильтрам."),13,MUTED,false))
	_pager(ui,body,opts,ranked.size())

static func _groups(ui,body: VBoxContainer,opts: Dictionary,maps: Array,key: String) -> void:
	var groups := Stats.groups(maps,key)
	var box := panel(ui,body,loc(ui,"Teams","Команды") if key=="team" else loc(ui,"Events","Турниры"))
	var offset := int(opts["page"])*PAGE_SIZE
	for i in range(offset,mini(groups.size(),offset+PAGE_SIZE)):
		var p: Dictionary = groups[i]
		var row := _line(ui,TeamBackdrops.surface(box,str(p["name"]),3) if key=="team" else box,i%2==0)
		if key=="team":
			row.add_child(Art.view(Art.logo(str(p["name"])),Vector2(28,28)))
		var link := _action(ui,str(p["name"]),_group.bind(ui,body,opts,key,str(p["name"])))
		link.name = "HLTVGroup_"+key+"_"+str(i)
		link.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		link.alignment = HORIZONTAL_ALIGNMENT_LEFT
		if key=="team": TeamBackdrops.button(link,str(p["name"]))
		row.add_child(link)
		_cell(ui,row,"%d %s" % [p["maps"],loc(ui,"maps","карт")],90)
		if key=="team":
			_cell(ui,row,"%.0f%% WR" % (100.0*float(p["wins"])/maxf(1.0,float(p["maps"]))),85)
		_cell(ui,row,"%d %s" % [p["players"].size(),loc(ui,"players","игроков")],100)
	_pager(ui,body,opts,groups.size())

static func team_cell(ui, parent: Control, tag: String, right: bool, won: bool) -> void:
	var brand := TeamBackdrops.surface(parent,tag,2)
	var group := HBoxContainer.new()
	group.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	group.add_theme_constant_override("separation",6)
	brand.add_child(group)
	var logo := Art.view(Art.logo(tag),Vector2(28,28))
	var team_name: Label = ui._label(tag,14,WHITE if won else MUTED,true)
	team_name.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	team_name.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
	team_name.tooltip_text=tag
	team_name.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT if right else HORIZONTAL_ALIGNMENT_LEFT
	team_name.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	if not right: group.add_child(logo)
	group.add_child(team_name)
	if right: group.add_child(logo)

static func score_cell(ui,parent: Control,a: int,b: int,large: bool=false) -> void:
	var scores := HBoxContainer.new()
	scores.custom_minimum_size.x=100 if large else 76
	scores.alignment=BoxContainer.ALIGNMENT_CENTER
	scores.add_theme_constant_override("separation",5)
	parent.add_child(scores)
	for index in range(3):
		var value := str(a) if index==0 else (str(b) if index==2 else ":")
		var tint := GREEN if (index==0 and a>b) or (index==2 and b>a) else (MUTED if index==1 else WHITE)
		var number: Label = ui._label(value,27 if large else 17,tint,true)
		number.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
		number.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
		number.custom_minimum_size.x=24 if index!=1 else 8
		scores.add_child(number)

static func _results(ui,body: VBoxContainer,opts: Dictionary,maps: Array) -> void:
	var reversed := maps.duplicate()
	reversed.sort_custom(func(a: Dictionary,b: Dictionary) -> bool: return int(a["day"]) > int(b["day"]) if int(a["day"]) != int(b["day"]) else int(a["id"]) > int(b["id"]))
	var box := panel(ui,body,loc(ui,"LATEST MAP RESULTS","ПОСЛЕДНИЕ РЕЗУЛЬТАТЫ КАРТ"))
	var offset := int(opts["page"])*PAGE_SIZE
	var last_day := -1
	for i in range(offset,mini(reversed.size(),offset+PAGE_SIZE)):
		var m: Dictionary = reversed[i]
		if int(m["day"]) != last_day:
			last_day = int(m["day"])
			box.add_child(ui._label(Calendar.date_text(last_day),13,BLUE,true))
		var row := _line(ui,box,i%2==0)
		team_cell(ui,row,str(m["a"]),true,int(m["score_a"])>int(m["score_b"]))
		score_cell(ui,row,int(m["score_a"]),int(m["score_b"]))
		team_cell(ui,row,str(m["b"]),false,int(m["score_b"])>int(m["score_a"]))
		_cell(ui,row,str(m["map"]).capitalize(),78,MUTED)
		var event_label: Label = ui._label("%s · %s" % [m["tier"],m["event"]],11,MUTED,false)
		event_label.custom_minimum_size.x = 100
		event_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		row.add_child(event_label)
		var match_button := _action(ui,loc(ui,"MATCH","МАТЧ"),_match.bind(ui,body,opts,int(m["id"])))
		match_button.name = "HLTVMatch_"+str(m["id"])
		row.add_child(match_button)
	_pager(ui,body,opts,reversed.size())

static func _roster_view(ui,body: VBoxContainer,opts: Dictionary) -> void:
	var roster := Stats.roster(ui.career)
	var box := panel(ui,body,loc(ui,"CURRENT CLUB ROSTERS","ТЕКУЩИЕ СОСТАВЫ КЛУБОВ"))
	var search := LineEdit.new()
	search.name = "HLTVRosterSearch"
	search.placeholder_text = loc(ui,"Player or team","Игрок или команда")
	search.text = str(opts.get("roster_query",""))
	box.add_child(search)
	search.text_submitted.connect(func(value: String):
		opts["roster_query"] = value.strip_edges()
		opts["page"] = 0
		_render(ui,body,opts))
	var query := search.text.to_lower()
	var visible_rows: Array = []
	for p in roster:
		if query.is_empty() or str(p["name"]).to_lower().contains(query) or str(p["team"]).to_lower().contains(query):
			visible_rows.append(p)
	var offset := int(opts["page"])*PAGE_SIZE
	for i in range(offset,mini(offset+PAGE_SIZE,visible_rows.size())):
		var p: Dictionary = visible_rows[i]
		var row := _line(ui,box,i%2==0)
		row.add_child(Art.view(Art.logo(str(p["team"])),Vector2(24,24)))
		_name(ui,row,str(p["id"]),str(p["name"]),_player.bind(ui,body,opts,str(p["id"]),str(p["name"])))
		var club := str(p["team"])
		var link := _action(ui,club+" ↗",_group.bind(ui,body,opts,"team",club))
		link.custom_minimum_size.x=80
		row.add_child(link)
		_cell(ui,row,str(p["role"]),100)
	if visible_rows.is_empty(): box.add_child(ui._label(loc(ui,"No registered players found.","Нет игроков по запросу."),13,MUTED,false))
	_pager(ui,body,opts,visible_rows.size())

static func _club_overview(ui,body: VBoxContainer,opts: Dictionary,box: VBoxContainer,tag: String,maps: Array) -> void:
	var report := ClubReport.build(maps,Stats.roster(ui.career),tag)
	var count := int(report["maps"])
	var wins := int(report["wins"])
	var gold := Color("#d7b87a")
	var violet := Color("#a69ac5")
	var brand := TeamBackdrops.banner(box,tag)
	var banner := Visuals.flow(brand)
	banner.add_child(Art.view(Art.logo(tag),Vector2(76,76)))
	var identity := VBoxContainer.new()
	identity.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	banner.add_child(identity)
	Visuals.label(identity,tag,25,WHITE)
	Visuals.label(identity,loc(ui,"OFFICIAL CLUB RECORD","ПРОФЕССИОНАЛЬНАЯ ИСТОРИЯ КЛУБА"),13,TeamBackdrops.accent(tag))
	Visuals.label(identity,loc(ui,"Retained official maps · Current roster separately","Сохранённые официальные карты · Действующий состав отдельно"),12,MUTED)
	var metrics := Visuals.flow(box)
	Visuals.tile(metrics,loc(ui,"Maps","Карты"),str(count),WHITE)
	Visuals.tile(metrics,loc(ui,"Win rate","Процент побед"),"%.1f%%"%(100.0*float(wins)/count) if count>0 else "—",GREEN)
	Visuals.tile(metrics,loc(ui,"Rounds W / L","Раунды В / П"),"%d / %d"%[report["rounds_for"],report["rounds_against"]] if count>0 else "—",BLUE)
	Visuals.segments(box,[[wins,GREEN],[report["losses"],RED]])
	Visuals.label(box,loc(ui,"%d wins · %d losses","%d побед · %d поражений")%[wins,report["losses"]],13,MUTED)
	var tiers: Dictionary=report["tiers"]
	var tier_flow := Visuals.flow(box)
	for spec in [["TIER 1",tiers["T1"],gold],["TIER 2",tiers["T2"],BLUE],["TIER 3",tiers["T3"],violet]]:
		Visuals.tile(tier_flow,str(spec[0]),str(spec[1]),spec[2],100)
	var other := maxi(0,count-int(tiers["T1"])-int(tiers["T2"])-int(tiers["T3"]))
	Visuals.segments(box,[[tiers["T1"],gold],[tiers["T2"],BLUE],[tiers["T3"],violet],[other,MUTED]])
	if other>0: Visuals.label(box,loc(ui,"Other maps: %d","Другие карты: %d")%other,12,MUTED)
	Visuals.label(box,loc(ui,"CURRENT ROSTER · %d","ДЕЙСТВУЮЩИЙ СОСТАВ · %d")%report["roster"].size(),14,BLUE)
	if report["roster"].is_empty():
		Visuals.label(box,loc(ui,"No confirmed active roster.","Нет подтверждённого действующего состава."),13,MUTED)
	else:
		var roster := Visuals.flow(box)
		for member in report["roster"]:
			var id := str(member["id"])
			var card := TeamBackdrops.surface(roster,tag,8)
			var frame := card.get_parent() as Control
			frame.custom_minimum_size.x=142
			var portrait := Art.view(Art.avatar(id),Vector2(58,58))
			portrait.size_flags_horizontal=Control.SIZE_SHRINK_CENTER
			card.add_child(portrait)
			var link := _action(ui,str(member["name"])+" ↗",_player.bind(ui,body,opts,id,str(member["name"])))
			link.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
			link.tooltip_text=str(member["name"])
			card.add_child(link)
			Visuals.label(card,str(member["role"]),13,BLUE)
			Visuals.label(card,"%.2f RTG"%float(member["rating"]) if member.has("rating") else "— RTG",20,GREEN if float(member.get("rating",0))>=1.15 else WHITE)
			Visuals.label(card,loc(ui,"%d club maps","%d карт за клуб")%member["maps"],12,MUTED)
	Visuals.label(box,loc(ui,"RECENT RESULTS · LAST 5","ПОСЛЕДНИЕ РЕЗУЛЬТАТЫ · 5 КАРТ"),14,BLUE)
	if report["recent"].is_empty():
		Visuals.label(box,loc(ui,"No official results retained yet.","Сохранённых официальных результатов пока нет."),13,MUTED)
	else:
		var recent := Visuals.flow(box)
		for entry in report["recent"]:
			var opponent := str(entry["opponent"])
			var won := bool(entry["won"])
			var link := _action(ui,"%s %d:%d\n%s · %s"%[opponent,entry["score_for"],entry["score_against"],str(entry["map"]).capitalize(),loc(ui,"WIN","ПОБЕДА") if won else loc(ui,"LOSS","ПОРАЖЕНИЕ")],_match.bind(ui,body,opts,int(entry["id"])))
			TeamBackdrops.button(link,opponent)
			link.icon=Art.logo(opponent)
			link.expand_icon=true
			link.add_theme_constant_override("icon_max_width",28)
			link.custom_minimum_size=Vector2(152,58)
			link.size_flags_horizontal=Control.SIZE_EXPAND_FILL
			link.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
			link.add_theme_color_override("font_color",GREEN if won else RED)
			link.tooltip_text=Calendar.date_text(int(entry["day"]))+" · "+str(entry["event"])+" · "+opponent
			recent.add_child(link)

static func _group_view(ui,body: VBoxContainer,opts: Dictionary,_maps: Array) -> void:
	_back_button(ui,body,opts)
	var key := str(opts["group_key"])
	var name := str(opts["group"])
	var group_maps := Stats.filtered(ui.career,0,"","",name if key=="event" else "",name if key=="team" else "")
	var box := panel(ui,body,name if key!="team" else loc(ui,"CLUB OVERVIEW","ОБЗОР КЛУБА"))
	if key=="team":
		_club_overview(ui,body,opts,box,name,group_maps)
		box=panel(ui,body,loc(ui,"HISTORICAL PLAYER STATISTICS","ИСТОРИЧЕСКАЯ СТАТИСТИКА ИГРОКОВ"))
	var ranking := Stats.rankings(group_maps,1,"","rating",name if key=="team" else "")
	box.add_child(ui._label(loc(ui,"%d maps · %d players","%d карт · %d игроков") % [group_maps.size(),ranking.size()],14,MUTED,false))
	for i in range(mini(12,ranking.size())):
		var p: Dictionary = ranking[i]
		var row := _line(ui,box,i%2==0)
		_name(ui,row,str(p["id"]),str(p["name"]),_player.bind(ui,body,opts,str(p["id"])))
		_cell(ui,row,"%.2f" % float(p["rating"]),65,GREEN if float(p["rating"])>=1.15 else WHITE)
		_cell(ui,row,str(p["maps"]),60)
	if not group_maps.is_empty(): _results(ui,body,opts,group_maps)

# Public competitive evidence independent of account prestige. The historical
# window is the available archive, not a reconstruction of lifetime matches.
static func _person_dossier(ui,parent: Control,data: Dictionary) -> void:
	var card := panel(ui,parent,loc(ui,"PERSON · PROFESSIONAL RECORD","ЛИЧНОСТЬ · ПРОФЕССИОНАЛЬНОЕ ДОСЬЕ"))
	card.name="HLTVPersonDossier"
	var count := int(data["maps"])
	var verified := int(data["verified_maps"])
	var legacy := int(data["legacy_maps"])
	var gold := Color("#d7b87a")
	var violet := Color("#a69ac5")
	var flow := Visuals.flow(card)
	Visuals.tile(flow,loc(ui,"Official maps","Официальные карты"),str(count),WHITE)
	Visuals.tile(flow,loc(ui,"Average rating","Средний рейтинг"),"%.2f"%float(data["rating"]) if count>0 else "—",BLUE)
	Visuals.tile(flow,loc(ui,"Win rate","Процент побед"),"%.1f%%"%(100.0*float(data["wins"])/count) if count>0 else "—",GREEN)
	var tiers: Dictionary=data["tiers"]
	Visuals.label(card,loc(ui,"COMPETITIVE EXPERIENCE","ОПЫТ НА ПРО-СЦЕНЕ"),13,MUTED)
	var tier_flow := Visuals.flow(card)
	for spec in [["TIER 1",tiers["T1"],gold],["TIER 2",tiers["T2"],BLUE],["TIER 3",tiers["T3"],violet]]:
		Visuals.tile(tier_flow,str(spec[0]),str(spec[1]),spec[2])
	var other := maxi(0,count-int(tiers["T1"])-int(tiers["T2"])-int(tiers["T3"]))
	Visuals.segments(card,[[tiers["T1"],gold],[tiers["T2"],BLUE],[tiers["T3"],violet],[other,MUTED]])
	if other>0: Visuals.label(card,loc(ui,"Other / unclassified: %d","Другие / без тира: %d")%other,12,MUTED)
	Visuals.label(card,loc(ui,"CAREER HONORS","НАГРАДЫ КАРЬЕРЫ"),13,MUTED)
	var honors: Dictionary=data["honors"]
	var awards := Visuals.flow(card)
	for spec in [[loc(ui,"Titles","Титулы"),honors["titles"]],["MVP",honors["mvps"]],["TOP 20",honors["top20"]],["#1",honors["number_one"]]]:
		Visuals.tile(awards,str(spec[0]),str(spec[1]),gold if int(spec[1])>0 else MUTED)
	Visuals.label(card,loc(ui,"RECORD COVERAGE","ПРОВЕРКА ИСТОРИИ"),13,MUTED)
	Visuals.segments(card,[[verified,GREEN],[legacy,MUTED]])
	Visuals.label(card,loc(ui,"Lineup-checked: %d · Earlier / unchecked: %d","С проверкой состава: %d · Без новой проверки: %d")%[verified,legacy],13,MUTED)
	Visuals.label(card,loc(ui,"Retained official maps only. Career records are independent of FACEIT accounts and the selected match filter.","Только сохранённые официальные карты. Карьера не зависит от FACEIT-аккаунта и текущего фильтра матчей."),12,MUTED)
	if int(data["discarded"])>0:
		Visuals.label(card,loc(ui,"Earlier maps outside the retained archive are not counted here.","Карты вне доступного архива здесь не учитываются."),12,MUTED)

static func _player_view(ui,body: VBoxContainer,opts: Dictionary,maps: Array) -> void:
	var id := str(opts["player"])
	_back_button(ui,body,opts)
	var played := Stats.player_maps(maps,id)
	var p := Stats.player_summary(played)
	body.set_meta("hltv_profile_maps",played.size())
	var box := panel(ui,body)
	var overview := Visuals.flow(box)
	overview.add_child(Art.view(Art.avatar(id),Vector2(100,100)))
	var details := VBoxContainer.new()
	details.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	overview.add_child(details)
	var roster_entry := {}
	for member in Stats.roster(ui.career):
		if str(member["id"])==id:
			roster_entry = member
			break
	var nickname := str(roster_entry.get("name",p.get("name",opts.get("player_name",id))))
	if nickname.is_empty(): nickname = id
	var identity := World.profile(ui.career,id)
	ProfileName.add(ui,details,identity,nickname,26,WHITE,200.0,"HLTVProfileName")
	var dossier := PersonDossier.build(ui.career,id)
	var membership: Dictionary=dossier.get("membership",{})
	if membership.get("status","")=="ACTIVE":
		var club := str(membership["team"])
		var team_link := _action(ui,club+" · "+str(membership["role"])+" ↗",_group.bind(ui,body,opts,"team",club),true)
		TeamBackdrops.button(team_link,club)
		team_link.icon=Art.logo(club)
		team_link.expand_icon=true
		team_link.add_theme_constant_override("icon_max_width",28)
		team_link.tooltip_text=loc(ui,"Current team","Текущая команда")+": "+club
		details.add_child(team_link)
	elif membership.get("status","")=="CONFLICT":
		var uncertain: Label=ui._label(loc(ui,"Current team not confirmed","Текущая команда не подтверждена"),13,MUTED,false)
		uncertain.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
		details.add_child(uncertain)
	if membership.get("status","")=="NONE":
		Visuals.label(details,loc(ui,"No active club contract","Нет действующего клубного контракта"),13,MUTED)
	if not dossier.is_empty(): _person_dossier(ui,box,dossier)
	if played.is_empty():
		details.add_child(ui._label(loc(ui,"No official maps recorded yet.","Официальных карт пока нет."),14,MUTED,false))
		if not identity.is_empty() and not bool(identity.get("is_alias",false)) and not id.begins_with("npc_alt_"):
			ProfileLayout.biography_content(ui,panel(ui,body),identity)
		return
	var latest: Array = played[0]["row"]
	details.add_child(ui._label(loc(ui,"Last recorded: ","Последняя запись: ")+Calendar.date_text(int(played[0]["match"]["day"]))+" · "+str(latest[Stats.ROLE]),12,MUTED,false))
	var teams := HFlowContainer.new()
	details.add_child(teams)
	for tag in p["teams"]:
		var team_link := _action(ui,str(tag),_group.bind(ui,body,opts,"team",str(tag)))
		TeamBackdrops.button(team_link,str(tag))
		team_link.icon = Art.logo(str(tag))
		team_link.expand_icon = true
		team_link.add_theme_constant_override("icon_max_width",20)
		teams.add_child(team_link)
	var performance := panel(ui,box,loc(ui,"MATCH PERFORMANCE","СТАТИСТИКА МАТЧЕЙ"))
	var metrics := Visuals.flow(performance)
	for spec in [[loc(ui,"Maps","Карты"),str(p["maps"])],[loc(ui,"Win rate","Победы, %"),"%.1f%%"%(100.0*float(p["wins"])/maxf(1.0,float(p["maps"])))],["Rating","%.2f"%float(p["rating"])],["K/D","%.2f"%float(p["kd"])],["ADR","%.1f"%float(p["adr"])],["KAST","%.1f%%"%float(p["kast"])],["KPR","%.2f"%float(p["kpr"])],["DPR","%.2f"%float(p["dpr"])],["HS%","%.1f%%"%float(p["hs_pct"])]]:
		Visuals.tile(metrics,str(spec[0]),str(spec[1]),BLUE if str(spec[0])=="Rating" else WHITE,104.0)
	if not identity.is_empty() and not bool(identity.get("is_alias",false)) and not id.begins_with("npc_alt_"):
		ProfileLayout.biography_content(ui,panel(ui,body),identity)
	var form := panel(ui,body,loc(ui,"RECENT FORM · LAST 10 MAPS","ФОРМА · ПОСЛЕДНИЕ 10 КАРТ"))
	var wins := 0
	var recent := played.slice(0,10)
	for entry in recent:
		wins+=int(Stats.player_won(entry))
	Visuals.label(form,loc(ui,"%d wins / %d losses","%d побед / %d поражений")%[wins,recent.size()-wins],14,WHITE)
	Visuals.segments(form,[[wins,GREEN],[recent.size()-wins,RED]])
	var flow := Visuals.flow(form)
	for entry in recent:
		var m: Dictionary = entry["match"]
		var row: Array = entry["row"]
		var won := Stats.player_won(entry)
		var side := int(row[Stats.SIDE])
		var score := "%d:%d"%[m["score_a"] if side==0 else m["score_b"],m["score_b"] if side==0 else m["score_a"]]
		var b := _action(ui,"%s · %s\n%s · %.2f RTG"%[str(m["map"]).capitalize(),score,loc(ui,"WIN","ПОБЕДА") if won else loc(ui,"LOSS","ПОРАЖЕНИЕ"),float(row[Stats.RATING])],_match.bind(ui,body,opts,int(m["id"])))
		b.custom_minimum_size=Vector2(132,58)
		b.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		b.tooltip_text = Calendar.date_text(int(m["day"]))+" · "+str(m["map"])+" · "+str(m["event"])
		b.add_theme_color_override("font_color",GREEN if won else RED)
		b.add_theme_font_size_override("font_size",13)
		b.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
		flow.add_child(b)
	var history_box := panel(ui,body,loc(ui,"MATCH HISTORY","ИСТОРИЯ МАТЧЕЙ"))
	history_box.name = "HLTVHistory"
	var filters := HFlowContainer.new()
	history_box.add_child(filters)
	_option(ui,filters,body,opts,"history_days",loc(ui,"Period","Период"),[loc(ui,"All","Все"),"30","90","365"],[0,30,90,365])
	var map_values: Array = [""]
	var map_labels: Array = [loc(ui,"All","Все")]
	for entry in played:
		var map_name := str(entry["match"]["map"])
		if not map_name in map_values:
			map_values.append(map_name)
			map_labels.append(map_name.capitalize())
	_option(ui,filters,body,opts,"history_map",loc(ui,"Map","Карта"),map_labels,map_values)
	_option(ui,filters,body,opts,"history_outcome",loc(ui,"Result","Итог"),[loc(ui,"All","Все"),loc(ui,"Wins","Победы"),loc(ui,"Losses","Поражения")],["","win","loss"])
	_option(ui,filters,body,opts,"history_order",loc(ui,"Sort","Сортировка"),[loc(ui,"Newest first","Сначала новые"),loc(ui,"Best rating","Лучший рейтинг")],["date","rating"])
	var filtered := Stats.history(played,int(ui.career.get("day",1)),int(opts["history_days"]),str(opts["history_map"]),str(opts["history_outcome"]),str(opts["history_order"]))
	history_box.set_meta("match_count",filtered.size())
	history_box.add_child(ui._label(loc(ui,"%d of %d recorded maps","%d из %d записанных карт") % [filtered.size(),played.size()],12,MUTED,false))
	var header := _line(ui,history_box)
	var name_label: Label = ui._label(loc(ui,"MATCH / DATE","МАТЧ / ДАТА"),12,BLUE,true)
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(name_label)
	_cell(ui,header,loc(ui,"W/L","В/П"),25,BLUE)
	_cell(ui,header,"K/D/A",76,BLUE)
	_cell(ui,header,"RTG",56,BLUE)
	_cell(ui,header,"",65)
	var offset := int(opts["page"])*HISTORY_SIZE
	for i in range(offset,mini(filtered.size(),offset+HISTORY_SIZE)):
		var entry: Dictionary = filtered[i]
		var m: Dictionary = entry["match"]
		var row_data: Array = entry["row"]
		var side := int(row_data[Stats.SIDE])
		var won := Stats.player_won(entry)
		var row := _line(ui,history_box,i%2==0)
		var opponent := str(m["b"] if side==0 else m["a"])
		row.add_child(Art.view(Art.logo(opponent),Vector2(28,28)))
		var description := VBoxContainer.new()
		description.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(description)
		var title: Label = ui._label("%s  %d:%d  %s" % [m["a"] if side==0 else m["b"],m["score_a"] if side==0 else m["score_b"],m["score_b"] if side==0 else m["score_a"],opponent],14,WHITE,true)
		title.autowrap_mode = TextServer.AUTOWRAP_OFF
		title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		description.add_child(title)
		var sub: Label = ui._label(Calendar.date_text(int(m["day"]))+" · "+str(m["map"]).capitalize()+" · "+str(m["event"]),11,MUTED,false)
		sub.autowrap_mode = TextServer.AUTOWRAP_OFF
		sub.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		description.add_child(sub)
		_cell(ui,row,loc(ui,"W","В") if won else loc(ui,"L","П"),25,GREEN if won else RED)
		_cell(ui,row,"%d/%d/%d" % [row_data[Stats.K],row_data[Stats.D],row_data[Stats.A]],76)
		_cell(ui,row,"%.2f" % float(row_data[Stats.RATING]),56,GREEN if float(row_data[Stats.RATING])>=1.15 else (RED if float(row_data[Stats.RATING])<0.90 else WHITE))
		var match_button := _action(ui,loc(ui,"MATCH","МАТЧ"),_match.bind(ui,body,opts,int(m["id"])))
		match_button.name = "HLTVMatch_"+str(m["id"])
		row.add_child(match_button)
	if filtered.is_empty(): history_box.add_child(ui._label(loc(ui,"No matches with these filters.","Нет матчей по выбранным фильтрам."),13,MUTED,false))
	_pager(ui,body,opts,filtered.size(),HISTORY_SIZE)

static func _match_view(ui,body: VBoxContainer,opts: Dictionary,maps: Array) -> void:
	_back_button(ui,body,opts)
	for m in maps:
		if int(m["id"]) != int(opts["match"]):
			continue
		var box := panel(ui,body,str(m["event"]))
		var score := _line(ui,box,true)
		team_cell(ui,score,str(m["a"]),true,int(m["score_a"])>int(m["score_b"]))
		score_cell(ui,score,int(m["score_a"]),int(m["score_b"]),true)
		team_cell(ui,score,str(m["b"]),false,int(m["score_b"])>int(m["score_a"]))
		box.add_child(ui._label("%s · %s · %s" % [m["map"],m["tier"],Calendar.date_text(int(m["day"]))],13,MUTED,false))
		for side in [0,1]:
			var tag := str(m["a"] if side==0 else m["b"])
			var team_brand := TeamBackdrops.banner(box,tag,5,false)
			var team := _action(ui,tag,_group.bind(ui,body,opts,"team",tag))
			TeamBackdrops.button(team,tag)
			team.icon = Art.logo(tag)
			team.expand_icon = true
			team.add_theme_constant_override("icon_max_width",24)
			team_brand.add_child(team)
			var heading := _line(ui,box)
			var n: Label = ui._label(loc(ui,"PLAYER","ИГРОК"),12,BLUE,true)
			n.custom_minimum_size.x = 120
			n.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			heading.add_child(n)
			for spec in [[loc(ui,"ROLE","РОЛЬ"),72],["K",35],["D",35],["A",35],["ADR",56],["KAST",65],["RTG",58]]:
				_cell(ui,heading,str(spec[0]),int(spec[1]),BLUE)
			for p in m["rows"]:
				if int(p[Stats.SIDE]) != side:
					continue
				var row := _line(ui,box)
				_name(ui,row,str(p[Stats.ID]),str(p[Stats.NAME]),_player.bind(ui,body,opts,str(p[Stats.ID])))
				var role := RoleDisplay.recorded({"role":p[Stats.ROLE]} if p.size()>Stats.ROLE else {})
				_cell(ui,row,role,72,RoleDisplay.ink(role))
				for k in [Stats.K,Stats.D,Stats.A]:
					_cell(ui,row,str(p[k]),35)
				_cell(ui,row,"%.0f" % (float(p[Stats.DMG])/maxf(1.0,float(m["rounds"]))),56)
				_cell(ui,row,"%.1f%%" % (100.0*float(p[Stats.KAST])/maxf(1.0,float(m["rounds"]))),65)
				_cell(ui,row,"%.2f" % float(p[Stats.RATING]),58,GREEN if float(p[Stats.RATING])>=1.15 else WHITE)
		return
	body.add_child(ui._label(loc(ui,"This map is no longer in the retained archive.","Эта карта больше не хранится в архиве."),14,MUTED,false))
