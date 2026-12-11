extends RefCounted

const Art = preload("res://scripts/visual_assets.gd")
const Broadcast = preload("res://scripts/matchroom_broadcast.gd")
const Format = preload("res://scripts/match_score_rules.gd")

const BG := Color("#0c151e")
const PANEL := Color("#111c27")
const ROW_A := Color("#17232e")
const ROW_B := Color("#1c2a36")
const EDGE := Color("#344653")
const HOME := Color("#2d8ab8")
const AWAY := Color("#b1954b")
const INK := Color("#edf4fa")
const MUTED := Color("#a5b8ca")
const GREEN := Color("#87d6a1")

static func build(ui,parent: Control,session: Dictionary,stage: String="LIVE") -> void:
	_render(ui,parent,session,stage)

static func refresh(ui,parent: Control,session: Dictionary,stage: String="LIVE") -> void:
	for child in parent.get_children():
		parent.remove_child(child)
		child.queue_free()
	_render(ui,parent,session,stage)

static func _style(fill: Color,tint: Color=EDGE,radius: int=4) -> StyleBoxFlat:
	return Broadcast.skin(fill,tint,5,radius>4)

static func _panel(ui,parent: Control,fill: Color=PANEL,tint: Color=EDGE) -> VBoxContainer:
	var frame := PanelContainer.new()
	frame.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	frame.add_theme_stylebox_override("panel",_style(fill,tint,4))
	parent.add_child(frame)
	var margin := MarginContainer.new()
	for edge in ["left","right","top","bottom"]:
		margin.add_theme_constant_override("margin_"+edge,6)
	frame.add_child(margin)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation",3)
	margin.add_child(box)
	return box

static func _label(ui,parent: Control,value: String,size: int,color: Color=INK,strong: bool=false) -> Label:
	var label: Label=ui._label(value,size,color,strong)
	label.mouse_filter=Control.MOUSE_FILTER_IGNORE
	return label

static func _metric(ui,parent: Control,value: String,width: int,color: Color=INK,strong: bool=false) -> void:
	var label: Label=_label(ui,parent,value,11 if strong else 12,color,strong)
	parent.add_child(label)
	label.custom_minimum_size=Vector2(width,31)
	label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	label.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
	label.tooltip_text=value.replace("\n"," ")
 
static func _event_totals(result: Dictionary) -> Dictionary:
	var board: Array=result.get("scoreboard",[])
	var clutches: Array=[]
	var flashes: Array=[]
	clutches.resize(board.size())
	flashes.resize(board.size())
	clutches.fill(0)
	flashes.fill(0)
	for raw_round in result.get("rounds",[]):
		if not raw_round is Dictionary: continue
		for raw_event in raw_round.get("events",[]):
			if not raw_event is Dictionary: continue
			var actor:=int(raw_event.get("actor",-1))
			if actor<0 or actor>=board.size(): continue
			match str(raw_event.get("type","")):
				"clutch": clutches[actor]+=1
				"flash": flashes[actor]+=1
	return {"clutches":clutches,"flashes":flashes}

