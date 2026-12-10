extends RefCounted

const Art = preload("res://scripts/visual_assets.gd")
const UI = preload("res://scripts/interface_ui.gd")
const Badge = preload("res://scripts/faceit_level_badge.gd")
const NewsBoard = preload("res://scripts/news_match_scoreboard.gd")
const Calendar = preload("res://scripts/career_calendar.gd")
const Archive = preload("res://scripts/profile_match_archive.gd")
const WHITE := Color("#e8e8eb")
const MUTED := Color("#a1a1a8")
const ORANGE := Color("#ff793c")
const GREEN := Color("#61d66c")
const RED := Color("#f27479")
static var _bold_font: SystemFont

static func loc(ui,ru: String,en: String) -> String:
	return ru if ui.ui_language=="ru" else en

static func _label(ui,parent: Control,message: String,size: int = 13,tint: Color = WHITE,strong: bool = false) -> Label:
	var label: Label = ui._label(message,size,tint,strong)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(label)
	return label

static func _pass(node: Control) -> void:
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for child in node.get_children():
		if child is Control: _pass(child)

# Full-width hit target with the existing thumbnail, result and metrics.
static func wrap(ui,parent: Control,row: HBoxContainer,profile: Dictionary,entry: Dictionary,index: int) -> void:
	var b: Button = ui._button("",func(): open(ui,profile,entry),false)
	b.name = "ProfileMatchRow%d"%index
	b.custom_minimum_size = Vector2(0,32)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.tooltip_text = loc(ui,"Открыть статистику матча","Open match statistics")
	b.add_theme_stylebox_override("normal",ui._make_style(Color("#202023"),Color("#29292b"),4))
	b.add_theme_stylebox_override("hover",ui._make_style(Color("#333033"),ORANGE,4))
	var margin := MarginContainer.new()
	b.add_child(margin)
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for edge in ["left","right"]: margin.add_theme_constant_override("margin_"+edge,6)
	margin.add_child(row)
	_label(ui,row,"›",14,ORANGE,true)
	_pass(margin)
	parent.add_child(b)

static func _metric(entry: Dictionary,key: String,decimals: int=0) -> String:
	var v: Variant=entry.get(key)
	if not (v is int or v is float) or not is_finite(float(v)): return "—"
	return str(int(v)) if decimals==0 else ("%.1f" if decimals==1 else "%.2f")%float(v)

static func _hero_label(ui,parent: Control,message: String,px: int,tint: Color) -> Label:
	var l := _label(ui,parent,message,px,tint,true)
	l.add_theme_font_size_override("font_size",px)
	if _bold_font==null:
		_bold_font=SystemFont.new()
		_bold_font.font_names=PackedStringArray(["Segoe UI","Noto Sans","DejaVu Sans"])
		_bold_font.font_weight=700
	l.add_theme_font_override("font",_bold_font)
	return l

static func _panel(parent: Control,fill: Color,edge: Color) -> VBoxContainer:
	var panel := PanelContainer.new()
	panel.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	panel.add_theme_stylebox_override("panel",UI.surface(fill,edge,7))
	parent.add_child(panel)
	var body := VBoxContainer.new()
	body.add_theme_constant_override("separation",4)
	panel.add_child(body)
	return body

static func _cell(ui,grid: GridContainer,message: String,width: int,tint: Color,fill: Color,strong: bool=false) -> Label:
	var l := _label(ui,grid,message,15,tint,strong)
	l.add_theme_font_size_override("font_size",15)
	l.autowrap_mode=TextServer.AUTOWRAP_OFF
	l.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
	l.tooltip_text=message
	l.custom_minimum_size=Vector2(190 if width==0 else width,31)
	l.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	l.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER if width>0 else HORIZONTAL_ALIGNMENT_LEFT
	l.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	var style := StyleBoxFlat.new()
	style.bg_color=fill
	style.content_margin_left=8 if width==0 else 2
	style.content_margin_right=2
	l.add_theme_stylebox_override("normal",style)
	l.mouse_filter=Control.MOUSE_FILTER_STOP
	return l

