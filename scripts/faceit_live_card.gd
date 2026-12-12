extends RefCounted

const ORANGE := Color("#ff8b45")
const BLUE := Color("#69c8e8")
const WHITE := Color("#eef1f5")
const MUTED := Color("#a3abb6")
const MatchDate = preload("res://scripts/match_datetime.gd")
const TeamName = preload("res://scripts/faceit_team_name.gd")

static func revision(game: Dictionary) -> Array:
	return [str(game.get("id","")),int(game.get("rounds",0)),bool(game.get("finished",false))]

# Only the selected match and the visible cards need to invalidate the UI.
# Off-page rounds cannot change the contents of the current view.
static func visible_revision(games: Array, page: int, selected: Dictionary, context: Array) -> int:
	var visible: Array = []
	var safe_page := clampi(page,0,maxi(0,ceili(float(games.size())/4.0)-1))
	for g in games.slice(safe_page*4, safe_page*4+4):
		visible.append(revision(g))
	return hash([context,games.size(),safe_page,visible,revision(selected)])

static func surface(fill: Color, outline: Color, radius: int=5) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color=fill
	s.border_color=outline
	s.set_border_width_all(1)
	s.set_corner_radius_all(radius)
	return s

static func label(parent: Control, value: String, px: int, tint: Color, expand: bool=false) -> Label:
	var l := Label.new()
	l.text=value
	l.add_theme_font_size_override("font_size",px)
	l.add_theme_color_override("font_color",tint)
	l.mouse_filter=Control.MOUSE_FILTER_IGNORE
	if expand:
		l.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
		l.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	parent.add_child(l)
	return l

# Team colours follow the current CT/T assignment, not a permanent team slot.
static func side_tint(our_ct: bool, side: int) -> Color:
	var team_is_ct := our_ct if side==0 else not our_ct
	return BLUE if team_is_ct else ORANGE

static func style(button: Button, game: Dictionary, result: Dictionary, map_texture: Texture2D, selected: bool, ru: bool, our_ct: bool = false) -> void:
	var lobby: Dictionary=game["lobby"]
	var a := TeamName.nickname(lobby.get("ours",[]))
	var b := TeamName.nickname(lobby.get("theirs",[]))
	var final := bool(game.get("finished",false))
	var score := "%d : %d"%[int(result["our_score"]),int(result["enemy_score"])]
	var map_name := str(lobby["map"])
	var avg := roundi((float(lobby["our_avg"])+float(lobby["enemy_avg"]))*0.5)
	button.text=""
	button.custom_minimum_size=Vector2(254,98)
	button.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	button.tooltip_text="%s · %s\n%s %s %s\n%d ELO"%[("ЗАВЕРШЁН" if ru else "FINAL") if final else "LIVE",map_name,a,score,b,avg]
	var normal := surface(Color("#30251e") if selected else Color("#1c1f25"),ORANGE if selected else Color("#383c45"),9)
	if selected: normal.border_width_bottom=3
	button.add_theme_stylebox_override("normal",normal)
	button.add_theme_stylebox_override("hover",surface(Color("#3a2b21") if selected else Color("#282d35"),ORANGE,9))
	button.add_theme_stylebox_override("pressed",surface(Color("#3a2b21"),ORANGE,9))
	var margin := MarginContainer.new()
	margin.mouse_filter=Control.MOUSE_FILTER_IGNORE
	button.add_child(margin)
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for edge in ["left","right","top","bottom"]: margin.add_theme_constant_override("margin_"+edge,9)
	var content := HBoxContainer.new()
	content.mouse_filter=Control.MOUSE_FILTER_IGNORE
	content.add_theme_constant_override("separation",9)
	margin.add_child(content)
	var art := TextureRect.new()
	art.texture=map_texture
	art.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_COVERED
	art.custom_minimum_size=Vector2(58,0)
	art.mouse_filter=Control.MOUSE_FILTER_IGNORE
	content.add_child(art)
	var body := VBoxContainer.new()
	body.mouse_filter=Control.MOUSE_FILTER_IGNORE
	body.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation",3)
	content.add_child(body)
	var top := HBoxContainer.new()
	top.mouse_filter=Control.MOUSE_FILTER_IGNORE
	body.add_child(top)
	var status_frame := PanelContainer.new()
	status_frame.mouse_filter=Control.MOUSE_FILTER_IGNORE
	var live_skin := surface(Color("#30241d") if not final else Color("#252831"),Color("#72503a") if not final else Color("#424650"),5)
	live_skin.content_margin_left=5
	live_skin.content_margin_right=5
	status_frame.add_theme_stylebox_override("panel",live_skin)
	top.add_child(status_frame)
	var status := label(status_frame,("ИТОГ" if ru else "FINAL") if final else "● LIVE",11,MUTED if final else ORANGE)
	status.name="LiveCardStatus"
	var map_label := label(top,map_name.to_upper(),11,WHITE,true)
	map_label.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
	var matchup:=HBoxContainer.new()
	matchup.mouse_filter=Control.MOUSE_FILTER_IGNORE
	matchup.add_theme_constant_override("separation",5)
	body.add_child(matchup)
	var names:=VBoxContainer.new()
	names.mouse_filter=Control.MOUSE_FILTER_IGNORE
	names.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	names.add_theme_constant_override("separation",0)
	matchup.add_child(names)
	var our_name := label(names,a,14,side_tint(our_ct,0),true)
	our_name.name="LiveCardTeamOurs"
	var enemy_name := label(names,b,14,side_tint(our_ct,1),true)
	enemy_name.name="LiveCardTeamTheirs"
	var score_box:=PanelContainer.new()
	score_box.mouse_filter=Control.MOUSE_FILTER_IGNORE
	score_box.size_flags_vertical=Control.SIZE_SHRINK_CENTER
	score_box.custom_minimum_size.x=64
	var score_skin := surface(Color("#101217"),Color("#3a404b"),7)
	score_skin.set_content_margin_all(3)
	score_box.add_theme_stylebox_override("panel",score_skin)
	matchup.add_child(score_box)
	var score_label:=label(score_box,score,20,WHITE)
	score_label.name="LiveCardScore"
	score_label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	var start_text:=MatchDate.compact(lobby.get("match_start",-1))
	var meta_text:="%d ELO · %s %d"%[avg,"Раундов" if ru else "Rounds",int(game.get("rounds",0))]
	if not start_text.is_empty(): meta_text+="  ·  "+start_text
	var meta := label(body,meta_text,11,MUTED,true)
	meta.name="LiveCardMeta"
	if not start_text.is_empty(): meta.tooltip_text=MatchDate.label(lobby.get("match_start",-1),ru)
	button.set_meta("live_round_revision",revision(game))

