extends RefCounted

const Archive = preload("res://scripts/profile_match_archive.gd")
const WHITE := Color("#e8e8eb")
const MUTED := Color("#a1a1a8")
const ORANGE := Color("#ff793c")
const GREEN := Color("#61d66c")
const RED := Color("#f27479")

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

static func _metric(entry: Dictionary,key: String) -> String:
	return str(entry[key]) if entry.has(key) else "—"

static func _table(ui,parent: Control,board: Array,side: int,id: String,rounds: int) -> void:
	var team := board.filter(func(p): return int(p.get("team",-1))==side)
	team.sort_custom(func(a: Dictionary,b: Dictionary) -> bool:
		if int(a.get("kills",0))!=int(b.get("kills",0)): return int(a.get("kills",0))>int(b.get("kills",0))
		if int(a.get("damage",0))!=int(b.get("damage",0)): return int(a.get("damage",0))>int(b.get("damage",0))
		return str(a.get("id",""))<str(b.get("id","")))
	var grid := GridContainer.new()
	grid.name = "ProfileMatchTeam%d"%side
	grid.columns = 7
	grid.add_theme_constant_override("h_separation",12)
	grid.add_theme_constant_override("v_separation",5)
	parent.add_child(grid)
	for heading in [loc(ui,"Игрок","Player"),"K","D","A","ADR","HS%","Rating"]:
		var title := _label(ui,grid,heading,11,MUTED,true)
		title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for p in team:
		var selected := str(p["id"])==id
		var tint := ORANGE if selected else WHITE
		var name := _label(ui,grid,str(p.get("name",p["id"])),13,tint,selected)
		name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		name.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		name.tooltip_text = str(p.get("name",p["id"]))
		for key in ["kills","deaths","assists"]:
			_label(ui,grid,_metric(p,key),13,tint)
		_label(ui,grid,"%.1f"%(float(p["damage"])/maxf(1.0,rounds)) if p.has("damage") else "—",13,tint)
		_label(ui,grid,"%.0f%%"%(100.0*float(p["headshots"])/float(p["kills"])) if p.has("headshots") and int(p.get("kills",0))>0 else "—",13,tint)
		_label(ui,grid,"%.2f"%float(p["rating"]) if p.has("rating") else "—",13,tint,true)

static func open(ui,profile: Dictionary,entry: Dictionary) -> void:
	var role_dialog := ui.get_node_or_null("PlayerRoleChoice") as Window
	if is_instance_valid(role_dialog) and role_dialog.visible: return
	var old: Node = ui.get_node_or_null("ProfileMatchDetails")
	if is_instance_valid(old): return
	var id := str(profile["id"])
	var card := Archive.resolve(ui.career,id,entry)
	var window := Window.new()
	window.name = "ProfileMatchDetails"
	window.title = loc(ui,"FACEIT · Статистика матча","FACEIT · Match details")
	window.transient = true
	window.exclusive = true
	window.visible = false
	window.close_requested.connect(func():
		window.hide()
		window.queue_free())
	ui.add_child(window)
	var scroll := ScrollContainer.new()
	window.add_child(scroll)
	scroll.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var margin := MarginContainer.new()
	margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for edge in ["left","right","top","bottom"]: margin.add_theme_constant_override("margin_"+edge,14)
	scroll.add_child(margin)
	var body := VBoxContainer.new()
	body.add_theme_constant_override("separation",8)
	margin.add_child(body)
	var known_result := entry.has("won")
	var won := bool(entry.get("won",false))
	if not known_result and not card.is_empty():
		for member in card["scoreboard"]:
			if str(member["id"])==id:
				var own := int(card["our_score"]) if int(member["team"])==0 else int(card["enemy_score"])
				var opponent := int(card["enemy_score"]) if int(member["team"])==0 else int(card["our_score"])
				known_result = own!=opponent
				won = own>opponent
				break
	var outcome := (loc(ui,"ПОБЕДА","VICTORY") if won else loc(ui,"ПОРАЖЕНИЕ","DEFEAT")) if known_result else loc(ui,"РЕЗУЛЬТАТ","RESULT")
	_label(ui,body,"%s · %s"%[str(entry.get("map",card.get("map","FACEIT"))),outcome],17,(GREEN if won else RED) if known_result else MUTED,true)
	var score := str(entry.get("score",""))
	if score.is_empty() and not card.is_empty():
		for p in card["scoreboard"]:
			if str(p["id"])==id:
				score = "%d:%d"%[card["our_score"],card["enemy_score"]] if int(p["team"])==0 else "%d:%d"%[card["enemy_score"],card["our_score"]]
	_label(ui,body,score if not score.is_empty() else "—",30,WHITE,true)
	_label(ui,body,"%s · K/D/A %s/%s/%s · Rating %s"%[str(profile.get("name",id)),_metric(entry,"kills"),_metric(entry,"deaths"),_metric(entry,"assists"),"%.2f"%float(entry["rating"]) if entry.has("rating") else "—"],14,ORANGE,true)
	if entry.has("day"):
		_label(ui,body,loc(ui,"Игровой день %d","Career day %d")%int(entry["day"]),12,MUTED)
	if card.is_empty():
		var note := _label(ui,body,loc(ui,"В старом сохранении сохранилась только индивидуальная статистика. Полное табло недоступно.","Only individual statistics were retained in this older save. Full scoreboard unavailable."),13,MUTED)
		note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		var details := GridContainer.new()
		details.columns = 2
		body.add_child(details)
		for key in ["kills","deaths","assists","headshots","damage","rounds","elo_delta"]:
			_label(ui,details,ui._t(key.to_upper()),12,MUTED)
			_label(ui,details,_metric(entry,key),13)
	else:
		var side := 0
		for p in card["scoreboard"]:
			if str(p["id"])==id: side=int(p["team"])
		var rounds := int(card["our_score"])+int(card["enemy_score"])
		_label(ui,body,loc(ui,"КОМАНДА ИГРОКА","PLAYER TEAM"),13,GREEN if won else RED,true)
		_table(ui,body,card["scoreboard"],side,id,rounds)
		body.add_child(HSeparator.new())
		_label(ui,body,loc(ui,"СОПЕРНИКИ","OPPONENTS"),13,RED if won else GREEN,true)
		_table(ui,body,card["scoreboard"],1-side,id,rounds)
	var close: Button = ui._button(loc(ui,"Закрыть","Close"),func():
		window.hide()
		window.queue_free(),false)
	close.custom_minimum_size.y = 32
	body.add_child(close)
	var viewport: Vector2 = ui.get_viewport_rect().size
	window.popup_centered(Vector2i(mini(760,int(viewport.x)-40),mini(600,int(viewport.y)-40)))
