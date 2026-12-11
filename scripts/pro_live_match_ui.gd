extends RefCounted

const Art = preload("res://scripts/visual_assets.gd")
const Format = preload("res://scripts/match_score_rules.gd")

const BG := Color("#090f18")
const SURFACE := Color("#111c29")
const SURFACE_ALT := Color("#172536")
const ROW_A := Color("#142231")
const ROW_B := Color("#192a3b")
const LINE := Color("#2a4054")
const INK := Color("#f1f5fb")
const MUTED := Color("#91a4b8")
const FAINT := Color("#6f8398")
const HOME := Color("#ff9a62")
const AWAY := Color("#83b7f2")
const LIVE_RED := Color("#f06464")
const GREEN := Color("#8bd6a7")

static var _bold_font: SystemFont

static func build(ui,parent: Control,session: Dictionary,stage: String="LIVE") -> void:
	_render(ui,parent,session,stage)

static func refresh(ui,parent: Control,session: Dictionary,stage: String="LIVE") -> void:
	for child in parent.get_children():
		parent.remove_child(child)
		child.queue_free()
	_render(ui,parent,session,stage)

static func _font_bold() -> SystemFont:
	if _bold_font==null:
		_bold_font=SystemFont.new()
		_bold_font.font_names=PackedStringArray(["Segoe UI","Noto Sans","DejaVu Sans"])
		_bold_font.font_weight=700
	return _bold_font

static func _label(ui,parent: Control,value: String,size: int,color: Color=INK,strong: bool=false) -> Label:
	var label:=Label.new()
	label.text=value
	label.add_theme_font_size_override("font_size",size)
	label.add_theme_color_override("font_color",color)
	if strong: label.add_theme_font_override("font",_font_bold())
	label.mouse_filter=Control.MOUSE_FILTER_IGNORE
	label.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	label.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
	return label

static func _skin(fill: Color,tint: Color=LINE,radius: int=8,accented: bool=false) -> StyleBoxFlat:
	var style:=StyleBoxFlat.new()
	style.bg_color=fill
	style.border_color=Color(tint.r,tint.g,tint.b,0.62 if accented else 0.34)
	style.set_border_width_all(1)
	style.set_corner_radius_all(radius)
	style.set_content_margin_all(0)
	if accented:
		style.border_width_left=3
		style.shadow_color=Color(tint.r,tint.g,tint.b,0.10)
		style.shadow_size=5
		style.shadow_offset=Vector2(0,2)
	return style

static func _card(parent: Control,fill: Color=SURFACE,tint: Color=LINE,accented: bool=false,padding: int=9) -> VBoxContainer:
	var frame:=PanelContainer.new()
	frame.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	frame.add_theme_stylebox_override("panel",_skin(fill,tint,9,accented))
	parent.add_child(frame)
	var margin:=MarginContainer.new()
	for edge in ["left","right","top","bottom"]:
		margin.add_theme_constant_override("margin_"+edge,padding)
	frame.add_child(margin)
	var body:=VBoxContainer.new()
	body.add_theme_constant_override("separation",6)
	margin.add_child(body)
	return body

static func _h(parent: Control,gap: int=6) -> HBoxContainer:
	var row:=HBoxContainer.new()
	row.add_theme_constant_override("separation",gap)
	parent.add_child(row)
	return row

static func _v(parent: Control,gap: int=3) -> VBoxContainer:
	var box:=VBoxContainer.new()
	box.add_theme_constant_override("separation",gap)
	parent.add_child(box)
	return box

static func _line(parent: Control,color: Color=LINE) -> void:
	var rule:=ColorRect.new()
	rule.color=color
	rule.custom_minimum_size=Vector2(0,1)
	rule.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	rule.mouse_filter=Control.MOUSE_FILTER_IGNORE
	parent.add_child(rule)

static func _pill(parent: Control,text: String,tint: Color,fill: Color=Color("#1c2a38"),size: int=10) -> PanelContainer:
	var panel:=PanelContainer.new()
	var pill_style:=_skin(fill,tint,5,false)
	pill_style.set_content_margin_all(4)
	panel.add_theme_stylebox_override("panel",pill_style)
	parent.add_child(panel)
	var label:=_label(null,panel,text,size,tint,true)
	label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	label.custom_minimum_size=Vector2(0,20)
	panel.add_child(label)
	return panel

