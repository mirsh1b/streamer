extends RefCounted
const LevelBadge = preload("res://scripts/faceit_level_badge.gd")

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
	if show_faceit_level and int(profile.get("elo",-1))>=100:
		row.add_child(LevelBadge.make(int(profile["elo"]),str(ui.ui_language)=="ru",LevelBadge.PROFILE_SIZE))
	row.add_child(nick)
	if kind.is_empty():
		nick.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		return nick
	# Reserve only the measured name width. Long names keep an ellipsis and
	# narrow headers can wrap the badge instead of forcing horizontal scroll.
	var font: Font=nick.get_theme_font("font")
	var font_size:=nick.get_theme_font_size("font_size")
	nick.custom_minimum_size.x=minf(name_limit,ceilf(font.get_string_size(nickname,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size).x)+2.0)
	var badge: Label=ui._label(Attributes.prospect_label(kind,str(ui.ui_language)),12,Attributes.prospect_color(kind),true)
	badge.name="ProfileTalentBadge"
	badge.autowrap_mode=TextServer.AUTOWRAP_OFF
	badge.size_flags_vertical=Control.SIZE_SHRINK_CENTER
	badge.mouse_filter=Control.MOUSE_FILTER_PASS
	badge.tooltip_text=Attributes.prospect_hint(kind,str(ui.ui_language))
	# Keep the nickname visually dominant; use a small text-only marker.
	row.add_child(badge)
	return nick