static func _date_line(ui,card: Dictionary,entry: Dictionary) -> String:
	var stamp: Variant=card.get("finished_at",entry.get("finished_at"))
	if (stamp is int or stamp is float) and is_finite(float(stamp)) and float(stamp)>=0.0 and float(stamp)<1000000000.0:
		var day := floori(float(stamp)/1440.0)+1
		return loc(ui,"Завершён: %s · %s","Finished: %s · %s")%[Calendar.date_text(day),Calendar.clock_text(int(stamp)%1440)]
	var day: Variant=entry.get("day",card.get("day"))
	var caption := loc(ui,"Игровой день %d","Career day %d")%int(day) if day is int or day is float else loc(ui,"Дата не сохранена","Date unavailable")
	return caption+" · "+loc(ui,"Время не сохранено","Time unavailable")

static func _name_link(ui,window: Window,grid: GridContainer,p: Dictionary,selected: bool,ink: Color,fill: Color) -> Button:
	var b := Button.new()
	b.name="ProfileMatchNickname_%d"%grid.get_child_count()
	b.text=("▸ " if selected else "")+str(p.get("name",p["id"]))
	b.tooltip_text=loc(ui,"Открыть профиль: ","Open profile: ")+str(p.get("name",p["id"]))
	b.set_meta("profile_id",str(p["id"]))
	b.set_meta("selected",selected)
	b.custom_minimum_size=Vector2(190,31)
	b.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	b.alignment=HORIZONTAL_ALIGNMENT_LEFT
	b.clip_text=true
	b.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
	b.add_theme_font_size_override("font_size",15)
	b.add_theme_color_override("font_color",ink)
	b.add_theme_color_override("font_hover_color",ORANGE)
	b.add_theme_stylebox_override("normal",UI.surface(fill,fill,3))
	b.add_theme_stylebox_override("hover",UI.surface(Color("#473025"),ORANGE,3))
	b.add_theme_stylebox_override("pressed",UI.surface(Color("#54351e"),ORANGE,3))
	b.pressed.connect(NewsBoard._open_player.bind(ui,window,p))
	grid.add_child(b)
	return b

static func _elo_cell(ui,grid: GridContainer,p: Dictionary,fill: Color,ink: Color) -> void:
	var data := NewsBoard.rating(ui.career,p)
	var elo := int(data["elo"])
	var cell := PanelContainer.new()
	cell.name="ProfileMatchElo_%d"%grid.get_child_count()
	cell.custom_minimum_size=Vector2(100,31)
	cell.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	var style := StyleBoxFlat.new()
	style.bg_color=fill
	cell.add_theme_stylebox_override("panel",style)
	grid.add_child(cell)
	var row := HBoxContainer.new()
	row.alignment=BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation",5)
	cell.add_child(row)
	if elo>0:
		row.add_child(Badge.make(elo,ui.ui_language=="ru",31.0))
	else:
		var empty := Control.new()
		empty.custom_minimum_size=Vector2(31,31)
		row.add_child(empty)
	var current := bool(data["current"])
	var value := _label(ui,row,str(elo)+("*" if current else "") if elo>0 else "—",15,ink,true)
	value.custom_minimum_size.x=58
	value.horizontal_alignment=HORIZONTAL_ALIGNMENT_LEFT
	value.mouse_filter=Control.MOUSE_FILTER_STOP
	value.tooltip_text=loc(ui,"Текущий ELO, исторический не сохранён","Current Elo, historical value unavailable") if current else loc(ui,"ELO перед матчем или сохранённый рейтинг","Pre-match or recorded Elo") if elo>0 else loc(ui,"ELO не сохранён","Elo unavailable")