static func _avatar(parent: Control,id: String,tint: Color,size: int=42) -> void:
	var frame:=PanelContainer.new()
	frame.custom_minimum_size=Vector2(size,size)
	frame.add_theme_stylebox_override("panel",_skin(Color("#0c1520"),tint,7,false))
	parent.add_child(frame)
	var image:=Art.view(Art.avatar(id),Vector2(size-4,size-4))
	image.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_COVERED
	frame.add_child(image)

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

static func _team_data(result: Dictionary,session: Dictionary,side: int) -> Dictionary:
	var key: String="0" if side==0 else "1"
	var meta: Dictionary=result.get("team_meta",{}).get(key,{})
	if meta.is_empty():
		var roster: Array=result.get("lobby",{}).get("ours" if side==0 else "theirs",[])
		var fallback: String=str(roster[0].get("team_tag",roster[0].get("club_tag","TEAM")) if not roster.is_empty() else ("TEAM A" if side==0 else "TEAM B"))
		return {"tag":fallback,"name":fallback}
	return meta

static func _score_value(parent: Control,value: String,tint: Color,size: int=48) -> void:
	var label:=_label(null,parent,value,size,tint,true)
	label.custom_minimum_size=Vector2(62,58)
	label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	parent.add_child(label)

static func _team_identity(parent: Control,team: Dictionary,side: int,large: bool=true,ru: bool=false) -> void:
	var tint: Color=HOME if side==0 else AWAY
	var row:=_h(parent,9)
	var logo_size:=58 if large else 40
	var logo:=Art.view(Art.logo(str(team.get("tag","TEAM"))),Vector2(logo_size,logo_size))
	var stack:=VBoxContainer.new()
	stack.add_theme_constant_override("separation",2)
	stack.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	var name:=_label(null,stack,str(team.get("name",team.get("tag","TEAM"))),18 if large else 15,INK,true)
	name.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	name.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
	var subtitle_text:="ДОМАШНЯЯ КОМАНДА" if side==0 else "ГОСТЕВАЯ КОМАНДА"
	if not ru: subtitle_text="HOME SIDE" if side==0 else "AWAY SIDE"
	var subtitle:=_label(null,stack,subtitle_text,9,tint,true)
	if side==0:
		row.add_child(logo)
		row.add_child(stack)
	else:
		name.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
		subtitle.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
		row.add_child(stack)
		row.add_child(logo)
	stack.add_child(name)
	stack.add_child(subtitle)

static func _map_tile(parent: Control,map_name: String,rounds_played: int,format_label: String,ru: bool=false) -> void:
	var frame:=PanelContainer.new()
	frame.custom_minimum_size=Vector2(174,108)
	frame.size_flags_horizontal=Control.SIZE_SHRINK_END
	frame.add_theme_stylebox_override("panel",_skin(Color("#0b121b"),LINE,8,false))
	frame.clip_contents=true
	parent.add_child(frame)
	var root:=Control.new()
	root.custom_minimum_size=Vector2(174,108)
	frame.add_child(root)
	var picture:=Art.view(Art.map_art(map_name),Vector2(174,108))
	picture.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	picture.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_COVERED
	root.add_child(picture)
	var shade:=ColorRect.new()
	shade.color=Color(0.025,0.055,0.085,0.70)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter=Control.MOUSE_FILTER_IGNORE
	root.add_child(shade)
	var margins:=MarginContainer.new()
	margins.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margins.add_theme_constant_override("margin_left",10)
	margins.add_theme_constant_override("margin_right",8)
	margins.add_theme_constant_override("margin_top",7)
	margins.add_theme_constant_override("margin_bottom",8)
	root.add_child(margins)
	var content:=VBoxContainer.new()
	content.alignment=BoxContainer.ALIGNMENT_END
	content.add_theme_constant_override("separation",2)
	margins.add_child(content)
	var caption:=_label(null,content,"КАРТА МАТЧА" if ru else "OFFICIAL MAP",9,Color("#dce8f4"),true)
	content.add_child(caption)
	var title:=_label(null,content,map_name,18,INK,true)
	content.add_child(title)
	var round_prefix:="РАУНД" if ru else "ROUND"
	var progress:=_label(null,content,"%s %02d  /  %s" % [round_prefix,rounds_played,format_label],9,Color("#c1d0df"),true)
	content.add_child(progress)

