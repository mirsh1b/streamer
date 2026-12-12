extends RefCounted
const RoleDisplay = preload("res://scripts/role_choice.gd")
const ResultBadge=preload("res://scripts/match_result_badge.gd")
const RankedGrief=preload("res://scripts/ranked_grief.gd")
const Editorial = preload("res://scripts/profile_editorial.gd")
const AgeUI = preload("res://scripts/player_age_ui.gd")
const LevelBadge = preload("res://scripts/faceit_level_badge.gd")
const NPCParties = preload("res://scripts/npc_parties.gd")

const Stats = preload("res://scripts/career_stats.gd")
const RatingPanel = preload("res://scripts/rating_performance_ui.gd")
const Layout = preload("res://scripts/interface_ui.gd")
const Design = preload("res://scripts/cyber_design.gd")
const Schema = preload("res://scripts/save_schema.gd")
const EloGraph = preload("res://scripts/elo_graph.gd")
const Rules = preload("res://scripts/faceit_rules.gd")
const World = preload("res://scripts/faceit_world.gd")
const Attributes = preload("res://scripts/player_attributes.gd")
const WARNING := Color("#f4bd63")
const GREEN := Color(0.76, 0.96, 0.28)
const WHITE := Color(0.91, 0.94, 0.97)
const MUTED := Color(0.60, 0.65, 0.71)
const RED := Color(0.96, 0.31, 0.34)
const LADDER_PAGE_SIZE := 10
const LADDER_WIDTHS := [58,224,70,80,85,80,76,66,70,72,86]

static func _picker(ui, parent: Control, options: Array, current: String, on_change: Callable) -> void:
	var picker := OptionButton.new()
	picker.custom_minimum_size = Vector2(130, 30)
	picker.add_theme_font_size_override("font_size", 14)
	for option in options:
		picker.add_item(ui._t(str(option)))
	picker.select(maxi(0, options.find(current)))
	picker.item_selected.connect(func(index: int): on_change.call(str(options[index])))
	parent.add_child(picker)

static func _row(parent: Control, gap: int = 12) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", gap)
	parent.add_child(row)
	return row

static func _grid(parent: Control, columns: int) -> GridContainer:
	var grid := GridContainer.new()
	grid.columns = columns
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 4)
	if columns>=9:
		var pager := preload("res://scripts/column_pager.gd").new()
		pager.name = "WideDataTable"
		parent.add_child(pager)
		pager.setup(grid)
	else:
		parent.add_child(grid)
	return grid

static func _player_cell(ui, table: GridContainer, profile: Button, flagged: bool, width: float, smurf: bool = false, prospect: String = "", elo: int = -1, rank: int = 0,grief_text: String="",grief_tooltip: String="") -> void:
	if not flagged and not smurf and prospect.is_empty() and grief_text.is_empty():
		LevelBadge.attach(table,profile,elo,ui.ui_language=="ru",width,20.0,rank)
		return
	var stack := VBoxContainer.new()
	stack.custom_minimum_size.x = width
	stack.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stack.add_theme_constant_override("separation", 2)
	table.add_child(stack)
	LevelBadge.attach(stack,profile,elo,ui.ui_language=="ru",width,20.0,rank)
	if not prospect.is_empty():
		var badge: Label = ui._label(Attributes.prospect_label(prospect,ui.ui_language),11,Attributes.prospect_color(prospect),true)
		badge.name = "TalentBadge"
		badge.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		badge.tooltip_text = Attributes.prospect_hint(prospect,ui.ui_language)
		badge.mouse_filter = Control.MOUSE_FILTER_PASS
		stack.add_child(badge)
	if not grief_text.is_empty():
		var marker: Label=ui._label(grief_text,10,Color("#ff6666"),true)
		marker.name="ConfirmedGriefBadge"
		marker.autowrap_mode=TextServer.AUTOWRAP_OFF
		marker.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
		marker.tooltip_text=grief_tooltip
		marker.mouse_filter=Control.MOUSE_FILTER_PASS
		stack.add_child(marker)
	if not flagged and not smurf:
		return
	var warning: Label = ui._label(World.ACCOUNT_BUYER_LABEL if flagged else "Возможный смурф", 9, WARNING, true)
	warning.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	warning.tooltip_text = ui._t("High Elo, low recent performance. Not proof." if flagged else "Unusually strong recent results for this account. Not proof.")
	warning.mouse_filter = Control.MOUSE_FILTER_PASS
	stack.add_child(warning)

const MatchDetails = preload("res://scripts/profile_match_details_ui.gd")
const MatchDate = preload("res://scripts/match_datetime.gd")

