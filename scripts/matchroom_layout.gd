extends RefCounted
const RoleDisplay = preload("res://scripts/role_choice.gd")
const RankedGrief=preload("res://scripts/ranked_grief.gd")
const Art = preload("res://scripts/visual_assets.gd")
const Badge = preload("res://scripts/faceit_level_badge.gd")
const UI = preload("res://scripts/interface_ui.gd")
const SurfacePolish = preload("res://scripts/ui_surface_polish.gd")
const Broadcast = preload("res://scripts/matchroom_broadcast.gd")
const ResultBadge = preload("res://scripts/match_result_badge.gd")
const Odds = preload("res://scripts/ui_match_odds.gd")
const BG := Color("#0e1929")
const EDGE := Color("#304b68")
const ORANGE := Color("#ff5500")
const WHITE := Color("#edf3fa")
const MUTED := Color("#9cb1c8")
const GREEN := Color("#2bd451")
static var _avatar_material: ShaderMaterial
static var _bold_font: SystemFont

static func avatar(ui,p: Dictionary,dimensions: Vector2) -> TextureRect:
	if _avatar_material==null:
		var shader := Shader.new()
		shader.code="shader_type canvas_item; void fragment(){ COLOR.a *= 1.0-smoothstep(0.47,0.5,length(UV-vec2(0.5))); }"
		_avatar_material=ShaderMaterial.new()
		_avatar_material.shader=shader
	var image := Art.view(Art.account_avatar(ui.career,str(p.get("id","")),str(p.get("account_id",""))),dimensions)
	image.material=_avatar_material
	return image

static func bold() -> SystemFont:
	if _bold_font==null:
		_bold_font=SystemFont.new()
		_bold_font.font_names=PackedStringArray(["Segoe UI","Noto Sans","DejaVu Sans"])
		_bold_font.font_weight=700
	return _bold_font

static func loc(ui,ru: String,en: String) -> String:
	return ru if ui.ui_language=="ru" else en

static func label(parent: Control,caption: String,px: int=13,ink: Color=WHITE) -> Label:
	var l := Label.new()
	l.text=caption
	l.add_theme_font_size_override("font_size",px)
	if px>=14: l.add_theme_font_override("font",bold())
	l.add_theme_color_override("font_color",ink)
	l.mouse_filter=Control.MOUSE_FILTER_IGNORE
	parent.add_child(l)
	return l

static func column(parent: Control,stretch: bool=true) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation",7)
	if stretch: v.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	parent.add_child(v)
	return v

static func horizontal(parent: Control,gap: int=7) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation",gap)
	parent.add_child(row)
	return row

static func panel(parent: Control,fill: Color=BG) -> VBoxContainer:
	var p := PanelContainer.new()
	p.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	p.add_theme_stylebox_override("panel",SurfacePolish.card(UI.surface(fill,EDGE,3),ORANGE))
	parent.add_child(p)
	var v := column(p)
	v.add_theme_constant_override("separation",4)
	return v

static func action(parent: Control,caption: String,callback: Callable,primary: bool=false) -> Button:
	var b := Button.new()
	b.text=caption
	b.clip_text=true
	b.add_theme_font_override("font",bold())
	b.custom_minimum_size.y=34
	b.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
	b.add_theme_stylebox_override("normal",UI.surface(ORANGE if primary else BG,ORANGE if primary else EDGE,5))
	b.add_theme_stylebox_override("hover",UI.surface(Color("#e84e00") if primary else Color("#23374f"),ORANGE,3))
	b.add_theme_stylebox_override("pressed",UI.surface(Color("#c84000") if primary else Color("#293e58"),ORANGE,3))
	b.add_theme_color_override("font_color",WHITE if primary else ORANGE)
	b.add_theme_color_override("font_hover_color",WHITE)
	b.add_theme_stylebox_override("disabled",UI.surface(Color("#101e30"),Color("#29425a"),5))
	b.add_theme_color_override("font_disabled_color",Color("#8da3bc"))
	UI.SurfaceDetails.action(b,ORANGE)
	b.pressed.connect(callback)
	parent.add_child(b)
	return b

