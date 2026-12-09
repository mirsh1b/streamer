extends RefCounted

const Stats = preload("res://scripts/pro_stats.gd")
const Art = preload("res://scripts/visual_assets.gd")
const BG := Color("#252e38")
const PANEL := Color("#2d3742")
const LINE := Color("#43505d")
const BLUE := Color("#8fb4d5")
const WHITE := Color("#eef4fa")
const MUTED := Color("#a5b8ca")
const GREEN := Color("#8bd59a")
const RED := Color("#ec9a9a")
const PAGE_SIZE := 50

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
	var brand: Label = ui._label("NEXT ROUND   |   STATS",20,WHITE,true)
	brand.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(brand)
	header.add_child(ui._button(loc(ui,"PRO SCENE","ПРО-СЦЕНА"),Callable(ui,"_show_page").bind("SCENE"),false))
	root.add_child(ui._label(loc(ui,"Official competitive database · CS2","База официальных матчей · CS2"),12,MUTED,false))
	var opts := {"days":0,"tier":"","map":"","event":"","team":"","min":1,"query":"","sort":"rating","page":0,"view":"players","player":"","match":0,"expanded":false,"player_tab":"overview"}
	var tabs := HFlowContainer.new()
	root.add_child(tabs)
	var filter_box := panel(ui,root,loc(ui,"Match filters","Фильтры матчей"))
	var filters := HFlowContainer.new()
	filters.add_theme_constant_override("h_separation",8)
	filter_box.add_child(filters)
	var body := VBoxContainer.new()
	body.name = "ProStatisticsResults"
	root.add_child(body)
	for item in [["players",loc(ui,"PLAYERS","ИГРОКИ")],["teams",loc(ui,"TEAMS","КОМАНДЫ")],["events",loc(ui,"EVENTS","ТУРНИРЫ")],["results",loc(ui,"RESULTS","РЕЗУЛЬТАТЫ")]]:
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
	search.placeholder_text = loc(ui,"Search player","Поиск игрока")
	search.custom_minimum_size.x = 150
	filters.add_child(search)
	search.text_submitted.connect(_search.bind(ui,body,opts))
	filters.add_child(_action(ui,loc(ui,"SEARCH","НАЙТИ"),func(): _search(search.text,ui,body,opts)))
	_render(ui,body,opts)

static func _action(ui,title: String,callback: Callable,primary: bool = false) -> Button:
	var b: Button = ui._button(title,callback,primary)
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
	group.add_child(option)
	option.item_selected.connect(_filter.bind(ui,body,opts,key,values))

static func _filter(index: int,ui,body: VBoxContainer,opts: Dictionary,key: String,values: Array) -> void:
	opts[key] = values[index]
	opts["page"] = 0
	_render(ui,body,opts)

static func _search(value: String,ui,body: VBoxContainer,opts: Dictionary) -> void:
	opts["query"] = value.strip_edges()
	opts["view"] = "players"
	opts["page"] = 0
	_render(ui,body,opts)

static func _view(ui,body: VBoxContainer,opts: Dictionary,view: String) -> void:
	opts["view"] = view
	opts["page"] = 0
	_render(ui,body,opts)

static func _page(ui,body: VBoxContainer,opts: Dictionary,delta: int) -> void:
	opts["page"] = maxi(0,int(opts["page"])+delta)
	_render(ui,body,opts)

static func _sort(ui,body: VBoxContainer,opts: Dictionary,key: String) -> void:
	opts["sort"] = key
	opts["page"] = 0
	_render(ui,body,opts)

static func _player(ui,body: VBoxContainer,opts: Dictionary,id: String) -> void:
	opts["player"] = id
	_view(ui,body,opts,"player")

static func _match(ui,body: VBoxContainer,opts: Dictionary,id: int) -> void:
	opts["match"] = id
	_view(ui,body,opts,"match")