static func _cells(ui, table: GridContainer, values: Array, color: Color = WHITE, heading: bool = false, profile_id: String = "", flagged: bool = false, smurf: bool = false, prospect: String = "", elo: int = -1, rank: int = 0, match_entry: Dictionary = {},grief_text: String="",grief_tooltip: String="") -> void:
	for i in range(values.size()):
		if i==0 and not match_entry.is_empty():
			var timed:=MatchDetails.timed_entry(ui.career,"you",match_entry)
			var caption:=str(values[i])+" ›\n"+MatchDate.interval(timed,ui.ui_language=="ru")
			var b: Button = ui._button(caption,Callable(MatchDetails.open).bind(ui,{"id":"you","name":ui.career.get("player_name","You")},timed),false)
			b.custom_minimum_size.y = 56
			b.add_theme_font_size_override("font_size",12)
			b.tooltip_text=MatchDate.description(timed,ui.ui_language=="ru")
			b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			table.add_child(b)
			continue
		if not profile_id.is_empty() and not heading and table.columns == 11 and i == 0:
			var profile: Button = ui._profile_button(profile_id, str(values[i]), 24, 151)
			profile.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			_player_cell(ui, table, profile, flagged, 151.0, smurf, prospect, elo, rank,grief_text,grief_tooltip)
			continue
		var label: Label = ui._label(str(values[i]), 11 if heading else 12, MUTED if heading else color, true)
		label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		label.custom_minimum_size.y = 21
		if table.columns == 11:
			var widths: Array = LADDER_WIDTHS if table.has_meta("ladder") else [151, 82, 38, 38, 38, 48, 58, 55, 60, 48, 65]
			var column := table.get_child_count() % table.columns
			label.custom_minimum_size.x = float(widths[column])
			label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
			label.tooltip_text = str(values[i])
			label.mouse_filter = Control.MOUSE_FILTER_PASS
			if column >= (3 if table.has_meta("ladder") else 2):
				label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		if table.columns>=9:
			label.autowrap_mode = TextServer.AUTOWRAP_OFF
			if heading:
				label.tooltip_text = label.text
				label.mouse_filter = Control.MOUSE_FILTER_PASS
		label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		if table.has_meta("ladder"):
			var col := table.get_child_count()%table.columns
			# Distribute remaining space across metrics rather than the nickname.
			label.size_flags_horizontal = Control.SIZE_FILL if col==1 else Control.SIZE_EXPAND_FILL
			label.size_flags_vertical = Control.SIZE_FILL
			label.custom_minimum_size.y = 34 if heading else 46
			label.add_theme_font_size_override("font_size",14 if heading else 15)
			label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER if col in [0,2] else HORIZONTAL_ALIGNMENT_LEFT if col==1 else HORIZONTAL_ALIGNMENT_RIGHT
			var row_index := floori(float(table.get_child_count())/float(table.columns))
			var tint := color
			if not heading:
				if col==0 and str(values[i]).begins_with("#"): tint=Editorial.rank_tint(str(values[i]).trim_prefix("#").to_int())
				elif col==3: tint=Editorial.ORANGE
				elif col==4: tint=Editorial.numeric_tint(str(values[i]),MUTED)
				elif col==10 and str(values[i]).is_valid_float(): tint=Editorial.WIN if float(values[i])>=1.15 else Editorial.LOSS if float(values[i])<0.85 else color
			var line := StyleBoxFlat.new()
			line.bg_color=Color("#26282c") if heading else Color("#1a1b1f") if row_index%2==0 else Color("#202126")
			line.border_color=Color("#36383e")
			line.border_width_bottom=1
			line.set_content_margin_all(4)
			label.add_theme_stylebox_override("normal",line)
			label.add_theme_color_override("font_color",tint if not heading else Color("#b5b8c2"))
		if table.has_meta("faceit_archive"):
			var col:=table.get_child_count()%table.columns
			var row_index:=floori(float(table.get_child_count())/float(table.columns))
			var skin:=Layout.surface(Color("#252a33") if heading else (Color("#181e27") if row_index%2==0 else Color("#202630")),Color("#353e49"),0)
			skin.set_border_width_all(0)
			skin.border_width_bottom=1
			skin.set_content_margin_all(4)
			label.add_theme_stylebox_override("normal",skin)
			label.custom_minimum_size.y=32 if heading else 36
			label.add_theme_font_size_override("font_size",13 if heading else 14)
			label.horizontal_alignment=HORIZONTAL_ALIGNMENT_LEFT if col in [1,2] else HORIZONTAL_ALIGNMENT_CENTER
			label.tooltip_text=str(values[i])
			label.mouse_filter=Control.MOUSE_FILTER_PASS
			var ink:=MUTED if heading else WHITE
			if not heading and col in [3,4]: ink=Color("#83d8a2") if color==GREEN else Color("#ff8c90")
			if not heading and col==9:
				var delta:=str(values[i]).to_int()
				ink=Color("#83d8a2") if delta>0 else Color("#ff8c90") if delta<0 else MUTED
			label.add_theme_color_override("font_color",ink)
		table.add_child(label)

static func _metric(ui, parent: Control, name: String, value: String, note: String) -> void:
	if not ui.faceit_workspace:
		ui._add_stat_card(parent,name,value,note)
		return
	var card: VBoxContainer=ui._card(parent,name,"",0)
	var accent:=Color("#ff9251") if name in ["ELO","YOUR ELO","PEAK ELO","GLOBAL RANK","LEADER ELO"] else Color("#8bc9ec")
	var frame:=card.get_parent().get_parent() as PanelContainer
	frame.add_theme_stylebox_override("panel",ui._make_style(Color("#19232f"),Color("#344354"),7))
	var bar:=ColorRect.new()
	bar.color=accent.darkened(0.2)
	bar.custom_minimum_size.y=2
	bar.mouse_filter=Control.MOUSE_FILTER_IGNORE
	card.add_child(bar)
	card.move_child(bar,0)
	card.add_child(ui._label(value,27,accent,true))
	var caption: Label=ui._label(note,11,MUTED,false)
	caption.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	card.add_child(caption)

static func _ladder_button(ui,parent: Control,title: String,callback: Callable,key: String,width: float,accent: bool=false) -> Button:
	var button: Button=ui._button(title,callback,accent)
	button.name=key
	button.custom_minimum_size=Vector2(width,34)
	button.size_flags_vertical=Control.SIZE_SHRINK_CENTER
	parent.add_child(button)
	Layout.fit_flow_button(button)
	return button

static func _ladder_sort(ui,mode: String,toggle: bool=false) -> void:
	ui.ladder_sort_ascending=not ui.ladder_sort_ascending if toggle and ui.ladder_sort==mode else false
	ui.ladder_sort=mode
	ui.ladder_page=0
	ui._show_page("LADDER")