static func _table(ui,window: Window,parent: Control,board: Array,side: int,id: String,rounds: int,caption: String,score: int,tint: Color) -> void:
	var team := board.filter(func(p): return int(p.get("team",-1))==side)
	team.sort_custom(func(a: Dictionary,b: Dictionary) -> bool:
		if int(a.get("kills",0))!=int(b.get("kills",0)): return int(a.get("kills",0))>int(b.get("kills",0))
		if int(a.get("damage",0))!=int(b.get("damage",0)): return int(a.get("damage",0))>int(b.get("damage",0))
		return str(a.get("id",""))<str(b.get("id","")))
	var box := _panel(parent,Color("#15171a"),Color("#35383d"))
	var head := HBoxContainer.new()
	box.add_child(head)
	var title := _hero_label(ui,head,caption,17,tint)
	title.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	_hero_label(ui,head,str(score),20,tint)
	var grid := GridContainer.new()
	grid.name="ProfileMatchTeam%d"%side
	grid.columns=8
	grid.add_theme_constant_override("h_separation",0)
	grid.add_theme_constant_override("v_separation",2)
	box.add_child(grid)
	var widths := [100,0,42,42,42,64,58,66]
	var headings := ["LVL / ELO",loc(ui,"Игрок","Player"),"K","D","A","ADR","HS%","Rating"]
	for i in range(headings.size()): _cell(ui,grid,headings[i],widths[i],MUTED,Color("#24272b"),true)
	for i in range(team.size()):
		var p: Dictionary=team[i]
		var selected := str(p["id"])==id
		var ink := ORANGE if selected else WHITE
		var fill := Color("#3d271b") if selected else Color("#1c1e22") if i%2==0 else Color("#15171a")
		_elo_cell(ui,grid,p,fill,ink)
		_name_link(ui,window,grid,p,selected,ink,fill)
		for key in ["kills","deaths","assists"]: _cell(ui,grid,_metric(p,key),42,ink,fill,selected)
		_cell(ui,grid,"%.1f"%(float(p["damage"])/rounds) if _metric(p,"damage")!="—" and rounds>0 else "—",64,ink,fill)
		_cell(ui,grid,"%.0f%%"%(100.0*float(p["headshots"])/float(p["kills"])) if _metric(p,"headshots")!="—" and _metric(p,"kills")!="—" and int(p["kills"])>0 else "—",58,ink,fill)
		_cell(ui,grid,_metric(p,"rating",2),66,ink,fill,true)

