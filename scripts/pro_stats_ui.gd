extends RefCounted

const Stats = preload("res://scripts/pro_stats.gd")
const Art = preload("res://scripts/visual_assets.gd")
const BG := Color("#172536")
const PANEL := Color("#22384e")
const LINE := Color("#35536c")
const BLUE := Color("#80b8e3")
const WHITE := Color("#eef4fa")
const MUTED := Color("#a5b8ca")
const GREEN := Color("#8bd59a")
const RED := Color("#ec9a9a")
const PAGE_SIZE := 25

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
	box.add_theme_constant_override("separation",7)
	margin.add_child(box)
	if not title.is_empty():
		box.add_child(ui._label(title,14,BLUE,true))
	return box

static func build(ui) -> void:
	var root := panel(ui,ui.page_container)
	root.name = "ProStatisticsPortal"
	var header := HBoxContainer.new()
	root.add_child(header)
	var brand: Label = ui._label("NEXT ROUND  /  PRO STATS",24,WHITE,true)
	brand.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(brand)
	header.add_child(ui._button(loc(ui,"PRO SCENE","ПРО-СЦЕНА"),Callable(ui,"_show_page").bind("SCENE"),false))
	root.add_child(ui._label(loc(ui,"Official competitive database · CS2","База официальных матчей · CS2"),12,MUTED,false))
	var opts := {"days":0,"tier":"","map":"","min":1,"query":"","sort":"rating","page":0,"view":"players","player":"","match":0}
	var tabs := HFlowContainer.new()
	root.add_child(tabs)
	var filters := HFlowContainer.new()
	root.add_child(filters)
	var body := VBoxContainer.new()
	body.name = "ProStatisticsResults"
	root.add_child(body)
	tabs.add_child(_action(ui,loc(ui,"PLAYERS","ИГРОКИ"),_view.bind(ui,body,opts,"players"),true))
	tabs.add_child(_action(ui,loc(ui,"RESULTS","РЕЗУЛЬТАТЫ"),_view.bind(ui,body,opts,"results")))
	_option(ui,filters,body,opts,"days",loc(ui,"Period","Период"),[loc(ui,"All recorded","Вся история"),loc(ui,"30 days","30 дней"),loc(ui,"90 days","90 дней"),loc(ui,"180 days","180 дней"),loc(ui,"365 days","365 дней")],[0,30,90,180,365])
	_option(ui,filters,body,opts,"tier",loc(ui,"Tier","Уровень"),[loc(ui,"All","Все"),"T1","T2","T3"],["","T1","T2","T3"])
	_option(ui,filters,body,opts,"map",loc(ui,"Map","Карта"),[loc(ui,"All","Все"),"Mirage","Inferno","Ancient","Nuke","Anubis"],["","MIRAGE","INFERNO","ANCIENT","NUKE","ANUBIS"])
	_option(ui,filters,body,opts,"min",loc(ui,"Minimum maps","Мин. карт"),["1","5","10","25","50"],[1,5,10,25,50])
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
	return b

static func _option(ui,parent: Control,body: VBoxContainer,opts: Dictionary,key: String,label: String,labels: Array,values: Array) -> void:
	var group := VBoxContainer.new()
	parent.add_child(group)
	group.add_child(ui._label(label,11,MUTED,false))
	var option := OptionButton.new()
	option.add_theme_stylebox_override("normal",ui._make_style(BG,LINE,3))
	option.add_theme_color_override("font_color",WHITE)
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
	for child in body.get_children():
		body.remove_child(child)
		child.queue_free()
	var maps := Stats.filtered(ui.career,int(opts["days"]),str(opts["tier"]),str(opts["map"]))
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
	p.add_theme_stylebox_override("panel",ui._make_style(BG if alternate else Color("#294157"),LINE,0))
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
	button.custom_minimum_size = Vector2(140,32)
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

