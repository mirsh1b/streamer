extends RefCounted
const RoleDisplay = preload("res://scripts/role_choice.gd")
const RankedGrief=preload("res://scripts/ranked_grief.gd")

const Matchroom = preload("res://scripts/matchroom_layout.gd")
const World = preload("res://scripts/faceit_world.gd")
const Badge = preload("res://scripts/faceit_level_badge.gd")
const Design = preload("res://scripts/cyber_design.gd")
const MVPBadge = preload("res://scripts/match_mvp_badge.gd")
const RatingPanel = preload("res://scripts/rating_performance_ui.gd")
const WIDTHS := [52,30,30,30,43]
const ROW_HEIGHT := 44

static func loc(ui,ru: String,en: String) -> String:
	return ru if ui.ui_language=="ru" else en

# Recorded match Elo takes precedence. Old saves may only have a live
# account rating; never substitute the account owner's hidden identity.
static func _valid_elo(value: Variant) -> bool:
	return (value is int or value is float) and is_finite(float(value)) and float(value)>=100 and float(value)<=1000000.0

static func rating(c: Dictionary,p: Dictionary) -> Dictionary:
	for key in ["elo_before","elo","elo_after"]:
		var value: Variant=p.get(key)
		if _valid_elo(value): return {"elo":int(value),"current":false}
	var id := str(p.get("id",""))
	# "you" can refer to an older or sold account. Don't borrow active Elo.
	if id!="you" and not id.is_empty():
		var profile := World.profile(c,id)
		if _valid_elo(profile.get("elo")): return {"elo":int(profile["elo"]),"current":true}
	return {"elo":0,"current":false}

static func _metric(p: Dictionary,key: String) -> String:
	var v: Variant=p.get(key)
	if v is String and v.is_valid_float(): v=float(v)
	if not (v is int or v is float) or not is_finite(float(v)): return "—"
	return "%.2f"%float(v) if key=="rating" else str(int(v))

static func _label(parent: Control,caption: String,width: float,ink: Color,size: int=13) -> Label:
	var label := Label.new()
	label.text=caption
	label.custom_minimum_size.x=width
	label.add_theme_font_size_override("font_size",size)
	label.add_theme_color_override("font_color",ink)
	label.mouse_filter=Control.MOUSE_FILTER_IGNORE
	label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	parent.add_child(label)
	return label

static func _row(parent: Control) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation",4)
	row.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	row.mouse_filter=Control.MOUSE_FILTER_IGNORE
	parent.add_child(row)
	return row

static func _style(background: Color,border: Color) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color=background
	s.border_color=border
	s.set_border_width_all(1)
	s.set_corner_radius_all(4)
	return s

static func _archive_player(ui,p: Dictionary,elo: Dictionary) -> void:
	var archive := AcceptDialog.new()
	archive.name="NewsArchivedPlayer"
	archive.title=str(p.get("name",p.get("id","")))
	archive.theme=Design.page_theme()
	archive.ok_button_text=loc(ui,"Закрыть","Close")
	var rating_text := str(elo["elo"]) if int(elo["elo"])>0 else "—"
	archive.dialog_text=loc(ui,"Профиль больше недоступен. Сохранённая статистика матча:","Profile unavailable. Recorded match statistics:")+"\nELO "+rating_text+" · K/D/A "+_metric(p,"kills")+"/"+_metric(p,"deaths")+"/"+_metric(p,"assists")+" · RTG "+_metric(p,"rating")
	archive.confirmed.connect(archive.queue_free)
	archive.canceled.connect(archive.queue_free)
	archive.close_requested.connect(archive.queue_free)
	ui.add_child(archive)
	archive.popup_centered(Vector2i(440,150))

static func _open_player(ui,dialog: Window,p: Dictionary) -> void:
	if not is_instance_valid(dialog) or not dialog.visible: return
	var id := str(p.get("id",""))
	var exists := not World.profile(ui.career,id).is_empty()
	var elo := rating(ui.career,p)
	dialog.hide()
	dialog.queue_free()
	if exists:
		ui._open_profile(id,"FACEIT")
	else:
		_archive_player(ui,p,elo)