static func _ladder_header(ui,table: GridContainer) -> void:
	var titles: Array=["Место","Игрок","LVL","ELO","Сезон","Матчи","WR %","K/D","HS %","ADR","Рейтинг"] if ui.ui_language=="ru" else ["Rank","Player","LVL","ELO","Season","Matches","WR %","K/D","HS %","ADR","Rating"]
	var modes := ["ELO","","LEVEL","ELO","SEASON ELO","MATCHES","WIN RATE","K/D","HS %","ADR","RATING"]
	for i in range(titles.size()):
		var mode := str(modes[i])
		if mode.is_empty():
			_cells(ui,table,[titles[i]],MUTED,true)
			continue
		var selected: bool=ui.ladder_sort==mode and i!=0
		var title := str(titles[i])
		if selected: title+=" ↑" if ui.ladder_sort_ascending else " ↓"
		var button: Button=ui._button(title,func(): _ladder_sort(ui,mode,true),false)
		button.name="LadderSortHeader%d"%i
		button.custom_minimum_size=Vector2(float(LADDER_WIDTHS[i]),34)
		button.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		button.size_flags_vertical=Control.SIZE_FILL
		button.add_theme_font_size_override("font_size",13)
		button.tooltip_text=("Сортировать: " if ui.ui_language=="ru" else "Sort: ")+str(titles[i])
		var skin := StyleBoxFlat.new()
		skin.bg_color=Color("#382a22") if selected else Color("#26282c")
		skin.border_color=Color("#ee793d") if selected else Color("#36383e")
		skin.border_width_bottom=2 if selected else 1
		skin.set_content_margin_all(4)
		skin.set_meta("lobby_surface",true)
		button.add_theme_stylebox_override("normal",skin)
		button.add_theme_color_override("font_color",Color("#ff985d") if selected else Color("#c4c7cf"))
		table.add_child(button)

static func _ladder_go(ui,page: int,pages: int) -> void:
	if ui.active_page!="LADDER": return
	ui.ladder_page=clampi(page,0,pages-1)
	ui._show_page("LADDER")

static func _ladder_navigation(ui,parent: Control,pages: int,total: int,own_rank: int,suffix: String) -> void:
	var ru: bool=ui.ui_language=="ru"
	var row := HFlowContainer.new()
	row.name="LadderNavigation"+suffix
	row.add_theme_constant_override("h_separation",7)
	row.add_theme_constant_override("v_separation",5)
	parent.add_child(row)
	var index := int(ui.ladder_page)
	var first := _ladder_button(ui,row,"«",func(): _ladder_go(ui,0,pages),"LadderFirst"+suffix,38)
	first.tooltip_text="Первая страница" if ru else "First page"
	first.disabled=index==0
	var prev := _ladder_button(ui,row,"‹ Назад" if ru else "‹ Previous",func(): _ladder_go(ui,index-1,pages),"LadderPrevious"+suffix,94)
	prev.disabled=index==0
	var start := index*LADDER_PAGE_SIZE+1 if total>0 else 0
	var end := mini((index+1)*LADDER_PAGE_SIZE,total)
	var counter: Label=ui._label(("Стр. %d / %d · %d–%d из %d" if ru else "Page %d / %d · %d–%d of %d")%[index+1,pages,start,end,total],13,WHITE,true)
	counter.name="LadderPageCounter"+suffix
	counter.autowrap_mode=TextServer.AUTOWRAP_OFF
	counter.size_flags_vertical=Control.SIZE_SHRINK_CENTER
	row.add_child(counter)
	var next := _ladder_button(ui,row,"Далее ›" if ru else "Next ›",func(): _ladder_go(ui,index+1,pages),"LadderNext"+suffix,94,true)
	next.disabled=index>=pages-1
	var last := _ladder_button(ui,row,"»",func(): _ladder_go(ui,pages-1,pages),"LadderLast"+suffix,38)
	last.tooltip_text="Последняя страница" if ru else "Last page"
	last.disabled=index>=pages-1
	var jump := SpinBox.new()
	jump.name="LadderPageJump"+suffix
	jump.min_value=1
	jump.max_value=pages
	jump.step=1
	jump.value=index+1
	jump.custom_minimum_size=Vector2(94,34)
	jump.tooltip_text="Номер страницы" if ru else "Page number"
	row.add_child(jump)
	_ladder_button(ui,row,"Перейти" if ru else "Go",func(): _ladder_go(ui,int(jump.value)-1,pages),"LadderGo"+suffix,85)
	var mine := _ladder_button(ui,row,"Моё место" if ru else "My position",func():
		ui.ladder_filter="ALL"
		ui.ladder_search=""
		ui.ladder_sort="ELO"
		ui.ladder_sort_ascending=false
		ui.ladder_page=maxi(0,floori(float(own_rank-1)/LADDER_PAGE_SIZE))
		ui._show_page("LADDER"),"LadderMyPosition"+suffix,110)
	mine.disabled=own_rank<=0