static func _hero(ui,parent: Control,session: Dictionary,result: Dictionary,stage: String) -> void:
	var frame:=_card(parent,Color("#0c1520"),Color("#3b5269"),true,11)
	frame.name="ProBroadcastHero"
	var masthead:=_h(frame,8)
	var brand:=_label(null,masthead,"HLTV",22,INK,true)
	masthead.add_child(brand)
	var slash:=_label(null,masthead,"/  PRO SERIES",10,MUTED,true)
	masthead.add_child(slash)
	var tier:=_label(null,masthead,str(session.get("tier","PRO"))+"  ·  "+("TRIAL" if bool(session.get("trial_match",false)) else "OFFICIAL"),10,Color("#c1d0df"),true)
	tier.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	masthead.add_child(tier)
	var live_now:=stage!="FINAL" and stage!="PRE-MATCH"
	var status_text:="● LIVE" if live_now else ("● UPCOMING" if stage=="PRE-MATCH" else "● FINAL")
	var status_tint: Color=LIVE_RED if live_now else (HOME if stage=="PRE-MATCH" else GREEN)
	_pill(masthead,status_text,status_tint,Color("#271a21") if live_now else Color("#20252a") if stage=="PRE-MATCH" else Color("#17271f"),10)
	_line(frame,Color("#2b4053"))
	var body:=_h(frame,12)
	body.alignment=BoxContainer.ALIGNMENT_CENTER
	var left:=_v(body,3)
	left.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	var home:=_team_data(result,session,0)
	_team_identity(left,home,0,true,ui.ui_language=="ru")
	var center:=_v(body,3)
	center.custom_minimum_size.x=205
	center.alignment=BoxContainer.ALIGNMENT_CENTER
	var score:=_h(center,3)
	score.alignment=BoxContainer.ALIGNMENT_CENTER
	_score_value(score,str(result.get("our_score",0)),HOME,48)
	var colon:=_label(null,score,":",32,MUTED,true)
	score.add_child(colon)
	_score_value(score,str(result.get("enemy_score",0)),AWAY,48)
	var map_name:=str(session.get("map",result.get("map","MIRAGE"))).to_upper()
	var rounds: Array=result.get("rounds",[])
	var round_text:=_label(null,center,"%s  ·  BEST OF 1" % map_name,10,Color("#c6d3e1"),true)
	round_text.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	center.add_child(round_text)
	var stage_text:=stage
	if ui.ui_language=="ru":
		if stage=="PRE-MATCH": stage_text="ПРЕДМАТЧЕВАЯ СТУДИЯ"
		elif stage=="FINAL": stage_text="МАТЧ ЗАВЕРШЁН"
		elif stage.begins_with("HALFTIME"): stage_text="СМЕНА СТОРОН"
		elif stage.begins_with("OVERTIME"): stage_text="ОВЕРТАЙМ · СМЕНА СТОРОН"
		elif stage.begins_with("LIVE"): stage_text=stage.replace("LIVE · ROUND ","МАТЧ ИДЁТ · РАУНД ")
	var phase:=_label(null,center,stage_text,10,GREEN if stage=="FINAL" else HOME,true)
	phase.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	center.add_child(phase)
	var right:=_v(body,3)
	right.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	_team_identity(right,_team_data(result,session,1),1,true,ui.ui_language=="ru")
	_map_tile(body,map_name,rounds.size(),Format.label(Format.version_of(result)),ui.ui_language=="ru")
	var meta:=_h(frame,8)
	var opponent:=_label(null,meta,str(session.get("opponent","OPPONENT")),10,MUTED,false)
	opponent.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	meta.add_child(opponent)
	var fmt:=Format.label(Format.version_of(result))
	meta.add_child(_label(null,meta,fmt+"  ·  5v5  ·  "+str(rounds.size())+" ROUNDS",9,FAINT,true))
	var progress:=ProgressBar.new()
	progress.custom_minimum_size=Vector2(0,4)
	progress.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	progress.show_percentage=false
	progress.max_value=float(maxi(Format.regulation(Format.version_of(result)),maxi(rounds.size(),1)))
	progress.value=float(rounds.size())
	var progress_background:=_skin(Color("#1a2938"),LINE,3,false)
	progress_background.set_content_margin_all(0)
	var progress_fill:=_skin(Color("#79b9ef"),Color("#79b9ef"),3,false)
	progress_fill.set_content_margin_all(0)
	progress.add_theme_stylebox_override("background",progress_background)
	progress.add_theme_stylebox_override("fill",progress_fill)
	frame.add_child(progress)