static func header(ui,parent: Control,teams: Array,a: int,b: int,status: String) -> Dictionary:
	var box := panel(parent)
	box.name="MatchroomHeader"
	var frame := box.get_parent() as PanelContainer
	frame.add_theme_stylebox_override("panel",Broadcast.skin(Color("#18212d"),Broadcast.HOME,6,true))
	var row := horizontal(box,10)
	var first: Dictionary=teams[0][0] if not teams[0].is_empty() else {}
	var second: Dictionary=teams[1][0] if not teams[1].is_empty() else {}
	var left_stack:=column(row)
	left_stack.add_theme_constant_override("separation",3)
	var left := label(left_stack,"team_"+str(first.get("name","A")),16)
	left.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	var left_outcome:=ResultBadge.make(left_stack,-1,-1,ui.ui_language=="ru")
	left_outcome.name="MatchOutcomeHome"
	left_outcome.size_flags_horizontal=Control.SIZE_SHRINK_END
	left.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
	left.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
	left.add_theme_color_override("font_color",Broadcast.HOME)
	row.add_child(avatar(ui,first,Vector2(42,42)))
	var sa := label(row,str(a),38)
	sa.custom_minimum_size.x=54
	sa.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	sa.add_theme_stylebox_override("normal",Broadcast.skin(Color("#25334a"),Broadcast.HOME,1,true))
	var mid := column(row,false)
	mid.custom_minimum_size.x=158
	for text in ["5v5 · EU",status,"Best of 1"]:
		var l := label(mid,text,13 if mid.get_child_count()==1 else 11,WHITE if mid.get_child_count()==1 else MUTED)
		l.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
		l.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
	var sb := label(row,str(b),38)
	sb.custom_minimum_size.x=54
	sb.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	sb.add_theme_stylebox_override("normal",Broadcast.skin(Color("#223147"),Broadcast.AWAY,1,true))
	row.add_child(avatar(ui,second,Vector2(42,42)))
	var right_stack:=column(row)
	right_stack.add_theme_constant_override("separation",3)
	var right := label(right_stack,"team_"+str(second.get("name","B")),16)
	right.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	var right_outcome:=ResultBadge.make(right_stack,-1,-1,ui.ui_language=="ru")
	right_outcome.name="MatchOutcomeAway"
	right_outcome.size_flags_horizontal=Control.SIZE_SHRINK_BEGIN
	right.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
	right.add_theme_color_override("font_color",Broadcast.AWAY)
	var phase := mid.get_child(1) as Label
	var total_a := 0.0
	var total_b := 0.0
	var valid: bool = teams[0].size()==5 and teams[1].size()==5
	for p in teams[0]+teams[1]:
		if int(p.get("elo",p.get("elo_before",0)))<100: valid=false
	for p in teams[0]: total_a+=float(p.get("elo",p.get("elo_before",0)))
	for p in teams[1]: total_b+=float(p.get("elo",p.get("elo_before",0)))
	if valid:
		Odds.add(box,total_a,total_b,ui.ui_language=="ru")
	var combined := label(box,"%d : %d"%[a,b])
	combined.hide()
	combined.set_meta("left",sa)
	combined.set_meta("right",sb)
	combined.set_meta("outcome_left",left_outcome)
	combined.set_meta("outcome_right",right_outcome)
	set_score(combined,a,b,false)
	return {"score":combined,"phase":phase}

static func set_score(combined: Label,a: int,b: int,finished: bool) -> void:
	combined.text="%d : %d"%[a,b]
	var sa := combined.get_meta("left") as Label
	var sb := combined.get_meta("right") as Label
	sa.text=str(a)
	sb.text=str(b)
	sa.add_theme_color_override("font_color",ResultBadge.tint(ResultBadge.outcome(a,b)) if finished else Broadcast.HOME)
	sb.add_theme_color_override("font_color",ResultBadge.tint(ResultBadge.outcome(b,a)) if finished else Broadcast.AWAY)
	if combined.has_meta("outcome_left"):
		ResultBadge.update(combined.get_meta("outcome_left") as PanelContainer,a,b,finished)
		ResultBadge.update(combined.get_meta("outcome_right") as PanelContainer,b,a,finished)