static func _team(ui,parent: Control,result: Dictionary,side: int,totals: Dictionary) -> void:
	var lobby: Dictionary=result.get("lobby",{})
	var roster: Array=lobby.get("ours" if side==0 else "theirs",[])
	var fallback_tag: String = "TEAM A" if side == 0 else "TEAM B"
	if not roster.is_empty():
		fallback_tag = str(roster[0].get("team_tag", roster[0].get("club_tag", roster[0].get("name", "TEAM"))))
	var team_data: Dictionary=result.get("team_meta",{}).get(str(side),{})
	var tag:=str(team_data.get("tag",fallback_tag))
	var display_name:=str(team_data.get("name",tag))
	var tint:=HOME if side==0 else AWAY
	var box:=_panel(ui,parent,Color("#101b25"),tint)
	var top:=HBoxContainer.new()
	top.add_theme_constant_override("separation",7)
	box.add_child(top)
	top.add_child(Art.view(Art.logo(tag),Vector2(29,29)))
	var team_name: Label=_label(ui,top,display_name,15,INK,true)
	top.add_child(team_name)
	team_name.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	team_name.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	top.add_child(_label(ui,top,"TEAM A" if side==0 else "TEAM B",10,tint,true))
	var header_panel:=PanelContainer.new()
	header_panel.add_theme_stylebox_override("panel",_style(Color("#22313e"),tint,2))
	box.add_child(header_panel)
	var heading:=HBoxContainer.new()
	heading.add_theme_constant_override("separation",3)
	header_panel.add_child(heading)
	var player_heading:=_label(ui,heading,"ИГРОК",10,tint,true)
	heading.add_child(player_heading)
	player_heading.custom_minimum_size.x=150
	player_heading.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	for spec in [["OP.\nDUELS",70],["2+\nKILLS",58],["KAST",56],["1vsX",50],["K (HS)",68],["A (F)",60],["D",38],["ADR",58]]:
		_metric(ui,heading,str(spec[0]),int(spec[1]),tint,true)
	var board: Array=result.get("scoreboard",[])
	var rounds: Array=result.get("rounds",[])
	var rounds_played: int=rounds.size()
	for i in range(side*5,mini(side*5+5,board.size())):
		var p: Dictionary=board[i]
		var row_frame:=PanelContainer.new()
		row_frame.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		row_frame.add_theme_stylebox_override("panel",_style(ROW_A if i%2==0 else ROW_B,EDGE,2))
		box.add_child(row_frame)
		var row:=HBoxContainer.new()
		row.add_theme_constant_override("separation",3)
		row_frame.add_child(row)
		var player_name: Label=_label(ui,row,str(p.get("name","UNKNOWN")),13,INK,true)
		row.add_child(player_name)
		player_name.custom_minimum_size.x=150
		player_name.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		player_name.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
		player_name.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
		player_name.tooltip_text=str(p.get("name","UNKNOWN"))+" · "+str(p.get("role",""))

		var duels: String="%d:%d" % [int(p.get("opening_win",0)),int(p.get("opening_loss",0))]
		var multi:=str(int(p.get("multi",0)))
		var kast_value:=100.0*float(p.get("kas",0))/maxf(1.0,float(rounds_played))
		var kast: String=("%.0f%%" % kast_value) if rounds_played>0 else "—"
		var clutch:=str(int(totals["clutches"][i]))
		var kills_hs: String="%d (%d)" % [int(p.get("kills",0)),int(p.get("headshots",0))]
		var assists_flash: String="%d (%d)" % [int(p.get("assists",0)),int(totals["flashes"][i])]
		var deaths:=str(int(p.get("deaths",0)))
		var adr: String=("%.1f" % (float(p.get("damage",0))/maxf(1.0,float(rounds_played)))) if rounds_played>0 else "—"
		_metric(ui,row,duels,70)
		_metric(ui,row,multi,58)
		_metric(ui,row,kast,56,GREEN if rounds_played>0 and kast_value>=75.0 else INK)
		_metric(ui,row,clutch,50)
		_metric(ui,row,kills_hs,68)
		_metric(ui,row,assists_flash,60)
		_metric(ui,row,deaths,38)
		_metric(ui,row,adr,58)

static func _killfeed(ui,parent: Control,result: Dictionary) -> void:
	var rounds: Array=result.get("rounds",[])
	var card:=_panel(ui,parent,BG,EDGE)
	card.name="ProLiveKillfeed"
	var heading:=HBoxContainer.new()
	card.add_child(heading)
	var round_no:=rounds.size()
	var caption: Label=_label(ui,heading,"KILLFEED  ·  R%d" % round_no,11,MUTED,true)
	heading.add_child(caption)
	caption.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	var events: Array=[]
	if round_no>0 and rounds.back() is Dictionary:
		events=rounds.back().get("events",[])
	heading.add_child(_label(ui,heading,"%d СОБЫТИЙ" % events.size(),10,MUTED,false))
	var flow:=HFlowContainer.new()
	flow.add_theme_constant_override("h_separation",5)
	flow.add_theme_constant_override("v_separation",4)
	card.add_child(flow)
	var board: Array=result.get("scoreboard",[])
	for raw in events:
		if not raw is Dictionary: continue
		var kind:=str(raw.get("type",""))
		if kind not in ["kill","flash","grenade","assist","clutch"]: continue
		var actor:=int(raw.get("actor",-1))
		var target:=int(raw.get("target",-1))
		if actor<0 or actor>=board.size(): continue
		var actor_name:=str(board[actor].get("name","UNKNOWN"))
		var target_name:=str(board[target].get("name","—")) if target>=0 and target<board.size() else "—"
		var side:=int(board[actor].get("team",0))
		var tint:=HOME if side==0 else AWAY
		var glyph: String="☠" if kind=="kill" else ("✹" if kind=="flash" else ("✦" if kind=="grenade" else ("★" if kind=="clutch" else "+")))
		var chip:=PanelContainer.new()
		chip.custom_minimum_size=Vector2(34,30)
		chip.add_theme_stylebox_override("panel",_style(Color("#202c37"),tint,3))
		flow.add_child(chip)
		var glyph_label:=_label(ui,chip,glyph,16,tint,true)
		chip.add_child(glyph_label)
		glyph_label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
		glyph_label.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
		var description:=actor_name+" → "+target_name
		if bool(raw.get("headshot",false)): description+=" · HS"
		if bool(raw.get("trade",false)): description+=" · TRADE"
		if not str(raw.get("weapon","")).is_empty(): description+=" · "+str(raw["weapon"])
		chip.tooltip_text=description
	if flow.get_child_count()==0:
		card.add_child(_label(ui,card,"Ожидание первого раунда…" if round_no==0 else "В этом раунде не было событий убийств.",11,MUTED,false))