# Preserve the clickable Button and all of its children during score updates.
static func refresh_score(button: Button, game: Dictionary, result: Dictionary, ru: bool, our_ct: bool = false) -> void:
	var lobby: Dictionary=game["lobby"]
	var final := bool(game.get("finished",false))
	var score := "%d : %d"%[int(result["our_score"]),int(result["enemy_score"])]
	var avg := roundi((float(lobby["our_avg"])+float(lobby["enemy_avg"]))*0.5)
	var status := button.find_child("LiveCardStatus",true,false) as Label
	var numbers := button.find_child("LiveCardScore",true,false) as Label
	var meta := button.find_child("LiveCardMeta",true,false) as Label
	var our_name := button.find_child("LiveCardTeamOurs",true,false) as Label
	var enemy_name := button.find_child("LiveCardTeamTheirs",true,false) as Label
	var a := TeamName.nickname(lobby.get("ours",[]))
	var b := TeamName.nickname(lobby.get("theirs",[]))
	if our_name!=null:
		if our_name.text!=a: our_name.text=a
		our_name.add_theme_color_override("font_color",side_tint(our_ct,0))
	if enemy_name!=null:
		if enemy_name.text!=b: enemy_name.text=b
		enemy_name.add_theme_color_override("font_color",side_tint(our_ct,1))
	status.text=("ИТОГ" if ru else "FINAL") if final else "● LIVE"
	status.add_theme_color_override("font_color",MUTED if final else ORANGE)
	var status_frame := status.get_parent() as PanelContainer
	var status_skin := surface(Color("#252831") if final else Color("#30241d"),Color("#424650") if final else Color("#72503a"),5)
	status_skin.content_margin_left=5
	status_skin.content_margin_right=5
	status_frame.add_theme_stylebox_override("panel",status_skin)
	numbers.text=score
	var start_text:=MatchDate.compact(lobby.get("match_start",-1))
	meta.text="%d ELO · %s %d"%[avg,"Раундов" if ru else "Rounds",int(game.get("rounds",0))]+("  ·  "+start_text if not start_text.is_empty() else "")
	meta.tooltip_text=MatchDate.label(lobby.get("match_start",-1),ru) if not start_text.is_empty() else ""
	button.tooltip_text="%s · %s\n%s %s %s\n%d ELO"%[("ЗАВЕРШЁН" if ru else "FINAL") if final else "LIVE",str(lobby["map"]),a,score,b,avg]
	button.set_meta("live_round_revision",revision(game))
