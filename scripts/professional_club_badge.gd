extends RefCounted

# A club mark is presentation only. Market contracts are authoritative; neither
# a nickname nor a seed roster is proof of a player's current affiliation.
const INLINE_SIZE := 22.0
const PROFILE_SIZE := 34.0
const GAP := 4.0
static var _catalog: Dictionary = {}

static func _dict(value: Variant) -> Dictionary:
	return value if value is Dictionary else {}

static func known(tag: String) -> bool:
	if tag.is_empty(): return false
	if _catalog.is_empty():
		for division in load("res://scripts/game_data.gd").scene_rosters():
			for club in division.get("teams",[]):
				_catalog[str(club["tag"])]={"name":str(club["name"]),"tier":str(division["tier"])}
	return _catalog.has(tag)

static func title(tag: String) -> String:
	return str(_catalog[tag]["name"]) if known(tag) else ""

static func tier(tag: String) -> String:
	return str(_catalog[tag]["tier"]) if known(tag) else ""

# Share an exact roster projection during a single synchronous list render.
# Do not retain it across game-time updates or account transfers.
static func ui_context(c: Dictionary,verify_accounts: bool=true) -> Dictionary:
	var tags: Dictionary={}
	var conflicts: Dictionary={}
	var day:=int(c.get("day",1))
	var clubs:=_dict(_dict(c.get("club_market")).get("clubs"))
	for key in clubs:
		var tag:=str(key)
		if not known(tag): continue
		var roster: Variant=_dict(clubs[key]).get("roster",[])
		if not roster is Array: continue
		for raw in roster:
			if not raw is Dictionary: continue
			var id:=str(raw.get("id",""))
			if id.is_empty() or int(raw.get("signed_day",0))>day or day>=int(raw.get("end",2147483647)): continue
			if tags.has(id) and tags[id]!=tag: conflicts[id]=true
			tags[id]=tag
	for id in conflicts: tags.erase(id)
	var context: Dictionary={"affiliations":tags}
	if verify_accounts: context["verification"]=load("res://scripts/link_faceit_connections.gd").visibility_snapshot(c)
	return context

static func current(ui,id: String,person_surface: bool=false,context: Dictionary={}) -> String:
	if id.is_empty() or id.begins_with("npc_alt_"): return ""
	var c: Dictionary=ui.career
	var day:=int(c.get("day",1))
	if id=="you":
		var deal:=_dict(_dict(c.get("pro_career")).get("contract"))
		var tag:=str(deal.get("tag",""))
		return tag if known(tag) and int(deal.get("start",0))<=day and day<int(deal.get("end",2147483647)) else ""
	var person: Dictionary=load("res://scripts/faceit_accounts.gd").owner(c,id)
	if person.is_empty() or str(person.get("id",""))!=id or person.has("retired_day") or bool(person.get("is_alias",false)): return ""
	if context.has("affiliations"):
		var indexed:=str(context["affiliations"].get(id,""))
		if not indexed.is_empty() and not person_surface and not load("res://scripts/link_faceit_connections.gd").person_fields_visible(c,person,"you",context.get("verification")): return ""
		return indexed
	var clubs:=_dict(_dict(c.get("club_market")).get("clubs"))
	var tag_found:=""
	for key in clubs:
		var club:=_dict(clubs[key])
		var roster: Variant=club.get("roster",[])
		if not roster is Array: continue
		for raw in roster:
			if not raw is Dictionary or str(raw.get("id",""))!=id: continue
			if int(raw.get("signed_day",0))>day or day>=int(raw.get("end",2147483647)): continue
			var tag:=str(key)
			if not known(tag): continue
			if not tag_found.is_empty() and tag_found!=tag: return ""
			tag_found=tag
	# Full LINK ownership verification walks the account inventory. Only signed
	# players can have a club badge, so do not perform it for every ladder row.
	if not tag_found.is_empty() and not person_surface and not load("res://scripts/link_faceit_connections.gd").person_fields_visible(c,person): return ""
	return tag_found

# Historical markers come only from recorded public match evidence, never
# the current owner of an account slot. Old archives can legitimately lack it.
static func recorded(row: Dictionary,lobby: Dictionary={}) -> String:
	var id:=str(row.get("id",""))
	if id.is_empty() or id.begins_with("npc_alt_"): return ""
	var tag:=str(row.get("club_at_match",""))
	if tag.is_empty():
		var stamp:=_dict(_dict(lobby.get("_faceit_chat_v1")).get(id))
		tag=str(stamp.get("public_club",""))
		# Pre-patch live lobbies may already carry both an explicit public
		# identity stamp and the actual frozen club. Never use today's roster.
		if not stamp.has("public_club") and bool(stamp.get("public_pro",false)):
			for side in ["ours","theirs"]:
				for raw in lobby.get(side,[]):
					if raw is Dictionary and str(raw.get("id",""))==id and not bool(raw.get("is_alias",false)):
						tag=str(raw.get("club",_dict(raw.get("career_life")).get("club","")))
						break
	return tag if known(tag) else ""