static func _stat_header(ui,parent: Control) -> void:
	var row:=_h(parent,2)
	var identity:=_label(null,row,"PLAYER",9,MUTED,true)
	identity.custom_minimum_size.x=176
	identity.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	row.add_child(identity)
	for spec in [["K/D/A",68],["RTG",46],["ADR",43],["KAST",44],["HS",39],["OP",34],["CL",30]]:
		var label:=_label(null,row,str(spec[0]),8,FAINT,true)
		label.custom_minimum_size.x=int(spec[1])
		label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
		row.add_child(label)

static func _value(parent: Control,value: String,width: int,color: Color=INK,strong: bool=false) -> void:
	var label:=_label(null,parent,value,11 if not strong else 12,color,strong)
	label.custom_minimum_size.x=width
	label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	parent.add_child(label)

static func _team_card(ui,parent: Control,result: Dictionary,session: Dictionary,side: int,totals: Dictionary) -> void:
	var tint: Color=HOME if side==0 else AWAY
	var team:=_team_data(result,session,side)
	var roster: Array=result.get("lobby",{}).get("ours" if side==0 else "theirs",[])
	var box:=_card(parent,Color("#101b28"),tint,true,8)
	box.name="ProLiveTeamHome" if side==0 else "ProLiveTeamAway"
	var top:=_h(box,8)
	top.add_child(Art.view(Art.logo(str(team.get("tag","TEAM"))),Vector2(38,38)))
	var title_stack:=_v(top,1)
	title_stack.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	var title:=_label(null,title_stack,str(team.get("name",team.get("tag","TEAM"))),16,INK,true)
	title_stack.add_child(title)
	title_stack.add_child(_label(null,title_stack,("СТАРТОВАЯ ПЯТЁРКА  ·  "+str(roster.size())+" ИГРОКОВ") if ui.ui_language=="ru" else ("STARTING FIVE  ·  "+str(roster.size())+" PLAYERS"),9,tint,true))
	_pill(top,"TEAM A" if side==0 else "TEAM B",tint,Color("#1b2937"),9)
	_line(box,Color(tint.r,tint.g,tint.b,0.35))
	var heading:=_h(box,2)
	var identity:=_label(null,heading,"ИГРОК" if ui.ui_language=="ru" else "PLAYER",9,MUTED,true)
	identity.custom_minimum_size.x=176
	identity.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	heading.add_child(identity)
	for spec in [["K/D/A",68],["RTG",46],["ADR",43],["KAST",44],["HS",39],["OP",34],["CL",30]]:
		var label:=_label(null,heading,str(spec[0]),8,FAINT,true)
		label.custom_minimum_size.x=int(spec[1])
		label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
		heading.add_child(label)
	var board: Array=result.get("scoreboard",[])
	var rounds: Array=result.get("rounds",[])
	var count:=rounds.size()
	for i in range(side*5,mini(side*5+5,board.size())):
		var player: Dictionary=board[i]
		var row_frame:=PanelContainer.new()
		row_frame.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		row_frame.add_theme_stylebox_override("panel",_skin(ROW_A if i%2==0 else ROW_B,Color(tint.r,tint.g,tint.b,0.18),6,false))
		box.add_child(row_frame)
		var row:=_h(row_frame,3)
		row.custom_minimum_size.y=50
		_avatar(row,str(player.get("id","unknown")),tint,38)
		var identity_stack:=_v(row,1)
		identity_stack.custom_minimum_size.x=132
		identity_stack.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		var name:=_label(null,identity_stack,str(player.get("name","UNKNOWN")),12,INK,true)
		identity_stack.add_child(name)
		var role:=str(player.get("role","PLAYER")).replace("_"," ").to_upper()
		identity_stack.add_child(_label(null,identity_stack,role+"  ·  OVR "+str(int(player.get("ovr",0))),8,MUTED,false))
		var kills:=int(player.get("kills",0))
		var deaths:=int(player.get("deaths",0))
		var assists:=int(player.get("assists",0))
		var rating:=float(player.get("rating",0.0))
		var adr: String=("%.0f" % (float(player.get("damage",0))/float(count))) if count>0 else "—"
		var kast_value:=100.0*float(player.get("kas",0))/maxf(1.0,float(count))
		var kast: String=("%.0f%%" % kast_value) if count>0 else "—"
		var hs_value:=100.0*float(player.get("headshots",0))/maxf(1.0,float(kills))
		var hs: String=("%.0f%%" % hs_value) if kills>0 else "—"
		var op: String="%d:%d" % [int(player.get("opening_win",0)),int(player.get("opening_loss",0))] if count>0 else "—"
		var clutch:=str(int(totals["clutches"][i])) if count>0 else "—"
		_value(row,"%d/%d/%d" % [kills,deaths,assists] if count>0 else "—",68,INK,true)
		_value(row,("%.2f" % rating) if count>0 else "—",46,GREEN if count>0 and rating>=1.15 else INK,true)
		_value(row,adr,43,INK)
		_value(row,kast,44,GREEN if count>0 and kast_value>=75.0 else INK)
		_value(row,hs,39,INK)
		_value(row,op,34,INK)
		_value(row,clutch,30,INK)