static func open(ui,profile: Dictionary,entry: Dictionary) -> void:
	var role_dialog := ui.get_node_or_null("PlayerRoleChoice") as Window
	if is_instance_valid(role_dialog) and role_dialog.visible: return
	var old: Node=ui.get_node_or_null("ProfileMatchDetails")
	if is_instance_valid(old):
		if not old.is_queued_for_deletion(): return
		ui.remove_child(old)
	var id := str(profile["id"])
	var card := Archive.resolve(ui.career,id,entry)
	var window := Window.new()
	window.name="ProfileMatchDetails"
	window.title=loc(ui,"FACEIT · Статистика матча","FACEIT · Match details")
	window.transient=true
	window.exclusive=true
	window.visible=false
	var close_window := func():
		window.hide()
		window.queue_free()
	window.close_requested.connect(close_window)
	window.window_input.connect(func(event: InputEvent):
		if event.is_action_pressed("ui_cancel"): close_window.call())
	var theme := Theme.new()
	for key in ["embedded_border","embedded_unfocused_border"]:
		var original := ThemeDB.get_default_theme().get_stylebox(key,"Window") as StyleBoxFlat
		if original!=null:
			var frame := original.duplicate() as StyleBoxFlat
			frame.bg_color=Color("#202226")
			frame.border_color=Color("#404247")
			theme.set_stylebox(key,"Window",frame)
	theme.set_color("title_color","Window",WHITE)
	window.theme=theme
	ui.add_child(window)
	var background := PanelContainer.new()
	background.add_theme_stylebox_override("panel",UI.surface(Color("#0f1114"),Color("#35383d"),5))
	window.add_child(background)
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var outer := VBoxContainer.new()
	outer.add_theme_constant_override("separation",6)
	background.add_child(outer)
	var scroll := ScrollContainer.new()
	scroll.name="ProfileMatchScroll"
	scroll.size_flags_vertical=Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	outer.add_child(scroll)
	var body := VBoxContainer.new()
	body.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation",7)
	scroll.add_child(body)
	var side := 0
	var score := str(entry.get("score",""))
	var own := -1
	var opponent := -1
	if not card.is_empty():
		for p in card["scoreboard"]:
			if str(p["id"])==id: side=int(p["team"]); break
		own=int(card["our_score"] if side==0 else card["enemy_score"])
		opponent=int(card["enemy_score"] if side==0 else card["our_score"])
		score="%d:%d"%[own,opponent]
	else:
		var parts := score.split(":")
		if parts.size()==2 and parts[0].is_valid_int() and parts[1].is_valid_int():
			own=int(parts[0]); opponent=int(parts[1])
	var known := own>=0 and opponent>=0
	var draw := known and own==opponent
	var won := own>opponent if known else bool(entry.get("won",false))
	var result_known := known or entry.has("won")
	var outcome := loc(ui,"НИЧЬЯ","DRAW") if draw else (loc(ui,"ПОБЕДА","VICTORY") if won else loc(ui,"ПОРАЖЕНИЕ","DEFEAT")) if result_known else loc(ui,"РЕЗУЛЬТАТ","RESULT")
	var tint := MUTED if draw or not result_known else GREEN if won else RED
	var map_name := str(entry.get("map",card.get("map","")))
	var banner := _panel(body,Color("#191c21"),Color("#65402b"))
	var hero := HBoxContainer.new()
	hero.add_theme_constant_override("separation",14)
	banner.add_child(hero)
	if not map_name.is_empty():
		var art := Art.view(Art.map_art(map_name),Vector2(250,94))
		art.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_COVERED
		hero.add_child(art)
	var summary := VBoxContainer.new()
	summary.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	hero.add_child(summary)
	_hero_label(ui,summary,map_name.to_upper()+"  ·  "+outcome,19,tint)
	var score_label := _hero_label(ui,summary,score if not score.is_empty() else "—",44,WHITE)
	score_label.name="ProfileMatchScore"
	var date_label := _label(ui,summary,_date_line(ui,card,entry),13,MUTED)
	date_label.name="ProfileMatchDate"
	var focus := _panel(body,Color("#302219"),ORANGE)
	var focus_row := HBoxContainer.new()
	focus_row.add_theme_constant_override("separation",12)
	focus.add_child(focus_row)
	focus_row.add_child(Art.view(Art.account_avatar(ui.career,id),Vector2(32,32)))
	var nickname := _hero_label(ui,focus_row,str(profile.get("name",id)),20,WHITE)
	nickname.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	nickname.autowrap_mode=TextServer.AUTOWRAP_OFF
	nickname.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
	nickname.tooltip_text=nickname.text
	_hero_label(ui,focus_row,"K/D/A   %s / %s / %s"%[_metric(entry,"kills"),_metric(entry,"deaths"),_metric(entry,"assists")],17,ORANGE)
	_hero_label(ui,focus_row,"Rating   "+_metric(entry,"rating",2),17,ORANGE)
	if card.is_empty():
		var legacy := _panel(body,Color("#15171a"),Color("#35383d"))
		var note := _label(ui,legacy,loc(ui,"В старом сохранении сохранилась только индивидуальная статистика. Полное табло недоступно.","Only individual statistics were retained in this older save. Full scoreboard unavailable."),13,MUTED)
		note.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
		var details := GridContainer.new()
		details.columns=2
		legacy.add_child(details)
		for key in ["kills","deaths","assists","headshots","damage","rounds","elo_delta"]:
			_label(ui,details,ui._t(key.to_upper()),12,MUTED)
			_label(ui,details,_metric(entry,key),13)
	else:
		var rounds := own+opponent
		_table(ui,window,body,card["scoreboard"],side,id,rounds,loc(ui,"КОМАНДА ИГРОКА","PLAYER TEAM"),own,ORANGE)
		_table(ui,window,body,card["scoreboard"],1-side,id,rounds,loc(ui,"СОПЕРНИКИ","OPPONENTS"),opponent,GREEN if opponent>own else MUTED)
	var close: Button=ui._button(loc(ui,"Закрыть","Close"),close_window,true)
	close.name="ProfileMatchClose"
	close.custom_minimum_size=Vector2(260,34)
	close.size_flags_horizontal=Control.SIZE_SHRINK_CENTER
	close.add_theme_stylebox_override("normal",UI.surface(Color("#e84e00"),ORANGE,5))
	close.add_theme_stylebox_override("hover",UI.surface(ORANGE,Color("#ffac72"),5))
	close.add_theme_color_override("font_color",Color.WHITE)
	close.add_theme_color_override("font_hover_color",Color.WHITE)
	outer.add_child(close)
	var viewport: Vector2=ui.get_viewport_rect().size
	window.popup_centered(Vector2i(mini(1040,int(viewport.x)-40),mini(750,int(viewport.y)-58)))