static func stat(parent: Control,value: String,caption: String) -> void:
	if parent.get_child_count()>0:
		var divider := VSeparator.new()
		var rule := StyleBoxLine.new()
		rule.color=EDGE
		rule.vertical=true
		rule.thickness=1
		divider.add_theme_constant_override("separation",1)
		divider.add_theme_stylebox_override("separator",rule)
		parent.add_child(divider)
	var cell := column(parent)
	cell.add_theme_constant_override("separation",1)
	var amount := label(cell,value,14,WHITE if value!="—" else MUTED)
	amount.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
	var heading := label(cell,caption,10,MUTED)
	heading.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
	heading.tooltip_text=caption
	amount.tooltip_text=value

static func player(ui,parent: Control,p: Dictionary,stats: Dictionary,current: bool,open: Callable,extra: Callable=Callable(),side: int=0,compact_archive: bool=false) -> void:
	var box := panel(parent,Color("#142337"))
	var frame := box.get_parent() as PanelContainer
	var is_self: bool=str(p.get("id",""))=="you"
	frame.add_theme_stylebox_override("panel",Broadcast.skin(Color("#23344a") if is_self else Color("#1d2732"),Broadcast.team_tint(side),4,is_self))
	var row := horizontal(box,6)
	var id := str(p.get("id",""))
	row.add_child(avatar(ui,p,Vector2(40,40)))
	var names := column(row)
	names.add_theme_constant_override("separation",0)
	var nick := action(names,str(p.get("name",id))+(" ♛" if bool(p.get("captain",false)) else ""),open)
	nick.name="MatchroomProfile"
	nick.set_meta("profile_id",id)
	nick.custom_minimum_size.y=22
	nick.add_theme_stylebox_override("normal",StyleBoxEmpty.new())
	nick.alignment=HORIZONTAL_ALIGNMENT_LEFT
	nick.add_theme_color_override("font_color",p.get("name_tint",WHITE))
	nick.tooltip_text=str(p.get("name",id))
	var assigned := RoleDisplay.recorded(p)
	var displayed := assigned if assigned!="—" else RoleDisplay.preferred(p)
	var role := label(names,displayed,11,RoleDisplay.ink(displayed))
	role.tooltip_text=RoleDisplay.hint(displayed,ui.ui_language=="ru",assigned!="—")
	role.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
	var mark:=RankedGrief.label(p,ui.ui_language=="ru")
	if not mark.is_empty():
		var warning:=label(names,mark,10,Color("#ff6666"))
		warning.name="RoomConfirmedGrief"
		warning.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
		warning.tooltip_text=RankedGrief.tooltip(p,ui.ui_language=="ru")
		warning.mouse_filter=Control.MOUSE_FILTER_PASS
	var elo := int(p.get("elo",-1))
	label(row,(str(elo)+("*" if bool(p.get("elo_current",false)) else "")) if elo>=100 else "—",12,MUTED)
	if elo>=100: row.add_child(Badge.make(elo,ui.ui_language=="ru",Badge.MIN_DISPLAY_SIZE,int(p.get("rank",0))))
	# Archived rooms can collapse present-day form without removing it.
	var form_parent: Control=box
	if compact_archive:
		form_parent=column(box)
		form_parent.name="MatchroomCurrentForm"
		form_parent.hide()
		form_parent.add_theme_constant_override("separation",3)
	var divider := HSeparator.new()
	var rule := StyleBoxLine.new()
	rule.color=EDGE
	rule.thickness=1
	divider.add_theme_constant_override("separation",1)
	divider.add_theme_stylebox_override("separator",rule)
	form_parent.add_child(divider)
	var headings := horizontal(form_parent,5)
	var overall := label(headings,loc(ui,"Всего","Overall"),11,MUTED)
	overall.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	var recent := label(headings,loc(ui,"Последние 20 (сейчас)" if current else "Последние 20", "Last 20 (current)" if current else "Last 20"),11,MUTED)
	recent.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	recent.size_flags_stretch_ratio=3.0
	recent.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
	var metrics := horizontal(form_parent,5)
	var known := int(stats.get("count",0))>0
	stat(metrics,str(p.get("matches","—")),loc(ui,"Матчи","Matches"))
	stat(metrics,"%.0f%%"%float(stats["winrate"]) if known and stats.has("winrate") else "—",loc(ui,"Победы","Win rate"))
	stat(metrics,"%.0f/%.0f%%"%[float(stats["avg_kills"]),float(stats["hs"])] if known and stats.has("avg_kills") and stats.has("hs") else "—","K / HS")
	var kd := "%.2f"%float(stats["kd"]) if known and bool(stats.get("kd_available",false)) else "—"
	var kr := "%.2f"%float(stats["kr"]) if known and bool(stats.get("kr_available",false)) else "—"
	stat(metrics,kd+"/"+kr,"K/D / K/R")
	if extra.is_valid(): extra.call(box,p)