static func build_ladder(ui) -> void:
	var career: Dictionary = ui.career
	# Global Elo rank and filters need metadata only. Defer recent match
	# aggregation until we know which rows can participate in the sort.
	var detailed := str(ui.ladder_sort) not in ["ELO","LEVEL","SEASON ELO","MATCHES"]
	var rankings: Array = Stats.rankings(career,false)
	var own_rank := 0
	for entry in rankings:
		if entry["id"] == "you":
			own_rank = int(entry["rank"])
			break
	var title: Label=ui._label("EU  /  "+("ОБЩИЙ РЕЙТИНГ" if ui.ui_language=="ru" else "GLOBAL RANKINGS"),22,Color("#ff9251"),true)
	ui.page_container.add_child(title)
	var overview := _grid(ui.page_container, 4 if Design.width(ui)>=740.0 else 2)
	_metric(ui, overview, "GLOBAL RANK", ("#%d" % own_rank if own_rank>0 else "—"), ui._t("of %d players") % rankings.size())
	_metric(ui, overview, "YOUR ELO", str(int(career["elo"])), "Live rating")
	_metric(ui, overview, "TOP %", Stats.percent(own_rank, rankings.size()) if own_rank>0 else "—", "ELO rank percentile")
	_metric(ui, overview, "LEADER ELO", str(int(rankings[0]["elo"])) if not rankings.is_empty() else "—", str(rankings[0]["name"]) if not rankings.is_empty() else "—")
	var card: VBoxContainer = ui._card(ui.page_container, "PLAYER RANKINGS", "EU · Матчи за карьеру · WR / K/D / HS / ADR / рейтинг за последние 20 матчей" if ui.ui_language=="ru" else "EU · Career matches · WR / K/D / HS / ADR / rating: last 20 matches", 0)
	var controls := HFlowContainer.new()
	controls.add_theme_constant_override("h_separation",8)
	controls.add_theme_constant_override("v_separation",6)
	card.add_child(controls)
	controls.add_child(ui._label("ФИЛЬТР" if ui.ui_language=="ru" else "FILTER",11,MUTED,true))
	_picker(ui, controls, ["ALL", "ROOKIE", "SEMI-PRO", "T3", "T2", "T1", "LVL 1", "LVL 2", "LVL 3", "LVL 4", "LVL 5", "LVL 6", "LVL 7", "LVL 8", "LVL 9", "LVL 10", "ELITE"], ui.ladder_filter, func(value: String):
		ui.ladder_filter = value
		ui.ladder_page = 0
		ui._show_page("LADDER"))
	controls.add_child(ui._label("СОРТИРОВКА" if ui.ui_language=="ru" else "SORT",11,MUTED,true))
	_picker(ui,controls,["ELO","LEVEL","SEASON ELO","MATCHES","WIN RATE","K/D","HS %","ADR","RATING","AVG KILLS"],ui.ladder_sort,func(value: String): _ladder_sort(ui,value))
	_ladder_button(ui,controls,("По возрастанию ↑" if ui.ladder_sort_ascending else "По убыванию ↓") if ui.ui_language=="ru" else ("Ascending ↑" if ui.ladder_sort_ascending else "Descending ↓"),func(): _ladder_sort(ui,ui.ladder_sort,true),"LadderSortDirection",160)
	var search_controls := _row(card,8)
	var search := LineEdit.new()
	search.name = "FaceitLadderSearch"
	search.placeholder_text = ui._t("Find player")
	search.text = ui.ladder_search
	search.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	search.custom_minimum_size = Vector2(145, 30)
	search.add_theme_font_size_override("font_size", 14)
	search_controls.add_child(search)
	var apply := func():
		ui.ladder_search = search.text.strip_edges()
		ui.ladder_page = 0
		ui._show_page("LADDER")
	search.text_submitted.connect(func(_value: String): apply.call())
	var search_button: Button = ui._button("SEARCH", apply, false)
	search_button.name = "FaceitLadderApply"
	search_button.custom_minimum_size.x=96
	search_controls.add_child(search_button)
	var reset_button: Button = ui._button("RESET", func():
		ui.ladder_search = ""
		ui.ladder_filter = "ALL"
		ui.ladder_sort = "ELO"
		ui.ladder_sort_ascending=false
		ui.ladder_page = 0
		ui._show_page("LADDER"), false)
	reset_button.name = "FaceitLadderReset"
	reset_button.custom_minimum_size.x=92
	search_controls.add_child(reset_button)
	_ladder_button(ui,controls,"FACEIT SEASON TOP 20",Callable(ui,"_show_page").bind("FACEIT_SEASON"),"LadderSeasonTop",155)
	var season_ranks := {}
	if ui.ladder_sort == "SEASON ELO":
		var season_rows: Array = rankings.duplicate()
		season_rows.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["season_gain"]) > int(b["season_gain"]) if int(a["season_gain"]) != int(b["season_gain"]) else int(a["rank"]) < int(b["rank"]))
		for i in range(season_rows.size()):
			season_ranks[season_rows[i]["id"]] = i+1
	var filtered: Array = []
	var search_term: String = ui.ladder_search.to_lower()
	for entry in rankings:
		if ui.ladder_filter != "ALL" and entry["tier"] != ui.ladder_filter and entry["level"] != ui.ladder_filter and not (ui.ladder_filter == "LVL 10" and entry["level"] == "ELITE"):
			continue
		if not search_term.is_empty() and not str(entry["name"]).to_lower().contains(search_term):
			continue
		filtered.append(entry)
	var sort_mode: String = ui.ladder_sort
	# Compute detailed statistics only for the filtered population. Non-stat
	# sorts still fill the visible rows below, exactly as before.
	if detailed:
		for entry in filtered: Stats.complete_ranking_row(entry)
	# Sorting by Elo needs no sort. Other modes compute a key once per row
	# instead of reconstructing it in each comparator call.
	if sort_mode != "ELO" or ui.ladder_sort_ascending:
		var keys: Dictionary={}
		var stat_key: String={"K/D":"kd","HS %":"hs","AVG KILLS":"avg_kills","ADR":"adr","RATING":"rating"}.get(sort_mode,"")
		for entry in filtered:
			var value:=float(entry["elo"])
			if sort_mode=="LEVEL": value=float(LevelBadge.level(int(entry["elo"])))
			elif sort_mode=="SEASON ELO": value=float(entry["season_gain"])
			elif sort_mode=="MATCHES": value=float(entry["matches"])
			elif sort_mode=="WIN RATE": value=float(entry["winrate"]) if int(entry["count"])>0 else -1.0
			elif not stat_key.is_empty():
				value=float(entry[stat_key]) if int(entry["count"])>0 and (stat_key!="kd" or bool(entry.get("kd_available",false))) else -1.0
			keys[int(entry["rank"])]=value
		filtered.sort_custom(func(a: Dictionary,b: Dictionary) -> bool:
			var av: float=keys[int(a["rank"])]
			var bv: float=keys[int(b["rank"])]
			if detailed and (av<0.0)!=(bv<0.0): return av>=0.0
			return (av<bv if ui.ladder_sort_ascending else av>bv) if av!=bv else int(a["rank"])<int(b["rank"]))
	var page_size := LADDER_PAGE_SIZE
	var pages := maxi(1, ceili(float(filtered.size()) / float(page_size)))
	ui.ladder_page = clampi(int(ui.ladder_page), 0, pages - 1)
	_ladder_navigation(ui,card,pages,filtered.size(),own_rank,"Top")
	var table := _grid(card, 11)
	table.set_meta("ladder", true)
	table.add_theme_constant_override("h_separation", 2)
	table.add_theme_constant_override("v_separation", 2)
	_ladder_header(ui,table)
	var offset := int(ui.ladder_page) * page_size
	for i in range(offset, mini(offset + page_size, filtered.size())):
		var entry: Dictionary = filtered[i]
		Stats.complete_ranking_row(entry)
		var played := int(entry["matches"])
		var has_stats := int(entry["count"]) > 0
		var color := GREEN if entry["id"] == "you" else WHITE
		_cells(ui, table, ["#%d" % int(season_ranks[entry["id"]] if ui.ladder_sort == "SEASON ELO" else entry["rank"])], color)
		var player_button: Button = ui._profile_button(str(entry["id"]), str(entry["name"]) + (ui._t(" (YOU)") if entry["id"] == "you" else ""), 30)
		player_button.custom_minimum_size = Vector2(190,32)
		player_button.add_theme_font_size_override("font_size",16)
		player_button.clip_text = true
		var row_tint := Editorial.SELF if entry["id"]=="you" else Editorial.rank_tint(int(entry["rank"]))
		player_button.add_theme_stylebox_override("normal",StyleBoxEmpty.new())
		player_button.add_theme_color_override("font_color",row_tint if entry["id"]=="you" else WHITE)
		player_button.add_theme_stylebox_override("hover",Editorial.row_skin(row_tint,i,true))
		var person := World.profile(career,str(entry["id"]))
		var age := AgeUI.caption(person,int(career.get("day",1)),ui.ui_language)
		player_button.tooltip_text = AgeUI.append_caption(str(entry["name"]),person,int(career.get("day",1)),ui.ui_language)
		_player_cell(ui, table, player_button, bool(entry.get("potential_account_buyer", false)), float(LADDER_WIDTHS[1]), bool(entry.get("potential_smurf", false)), "", int(entry["elo"]), int(entry["rank"]))
		# Keep age and role on one baseline under the clickable nickname.
		var preferred := RoleDisplay.preferred(career if entry["id"]=="you" else person)
		var cell := table.get_child(table.get_child_count()-1) as Control
		var wrapper := VBoxContainer.new()
		wrapper.name="LadderPlayerIdentity"
		wrapper.custom_minimum_size.x=float(LADDER_WIDTHS[1])
		wrapper.size_flags_horizontal=Control.SIZE_FILL
		wrapper.add_theme_constant_override("separation",2)
		table.remove_child(cell)
		table.add_child(wrapper)
		wrapper.add_child(cell)
		var meta := HBoxContainer.new()
		meta.add_theme_constant_override("separation",8)
		wrapper.add_child(meta)
		if not age.is_empty():
			var age_label: Label=ui._label(age,12,MUTED,false)
			age_label.name="LadderPlayerAge"
			age_label.autowrap_mode=TextServer.AUTOWRAP_OFF
			age_label.tooltip_text=AgeUI.hint(person,int(career.get("day",1)),ui.ui_language)
			meta.add_child(age_label)
		if preferred!="—":
			var role_label: Label=ui._label(preferred,12,RoleDisplay.ink(preferred),true)
			role_label.name="LadderPlayerRole"
			role_label.autowrap_mode=TextServer.AUTOWRAP_OFF
			role_label.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
			role_label.size_flags_horizontal=Control.SIZE_EXPAND_FILL
			role_label.tooltip_text=RoleDisplay.hint(preferred,ui.ui_language=="ru",false)
			meta.add_child(role_label)
		_cells(ui, table, [str(LevelBadge.level(int(entry["elo"]))), str(int(entry["elo"])), "%+d" % int(entry["season_gain"]), str(played), "%.0f%%" % float(entry["winrate"]) if has_stats else "—", ("%.2f" % float(entry["kd"])) if bool(entry.get("kd_available",false)) else "—", "%.0f%%" % float(entry["hs"]) if has_stats else "—", "%.1f" % float(entry["adr"]) if float(entry["adr"]) >= 0.0 else "—", "%.2f" % float(entry["rating"]) if float(entry["rating"]) >= 0.0 else "—"], color)
		var kd_cell := table.get_child(table.get_child_count()-4) as Label
		if kd_cell!=null:
			kd_cell.tooltip_text=("Последние %d матчей: %d K / %d D" if ui.ui_language=="ru" else "Last %d matches: %d K / %d D")%[int(entry["count"]),int(entry["kills"]),int(entry["deaths"])]
			if int(entry["count"])<int(entry["sample_size"]): kd_cell.tooltip_text+="\n"+("Пропущены неполные записи." if ui.ui_language=="ru" else "Incomplete records excluded.")
			if int(entry["pre_count"])>0:
				var live_kd := "%.2f"%float(entry["live_kd"]) if bool(entry["live_kd_available"]) else "—"
				var pre_kd := "%.2f"%float(entry["pre_kd"]) if bool(entry["pre_kd_available"]) else "—"
				kd_cell.tooltip_text+="\n"+(("После старта: %d матчей · K/D %s\nПредыстория: %d матчей · K/D %s" if ui.ui_language=="ru" else "Since career start: %d matches · K/D %s\nPrehistory: %d matches · K/D %s")%[int(entry["live_count"]),live_kd,int(entry["pre_count"]),pre_kd])
	if filtered.is_empty():
		card.add_child(ui._label("No matching players.", 14, MUTED, false))
	_ladder_navigation(ui,card,pages,filtered.size(),own_rank,"Bottom")