static func _render(ui,body: VBoxContainer,opts: Dictionary) -> void:
	if not is_instance_valid(body):
		return
	body.set_meta("pro_stats_view",str(opts["view"]))
	for child in body.get_children():
		body.remove_child(child)
		child.queue_free()
	var maps := Stats.filtered(ui.career,int(opts["days"]),str(opts["tier"]),str(opts["map"]),str(opts["event"]),str(opts["team"]))
	var state := Stats.state(ui.career)
	body.add_child(ui._label(loc(ui,"Recorded maps: %d / %d · engine rating (not official HLTV rating)","Карт в выборке: %d / %d · рейтинг движка (не официальный рейтинг HLTV)") % [maps.size(),state["maps"].size()],12,MUTED,false))
	if int(state["discarded"]) > 0:
		body.add_child(ui._label(loc(ui,"Archive retains the latest 6000 official maps.","Архив хранит последние 6000 официальных карт."),11,MUTED,false))
	if maps.is_empty():
		var empty: Label = ui._label(loc(ui,"No recorded official maps in this filter. Play or advance the career to the next tournament. Legacy maps without scoreboards are not reconstructed.","Нет записанных официальных карт. Сыграй матч или дождись турнира. Старые карты без протоколов не восстанавливаются."),14,WHITE,false)
		empty.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		body.add_child(empty)
		return
	match str(opts["view"]):
		"results": _results(ui,body,opts,maps)
		"teams": _groups(ui,body,opts,maps,"team")
		"events": _groups(ui,body,opts,maps,"event")
		"player": _player_view(ui,body,opts,maps)
		"match": _match_view(ui,body,opts,maps)
		_: _players(ui,body,opts,maps)

static func _cell(ui,parent: Control,value: String,width: int,color: Color = WHITE) -> void:
	var label: Label = ui._label(value,12,color,false)
	label.custom_minimum_size.x = width
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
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

static func _pager(ui,body: VBoxContainer,opts: Dictionary,total: int) -> void:
	var pages := maxi(1,ceili(float(total)/PAGE_SIZE))
	var row := HBoxContainer.new()
	body.add_child(row)
	var prev := _action(ui,"‹",_page.bind(ui,body,opts,-1))
	prev.disabled = int(opts["page"]) <= 0
	row.add_child(prev)
	row.add_child(ui._label("%d / %d" % [int(opts["page"])+1,pages],12,MUTED,true))
	var next := _action(ui,"›",_page.bind(ui,body,opts,1))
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
		var row := _line(ui,box,i%2==0)
		if key=="team":
			row.add_child(Art.view(Art.logo(str(p["name"])),Vector2(28,28)))
		var label: Label = ui._label(str(p["name"]),14,BLUE,true)
		label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(label)
		_cell(ui,row,"%d %s" % [p["maps"],loc(ui,"maps","карт")],90)
		if key=="team":
			_cell(ui,row,"%.0f%% WR" % (100.0*float(p["wins"])/maxf(1.0,float(p["maps"]))),85)
		_cell(ui,row,"%d %s" % [p["players"].size(),loc(ui,"players","игроков")],100)
	_pager(ui,body,opts,groups.size())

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
			box.add_child(ui._label(loc(ui,"Results for day %d","Результаты за день %d") % last_day,13,BLUE,true))
		var row := _line(ui,box,i%2==0)
		row.add_child(Art.view(Art.logo(str(m["a"])),Vector2(28,28)))
		var label: Label = ui._label("%s  %d : %d  %s · %s" % [m["a"],m["score_a"],m["score_b"],m["b"],m["map"]],14,WHITE,true)
		label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(label)
		row.add_child(Art.view(Art.logo(str(m["b"])),Vector2(28,28)))
		var event_label: Label = ui._label("%s · %s" % [m["tier"],m["event"]],11,MUTED,false)
		event_label.custom_minimum_size.x = 100
		event_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		row.add_child(event_label)
		row.add_child(_action(ui,loc(ui,"STATS","СТАТА"),_match.bind(ui,body,opts,int(m["id"]))))
	_pager(ui,body,opts,reversed.size())