static func _team(ui,dialog: Window,parent: Control,board: Array,side: int,focus: String,score: int,other: int,featured: bool,mvp: String="") -> void:
	var panel := PanelContainer.new()
	panel.name="NewsMatchTeam%d"%side
	panel.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	panel.add_theme_stylebox_override("panel",Design.panel(Design.CYAN if featured else Design.MUTED))
	parent.add_child(panel)
	var margin := MarginContainer.new()
	for edge in ["left","right","top","bottom"]: margin.add_theme_constant_override("margin_"+edge,7)
	panel.add_child(margin)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation",3)
	margin.add_child(column)
	var title := _row(column)
	# Matchroom.header uses the first recorded participant as captain.
	# Keep the same team identity and colour regardless of the news subject.
	var captain: Dictionary={}
	for p in board:
		if int(p["team"])==side:
			captain=p
			break
	var team_name: String="team_"+str(captain.get("name","A" if side==0 else "B"))
	var heading := _label(title,team_name,0,Matchroom.Broadcast.team_tint(side),14)
	heading.name="NewsMatchTeamName"
	heading.tooltip_text=team_name+(" · "+loc(ui,"Команда героя","Featured team") if featured else "")
	heading.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	heading.horizontal_alignment=HORIZONTAL_ALIGNMENT_LEFT
	heading.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
	Matchroom.ResultBadge.make(title,score,other,ui.ui_language=="ru")
	var ink:=Matchroom.ResultBadge.tint(Matchroom.ResultBadge.outcome(score,other))
	_label(title,str(score),0,ink,16)
	var headers := _row(column)
	var player := _label(headers,loc(ui,"Игрок","Player"),129,Design.MUTED,11)
	player.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	player.horizontal_alignment=HORIZONTAL_ALIGNMENT_LEFT
	var headings := ["ELO","K","D","A","RTG"]
	for i in range(headings.size()): _label(headers,headings[i],WIDTHS[i],Design.MUTED,11)
	_label(headers,"",12,Design.MUTED,11)
	var index := 0
	var team := board.filter(func(p): return int(p["team"])==side)
	var team_best := MVPBadge.team_mvp(team,mvp)
	for p in board:
		if int(p["team"])!=side: continue
		var id := str(p["id"])
		var selected := id==focus
		var tint := Design.CYAN if selected else Design.WHITE
		var elo := rating(ui.career,p)
		var b := Button.new()
		b.name="NewsMatchPlayer%d_%d"%[side,index]
		index+=1
		b.set_meta("profile_id",id)
		b.set_meta("elo",elo["elo"])
		b.set_meta("elo_current",elo["current"])
		var award := MVPBadge.kind(id,mvp,team_best)
		var row_height := ROW_HEIGHT+14 if not RankedGrief.label(p,ui.ui_language=="ru").is_empty() else ROW_HEIGHT
		if not award.is_empty(): row_height+=24
		b.custom_minimum_size=Vector2(0,row_height)
		b.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		b.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
		b.add_theme_stylebox_override("normal",_style(Color("#12323d") if selected else Design.BG,Design.CYAN.darkened(0.35) if selected else Design.LINE))
		b.add_theme_stylebox_override("hover",_style(Design.ALT,Design.CYAN))
		b.add_theme_stylebox_override("pressed",_style(Design.ALT,Design.CYAN))
		b.add_theme_stylebox_override("focus",_style(Color.TRANSPARENT,Design.VIOLET))
		var shown_name := str(p.get("name",id))
		var mark:=RankedGrief.label(p,ui.ui_language=="ru")
		b.tooltip_text=shown_name+" · "+loc(ui,"Открыть профиль","Open profile")
		if int(elo["elo"])>0:
			b.tooltip_text+="\n"+Badge.description(int(elo["elo"]),ui.ui_language=="ru")+" · "+(loc(ui,"Текущий ELO","Current Elo") if bool(elo["current"]) else loc(ui,"ELO из записи матча","Recorded match Elo"))
		if not mark.is_empty(): b.tooltip_text+="\n"+RankedGrief.tooltip(p,ui.ui_language=="ru")
		b.pressed.connect(_open_player.bind(ui,dialog,p))
		column.add_child(b)
		var pad := MarginContainer.new()
		b.add_child(pad)
		pad.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		pad.mouse_filter=Control.MOUSE_FILTER_IGNORE
		pad.add_theme_constant_override("margin_left",0)
		pad.add_theme_constant_override("margin_right",0)
		var row := _row(pad)
		if int(elo["elo"])>0:
			var icon := Badge.make(int(elo["elo"]),ui.ui_language=="ru",Badge.MIN_DISPLAY_SIZE)
			icon.mouse_filter=Control.MOUSE_FILTER_IGNORE
			row.add_child(icon)
		else:
			_label(row,"—",Badge.MIN_DISPLAY_SIZE,Design.MUTED,11)
		var identity:=VBoxContainer.new()
		identity.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		identity.mouse_filter=Control.MOUSE_FILTER_IGNORE
		identity.add_theme_constant_override("separation",0)
		row.add_child(identity)
		var name := _label(identity,("★ " if selected else "")+shown_name,86,tint,13)
		name.name="NewsMatchNickname"
		name.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		name.horizontal_alignment=HORIZONTAL_ALIGNMENT_LEFT
		name.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
		var role := RoleDisplay.recorded(p)
		var role_label := _label(identity,role,86,RoleDisplay.ink(role),11)
		role_label.name="NewsMatchRole"
		role_label.horizontal_alignment=HORIZONTAL_ALIGNMENT_LEFT
		b.tooltip_text+="\n"+RoleDisplay.hint(role,ui.ui_language=="ru")
		if not mark.is_empty():
			var warning:=_label(identity,mark,86,Color("#ff6666"),10)
			warning.name="ArchivedConfirmedGrief"
			warning.horizontal_alignment=HORIZONTAL_ALIGNMENT_LEFT
			warning.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
			warning.tooltip_text=RankedGrief.tooltip(p,ui.ui_language=="ru")
		if not award.is_empty():
			var insignia := MVPBadge.make(identity,award,ui.ui_language=="ru")
			insignia.size_flags_horizontal=Control.SIZE_SHRINK_BEGIN
			b.tooltip_text+=" · "+MVPBadge.description(award,ui.ui_language=="ru")
		var elo_text := str(elo["elo"])+("*" if bool(elo["current"]) else "") if int(elo["elo"])>0 else "—"
		var elo_label := _label(row,elo_text,WIDTHS[0],tint,12)
		elo_label.name="NewsMatchElo"
		for i in range(4):
			var key: String=["kills","deaths","assists","rating"][i]
			var metric := _label(row,_metric(p,key),WIDTHS[i+1],tint,13)
			metric.name="NewsMatch"+key.capitalize()
		_label(row,"›",12,Design.CYAN,15)