static func build_stats(ui) -> void:
	var career: Dictionary = ui.career
	var totals := Stats.safe_stats(career.get("stats_totals", {}))
	var n := int(totals["matches"])
	var rounds := int(totals["rounds"])
	var kills := int(totals["kills"])
	var deaths := int(totals["deaths"])
	var assists := int(totals["assists"])
	var played := int(career["matches"])
	var wins := int(career["wins"])
	ui._add_page_header("FACEIT / STATISTICS" if ui.faceit_workspace else "CAREER / PERFORMANCE LAB", "STATISTICS" if ui.faceit_workspace else "Know your game.", ui._t("Personal performance comes from simulated round events. Detailed data covers %d of %d career matches; legacy results are not invented.") % [n, played])
	var tabs: Array=[["SUMMARY","Обзор","Overview"],["DETAILS","Показатели","Performance"],["RECORDS","Рекорды","Records"],["MAPS","Карты","Maps"]]
	if ui.faceit_workspace: tabs.insert(1,["ELO_TREND","Динамика ELO","ELO trend"])
	else: tabs.append(["ARCHIVE","Матчи","Matches"])
	tabs.append(["LAST","Последний матч","Last match"])
	ui._section_bar("PERSONAL_STATS",tabs,"SUMMARY")
	var summary: VBoxContainer=ui._section_content("SUMMARY")
	var detail: VBoxContainer=ui._section_content("DETAILS")
	var records: VBoxContainer=ui._section_content("RECORDS")
	var map_page: VBoxContainer=ui._section_content("MAPS")
	var archive_page: VBoxContainer=ui._section_content("ARCHIVE") if not ui.faceit_workspace else null
	var last_page: VBoxContainer=ui._section_content("LAST")
	if ui.faceit_workspace:
		var trend: VBoxContainer = ui._card(ui._section_content("ELO_TREND"), "ELO HISTORY", "LAST 50 TRACKED MATCHES", 0)
		var graph := EloGraph.new()
		graph.language = ui.ui_language
		trend.add_child(graph)
		graph.set_values(career.get("match_archive", []))
	var cards := _grid(summary, 4 if Design.width(ui)>=740.0 else 2)
	if ui.faceit_workspace:
		var coverage: VBoxContainer=ui._card(summary,"ДАННЫЕ МАТЧЕЙ" if ui.ui_language=="ru" else "MATCH DATA","",0)
		coverage.add_child(ui._label(("Подробная статистика: %d из %d матчей" if ui.ui_language=="ru" else "Detailed statistics: %d of %d matches")%[n,played],13,MUTED,false))
		if played>0: coverage.add_child(ui._progress(clampf(100.0*float(n)/played,0,100),Color("#8bc9ec")))
	_metric(ui, cards, "ELO", str(int(career["elo"])), "Current ladder rating")
	_metric(ui, cards, "PEAK ELO", str(maxi(int(career["elo"]), int(career.get("peak_elo", 650)))), "Highest recorded")
	_metric(ui, cards, "MATCHES", str(played), "%dW / %dL" % [wins, int(career["losses"])])
	var known_results:=wins+int(career["losses"])
	_metric(ui, cards, "WIN RATE", Stats.percent(wins, known_results), "Known results: %d / %d" % [known_results,played])
	_metric(ui, cards, "CAREER RATING", Stats.ratio(float(totals["rating_sum"]), n), "All recorded versions")
	_metric(ui, cards, "K/D", Stats.ratio(kills, deaths), "Kills per death")
	_metric(ui, cards, "ADR", Stats.ratio(float(totals["damage"]), rounds), "Simulated damage / round")
	_metric(ui, cards, "HEADSHOTS", Stats.percent(float(totals["headshots"]), kills), "Share of kills")
	cards = _grid(detail, 4 if Design.width(ui)>=740.0 else 2)
	_metric(ui, cards, "KILLS", str(kills), "Personal eliminations")
	_metric(ui, cards, "DEATHS", str(deaths), "Personal deaths")
	_metric(ui, cards, "ASSISTS", str(assists), "Team support")
	_metric(ui, cards, "KAS", Stats.percent(float(totals["kas"]), rounds), "Kill, assist or survival")
	_metric(ui, cards, "KPR", Stats.ratio(kills, rounds), "Kills per round")
	_metric(ui, cards, "DPR", Stats.ratio(deaths, rounds), "Deaths per round")
	_metric(ui, cards, "APR", Stats.ratio(assists, rounds), "Assists per round")
	_metric(ui, cards, "MULTI-KILLS", str(int(totals["multi"])), "2+ kills in a round")
	cards = _grid(records, 4 if Design.width(ui)>=740.0 else 2)
	_metric(ui, cards, "CT WIN RATE", Stats.percent(float(totals["ct_wins"]), float(totals["ct_rounds"])), "Round wins on CT")
	_metric(ui, cards, "T WIN RATE", Stats.percent(float(totals["t_wins"]), float(totals["t_rounds"])), "Round wins on T")
	_metric(ui, cards, "ROUND WIN RATE", Stats.percent(float(totals["round_wins"]), rounds), "%d rounds tracked" % rounds)
	_metric(ui, cards, "MVP AWARDS", str(int(totals["mvps"])), "Top match rating")
	_metric(ui, cards, "BEST KILLS", str(int(totals["best_kills"])), "Single match record")
	_metric(ui, cards, "BEST RATING", "%.2f" % float(totals["best_rating"]) if n > 0 else "—", "All recorded versions")
	_metric(ui, cards, "OVERTIMES", str(int(totals["overtimes"])), "Matches beyond their regulation limit")
	_metric(ui, cards, "CURRENT STREAK", "%+d" % int(career["streak"]), "Consecutive wins / losses")
	var by_rating := Stats.RatingV2.rating_records(totals)
	for version in ["1","2"]:
		var r: Dictionary=by_rating.get(version,{})
		var samples:=int(r.get("matches",0))
		_metric(ui,cards,"RATING "+version+".0 · AVG",Stats.ratio(float(r.get("rating_sum",0.0)),samples),"%d tracked maps"%samples)
		_metric(ui,cards,"RATING "+version+".0 · BEST","%.2f"%float(r.get("best_rating",0.0)) if samples>0 else "—","Single map record")
	var by_format := Stats.format_records(totals)
	for format in ["MR12","MR15"]:
		var record: Dictionary = by_format.get(format,{})
		var played_format := int(record.get("matches",0))
		_metric(ui,cards,format+" · BEST KILLS",str(int(record.get("best_kills",0))) if played_format>0 else "—","%d tracked maps" % played_format)
		_metric(ui,cards,format+" · BEST RATING","%.2f" % float(record.get("best_rating",0.0)) if played_format>0 else "—","%d tracked maps" % played_format)
	var map_card: VBoxContainer = ui._card(map_page, "MAP PERFORMANCE", "TRACKED MATCHES BY MAP", 0)
	var map_table := _grid(map_card, 9)
	_cells(ui, map_table, ["MAP", "PLAYED", "W", "WIN %", "K/D", "ADR", "RATING", "CT %", "T %"], MUTED, true)
	var maps: Dictionary = career.get("map_stats", {})
	for map_name in Stats.MAPS:
		var d := Stats.safe_stats(maps.get(map_name, {}))
		_cells(ui, map_table, [map_name, str(int(d["matches"])), str(int(d["wins"])), Stats.percent(d["wins"], d["matches"]), Stats.ratio(d["kills"], d["deaths"]), Stats.ratio(d["damage"], d["rounds"]), Stats.ratio(d["rating_sum"], d["matches"]), Stats.percent(d["ct_wins"], d["ct_rounds"]), Stats.percent(d["t_wins"], d["t_rounds"])])
	if archive_page!=null: build_match_archive(ui,archive_page)
	build_scoreboard(ui, last_page, career.get("last_match", {}))
	ui._finish_sections("SUMMARY")

