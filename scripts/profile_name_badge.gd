extends RefCounted
const ClubBadge = preload("res://scripts/professional_club_badge.gd")
const LevelBadge = preload("res://scripts/faceit_level_badge.gd")
const Rules = preload("res://scripts/faceit_rules.gd")

const Attributes = preload("res://scripts/player_attributes.gd")

# All profile headers use exactly the same classification, wording and colors
# as match badges. No additional talent rolls and no exposed internal classes.
static func add(ui,parent: Control,profile: Dictionary,nickname: String,size: int,tint: Color,name_limit: float = 240.0,node_name: String = "ProfileNickname", show_faceit_level: bool = true) -> Label:
	var kind := ""
	if not bool(profile.get("is_alias",false)) and (not ui.faceit_workspace or load("res://scripts/link_faceit_connections.gd").person_fields_visible(ui.career,profile)):
		kind=Attributes.prospect_kind(profile)
	var row := HFlowContainer.new()
	row.name="ProfileNameRow"
	row.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	row.add_theme_constant_override("h_separation",8)
	row.add_theme_constant_override("v_separation",2)
	parent.add_child(row)
	var nick: Label=ui._label("",size,tint,true)
	nick.name=node_name
	# Nicknames are literal user data, not translation keys.
	nick.text=nickname
	nick.tooltip_text=nickname
	nick.autowrap_mode=TextServer.AUTOWRAP_OFF
	nick.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
	nick.mouse_filter=Control.MOUSE_FILTER_PASS
	nick.size_flags_vertical=Control.SIZE_SHRINK_CENTER
	row.add_child(nick)
	var club_tag:=ClubBadge.current(ui,str(profile.get("id","")),not ui.faceit_workspace)
	if ClubBadge.known(club_tag):
		var name_font:=nick.get_theme_font("font")
		nick.custom_minimum_size.x=minf(name_limit,ceilf(name_font.get_string_size(nickname,HORIZONTAL_ALIGNMENT_LEFT,-1,nick.get_theme_font_size("font_size")).x))+ClubBadge.PROFILE_SIZE+ClubBadge.GAP
		ClubBadge.attach(ui,nick,club_tag,ClubBadge.PROFILE_SIZE)
	var career_status:=Rules.professional_label(ui.career,str(profile.get("id","")))
	var status_ink:=Color("#e8b968") if career_status=="T1 PRO" else Color("#8bc8e8") if career_status=="T2 PRO" else Color("#b6a2e8") if career_status=="T3 PRO" else Color("#86cba4") if career_status=="ACADEMY" else Color("#9aaabd")
	var status_shell:=PanelContainer.new()
	status_shell.name="ProfileCareerStatusBadge"
	status_shell.size_flags_vertical=Control.SIZE_SHRINK_CENTER
	status_shell.mouse_filter=Control.MOUSE_FILTER_PASS
	status_shell.custom_minimum_size.y=22
	var status_skin:=StyleBoxFlat.new()
	status_skin.bg_color=Color(status_ink.r,status_ink.g,status_ink.b,0.095)
	status_skin.border_color=Color(status_ink.r,status_ink.g,status_ink.b,0.48)
	status_skin.set_border_width_all(1)
	status_skin.border_width_bottom=2
	status_skin.set_corner_radius_all(5)
	status_skin.content_margin_left=7
	status_skin.content_margin_right=7
	status_skin.content_margin_top=2
	status_skin.content_margin_bottom=2
	status_shell.add_theme_stylebox_override("panel",status_skin)
	row.add_child(status_shell)
	var status_row:=HBoxContainer.new()
	status_row.add_theme_constant_override("separation",5)
	status_shell.add_child(status_row)
	var status_mark: Label=ui._label("◆" if career_status.ends_with("PRO") else "✦" if career_status=="ACADEMY" else "○",8,status_ink,true)
	status_mark.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	status_mark.mouse_filter=Control.MOUSE_FILTER_PASS
	status_row.add_child(status_mark)
	var status_badge: Label=ui._label(career_status,10,status_ink,true)
	status_badge.autowrap_mode=TextServer.AUTOWRAP_OFF
	status_badge.mouse_filter=Control.MOUSE_FILTER_PASS
	status_row.add_child(status_badge)
	var elo:=int(profile.get("elo",0))
	var competitive_rank:="ELITE" if elo>=Rules.ELITE_ELO else "LVL "+str(LevelBadge.level(elo))
	status_shell.tooltip_text=career_status+" · FACEIT "+competitive_rank+" · "+str(elo)+" ELO" if elo>=100 else career_status
	if show_faceit_level and elo>=100:
		var level_icon:=LevelBadge.make(elo,str(ui.ui_language)=="ru",LevelBadge.PROFILE_SIZE)
		level_icon.name="ProfileFaceitLevelIcon"
		row.add_child(level_icon)
	if kind.is_empty():
		nick.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		return nick
	# Reserve only the measured name width. Long names keep an ellipsis and
	# narrow headers can wrap the badge instead of forcing horizontal scroll.
	var font: Font=nick.get_theme_font("font")
	var font_size:=nick.get_theme_font_size("font_size")
	nick.custom_minimum_size.x=maxf(nick.custom_minimum_size.x,minf(name_limit,ceilf(font.get_string_size(nickname,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size).x)+2.0))
	var badge: Label=ui._label(Attributes.prospect_label(kind,str(ui.ui_language)),12,Attributes.prospect_color(kind),true)
	badge.name="ProfileTalentBadge"
	badge.autowrap_mode=TextServer.AUTOWRAP_OFF
	badge.size_flags_vertical=Control.SIZE_SHRINK_CENTER
	badge.mouse_filter=Control.MOUSE_FILTER_PASS
	badge.tooltip_text=Attributes.prospect_hint(kind,str(ui.ui_language))
	# Keep the nickname visually dominant; use a small text-only marker.
	row.add_child(badge)
	return nick