static func _event_label(kind: String,ru: bool) -> String:
	match kind:
		"kill": return "УБИЙСТВО" if ru else "KILL"
		"flash": return "ФЛЕШ" if ru else "FLASH"
		"grenade": return "ГРАНАТА" if ru else "UTILITY"
		"assist": return "АССИСТ" if ru else "ASSIST"
		"clutch": return "КЛАТЧ" if ru else "CLUTCH"
	return kind.to_upper()

static func _killfeed(ui,parent: Control,result: Dictionary) -> void:
	var rounds: Array=result.get("rounds",[])
	var ru: bool=ui.ui_language=="ru"
	var box:=_card(parent,Color("#0e1925"),LINE,false,9)
	box.name="ProLiveKillfeed"
	var heading:=_h(box,6)
	var title:=_label(null,heading,"ПОСЛЕДНИЙ РАУНД · ЛЕНТА СОБЫТИЙ" if ru else "LATEST ROUND · KILLFEED",11,INK,true)
	title.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	heading.add_child(title)
	var events: Array=[]
	if not rounds.is_empty() and rounds.back() is Dictionary:
		events=rounds.back().get("events",[])
	var count:=0
	for raw in events:
		if not raw is Dictionary: continue
		if str(raw.get("type","")) in ["kill","flash","grenade","assist","clutch"]: count+=1
	_pill(heading,str(count)+(" СОБЫТИЙ" if ru else " EVENTS"),MUTED,Color("#192838"),8)
	var flow:=HFlowContainer.new()
	flow.add_theme_constant_override("h_separation",5)
	flow.add_theme_constant_override("v_separation",5)
	box.add_child(flow)
	var board: Array=result.get("scoreboard",[])
	for raw in events:
		if not raw is Dictionary: continue
		var kind:=str(raw.get("type",""))
		if kind not in ["kill","flash","grenade","assist","clutch"]: continue
		var actor:=int(raw.get("actor",-1))
		var target:=int(raw.get("target",-1))
		if actor<0 or actor>=board.size(): continue
		var side:=int(board[actor].get("team",0))
		var tint: Color=HOME if side==0 else AWAY
		var actor_name:=str(board[actor].get("name","UNKNOWN"))
		var target_name:=str(board[target].get("name","—")) if target>=0 and target<board.size() else "—"
		var tile:=PanelContainer.new()
		tile.custom_minimum_size=Vector2(172,42)
		tile.add_theme_stylebox_override("panel",_skin(Color("#172434"),tint,6,true))
		flow.add_child(tile)
		var body:=_v(tile,1)
		var top:=_h(body,4)
		var badge:=_label(null,top,_event_label(kind,ru),8,tint,true)
		top.add_child(badge)
		if bool(raw.get("headshot",false)):
			top.add_child(_label(null,top,"HS",8,Color("#f4c96b"),true))
		if bool(raw.get("trade",false)):
			top.add_child(_label(null,top,"TRADE",8,GREEN,true))
		var names:=_label(null,body,actor_name+"  →  "+target_name,10,INK,true)
		body.add_child(names)
		var weapon:=str(raw.get("weapon",""))
		if not weapon.is_empty():
			body.add_child(_label(null,body,weapon,8,FAINT,false))
			tile.tooltip_text=weapon+" · "+actor_name+" → "+target_name
	if count==0:
		var empty:=_label(null,box,"Первые события появятся после завершения раунда." if ru else "Round events will appear here after the first round.",10,MUTED,false)
		box.add_child(empty)