static func _players(ui,body: VBoxContainer,opts: Dictionary,maps: Array) -> void:
	var ranked := Stats.rankings(maps,int(opts["min"]),str(opts["query"]),str(opts["sort"]))
	var table := panel(ui,body,loc(ui,"PLAYER STATISTICS","СТАТИСТИКА ИГРОКОВ"))
	var header := _line(ui,table)
	var name: Label = ui._label(loc(ui,"PLAYER / TEAM","ИГРОК / КОМАНДА"),12,BLUE,true)
	name.custom_minimum_size.x = 140
	name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(name)
	for spec in [[loc(ui,"Maps","Карты"),"maps",48],["K-D","diff",54],["K/D","kd",50],["ADR","adr",53],["KAST","kast",60],["HS%","hs_pct",50],["RTG","rating",58]]:
		var b := _action(ui,str(spec[0]),_sort.bind(ui,body,opts,str(spec[1])),opts["sort"]==spec[1])
		b.custom_minimum_size.x = int(spec[2])
		header.add_child(b)
	var offset := int(opts["page"])*PAGE_SIZE
	for i in range(offset,mini(ranked.size(),offset+PAGE_SIZE)):
		var p: Dictionary = ranked[i]
		var row := _line(ui,table,i%2==0)
		var teams := "/".join(PackedStringArray(p["teams"].keys()))
		_name(ui,row,str(p["id"]),"%d. %s · %s" % [i+1,p["name"],teams],_player.bind(ui,body,opts,str(p["id"])))
		_cell(ui,row,str(p["maps"]),48)
		_cell(ui,row,"%+d" % int(p["diff"]),54,GREEN if int(p["diff"])>=0 else RED)
		_cell(ui,row,"%.2f" % float(p["kd"]),50)
		_cell(ui,row,"%.0f" % float(p["adr"]),53)
		_cell(ui,row,"%.1f%%" % float(p["kast"]),60)
		_cell(ui,row,"%.0f%%" % float(p["hs_pct"]),50)
		_cell(ui,row,"%.2f" % float(p["rating"]),58,GREEN if float(p["rating"])>=1.15 else (RED if float(p["rating"])<0.90 else WHITE))
	if ranked.is_empty():
		table.add_child(ui._label(loc(ui,"No players match these filters.","Нет игроков по заданным фильтрам."),13,MUTED,false))
	_pager(ui,body,opts,ranked.size())

static func _results(ui,body: VBoxContainer,opts: Dictionary,maps: Array) -> void:
	var reversed := maps.duplicate()
	reversed.reverse()
	var box := panel(ui,body,loc(ui,"LATEST MAP RESULTS","ПОСЛЕДНИЕ РЕЗУЛЬТАТЫ КАРТ"))
	var offset := int(opts["page"])*PAGE_SIZE
	for i in range(offset,mini(reversed.size(),offset+PAGE_SIZE)):
		var m: Dictionary = reversed[i]
		var row := _line(ui,box,i%2==0)
		row.add_child(Art.view(Art.logo(str(m["a"])),Vector2(28,28)))
		var label: Label = ui._label("%s  %d : %d  %s · %s" % [m["a"],m["score_a"],m["score_b"],m["b"],m["map"]],14,WHITE,true)
		label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(label)
		row.add_child(Art.view(Art.logo(str(m["b"])),Vector2(28,28)))
		row.add_child(ui._label("%s · %s %d" % [m["tier"],loc(ui,"Day","День"),m["day"]],11,MUTED,false))
		row.add_child(_action(ui,loc(ui,"STATS","СТАТА"),_match.bind(ui,body,opts,int(m["id"]))))
	_pager(ui,body,opts,reversed.size())

static func _player_view(ui,body: VBoxContainer,opts: Dictionary,maps: Array) -> void:
	var id := str(opts["player"])
	body.add_child(_action(ui,loc(ui,"BACK TO PLAYERS","К ИГРОКАМ"),_view.bind(ui,body,opts,"players")))
	var played := Stats.player_maps(maps,id)
	if played.is_empty():
		return
	var personal_maps: Array = []
	for entry in played:
		personal_maps.append(entry["match"])
	var all := Stats.rankings(personal_maps)
	var box := panel(ui,body)
	for p in all:
		if p["id"] != id:
			continue
		box.add_child(ui._label(str(p["name"]),25,WHITE,true))
		box.add_child(ui._label("%s %d  ·  RTG %.2f  ·  K/D %.2f  ·  ADR %.1f  ·  KAST %.1f%%" % [loc(ui,"Maps","Карт"),p["maps"],p["rating"],p["kd"],p["adr"],p["kast"]],15,BLUE,true))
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