static func _player_view(ui,body: VBoxContainer,opts: Dictionary,maps: Array) -> void:
	var id := str(opts["player"])
	body.add_child(_action(ui,loc(ui,"BACK TO PLAYERS","К ИГРОКАМ"),_view.bind(ui,body,opts,"players")))
	var played := Stats.player_maps(maps,id,str(opts["team"]))
	if played.is_empty():
		return
	var personal_maps: Array = []
	for entry in played:
		personal_maps.append(entry["match"])
	var all := Stats.rankings(personal_maps,1,"","rating",str(opts["team"]))
	var box := panel(ui,body)
	for p in all:
		if p["id"] != id:
			continue
		var overview := HBoxContainer.new()
		box.add_child(overview)
		var portrait := VBoxContainer.new()
		overview.add_child(portrait)
		portrait.add_child(Art.view(Art.avatar(id),Vector2(96,96)))
		var details := VBoxContainer.new()
		details.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		overview.add_child(details)
		details.add_child(ui._label(str(p["name"]),28,WHITE,true))
		details.add_child(ui._label("/".join(PackedStringArray(p["teams"].keys()))+" · "+str(p["maps"])+" "+loc(ui,"maps","карт"),12,MUTED,false))
		var metrics := GridContainer.new()
		metrics.columns = 3
		metrics.add_theme_constant_override("h_separation",12)
		metrics.add_theme_constant_override("v_separation",8)
		details.add_child(metrics)
		for spec in [["Rating","%.2f"%float(p["rating"])],["DPR","%.2f"%float(p["dpr"])],["KAST","%.1f%%"%float(p["kast"])],["K/D","%.2f"%float(p["kd"])],["ADR","%.1f"%float(p["adr"])],["KPR","%.2f"%float(p["kpr"])]]:
			var metric := VBoxContainer.new()
			metric.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			metrics.add_child(metric)
			metric.add_child(ui._label(str(spec[0]),11,MUTED,true))
			metric.add_child(ui._label(str(spec[1]),24,WHITE,true))
		box.add_child(ui._label(loc(ui,"Match history","История матчей"),16,BLUE,true))
		break
	var offset := int(opts["page"])*PAGE_SIZE
	for i in range(offset,mini(played.size(),offset+PAGE_SIZE)):
		var entry: Dictionary = played[i]
		var m: Dictionary = entry["match"]
		var p: Array = entry["row"]
		var row := _line(ui,box,i%2==0)
		var label: Label = ui._label("%s · %s %d · %s %d:%d %s" % [m["map"],loc(ui,"Day","День"),m["day"],m["a"],m["score_a"],m["score_b"],m["b"]],12,WHITE,false)
		label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(label)
		_cell(ui,row,"%d/%d/%d" % [p[Stats.K],p[Stats.D],p[Stats.A]],76)
		_cell(ui,row,"%.2f" % float(p[Stats.RATING]),56,GREEN if float(p[Stats.RATING])>=1.15 else WHITE)
		row.add_child(_action(ui,loc(ui,"MAP","КАРТА"),_match.bind(ui,body,opts,int(m["id"]))))
	_pager(ui,body,opts,played.size())

static func _match_view(ui,body: VBoxContainer,opts: Dictionary,maps: Array) -> void:
	body.add_child(_action(ui,loc(ui,"BACK TO RESULTS","К РЕЗУЛЬТАТАМ"),_view.bind(ui,body,opts,"results")))
	for m in maps:
		if int(m["id"]) != int(opts["match"]):
			continue
		var box := panel(ui,body,str(m["event"]))
		box.add_child(ui._label("%s  %d : %d  %s" % [m["a"],m["score_a"],m["score_b"],m["b"]],28,WHITE,true))
		box.add_child(ui._label("%s · %s · %s %d" % [m["map"],m["tier"],loc(ui,"Day","День"),m["day"]],13,MUTED,false))
		for side in [0,1]:
			box.add_child(ui._label(str(m["a"] if side==0 else m["b"]),16,BLUE,true))
			var heading := _line(ui,box)
			var n: Label = ui._label(loc(ui,"PLAYER","ИГРОК"),12,BLUE,true)
			n.custom_minimum_size.x = 120
			n.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			heading.add_child(n)
			for spec in [["K",35],["D",35],["A",35],["ADR",56],["KAST",65],["RTG",58]]:
				_cell(ui,heading,str(spec[0]),int(spec[1]),BLUE)
			for p in m["rows"]:
				if int(p[Stats.SIDE]) != side:
					continue
				var row := _line(ui,box)
				_name(ui,row,str(p[Stats.ID]),str(p[Stats.NAME]),_player.bind(ui,body,opts,str(p[Stats.ID])))
				for k in [Stats.K,Stats.D,Stats.A]:
					_cell(ui,row,str(p[k]),35)
				_cell(ui,row,"%.0f" % (float(p[Stats.DMG])/maxf(1.0,float(m["rounds"]))),56)
				_cell(ui,row,"%.1f%%" % (100.0*float(p[Stats.KAST])/maxf(1.0,float(m["rounds"]))),65)
				_cell(ui,row,"%.2f" % float(p[Stats.RATING]),58,GREEN if float(p[Stats.RATING])>=1.15 else WHITE)
		return