static func build(ui,dialog: Window,parent: Control,card: Dictionary,focus: String,available_width: float) -> void:
	# The saved team index is the canonical display order: team 0 first,
	# team 1 second, exactly as in the header and the room roster.
	# The featured player controls highlighting only, never team order.
	var featured_side := -1
	for p in card["scoreboard"]:
		if str(p["id"])==focus:
			featured_side=int(p["team"])
			break
	var left_score := int(card["our_score"])
	var right_score := int(card["enemy_score"])
	var summary := _label(parent,"%s  ·  %d : %d"%[card["map"],left_score,right_score],0,Design.CYAN,23)
	summary.name="NewsMatchScore"
	summary.horizontal_alignment=HORIZONTAL_ALIGNMENT_LEFT
	var teams: BoxContainer=HBoxContainer.new() if available_width>=800.0 else VBoxContainer.new()
	teams.name="NewsMatchTeams"
	teams.add_theme_constant_override("separation",8)
	teams.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	parent.add_child(teams)
	var best := RatingPanel.best_recorded(card) if left_score+right_score>0 else {}
	var mvp := str(best.get("id",""))
	_team(ui,dialog,teams,card["scoreboard"],0,focus,left_score,right_score,featured_side==0,mvp)
	_team(ui,dialog,teams,card["scoreboard"],1,focus,right_score,left_score,featured_side==1,mvp)
	var note := _label(parent,loc(ui,"ELO — из записи матча; * — текущий рейтинг, если старый матч его не сохранил. Нажми на игрока, чтобы открыть профиль.","Elo is recorded at the match; * is current Elo when the archive has none. Click any player to view their profile."),0,Design.MUTED,11)
	note.horizontal_alignment=HORIZONTAL_ALIGNMENT_LEFT
	note.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART

# The historical room uses recorded results; unavailable recent snapshots are
# explicitly labelled current rather than passed off as historical data.
static func build_room(ui,dialog: Window,parent: Control,card: Dictionary,focus: String,width: float,review: Callable=Callable()) -> void:
	var teams: Array=[[],[]]
	for p in card["scoreboard"]: teams[int(p["team"])].append(p)
	var header := Matchroom.header(ui,parent,teams,int(card["our_score"]),int(card["enemy_score"]),loc(ui,"Завершён","Finished"))
	Matchroom.set_score(header["score"],int(card["our_score"]),int(card["enemy_score"]),true)
	var tabs := Matchroom.horizontal(parent)
	var room := Matchroom.column(parent)
	var scoreboard := Matchroom.column(parent)
	scoreboard.hide()
	var room_tab := Matchroom.action(tabs,loc(ui,"МАТЧ","MATCH ROOM"),func(): room.show(); scoreboard.hide())
	room_tab.name="NewsMatchRoomTab"
	var stats_tab := Matchroom.action(tabs,loc(ui,"ТАБЛИЦА","SCOREBOARD"),func(): room.hide(); scoreboard.show())
	stats_tab.name="NewsMatchStatsTab"
	room_tab.custom_minimum_size.x=125
	stats_tab.custom_minimum_size.x=125
	var group := ButtonGroup.new()
	for tab in [room_tab,stats_tab]:
		tab.toggle_mode=true
		tab.button_group=group
		tab.add_theme_stylebox_override("pressed",_style(Matchroom.ORANGE,Matchroom.ORANGE))
		tab.add_theme_color_override("font_pressed_color",Matchroom.WHITE)
	room_tab.set_pressed_no_signal(true)
	var cols := Matchroom.layout(room,width>=800)
	for side in range(2):
		for p in teams[side]:
			var player: Dictionary=p.duplicate(false)
			var elo := rating(ui.career,p)
			player["elo"]=int(elo["elo"])
			player["elo_current"]=bool(elo["current"])
			player["captain"]=p==teams[side][0]
			var profile := World.profile(ui.career,str(p["id"])) if str(p["id"])!="you" else {}
			if profile.has("matches"): player["matches"]=profile["matches"]
			Matchroom.player(ui,cols[side*2],player,World.stats(profile) if not profile.is_empty() else {},true,_open_player.bind(ui,dialog,p),Callable(),side)
	var middle: VBoxContainer=cols[1]
	Matchroom.map_panel(ui,middle,str(card["map"]))
	Matchroom.label(middle,loc(ui,"Сохранённый результат матча","Recorded match result"),12,Matchroom.MUTED)
	if review.is_valid(): Matchroom.action(middle,loc(ui,"СМОТРЕТЬ РАУНДЫ","WATCH DEMO"),review)
	else:
		var notice := Matchroom.panel(middle,Color("#132237"))
		Matchroom.label(notice,loc(ui,"◷  РАУНДЫ НЕ СОХРАНЕНЫ","◷  DEMO UNAVAILABLE"),13,Color("#aec2da"))
	Matchroom.action(middle,loc(ui,"ТАБЛИЦА МАТЧА","SCOREBOARD"),func(): room.hide(); scoreboard.show(); stats_tab.set_pressed_no_signal(true),true)
	build(ui,dialog,scoreboard,card,focus,width)