# The active lobby has only five people per side. Keep the identity and
# the four real form metrics side by side, rather than five tall dashboards.
# Archive cards retain their detailed form layout.
static func compact_player(ui,parent: Control,p: Dictionary,stats: Dictionary,open: Callable,extra: Callable,side: int) -> void:
	var box:=panel(parent,Color("#142337"))
	var frame:=box.get_parent() as PanelContainer
	frame.name="MatchroomCompactPlayer"
	var self_player:=str(p.get("id",""))=="you"
	frame.add_theme_stylebox_override("panel",Broadcast.skin(Color("#23344a") if self_player else Color("#1d2732"),Broadcast.team_tint(side),3,self_player))
	box.add_theme_constant_override("separation",2)
	var row:=horizontal(box,5)
	var identity:=horizontal(row,5)
	identity.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	identity.size_flags_stretch_ratio=1.1
	var portrait:=avatar(ui,p,Vector2(32,32))
	portrait.size_flags_vertical=Control.SIZE_SHRINK_CENTER
	identity.add_child(portrait)
	var names:=column(identity)
	names.add_theme_constant_override("separation",0)
	var id:=str(p.get("id",""))
	var nick:=action(names,str(p.get("name",id))+(" ♛" if bool(p.get("captain",false)) else ""),open)
	nick.name="MatchroomProfile"
	nick.set_meta("profile_id",id)
	nick.custom_minimum_size.y=19
	nick.add_theme_stylebox_override("normal",StyleBoxEmpty.new())
	nick.alignment=HORIZONTAL_ALIGNMENT_LEFT
	nick.add_theme_color_override("font_color",p.get("name_tint",WHITE))
	nick.tooltip_text=str(p.get("name",id))
	nick.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
	var assigned:=RoleDisplay.recorded(p)
	var displayed:=assigned if assigned!="—" else RoleDisplay.preferred(p)
	var role:=label(names,displayed,13,RoleDisplay.ink(displayed))
	role.clip_text=true
	role.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
	role.tooltip_text=RoleDisplay.hint(displayed,ui.ui_language=="ru",assigned!="—")
	role.mouse_filter=Control.MOUSE_FILTER_PASS
	var elo:=int(p.get("elo",-1))
	var level:=column(row,false)
	level.add_theme_constant_override("separation",0)
	if elo>=100:
		var badge:=Badge.make(elo,ui.ui_language=="ru",Badge.MIN_DISPLAY_SIZE,int(p.get("rank",0)))
		badge.size_flags_horizontal=Control.SIZE_SHRINK_CENTER
		level.add_child(badge)
	var elo_label:=label(level,(str(elo)+("*" if bool(p.get("elo_current",false)) else "")) if elo>=100 else "—",13,MUTED)
	elo_label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	var metrics:=GridContainer.new()
	metrics.columns=2
	metrics.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	metrics.add_theme_constant_override("h_separation",5)
	metrics.add_theme_constant_override("v_separation",1)
	row.add_child(metrics)
	var known:=int(stats.get("count",0))>0
	var kd: String="%.2f"%float(stats["kd"]) if known and bool(stats.get("kd_available",false)) else "—"
	var kr: String="%.2f"%float(stats["kr"]) if known and bool(stats.get("kr_available",false)) else "—"
	var values: Array=[
		[loc(ui,"М","M"),str(p.get("matches","—")),loc(ui,"Всего матчей","Total matches")],
		["WR","%.0f%%"%float(stats["winrate"]) if known and stats.has("winrate") else "—",loc(ui,"Победы · последние 20","Win rate · last 20")],
		["K/HS","%.0f/%.0f%%"%[float(stats["avg_kills"]),float(stats["hs"])] if known and stats.has("avg_kills") and stats.has("hs") else "—",loc(ui,"Убийства / HS% · последние 20","Kills / HS% · last 20")],
		["KD/KR",kd+"/"+kr,loc(ui,"K/D и K/R · последние 20","K/D and K/R · last 20")]
	]
	for spec in values:
		var value:=label(metrics,"%s  %s"%[spec[0],spec[1]],13,WHITE)
		value.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		value.clip_text=true
		value.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
		value.tooltip_text=str(spec[2])+": "+str(spec[1])
		value.mouse_filter=Control.MOUSE_FILTER_PASS
	# Keep every warning and prospect marker; they share a compact status row.
	var markers:=HFlowContainer.new()
	markers.add_theme_constant_override("h_separation",5)
	markers.add_theme_constant_override("v_separation",0)
	box.add_child(markers)
	var mark:=RankedGrief.label(p,ui.ui_language=="ru")
	if not mark.is_empty():
		var warning:=label(markers,mark,13,Color("#ff6666"))
		warning.name="RoomConfirmedGrief"
		warning.tooltip_text=RankedGrief.tooltip(p,ui.ui_language=="ru")
		warning.mouse_filter=Control.MOUSE_FILTER_PASS
	if extra.is_valid(): extra.call(markers,p)
	markers.visible=markers.get_child_count()>0