static func _timeline(ui,parent: Control,result: Dictionary) -> void:
	var rounds: Array=result.get("rounds",[])
	var ru: bool=ui.ui_language=="ru"
	var box:=_card(parent,Color("#0e1925"),LINE,false,9)
	box.name="ProLiveRoundTimeline"
	var heading:=_h(box,6)
	var title:=_label(null,heading,"ХОД МАТЧА" if ru else "MAP TIMELINE",11,INK,true)
	title.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	heading.add_child(title)
	heading.add_child(_label(null,heading,str(rounds.size())+(" РАУНДОВ" if ru else " ROUNDS"),9,MUTED,true))
	var flow:=HFlowContainer.new()
	flow.add_theme_constant_override("h_separation",4)
	flow.add_theme_constant_override("v_separation",4)
	box.add_child(flow)
	for i in range(rounds.size()):
		var entry: Dictionary=rounds[i]
		var won:=str(entry.get("winner",""))=="YOU"
		var tint: Color=HOME if won else AWAY
		var tile:=PanelContainer.new()
		tile.custom_minimum_size=Vector2(43,34)
		tile.add_theme_stylebox_override("panel",_skin(Color(tint.r,tint.g,tint.b,0.13),tint,5,false))
		tile.tooltip_text="R%d · %d:%d · %s" % [i+1,int(entry.get("our_score",0)),int(entry.get("enemy_score",0)),str(entry.get("note",""))]
		flow.add_child(tile)
		var content:=_v(tile,0)
		content.alignment=BoxContainer.ALIGNMENT_CENTER
		var number:=_label(null,content,"%02d" % (i+1),8,MUTED,true)
		number.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
		content.add_child(number)
		var score:=_label(null,content,"%d:%d" % [int(entry.get("our_score",0)),int(entry.get("enemy_score",0))],10,tint,true)
		score.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
		content.add_child(score)

static func _mvp(ui,parent: Control,result: Dictionary) -> void:
	var board: Array=result.get("scoreboard",[])
	if board.is_empty(): return
	var index:=clampi(int(result.get("mvp_index",0)),0,board.size()-1)
	var player: Dictionary=board[index]
	var won:=bool(result.get("won",false))
	var tint: Color=GREEN if won else Color("#e5a0a0")
	var box:=_card(parent,Color("#14231f") if won else Color("#24191e"),tint,true,10)
	box.name="ProLiveMVP"
	var row:=_h(box,10)
	_avatar(row,str(player.get("id","unknown")),tint,52)
	var stack:=_v(row,2)
	stack.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	stack.add_child(_label(null,stack,"ИГРОК МАТЧА" if ui.ui_language=="ru" else "PLAYER OF THE MATCH",9,tint,true))
	stack.add_child(_label(null,stack,str(player.get("name","—")),17,INK,true))
	stack.add_child(_label(null,stack,"%d K  ·  %d D  ·  %d A" % [int(player.get("kills",0)),int(player.get("deaths",0)),int(player.get("assists",0))],10,MUTED,false))
	var rating:=_label(null,row,"%.2f" % float(player.get("rating",0.0)),26,tint,true)
	row.add_child(rating)
	var outcome:=("ПОБЕДА" if won else "ПОРАЖЕНИЕ") if ui.ui_language=="ru" else ("VICTORY" if won else "DEFEAT")
	_pill(box,outcome,tint,Color("#1c2b27") if won else Color("#2d2025"),9)

static func _render(ui,parent: Control,session: Dictionary,stage: String) -> void:
	var simulator: Variant=session.get("simulator",null)
	if simulator==null:
		var error:=_label(null,parent,"Профессиональный матч недоступен.",15,INK,true)
		parent.add_child(error)
		return
	var result: Dictionary=simulator.result
	var board: Array=result.get("scoreboard",[])
	var rounds: Array=result.get("rounds",[])
	var totals:=_event_totals(result)
	var root:=VBoxContainer.new()
	root.add_theme_constant_override("separation",8)
	root.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	parent.add_child(root)
	_hero(ui,root,session,result,stage)
	var teams:=HBoxContainer.new()
	teams.add_theme_constant_override("separation",8)
	teams.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	root.add_child(teams)
	_team_card(ui,teams,result,session,0,totals)
	_team_card(ui,teams,result,session,1,totals)
	var lower:=HBoxContainer.new()
	lower.add_theme_constant_override("separation",8)
	root.add_child(lower)
	var feed_column:=VBoxContainer.new()
	feed_column.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	feed_column.size_flags_stretch_ratio=1.35
	lower.add_child(feed_column)
	_killfeed(ui,feed_column,result)
	var timeline_column:=VBoxContainer.new()
	timeline_column.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	timeline_column.size_flags_stretch_ratio=1.0
	lower.add_child(timeline_column)
	_timeline(ui,timeline_column,result)
	if stage=="FINAL" and not board.is_empty():
		_mvp(ui,root,result)