# Single archived-match renderer. FACEIT history has its own route and
# the career statistics page retains the legacy embedded route.
static func build_match_archive(ui,parent: Control,return_page: String="STATS") -> int:
	var archive := Schema.detailed_archive(ui.career.get("match_archive", []))
	var history_card: VBoxContainer = ui._card(parent, "MATCH ARCHIVE", "LAST 200 DETAILED MATCHES / NEWEST FIRST", 0)
	if return_page=="FACEIT":
		var summary:=_row(history_card,10)
		var wins:=0
		for entry in archive: wins+=int(bool(entry.get("won",false)))
		_metric(ui,summary,"MATCHES",str(archive.size()),"Сохранённые матчи" if ui.ui_language=="ru" else "Recorded matches")
		_metric(ui,summary,"WIN RATE","%.0f%%"%(100.0*float(wins)/float(archive.size())) if not archive.is_empty() else "—","По архиву" if ui.ui_language=="ru" else "Archive only")
		_metric(ui,summary,"ELO",str(int(ui.career.get("elo",650))),"Текущий рейтинг" if ui.ui_language=="ru" else "Current rating")
	var history_table := _grid(history_card, 10)
	if return_page=="FACEIT": history_table.set_meta("faceit_archive",true)
	_cells(ui, history_table, ["MATCH", "MAP", "OPPONENT", "RESULT", "SCORE", "K / D / A", "ADR", "RATING", "ELO", "CHANGE"], MUTED, true)
	var page_size := 7 if ui.get_viewport_rect().size.y<820.0 else (10 if ui.get_viewport_rect().size.y<1000.0 else 12)
	var pages := maxi(1, ceili(float(archive.size()) / float(page_size)))
	ui.stats_page = clampi(int(ui.stats_page), 0, pages-1)
	var first := archive.size() - 1 - int(ui.stats_page) * page_size
	for i in range(first, maxi(-1, first-page_size), -1):
		var item: Dictionary = archive[i]
		_cells(ui, history_table, ["#%d" % int(item["number"]), item["map"], item["opponent"], "WIN" if item["won"] else "LOSS", item["score"], "%d / %d / %d" % [int(item["kills"]), int(item["deaths"]), int(item["assists"])], "%.1f" % float(item["adr"]), "%.2f" % float(item["rating"]), str(int(item["elo"])), "%+d" % int(item["delta"])], GREEN if item["won"] else RED,false,"",false,false,"",-1,0,item)
	if archive.is_empty():
		if return_page=="FACEIT":
			var empty:=VBoxContainer.new()
			empty.custom_minimum_size.y=150
			empty.alignment=BoxContainer.ALIGNMENT_CENTER
			history_card.add_child(empty)
			var heading: Label=ui._label("Сыграй первый матч" if ui.ui_language=="ru" else "Play your first match",22,WHITE,true)
			heading.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
			empty.add_child(heading)
			var note: Label=ui._label("Play a match to unlock detailed statistics.",14,MUTED,false)
			note.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
			note.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
			empty.add_child(note)
			var play: Button=ui._button("К матчмейкингу" if ui.ui_language=="ru" else "Go to matchmaking",Callable(ui,"_faceit_open_play"),true)
			play.disabled=ui.match_busy or ui.activity_busy or ui.room_open or ui.planner_running
			play.size_flags_horizontal=Control.SIZE_SHRINK_CENTER
			empty.add_child(play)
		else:
			history_card.add_child(ui._label("Play a match to unlock detailed statistics.", 14, MUTED, false))
	var nav := _row(history_card)
	var prev: Button = ui._button("PREVIOUS", func():
		ui.stats_page -= 1
		ui._show_page(return_page), false)
	prev.disabled = int(ui.stats_page) == 0
	nav.add_child(prev)
	nav.add_child(ui._label(ui._t("PAGE %d / %d") % [int(ui.stats_page)+1, pages], 12, MUTED, true))
	var next: Button = ui._button("NEXT", func():
		ui.stats_page += 1
		ui._show_page(return_page), false)
	next.disabled = int(ui.stats_page) >= pages-1
	nav.add_child(next)
	return archive.size()