static func layout(parent: Control,wide: bool) -> Array:
	var frame: BoxContainer=HBoxContainer.new() if wide else VBoxContainer.new()
	frame.name="MatchroomColumns"
	frame.add_theme_constant_override("separation",16)
	parent.add_child(frame)
	var a := column(frame)
	var middle := column(frame)
	var b := column(frame)
	if not wide: frame.move_child(middle,0)
	return [a,middle,b]

static func map_panel(ui,parent: Control,map_name: String,votes: Dictionary={}) -> void:
	var heading := horizontal(parent)
	var name := label(heading,loc(ui,"Карта","Map"),14)
	name.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	var veto_info := column(parent)
	veto_info.hide()
	var veto := action(heading,"ⓘ Veto",func(): veto_info.visible=not veto_info.visible)
	veto.custom_minimum_size.x=70
	veto.disabled=votes.is_empty()
	veto.tooltip_text=loc(ui,"Нет сохранённых голосов","No recorded votes") if votes.is_empty() else loc(ui,"Голоса за карту","Map votes")
	for key in votes: label(veto_info,"%s  ·  %s"%[key,votes[key]],12,MUTED)
	var map := panel(parent,Color("#17283d"))
	var row := horizontal(map)
	var picture:=Art.view(Art.map_art(map_name),Vector2(76,44))
	picture.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_COVERED
	row.add_child(picture)
	var info:=column(row)
	label(info,map_name.capitalize(),16,Broadcast.INK).text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
	label(info,"CS2 · 5v5",11,Broadcast.MUTED)