static func make(ui,tag: String,extent: float=INLINE_SIZE,historical: bool=false) -> Button:
	var badge:=Button.new()
	badge.name="ProfessionalClubBadge"
	badge.icon=load("res://scripts/visual_assets.gd").logo(tag)
	badge.expand_icon=true
	badge.icon_alignment=HORIZONTAL_ALIGNMENT_CENTER
	badge.add_theme_constant_override("icon_max_width",int(extent))
	badge.custom_minimum_size=Vector2(extent,extent)
	badge.size_flags_horizontal=Control.SIZE_SHRINK_BEGIN
	badge.size_flags_vertical=Control.SIZE_SHRINK_CENTER
	badge.add_theme_stylebox_override("normal",StyleBoxEmpty.new())
	badge.add_theme_stylebox_override("disabled",StyleBoxEmpty.new())
	for state in ["hover","pressed","focus"]:
		var skin:=StyleBoxFlat.new()
		skin.bg_color=Color("#ffffff14") if state!="focus" else Color.TRANSPARENT
		skin.border_color=Color("#778393")
		skin.set_border_width_all(1)
		skin.set_corner_radius_all(4)
		skin.set_content_margin_all(0)
		badge.add_theme_stylebox_override(state,skin)
	badge.add_theme_color_override("icon_disabled_color",Color.WHITE)
	badge.tooltip_text=title(tag)+" · "+tier(tag)+(" · На момент матча" if historical and ui.ui_language=="ru" else " · At match time" if historical else "")
	badge.set_meta("club_tag",tag)
	badge.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
	badge.disabled=ui.match_busy or ui.activity_busy or ui.planner_running or ui.room_open or ui.role_selecting or ui.dm_waiting
	badge.pressed.connect(Callable(ui,"_open_club_page").bind(tag))
	return badge

# Keep existing Button text, avatar, hotkeys and navigation. The extra icon
# reserves its own trailing space, then sits next to the measured nickname
# instead of expanding a table column or colliding with an MVP marker.
static func attach(ui,control: Control,tag: String,extent: float=INLINE_SIZE,historical: bool=false) -> void:
	if not known(tag) or control.has_node("ProfessionalClubBadge"): return
	if not (control is Button or control is Label): return
	var badge:=make(ui,tag,extent,historical)
	control.add_child(badge)
	var prepare:=func():
		if not is_instance_valid(control) or not is_instance_valid(badge): return
		var states: Array=["normal","hover","pressed","hover_pressed","disabled"] if control is Button else ["normal"]
		for state in states:
			var old:=control.get_theme_stylebox(str(state))
			if old==null: continue
			var copy:=old.duplicate() as StyleBox
			copy.set_content_margin(SIDE_RIGHT,old.get_content_margin(SIDE_RIGHT)+extent+GAP)
			control.add_theme_stylebox_override(str(state),copy)
		control.custom_minimum_size.y=maxf(control.custom_minimum_size.y,extent)
		if control is Label:
			var label_control:=control as Label
			label_control.clip_text=true
			label_control.autowrap_mode=TextServer.AUTOWRAP_OFF
			label_control.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
		_position(control,badge,extent)
		control.resized.connect(func():
			if is_instance_valid(badge): _position(control,badge,extent))
	prepare.call_deferred()

static func _position(control: Control,badge: Button,extent: float) -> void:
	var skin:=control.get_theme_stylebox("normal")
	var left:=skin.get_content_margin(SIDE_LEFT)
	var right:=skin.get_content_margin(SIDE_RIGHT)
	var font:=control.get_theme_font("font")
	var px:=control.get_theme_font_size("font_size")
	var caption: String=(control as Button).text if control is Button else (control as Label).text
	if control is Button:
		var name_button:=control as Button
		if name_button.alignment!=HORIZONTAL_ALIGNMENT_LEFT:
			badge.hide()
			return
		if name_button.icon!=null:
			var limit:=float(control.get_theme_constant("icon_max_width"))
			var icon_width:=float(name_button.icon.get_width())
			if limit>0.0: icon_width=minf(icon_width,limit)
			if name_button.expand_icon:
				icon_width=minf(icon_width,maxf(0.0,control.size.y-skin.get_minimum_size().y))
			left+=icon_width+float(control.get_theme_constant("h_separation"))
	var measured:=font.get_string_size(caption,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x
	var max_x:=control.size.x-right+GAP
	# Extremely narrow cells deliberately omit the emblem rather than hide
	# the entire nickname; normal 720p/1080p tables reserve room for both.
	badge.visible=max_x>=left+12.0 and control.size.y>=extent-2.0
	badge.position=Vector2(roundf(minf(left+measured+GAP,max_x)),roundf((control.size.y-extent)*0.5))
	badge.size=Vector2(extent,extent)

static func attach_current(ui,control: Control,id: String,person_surface: bool=false,extent: float=INLINE_SIZE,context: Dictionary={}) -> void:
	attach(ui,control,current(ui,id,person_surface,context),extent)

static func attach_recorded(ui,control: Control,row: Dictionary,lobby: Dictionary={}) -> void:
	attach(ui,control,recorded(row,lobby),INLINE_SIZE,true)