static func _timeline(ui,parent: Control,result: Dictionary) -> void:
	var rounds: Array=result.get("rounds",[])
	var card:=_panel(ui,parent,Color("#111b25"),EDGE)
	var title:=HBoxContainer.new()
	card.add_child(title)
	var title_label: Label=_label(ui,title,"ХОД МАТЧА",11,MUTED,true)
	title.add_child(title_label)
	title_label.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	title.add_child(_label(ui,title,"%d РАУНДОВ" % rounds.size(),10,MUTED,false))
	var flow:=HFlowContainer.new()
	flow.add_theme_constant_override("h_separation",4)
	flow.add_theme_constant_override("v_separation",4)
	card.add_child(flow)
	for i in range(rounds.size()):
		var entry: Dictionary=rounds[i]
		var won:=str(entry.get("winner",""))=="YOU"
		var tint:=HOME if won else AWAY
		var tile:=PanelContainer.new()
		tile.custom_minimum_size=Vector2(31,24)
		tile.add_theme_stylebox_override("panel",_style(Color("#202833").lerp(tint,0.17),tint,3))
		tile.tooltip_text="R%d · %d:%d · %s" % [i+1,int(entry.get("our_score",0)),int(entry.get("enemy_score",0)),str(entry.get("note",""))]
		flow.add_child(tile)
		var n:=_label(ui,tile,str(i+1),10,tint,true)
		tile.add_child(n)
		n.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
		n.vertical_alignment=VERTICAL_ALIGNMENT_CENTER

static func _render(ui,parent: Control,session: Dictionary,stage: String) -> void:
	var simulator: Variant=session.get("simulator",null)
	if simulator==null:
		parent.add_child(ui._label("Профессиональный матч недоступен.",15,INK,true))
		return
	var result: Dictionary=simulator.result
	var board: Array=result.get("scoreboard",[])
	var rounds: Array=result.get("rounds",[])
	var totals:=_event_totals(result)
	var top:=_panel(ui,parent,BG,EDGE)
	top.name="ProLiveScoreboardHeader"
	var brand:=HBoxContainer.new()
	brand.add_theme_constant_override("separation",7)
	top.add_child(brand)
	var event_name: String="HLTV  ·  "+str(session.get("tier","PRO"))+"  ·  "+("TRIAL" if bool(session.get("trial_match",false)) else "OFFICIAL")
	var map_label: Label=_label(ui,brand,"R: %d - %s" % [rounds.size(),str(result.get("map","")).to_lower()],13,MUTED,true)
	brand.add_child(map_label)
	map_label.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	brand.add_child(_label(ui,brand,event_name,10,HOME,true))
	var score:=HBoxContainer.new()
	score.alignment=BoxContainer.ALIGNMENT_CENTER
	score.add_theme_constant_override("separation",10)
	top.add_child(score)
	score.add_child(_label(ui,score,str(result.get("our_score",0)),38,HOME,true))
	score.add_child(_label(ui,score,":",32,MUTED,true))
	score.add_child(_label(ui,score,str(result.get("enemy_score",0)),38,AWAY,true))
	var phase:=HBoxContainer.new()
	phase.alignment=BoxContainer.ALIGNMENT_CENTER
	top.add_child(phase)
	var phase_tint:=GREEN if stage=="FINAL" else (AWAY if stage.begins_with("HALFTIME") or stage.begins_with("OVERTIME") else HOME)
	phase.add_child(_label(ui,phase,stage,12,phase_tint,true))
	if stage!="FINAL":
		var skip:=ui._button("ПРОПУСТИТЬ ЭФИР  →",Callable(ui,"_skip_pro_live"),false)
		skip.name="ProLiveSkip"
		phase.add_child(skip)
	var meta:=HBoxContainer.new()
	meta.add_theme_constant_override("separation",10)
	top.add_child(meta)
	meta.add_child(_label(ui,meta,str(session.get("opponent","OPPONENT"))+"  ·  "+str(session.get("map","")),10,MUTED,false))
	meta.add_child(_label(ui,meta,"BO1  ·  5v5  ·  "+str(rounds.size())+" / "+str(Format.regulation(Format.version_of(result)))+"+",10,MUTED,false))
	_team(ui,parent,result,0,totals)
	_killfeed(ui,parent,result)
	_team(ui,parent,result,1,totals)
	_timeline(ui,parent,result)
	if stage=="FINAL" and not board.is_empty():
		var mvp_index:=int(result.get("mvp_index",0))
		var mvp: Dictionary=board[clampi(mvp_index,0,board.size()-1)]
		var footer:=_panel(ui,parent,Color("#14231e"),GREEN)
		var outcome: String="ПОБЕДА" if bool(result.get("won",false)) else "ПОРАЖЕНИЕ"
		footer.add_child(_label(ui,footer,"%s  ·  MVP %s  ·  %.2f RATING" % [outcome,str(mvp.get("name","—")),float(mvp.get("rating",0.0))],13,GREEN,true))