static func scoreboard_value(p: Dictionary, key: String, rounds: int) -> float:
	match key:
		"K/D":
			return float(p["kills"]) / float(p["deaths"]) if int(p["deaths"]) > 0 else -1.0
		"ADR":
			return float(p["damage"]) / maxf(1.0, rounds)
		"HS %":
			return 100.0 * float(p["headshots"]) / float(p["kills"]) if int(p["kills"]) > 0 else -1.0
		"KAS %":
			return 100.0 * float(p["kas"]) / maxf(1.0, rounds)
		_:
			return float(p.get(key.to_lower(), 0.0))

static func sorted_team(players: Array, team_id: int, key: String, ascending: bool, rounds: int) -> Array:
	var team: Array = players.filter(func(p: Dictionary) -> bool: return int(p["team"]) == team_id)
	team.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var av := scoreboard_value(a, key, rounds)
		var bv := scoreboard_value(b, key, rounds)
		if av < 0.0 or bv < 0.0:
			if av != bv:
				return av >= 0.0
		if av != bv:
			return av < bv if ascending else av > bv
		if int(a["kills"]) != int(b["kills"]):
			return int(a["kills"]) > int(b["kills"])
		if int(a.get("damage", 0)) != int(b.get("damage", 0)):
			return int(a.get("damage", 0)) > int(b.get("damage", 0))
		if int(a["deaths"]) != int(b["deaths"]):
			return int(a["deaths"]) < int(b["deaths"])
		if int(a.get("assists", 0)) != int(b.get("assists", 0)):
			return int(a.get("assists", 0)) > int(b.get("assists", 0))
		return str(a["id"]) < str(b["id"]))
	return team

static func build_scoreboard(ui, parent: Control, result: Dictionary) -> void:
	var players: Array = result.get("scoreboard", [])
	if players.size() != 10:
		return
	for row in players:
		if not Schema.valid_scoreboard_row(row):
			return
	var rounds: Array = result.get("rounds", [])
	var mvp_index := RatingPanel.match_mvp_index(result,players.size(),rounds.size())
	var mvp_id := str(players[mvp_index]["id"]) if mvp_index >= 0 and mvp_index < players.size() else ""
	var version:=RatingPanel.version(result)
	var card: VBoxContainer = ui._card(parent, "MATCH SCOREBOARD", "%s  ·  %d ROUNDS  ·  RATING %s" % [result.get("map", ""), rounds.size(),str(version)+".0" if version>0 else "—"], 0)
	var own: Dictionary = players[0]
	var parts:=RatingPanel.evidence(own,rounds.size())
	RatingPanel.build(card,own,parts,rounds.size(),ui.ui_language=="ru",mvp_index==0)
	var controls := _row(card)
	controls.add_child(ui._label("SORT BY", 11, MUTED, true))
	_picker(ui, controls, ["RATING", "KILLS", "DEATHS", "ASSISTS", "K/D", "ADR", "HS %", "KAS %", "MULTI"], ui.scoreboard_sort, func(value: String):
		ui.scoreboard_sort = value
		ui.scoreboard_ascending = false
		ui._show_page(ui.active_page))
	controls.add_child(ui._button("ASCENDING" if ui.scoreboard_ascending else "DESCENDING", func():
		ui.scoreboard_ascending = not ui.scoreboard_ascending
		ui._show_page(ui.active_page), false))
	for team_id in range(2):
		var score: int = int(result["our_score"] if team_id == 0 else result["enemy_score"])
		var team_title := "YOUR TEAM" if team_id == 0 else str(result.get("opponent", "OPPONENT"))
		var opponent_score:=int(result["enemy_score"] if team_id==0 else result["our_score"])
		var heading:=_row(card)
		var heading_text: Label=ui._label(ui._t("%s  ·  %d ROUNDS WON")%[team_title,score],14,ResultBadge.tint(ResultBadge.outcome(score,opponent_score)),true)
		heading_text.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		heading.add_child(heading_text)
		ResultBadge.make(heading,score,opponent_score,ui.ui_language=="ru")
		var table := _grid(card, 11)
		table.add_theme_constant_override("h_separation", 8)
		_cells(ui, table, ["PLAYER", "ROLE", "K", "D", "A", "K/D", "ADR", "HS %", "KAS %", "2K+", "RATING"], MUTED, true)
		for p in sorted_team(players, team_id, ui.scoreboard_sort, ui.scoreboard_ascending, rounds.size()):
			var snapshot := LevelBadge.snapshot(result.get("lobby",{}),str(p["id"]))
			var display_name := NPCParties.label(result.get("lobby",{}),str(p["id"])) + str(p["name"]) + (" ★" if str(p["id"]) == mvp_id else "") + (" (YOU)" if p["id"] == "you" else "")
			_cells(ui, table, [display_name, p["role"], str(int(p["kills"])), str(int(p["deaths"])), str(int(p["assists"])), Stats.ratio(p["kills"], p["deaths"]), "%.1f" % scoreboard_value(p, "ADR", rounds.size()), Stats.percent(p["headshots"], p["kills"]), Stats.percent(p["kas"], rounds.size()), str(int(p["multi"])), "%.2f" % float(p["rating"])], GREEN if p["id"] == "you" else WHITE, false, str(p["id"]), bool(p.get("potential_account_buyer", false)), bool(p.get("potential_smurf", false)), Attributes.match_prospect(result.get("lobby",{}),str(p["id"])), int(snapshot.get("elo",-1)), int(snapshot.get("rank",0)),{},RankedGrief.label(p,ui.ui_language=="ru"),RankedGrief.tooltip(p,ui.ui_language=="ru"))
	card.add_child(ui._label("★ MVP · KAS: kill, assist or survival · 2K+: multi-kill rounds · —: no denominator", 10, MUTED, false))
