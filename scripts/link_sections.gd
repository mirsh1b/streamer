extends RefCounted
const LinkConnections = preload("res://scripts/link_faceit_connections.gd")
const DisclosureMemory = preload("res://scripts/identity_disclosure_memory.gd")
const LinkIdentity = preload("res://scripts/identity_link.gd")

const Rules = preload("res://scripts/faceit_rules.gd")
const World = preload("res://scripts/faceit_world.gd")
const Art = preload("res://scripts/visual_assets.gd")
const Sessions = preload("res://scripts/party_sessions.gd")
const Pro = preload("res://scripts/pro_career.gd")
const Contract = preload("res://scripts/career_contract_data.gd")
const Channels = preload("res://scripts/link_channel_store.gd")
const LinkVisuals = preload("res://scripts/link_visuals.gd")
const Studio = preload("res://scripts/studio_art.gd")
const Accounts = preload("res://scripts/faceit_accounts.gd")
const AgeUI = preload("res://scripts/player_age_ui.gd")
const RoleUI = preload("res://scripts/role_choice.gd")
const CareerMail = preload("res://scripts/player_mail.gd")
const PURPLE := Color("#a890ff")
const CYAN := Color("#56dce2")
const RED := Color("#ee718b")
const MUTED := Color("#a3aec5")
const INK := Color("#e9edf7")

static func loc(ui, ru: String, en: String) -> String:
	return ru if ui.ui_language=="ru" else en

static func style(bg: Color, edge: Color) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color=bg
	s.border_color=edge
	s.set_border_width_all(1)
	s.set_corner_radius_all(10)
	s.content_margin_left=12
	s.content_margin_right=12
	s.content_margin_top=9
	s.content_margin_bottom=9
	return s

static func label(parent: Control, value: String, size: int=14, color: Color=INK) -> Label:
	var l := Label.new()
	l.text=value
	l.add_theme_color_override("font_color",color)
	l.add_theme_font_size_override("font_size",size)
	if size>=16: l.add_theme_font_override("font",heading_font(parent.get_theme_default_font()))
	l.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	parent.add_child(l)
	return l

static var _heading: FontVariation
static func heading_font(base: Font = null) -> FontVariation:
	if base==null: base=ThemeDB.fallback_font
	if _heading==null or _heading.base_font!=base:
		_heading=FontVariation.new()
		_heading.base_font=base
		_heading.variation_embolden=0.55
	return _heading

static func chip(parent: Control, value: String, tint: Color=MUTED) -> void:
	var frame := PanelContainer.new()
	frame.size_flags_horizontal=Control.SIZE_SHRINK_BEGIN
	var box := style(tint.darkened(0.86),tint.darkened(0.60))
	box.content_margin_left=8
	box.content_margin_right=8
	box.content_margin_top=3
	box.content_margin_bottom=3
	box.set_corner_radius_all(6)
	frame.add_theme_stylebox_override("panel",box)
	parent.add_child(frame)
	label(frame,value,12,tint).autowrap_mode=TextServer.AUTOWRAP_OFF

static func divider(parent: Control) -> void:
	var sep := HSeparator.new()
	var line := StyleBoxLine.new()
	line.color=Color("#2b2e3b")
	line.thickness=1
	sep.add_theme_stylebox_override("separator",line)
	sep.add_theme_constant_override("separation",10)
	parent.add_child(sep)

static func input_style(control: Control) -> void:
	control.custom_minimum_size.y=38
	control.add_theme_font_size_override("font_size",14)
	control.add_theme_stylebox_override("normal",style(Color("#191c28"),Color("#343847")))
	control.add_theme_stylebox_override("focus",style(Color("#1b1f2c"),PURPLE))

static func role_color(role: String) -> Color:
	match role.to_upper():
		"AWP", "AWPER": return PURPLE
		"IGL": return CYAN
		"SUPPORT": return Color("#9dcc9a")
		"ENTRY": return Color("#efad89")
		_: return Color("#d9c17b")

static func slots(parent: Control, count: int, accent: Color) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation",4)
	parent.add_child(row)
	for i in range(5):
		var slot := Panel.new()
		slot.custom_minimum_size=Vector2(12,7)
		var tone := accent if i<count else Color("#353847")
		var skin := StyleBoxFlat.new()
		skin.bg_color=tone
		skin.set_corner_radius_all(3)
		slot.add_theme_stylebox_override("panel",skin)
		row.add_child(slot)
	label(row,"%d/5"%count,12,MUTED)

static func panel(parent: Control, bg: Color=Color("#121722"), ratio: float=1.0) -> VBoxContainer:
	var p := PanelContainer.new()
	p.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	p.size_flags_stretch_ratio=ratio
	if parent is BoxContainer and not parent.vertical: p.size_flags_vertical=Control.SIZE_EXPAND_FILL
	p.add_theme_stylebox_override("panel",style(bg,Color("#2b3345")))
	parent.add_child(p)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation",8)
	p.add_child(v)
	return v

static func button(ui, parent: Control, value: String, action: Callable, accent: Color, active: bool=false) -> Button:
	var b: Button=ui._button(value,action,false)
	b.custom_minimum_size.y=36
	b.add_theme_font_size_override("font_size",14)
	if parent is HBoxContainer: b.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	b.alignment=HORIZONTAL_ALIGNMENT_LEFT
	b.add_theme_stylebox_override("normal",style(accent.darkened(0.64) if active else Color("#1a1d29"),accent.darkened(0.28) if active else Color("#303443")))
	b.add_theme_stylebox_override("hover",style(accent.darkened(0.48) if active else Color("#272b3b"),accent))
	var pressed := style(accent.darkened(0.55),accent)
	b.add_theme_stylebox_override("pressed",pressed)
	b.add_theme_stylebox_override("hover_pressed",pressed)
	b.add_theme_stylebox_override("disabled",style(Color("#181a24"),Color("#292d3b")))
	b.add_theme_stylebox_override("focus",style(Color(0,0,0,0),accent))
	b.add_theme_color_override("font_color",INK)
	b.add_theme_color_override("font_hover_color",INK)
	b.add_theme_color_override("font_pressed_color",INK)
	b.add_theme_color_override("font_hover_pressed_color",INK)
	b.add_theme_color_override("font_focus_color",INK)
	b.add_theme_color_override("font_disabled_color",MUTED.darkened(0.15))
	b.disabled=ui.match_busy or ui.activity_busy or ui.planner_running
	parent.add_child(b)
	return b

# BoxContainer supports changing orientation without recreating its children.
# React to the actual scroll viewport, not a stale construction-time width.
static func _responsive_columns(ui,parent: Control,width_threshold: float,gap: int) -> BoxContainer:
	var box := BoxContainer.new()
	box.vertical=ui.page_scroll.size.x<width_threshold
	box.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	box.add_theme_constant_override("separation",gap)
	parent.add_child(box)
	var viewport := ui.page_scroll as ScrollContainer
	var update := func():
		if not is_instance_valid(box) or box.is_queued_for_deletion() or not is_instance_valid(viewport): return
		var vertical := viewport.size.x<width_threshold
		if box.vertical!=vertical: box.vertical=vertical
	viewport.resized.connect(update)
	box.tree_exiting.connect(func():
		if is_instance_valid(viewport) and viewport.resized.is_connected(update): viewport.resized.disconnect(update),CONNECT_ONE_SHOT)
	return box

static func columns(ui, parent: Control) -> BoxContainer:
	return _responsive_columns(ui,parent,1180.0,10)

# Width is measured against the containing card, not the grid itself.
static func _responsive_grid(parent: Control,grid: GridContainer,wide: int,narrow: int,threshold: float) -> void:
	var update := func():
		if not is_instance_valid(grid) or grid.is_queued_for_deletion(): return
		var desired := wide if parent.size.x>=threshold else narrow
		if grid.columns!=desired: grid.columns=desired
	parent.resized.connect(update)
	update.call_deferred()


static func profile(ui, parent: Control, p: Dictionary, detail: String) -> void:
	var id := str(p.get("id",""))
	if id.is_empty(): return
	var row := HBoxContainer.new()
	parent.add_child(row)
	row.alignment=BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation",9)
	var portrait := PanelContainer.new()
	portrait.size_flags_vertical=Control.SIZE_SHRINK_CENTER
	var portrait_style := style(Color("#242836"),Color("#3a4050"))
	portrait_style.content_margin_left=2
	portrait_style.content_margin_right=2
	portrait_style.content_margin_top=2
	portrait_style.content_margin_bottom=2
	portrait.add_theme_stylebox_override("panel",portrait_style)
	row.add_child(portrait)
	portrait.add_child(LinkVisuals.avatar(Art.account_avatar(ui.career,id),44))
	var info := VBoxContainer.new()
	info.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	row.add_child(info)
	var b := button(ui,info,str(p.get("name",id)),Callable(ui,"_open_profile").bind(id,"FACEIT"),CYAN)
	b.custom_minimum_size.y=24
	b.add_theme_font_override("font",heading_font())
	b.add_theme_font_size_override("font_size",15)
	b.add_theme_stylebox_override("normal",StyleBoxEmpty.new())
	b.add_theme_stylebox_override("hover",style(Color("#283345"),CYAN))
	label(info,detail,12,MUTED)

static func emblem(parent: Control, initials: String, tint: Color, extent: int = 42) -> void:
	var frame := PanelContainer.new()
	frame.custom_minimum_size=Vector2(extent,extent)
	frame.size_flags_horizontal=Control.SIZE_SHRINK_BEGIN
	frame.size_flags_vertical=Control.SIZE_SHRINK_CENTER
	frame.mouse_filter=Control.MOUSE_FILTER_IGNORE
	var skin := Studio.surface(tint,tint.darkened(0.78),true)
	skin.set_corner_radius_all(10)
	skin.content_margin_left=0
	skin.content_margin_right=0
	skin.content_margin_top=0
	skin.content_margin_bottom=0
	frame.add_theme_stylebox_override("panel",skin)
	parent.add_child(frame)
	var mark := label(frame,initials,16,tint)
	mark.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	mark.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	mark.mouse_filter=Control.MOUSE_FILTER_IGNORE

static func server_card(ui, parent: Control, name: String, count: int, selected: bool, action: Callable) -> Button:
	var color := [PURPLE,CYAN,Color("#e1a86c")][posmod(Rules.COMMUNITIES.find(name),3)] as Color
	var b := button(ui,parent,"",action,color,selected)
	b.custom_minimum_size.y=62
	b.tooltip_text=name
	var inset := MarginContainer.new()
	inset.mouse_filter=Control.MOUSE_FILTER_IGNORE
	b.add_child(inset)
	inset.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for edge in ["left","right","top","bottom"]: inset.add_theme_constant_override("margin_"+edge,7)
	var row := HBoxContainer.new()
	row.mouse_filter=Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation",9)
	inset.add_child(row)
	var initials := ""
	for word in name.split(" ",false): initials+=word.left(1)
	emblem(row,initials.left(3),color,40)
	var copy := VBoxContainer.new()
	copy.mouse_filter=Control.MOUSE_FILTER_IGNORE
	copy.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	copy.size_flags_vertical=Control.SIZE_SHRINK_CENTER
	copy.add_theme_constant_override("separation",2)
	row.add_child(copy)
	copy.add_child(LinkVisuals.contact_label(name,14,INK))
	copy.add_child(LinkVisuals.contact_label(loc(ui,"%d участников","%d members")%count,12,MUTED))
	return b

static func classic(ui, parent: Control, s: Dictionary) -> void:
	var row := columns(ui,parent)
	row.name="LinkClassicWorkspace"
	var servers := panel(row,Color("#111622"),0.66)
	label(servers,loc(ui,"Серверы","Servers"),21)
	label(servers,loc(ui,"СООБЩЕСТВА LINK","LINK COMMUNITIES"),11,MUTED)
	var selected := str(ui.get_meta("LinkClassicServer",s.get("community","")))
	if not selected in Rules.COMMUNITIES: selected=Rules.COMMUNITIES[0]
	var groups := {}
	for name in Rules.COMMUNITIES: groups[name]=[]
	for p in ui.career.get("faceit_players",[]):
		groups[Rules.community_for(str(p["id"]))].append(p)
	for name in Rules.COMMUNITIES:
		var b := server_card(ui,servers,name,groups[name].size(),name==selected,func(): ui.set_meta("LinkClassicServer",name); ui._set_social_tab("COMMUNITY"))
		b.name="LinkCommunity_"+name.replace(" ","_")
	var channel := clampi(int(ui.get_meta("LinkClassicChannel",0)),0,3)
	divider(servers)
	label(servers,loc(ui,"КАНАЛЫ","CHANNELS"),12,MUTED)
	var names := [loc(ui,"общий","general"),loc(ui,"правила","rules"),loc(ui,"поиск-пати","looking-for-party"),loc(ui,"квалификация","qualifier")]
	for i in range(4):
		var channel_button := button(ui,servers,names[i],func(): ui.set_meta("LinkClassicChannel",i); ui._set_social_tab("COMMUNITY"),PURPLE,channel==i)
		channel_button.name="LinkChannel%d"%i
		LinkVisuals.decorate(channel_button,"COMMUNITY",PURPLE if channel==i else MUTED,18)
		if channel!=i: channel_button.add_theme_stylebox_override("normal",StyleBoxEmpty.new())
	var body := panel(row,Color("#151a26"),1.55)
	var channel_header := HBoxContainer.new()
	body.add_child(channel_header)
	Studio.art(channel_header,"LINK",Vector2(62,34))
	var heading := label(channel_header,names[channel],22)
	heading.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	chip(channel_header,selected,PURPLE)
	var registered: bool=Channels.state(ui.career)["registered"]
	var joined: bool=Channels.member(ui.career,selected)
	var membership := HBoxContainer.new()
	body.add_child(membership)
	var membership_label := label(membership,loc(ui,"Ты участник сообщества","You are a member") if joined else loc(ui,"Открытое сообщество LINK","Open LINK community"),13,CYAN if joined else MUTED)
	membership_label.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	membership_label.size_flags_vertical=Control.SIZE_SHRINK_CENTER
	var join := button(ui,membership,loc(ui,"Покинуть сообщество","Leave community") if joined else loc(ui,"Вступить в сообщество","Join community"),func():
		if Channels.set_membership(ui.career,selected,not joined): ui._save_faceit_social(),PURPLE,true)
	join.name="LinkCommunityJoin"
	join.size_flags_horizontal=Control.SIZE_SHRINK_END
	join.custom_minimum_size.x=204
	join.disabled=join.disabled or not registered
	if not registered:
		button(ui,body,loc(ui,"Создать профиль LINK","Create LINK profile"),Callable(ui,"_set_social_tab").bind("LINK_PROFILE"),PURPLE,true)
	match channel:
		1:
			label(body,loc(ui,"Правила сообщества","Community rules"),19,PURPLE)
			label(body,loc(ui,"Уважай игроков, учитывай их расписание. Доступность пати и согласие определяет симуляция. Жалобы рассматриваются на FACEIT.","Respect players and their schedules. Availability and consent are determined by the simulation. Reports are reviewed on FACEIT."),15)
		2:
			label(body,loc(ui,"Поиск реальной группы","Find a real group"),19,RED)
			var lfg_link := button(ui,body,loc(ui,"Открыть Underground","Open Underground"),Callable(ui,"_set_social_tab").bind("LFG"),RED,true)
			lfg_link.disabled=lfg_link.disabled or not Accounts.signed_in(ui.career)
		3:
			if not Accounts.signed_in(ui.career):
				label(body,loc(ui,"Квалификация доступна после входа в FACEIT. Профиль и сообщества LINK останутся твоими.","Sign into FACEIT to enter the qualifier. Your LINK profile and communities remain yours."),15,MUTED)
			var faceit_joined: bool=s.get("community","")==selected
			var connect := button(ui,body,loc(ui,"Покинуть сообщество FACEIT","Leave FACEIT community") if faceit_joined else loc(ui,"Вступить в сообщество FACEIT","Join FACEIT community"),Callable(ui,"_join_community").bind("" if faceit_joined else selected),CYAN,true)
			connect.disabled=connect.disabled or not Accounts.signed_in(ui.career) or s["qualification"].get("status","")=="ACTIVE"
			var progress: Dictionary=s["community_stats"].get(selected,{})
			label(body,"%s  ·  %d %s  ·  %d/%d"%[Rules.community_rank(int(progress.get("points",0))),int(progress.get("points",0)),loc(ui,"очков","points"),int(progress.get("wins",0)),int(progress.get("played",0))],18,CYAN)
			label(body,"PROSPECT QUALIFIER",19)
			var q: Dictionary=s["qualification"]
			label(body,loc(ui,"1400 Elo · 15 матчей · 3 победы из 5","1400 Elo · 15 matches · 3 wins out of 5"),13,MUTED)
			label(body,"%s · %d/5 · %d W"%[ui._t(str(q.get("status","NOT ENTERED"))),int(q.get("played",0)),int(q.get("wins",0))],15)
			var enter := button(ui,body,loc(ui,"Участвовать","Enter qualifier"),Callable(ui,"_enter_qualification"),PURPLE,true)
			enter.disabled=enter.disabled or not Accounts.signed_in(ui.career) or not faceit_joined or int(ui.career["elo"])<1400 or int(ui.career["matches"])<15 or q.get("status","")=="ACTIVE" or int(q.get("season",0))==Rules.season_number(ui.career)
		_:
			general(ui,body,s,selected,joined)
	var members := panel(row,Color("#111622"),0.95)
	var members_title := HBoxContainer.new()
	members.add_child(members_title)
	label(members_title,loc(ui,"Участники","Members"),19).size_flags_horizontal=Control.SIZE_EXPAND_FILL
	chip(members_title,str(groups[selected].size()),MUTED)
	divider(members)
	var people: Array=groups[selected]
	var ranked := people.duplicate()
	ranked.sort_custom(func(a,b): return int(a["elo"])>int(b["elo"]))
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size.y=clampf(ui.page_scroll.size.y*0.42,180.0,420.0)
	scroll.size_flags_vertical=Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	members.add_child(scroll)
	var list := VBoxContainer.new()
	list.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	scroll.add_child(list)
	var live := Rules.live_owners(ui.career)
	var shown := 0
	for p in ranked:
		var id := str(p["id"])
		if id in s["blocked"] or id in s["muted"]: continue
		var status := Rules.presence(ui.career,id,ui.party_ids,live)
		var public := World.profile(ui.career,id)
		profile(ui,list,public,"LVL %d · %d Elo · %s"%[Rules.level(int(public.get("elo",0))),int(public.get("elo",0)),ui._t(status)])
		shown+=1
		if shown>=24: break
	label(members,loc(ui,"Показаны первые %d по рейтингу","Top %d by rating")%shown,12,MUTED)


# The post already carries the archive key allocated at real match settlement.
# Never infer a different match from the same map or score.
static func message_body(ui, parent: Control, msg: Dictionary) -> void:
	var message := Channels.message(msg,ui.ui_language)
	var key := str(msg.get("match_id",""))
	var id := str(msg.get("id",""))
	var split := message.find(" · ")
	if key.is_empty() or id.is_empty() or split<0 or msg.get("kind","")!="NPC":
		label(parent,message,15)
		return
	var caption := message.left(split)
	var card: Dictionary = ui.career.get("profile_match_archive",{}).get("maps",{}).get(key,{})
	var participant: Dictionary = {}
	for row in card.get("scoreboard",[]):
		if row is Dictionary and str(row.get("id",""))==id:
			participant=row
			break
	if participant.is_empty() or int(participant.get("team",-1)) not in [0,1]:
		label(parent,message,15)
		return
	var side := int(participant["team"])
	var own := int(card.get("our_score",-1) if side==0 else card.get("enemy_score",-1))
	var enemy := int(card.get("enemy_score",-1) if side==0 else card.get("our_score",-1))
	var map_name := str(card.get("map",""))
	if own<0 or enemy<0 or map_name.is_empty() or caption!="%s %d:%d"%[map_name,own,enemy]:
		label(parent,message,15)
		return
	var tint := CYAN if own>enemy else RED if own<enemy else PURPLE
	var entry := participant.duplicate()
	entry.merge({"profile_match_id":key,"map":map_name,"score":"%d:%d"%[own,enemy],"day":card.get("day",0),"won":own>enemy},true)
	var profile := {"id":id,"name":str(msg.get("name",id))}
	var link := button(ui,parent,"",func():
		load("res://scripts/profile_match_details_ui.gd").open(ui,profile,entry,card),tint)
	link.name="LinkMatch_"+key
	link.size_flags_horizontal=Control.SIZE_FILL
	link.custom_minimum_size.y=58
	link.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
	link.tooltip_text=loc(ui,"Открыть реальный матч и статистику игроков","Open actual match and player statistics")
	for state_name in ["normal","hover","pressed","hover_pressed","focus"]:
		var skin := style(Color("#131b2a") if state_name=="normal" else Color("#202b3d"),tint.darkened(0.55) if state_name=="normal" else tint)
		skin.border_width_left=3
		if state_name=="focus": skin.draw_center=false
		link.add_theme_stylebox_override(state_name,skin)
	var inset := MarginContainer.new()
	link.add_child(inset)
	inset.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for edge in ["left","right"]: inset.add_theme_constant_override("margin_"+edge,10)
	for edge in ["top","bottom"]: inset.add_theme_constant_override("margin_"+edge,6)
	var content := HBoxContainer.new()
	content.add_theme_constant_override("separation",10)
	inset.add_child(content)
	var art := Art.view(Art.map_art(map_name),Vector2(70,42))
	art.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_COVERED
	content.add_child(art)
	var info := VBoxContainer.new()
	info.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	info.alignment=BoxContainer.ALIGNMENT_CENTER
	info.add_theme_constant_override("separation",2)
	content.add_child(info)
	var map_label := label(info,map_name.to_upper()+"  ·  FACEIT",12,MUTED)
	map_label.autowrap_mode=TextServer.AUTOWRAP_OFF
	map_label.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
	var outcome := loc(ui,"ПОБЕДА","VICTORY") if own>enemy else loc(ui,"ПОРАЖЕНИЕ","DEFEAT") if own<enemy else loc(ui,"НИЧЬЯ","DRAW")
	label(info,outcome,12,tint).autowrap_mode=TextServer.AUTOWRAP_OFF
	var score := label(content,"%d : %d"%[own,enemy],22,INK)
	score.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	score.autowrap_mode=TextServer.AUTOWRAP_OFF
	var arrow := label(content,"›",24,tint)
	arrow.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	_pass_match_content(inset)
	link.mouse_entered.connect(func(): _animate_match_link(link,Color.WHITE))
	link.mouse_exited.connect(func(): _animate_match_link(link,Color(0.90,0.92,0.96)))
	link.button_down.connect(func(): _animate_match_link(link,Color(0.78,0.82,0.92)))
	link.button_up.connect(func(): _animate_match_link(link,Color.WHITE))
	link.modulate=Color(0.90,0.92,0.96)
	label(parent,message.substr(split+3),15)

static func _pass_match_content(node: Control) -> void:
	node.mouse_filter=Control.MOUSE_FILTER_IGNORE
	for child in node.get_children():
		if child is Control: _pass_match_content(child)

# Save the viewport only while browsing away; new posts still follow the tail.
static func remember_chat_scroll(ui, scroll: ScrollContainer, key: String) -> void:
	var positions: Dictionary=ui.get_meta("LinkChatScrollPositions",{})
	var bar := scroll.get_v_scroll_bar()
	var target := int(positions.get(key,-1))
	bar.changed.connect(func():
		scroll.set_deferred("scroll_vertical",int(bar.max_value) if target<0 else target),CONNECT_ONE_SHOT)
	bar.value_changed.connect(func(value):
		var saved: Dictionary=ui.get_meta("LinkChatScrollPositions",{})
		saved[key]=-1 if value>=bar.max_value-bar.page-8.0 else int(value)
		ui.set_meta("LinkChatScrollPositions",saved))

static func _animate_match_link(link: Button, target: Color) -> void:
	if link.has_meta("LinkHoverTween"):
		var previous: Tween = link.get_meta("LinkHoverTween")
		if previous!=null and previous.is_valid(): previous.kill()
	var tween := link.create_tween()
	link.set_meta("LinkHoverTween",tween)
	tween.tween_property(link,"modulate",target,0.16).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)

static func general(ui, body: Control, s: Dictionary, group: String, joined: bool) -> void:
	divider(body)
	var scroll := ScrollContainer.new()
	scroll.name="LinkPublicHistory"
	scroll.size_flags_vertical=Control.SIZE_EXPAND_FILL
	scroll.custom_minimum_size.y=clampf(ui.page_scroll.size.y*0.48,180.0,460.0)
	scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	body.add_child(scroll)
	var history := VBoxContainer.new()
	history.add_theme_constant_override("separation",10)
	history.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	scroll.add_child(history)
	var shown := 0
	var private_social: Dictionary=load("res://scripts/link_private_inbox.gd").existing_state(ui.career)
	var new_count:=label(body,loc(ui,"Новых: %d","Unread: %d")%Channels.unread(ui.career,group),12,CYAN)
	var observer=load("res://scripts/chat_read_visibility.gd").attach(ui,history,func(serials: Array) -> Dictionary:
		var changed:=Channels.mark_visible(ui.career,group,serials,int(load("res://scripts/chat_read_visibility.gd").stamp(ui.career)))
		new_count.text=loc(ui,"Новых: %d","Unread: %d")%Channels.unread(ui.career,group)
		return {"changed":changed,"confirmed":load("res://scripts/chat_read_visibility.gd").confirmed(Channels.posts(ui.career,group),serials,"public_seq",func(row): return bool(row.get("player_seen",false)))})
	for msg in Channels.identify_posts(ui.career,group):
		if not msg is Dictionary: continue
		var id := str(msg.get("id",""))
		if id!="you" and (id in private_social.get("blocked",[]) or id in private_social.get("muted",[])): continue
		var row := HBoxContainer.new()
		history.add_child(row)
		row.add_child(LinkVisuals.avatar(Art.avatar("link_player" if id=="you" else id),38))
		var bubble := panel(row,Color("#193039") if id=="you" else Color("#202636"))
		var at := int(msg.get("at",0))
		var heading := HBoxContainer.new()
		bubble.add_child(heading)
		heading.add_child(ui._nickname_button(id,str(msg.get("name","")),14,CYAN if id=="you" else PURPLE))
		label(heading,"D%d %02d:%02d"%[floori(float(at)/1440.0)+1,floori(float(posmod(at,1440))/60.0),posmod(at,60)],12,MUTED)
		message_body(ui,bubble,msg)
		if id!="you" and not bool(msg.get("player_seen",false)): observer.watch(bubble,int(msg.get("public_seq",0)),bubble)
		shown+=1
	if shown==0:
		label(history,loc(ui,"Начало истории канала","Start of channel history"),20,PURPLE)
		label(history,loc(ui,"Здесь появляются сообщения участников после реально завершённых матчей. Вступи, чтобы написать первым.","Members post here after actual completed matches. Join to start the conversation."),14,MUTED)
	observer.navigation(body,scroll)
	remember_chat_scroll(ui,scroll,"public:"+group)
	var composer := HBoxContainer.new()
	body.add_child(composer)
	var input := LineEdit.new()
	input.name="LinkPublicInput"
	input.placeholder_text=loc(ui,"Написать в #общий…","Message #general…") if joined else loc(ui,"Вступи в сообщество, чтобы писать","Join the community to post")
	input.max_length=300
	input_style(input)
	input.editable=joined and bool(Channels.state(ui.career)["registered"]) and not ui.match_busy and not ui.activity_busy and not ui.planner_running
	input.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	input.custom_minimum_size.y=42
	composer.add_child(input)
	var submit := func():
		if not input.editable or ui.match_busy or ui.activity_busy or ui.planner_running: return
		if Channels.post(ui.career,group,input.text): ui._save_faceit_social()
	var send := button(ui,composer,"➤",submit,PURPLE,true)
	send.name="LinkPublicSend"
	send.text=""
	send.icon_alignment=HORIZONTAL_ALIGNMENT_CENTER
	LinkVisuals.decorate(send,"SEND",Color("#e0cfff"),24)
	send.size_flags_horizontal=Control.SIZE_SHRINK_END
	send.custom_minimum_size=Vector2(52,42)
	send.disabled=not input.editable or input.text.strip_edges().is_empty()
	input.text_changed.connect(func(value): send.disabled=not input.editable or str(value).strip_edges().is_empty())
	input.text_submitted.connect(func(_value): submit.call())

# LINK connections stay private until the owner explicitly publishes them.
# Store the UID marker on the existing owned inventory row. Sale/deletion
# removes that row; Trade._put creates a new row without this marker.
const LINK_ACCENTS := [Color("#ac92ff"),Color("#55e0da"),Color("#f5a46f"),Color("#ed8ebf"),Color("#79b5e8"),Color("#90d399"),Color("#efc36c"),Color("#c1cbd9")]
const LINK_COVER_COUNT := 6
const LINK_MOTIF_COUNT := 5
const LINK_BANNER_CACHE_LIMIT := 24
static var _identity_banners: Dictionary={}

static func _link_busy(ui) -> bool:
	return ui._faceit_account_busy()

static func _link_eligible(c: Dictionary,slot: String) -> bool:
	var account: Variant=Accounts.state(c)["own"].get(slot)
	return account is Dictionary and account.get("account_uid") is String and LinkConnections.eligible(c,"you",slot,account["account_uid"])

static func _link_connected(c: Dictionary,slot: String) -> bool:
	Accounts.state(c)
	return LinkConnections.own_connected(c,slot)

static func _link_change(ui,slot: String,expected_uid: String,connect: bool) -> void:
	if _link_busy(ui): return
	var c: Dictionary=ui.career
	Accounts.state(c)
	if connect and not ui._faceit_can_resume(): return
	if LinkConnections.change_own(c,slot,expected_uid,"CONNECT" if connect else "DISCONNECT"):
		ui._save_faceit_social()

static func _link_publish(ui,slot: String,expected_uid: String,publish: bool) -> void:
	if _link_busy(ui): return
	var c: Dictionary=ui.career
	Accounts.state(c)
	if publish and not ui._faceit_can_resume(): return
	if LinkConnections.change_own(c,slot,expected_uid,"PUBLISH" if publish else "HIDE"):
		ui._save_faceit_social()

static func faceit_connection(c: Dictionary,profile: Dictionary) -> bool:
	Accounts.state(c)
	return LinkConnections.visible(c,profile)

static func _identity_banner(index: int,design: int=0,motif: int=0) -> Texture2D:
	index=clampi(index,0,LINK_ACCENTS.size()-1)
	design=clampi(design,0,LINK_COVER_COUNT-1)
	motif=clampi(motif,0,LINK_MOTIF_COUNT-1)
	var key:=(index*LINK_COVER_COUNT+design)*LINK_MOTIF_COUNT+motif
	if _identity_banners.has(key): return _identity_banners[key]
	var hex: String=Color(LINK_ACCENTS[index]).to_html(false)
	var svg: String='<svg xmlns="http://www.w3.org/2000/svg" width="1000" height="180" viewBox="0 0 1000 180"><defs><linearGradient id="g"><stop stop-color="#131a31"/><stop offset="1" stop-color="#'+hex+'" stop-opacity=".48"/></linearGradient><pattern id="grid" width="36" height="36" patternUnits="userSpaceOnUse"><path d="M36 0H0V36" fill="none" stroke="#'+hex+'" stroke-opacity=".12"/></pattern></defs><rect width="1000" height="180" fill="#121726"/><rect width="1000" height="180" fill="url(#g)"/><rect width="1000" height="180" fill="url(#grid)"/><g fill="none" stroke="#'+hex+'" opacity=".65" stroke-width="2"><path d="M610 180L790 0M650 180L830 0M845 180L1000 25"/><circle cx="850" cy="90" r="63"/><circle cx="850" cy="90" r="49" stroke-dasharray="4 7"/><path d="M825 106l-8 8a18 18 0 0 1-25-25l27-27a18 18 0 0 1 25 0m31 12 8-8a18 18 0 0 1 25 25l-27 27a18 18 0 0 1-25 0m-26-12 40-40" stroke-width="8" stroke-linecap="round"/></g></svg>'
	if design==1:
		svg=svg.replace("</svg>",'<g fill="none" stroke="#'+hex+'" opacity=".65" stroke-width="2"><path d="M0 150L120 30H220L300 110H460L570 0M0 172L135 42H209L289 122H480L602 0M30 180L160 65H199L280 145H500L645 0"/><circle cx="120" cy="30" r="6"/><circle cx="460" cy="110" r="5"/></g></svg>')
	elif design==2:
		svg=svg.replace("</svg>",'<g fill="none" stroke="#'+hex+'" opacity=".55" stroke-width="2"><path d="M0 140Q90 20 180 140T360 140T540 140T720 140M0 120Q90 0 180 120T360 120T540 120T720 120M0 160Q90 40 180 160T360 160T540 160T720 160"/><circle cx="220" cy="90" r="72" stroke-dasharray="2 8"/></g></svg>')
	elif design==3:
		svg=svg.replace("</svg>",'<g fill="none" stroke="#'+hex+'" opacity=".60" stroke-width="2"><path d="M25 180L160 45L240 125L365 0M75 180L160 95L240 175L415 0M290 180L470 0M350 180L530 0"/><path d="M0 30H90M0 42H55M510 145H600" stroke-width="5"/></g></svg>')
	elif design==4:
		svg=svg.replace("</svg>",'<g fill="none" stroke="#'+hex+'" opacity=".55" stroke-width="2"><circle cx="235" cy="90" r="67"/><circle cx="235" cy="90" r="49" stroke-dasharray="9 6"/><circle cx="235" cy="90" r="26"/><path d="M235 8V48M235 132V172M153 90H193M277 90H317M335 90H570M365 76H490"/></g></svg>')
	elif design==5:
		svg=svg.replace("</svg>",'<g fill="#'+hex+'" opacity=".18"><path d="M0 180L180 0H330L150 180Z"/><path d="M240 180L420 0H470L290 180Z"/><path d="M510 180L690 0H730L550 180Z"/></g><g stroke="#'+hex+'" stroke-width="2" opacity=".55"><path d="M30 154H170M100 26H260M320 154H460M395 26H555"/></g></svg>')
	# Small independent foreground marks; no names, account IDs or rank claims.
	var motif_shape := ""
	match motif:
		1: motif_shape='<path d="M66 54L106 30L146 54V102L106 126L66 102Z"/><path d="M90 78L106 62L122 78L106 94Z"/>'
		2: motif_shape='<path d="M66 108L106 40L146 108M80 108L106 64L132 108M94 108L106 88L118 108"/>'
		3: motif_shape='<circle cx="106" cy="78" r="44"/><circle cx="106" cy="78" r="26" stroke-dasharray="4 7"/><path d="M106 24V52M106 104V132M52 78H80M132 78H160"/>'
		4: motif_shape='<path d="M62 50H90L122 106H150M62 78H90L122 50H150M62 106H90L122 78H150"/>'
	if not motif_shape.is_empty():
		svg=svg.replace("</svg>",'<g fill="none" stroke="#'+hex+'" opacity=".82" stroke-width="3" stroke-linecap="round" stroke-linejoin="round">'+motif_shape+'</g></svg>')
	var image:=Image.new()
	if image.load_svg_from_string(svg)!=OK: return null
	var texture:=ImageTexture.create_from_image(image)
	# Bounded cosmetic cache; already visible controls retain their texture.
	if _identity_banners.size()>=LINK_BANNER_CACHE_LIMIT:
		_identity_banners.erase(_identity_banners.keys()[0])
	_identity_banners[key]=texture
	return texture

static func _identity_card(parent: Control,accent: Color,ratio: float=1.0) -> VBoxContainer:
	var body:=panel(parent,Color("#141d31"),ratio)
	var frame:=body.get_parent() as PanelContainer
	var skin:=style(Color("#141d31"),accent.darkened(0.55))
	skin.border_width_top=2
	frame.add_theme_stylebox_override("panel",skin)
	return body

# Platform cards have their own surface, masthead and action treatment.
static func _platform_card(parent: Control,site: String,title: String,subtitle: String,accent: Color,bg: Color) -> VBoxContainer:
	var body := panel(parent,bg)
	var frame := body.get_parent() as PanelContainer
	frame.name="LinkPlatform_"+site
	# Each platform ends at its own content, even beside a taller card.
	frame.size_flags_vertical=Control.SIZE_SHRINK_BEGIN
	var skin := style(bg,accent.darkened(0.65))
	skin.border_width_top=3
	skin.content_margin_left=15
	skin.content_margin_right=15
	skin.content_margin_top=12
	skin.content_margin_bottom=12
	skin.shadow_color=Color(0,0,0,0.22)
	skin.shadow_size=4
	skin.shadow_offset=Vector2(0,2)
	frame.add_theme_stylebox_override("panel",skin)
	body.add_theme_constant_override("separation",8)
	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation",10)
	body.add_child(header)
	var mark := TextureRect.new()
	mark.texture=preload("res://scripts/browser_site_art.gd").icon(site)
	mark.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	mark.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	mark.custom_minimum_size=Vector2(40,40)
	mark.mouse_filter=Control.MOUSE_FILTER_IGNORE
	header.add_child(mark)
	var titles := VBoxContainer.new()
	titles.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	titles.add_theme_constant_override("separation",1)
	header.add_child(titles)
	label(titles,title,20,accent)
	label(titles,subtitle,11,MUTED)
	var rule := ColorRect.new()
	rule.color=accent.darkened(0.62)
	rule.custom_minimum_size.y=1
	rule.mouse_filter=Control.MOUSE_FILTER_IGNORE
	body.add_child(rule)
	return body

# Small graphite tiles belong to the FACEIT card, not the surrounding LINK theme.
static func _faceit_tile(parent: Control,caption: String,value: String,tint: Color) -> void:
	var tile := panel(parent,Color("#222222"))
	var skin := style(Color("#222222"),Color("#3b3b3b"))
	skin.set_corner_radius_all(6)
	skin.set_content_margin_all(7)
	skin.border_width_left=2
	skin.border_color=Color("#3b3b3b").lerp(tint,0.35)
	tile.get_parent().add_theme_stylebox_override("panel",skin)
	tile.add_theme_constant_override("separation",1)
	label(tile,caption,11,Color("#b0b0b0"))
	label(tile,value,20,tint)

static func _faceit_delta(value: Variant) -> String:
	if value==null: return "—"
	return ("+" if int(value)>0 else "")+str(int(value))

static func _faceit_match_preview(ui,parent: Control,entry: Dictionary) -> void:
	var has_result := entry.get("won") is bool
	var won := bool(entry.get("won",false))
	var score := str(entry.get("score",""))
	var scores := score.split(":")
	var draw := scores.size()==2 and scores[0].is_valid_int() and scores[1].is_valid_int() and int(scores[0])==int(scores[1])
	var tint := Color("#83d5a5") if has_result and won else Color("#ed8585") if has_result and not draw else Color("#b0b0b0")
	var tile := panel(parent,Color("#1c1c1c"))
	var skin := style(Color("#1c1c1c"),Color("#343434").lerp(tint,0.35))
	skin.set_corner_radius_all(6)
	skin.set_content_margin_all(7)
	skin.border_width_left=3
	tile.get_parent().add_theme_stylebox_override("panel",skin)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation",6)
	tile.add_child(top)
	var map_name := str(entry.get("map",""))
	if not map_name.is_empty():
		top.add_child(Art.view(Art.map_art(map_name),Vector2(45,28)))
	var name := label(top,map_name.capitalize() if not map_name.is_empty() else "—",14,INK)
	name.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	name.autowrap_mode=TextServer.AUTOWRAP_OFF
	name.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
	var outcome := "D" if draw else ("W" if won else "L") if has_result else "—"
	label(top,outcome+"  "+(score if not score.is_empty() else "—"),14,tint)
	var delta: Variant=preload("res://scripts/faceit_recent_stats.gd").last_match_delta(entry)
	var delta_tint := Color("#83d5a5") if delta!=null and int(delta)>0 else Color("#ed8585") if delta!=null and int(delta)<0 else Color("#b0b0b0")
	label(top,_faceit_delta(delta),15,delta_tint)
	var recent := preload("res://scripts/faceit_recent_stats.gd").stats({"history":[entry]})
	var details := HFlowContainer.new()
	details.add_theme_constant_override("h_separation",12)
	tile.add_child(details)
	label(details,"K/D  %d/%d"%[int(recent["kills"]),int(recent["deaths"])] if int(recent["count"])>0 else "K/D  —",12,INK)
	label(details,"ADR  %.0f"%float(recent["adr"]) if float(recent["adr"])>=0 else "ADR  —",12,INK)
	label(details,"RTG  %.2f"%float(recent["rating"]) if float(recent["rating"])>=0 else "RTG  —",12,INK)
	if int(entry.get("day",0))>0 and not bool(entry.get("generated_history",false)):
		label(details,preload("res://scripts/career_calendar.gd").date_text(int(entry["day"])),11,Color("#a9a9a9"))

static func _faceit_microstats(ui,body: Control,profile: Dictionary,peak: int,baseline: int=0) -> void:
	var accent := Color("#ff864b")
	var recent_stats = preload("res://scripts/faceit_recent_stats.gd")
	var day := int(ui.career.get("day",1))
	var period := Rules.season_period(day)
	var season_max: int=recent_stats.season_peak(profile,period,(period-1)*Rules.SEASON_DAYS+1,day,baseline)
	var recent: Dictionary=recent_stats.stats(profile)
	var count := int(recent.get("count",0))
	var history: Array=profile.get("history",[]) if profile.get("history",[]) is Array else []
	var latest: Array=[]
	for i in range(history.size()-1,-1,-1):
		var raw: Variant=history[i]
		if not raw is Dictionary or str(raw.get("map","")).is_empty(): continue
		latest.append(raw)
		if latest.size()==2: break
	var delta_sum := 0
	var known := 0
	for entry in latest:
		var delta: Variant=recent_stats.last_match_delta(entry)
		if delta==null: continue
		known+=1
		delta_sum+=int(delta)
	var metrics := GridContainer.new()
	metrics.columns=2
	metrics.add_theme_constant_override("h_separation",5)
	metrics.add_theme_constant_override("v_separation",5)
	body.add_child(metrics)
	_faceit_tile(metrics,loc(ui,"ПИК СЕЗОНА · ЗАПИСАННЫЙ","SEASON PEAK · RECORDED"),str(season_max) if season_max>=100 else "—",accent)
	_faceit_tile(metrics,loc(ui,"МАКС. ELO ЗА КАРЬЕРУ","ALL-TIME PEAK"),str(peak) if peak>=100 else "—",INK)
	_faceit_tile(metrics,loc(ui,"ELO · ПОСЛЕДНИЕ %d","ELO · LAST %d")%latest.size(),_faceit_delta(delta_sum) if known>0 and known==latest.size() else "—",Color("#83d5a5") if known>0 and known==latest.size() and delta_sum>0 else Color("#ed8585") if known>0 and known==latest.size() and delta_sum<0 else INK)
	_faceit_tile(metrics,loc(ui,"ПОБЕДЫ · %d МАТЧ.","WIN RATE · %d MATCHES")%count,"%.0f%%"%float(recent["winrate"]) if count>0 else "—",Color("#83d5a5") if count>0 and float(recent["winrate"])>=50.0 else INK)
	label(body,loc(ui,"ПОСЛЕДНИЕ МАТЧИ · %d/20","RECENT MATCHES · %d/20")%count,11,Color("#b0b0b0"))
	var values := HFlowContainer.new()
	values.add_theme_constant_override("h_separation",12)
	body.add_child(values)
	for entry in [["K/D","%.2f"%float(recent["kd"]) if bool(recent["kd_available"]) else "—"],["ADR","%.0f"%float(recent["adr"]) if float(recent["adr"])>=0 else "—"],["RTG","%.2f"%float(recent["rating"]) if float(recent["rating"])>=0 else "—"],["K/R","%.2f"%float(recent["kr"]) if bool(recent["kr_available"]) else "—"]]:
		label(values,str(entry[0])+" "+str(entry[1]),13,INK)
	var form := HFlowContainer.new()
	form.add_theme_constant_override("h_separation",4)
	body.add_child(form)
	for entry in history.slice(maxi(0,history.size()-5)):
		if not entry is Dictionary or not entry.get("won") is bool: continue
		chip(form,"W" if bool(entry["won"]) else "L",Color("#83d5a5") if bool(entry["won"]) else Color("#ed8585"))
	label(body,loc(ui,"ПОСЛЕДНИЕ 2 МАТЧА","LAST 2 MATCHES"),12,accent)
	if latest.is_empty():
		label(body,loc(ui,"История матчей пока недоступна","No match history available yet"),13,MUTED)
	else:
		for entry in latest: _faceit_match_preview(ui,body,entry)

static func _platform_action(ui,body: Control,title: String,callback: Callable,accent: Color) -> void:
	var action := button(ui,body,title,callback,accent,true)
	action.custom_minimum_size.y=40
	action.add_theme_stylebox_override("normal",style(accent.darkened(0.83),accent.darkened(0.42)))
	action.add_theme_stylebox_override("hover",style(accent.darkened(0.69),accent))

static func _identity_metric(parent: Control,caption: String,value: String,accent: Color) -> Label:
	var tile:=_identity_card(parent,accent)
	label(tile,caption,11,MUTED)
	return label(tile,value,24,accent)

static func _identity_account(ui,parent: Control,slot: String,account: Dictionary,registered: bool) -> void:
	var c: Dictionary=ui.career
	var accent:=Color("#ff9454")
	var eligible:=_link_eligible(c,slot)
	var connected:=_link_connected(c,slot)
	var active: bool=ui._faceit_can_resume() and Accounts.active_id(c)==slot
	var uid:=str(account.get("account_uid",""))
	var card:=_identity_card(parent,accent if connected else PURPLE.darkened(0.35))
	card.name="LinkFaceitAccount_"+slot
	var row:=HBoxContainer.new()
	row.add_theme_constant_override("separation",10)
	card.add_child(row)
	row.add_child(LinkVisuals.avatar(Art.account_avatar(c,"you",slot),58))
	var info:=VBoxContainer.new()
	info.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	row.add_child(info)
	label(info,"FACEIT  /  CS2",11,accent)
	var nickname:=label(info,str(account.get("name","—")),19)
	nickname.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
	var elo: Variant=Accounts.value(c,slot,"elo",null)
	var matches: Variant=Accounts.value(c,slot,"matches",null)
	var stats:=HBoxContainer.new()
	info.add_child(stats)
	if elo is int or elo is float:
		if int(elo)>=100:
			var badge=load("res://scripts/faceit_level_badge.gd")
			stats.add_child(badge.make(int(elo),ui.ui_language=="ru",24.0))
	label(stats,(str(int(elo))+" ELO" if elo is int or elo is float else "— ELO")+"  ·  "+(str(int(matches)) if matches is int or matches is float else "—")+" "+loc(ui,"матчей","matches"),12,MUTED)
	if connected:
		var account_history: Variant=Accounts.value(c,slot,"history",[])
		var account_peak: Variant=Accounts.value(c,slot,"peak_elo",0)
		var season: Dictionary=Accounts.value(c,slot,"faceit_season",{})
		var archive: Variant=Accounts.value(c,slot,"match_archive",[])
		var live_history: Variant=Accounts.value(c,slot,"faceit_history",[])
		if account_history is Array and account_history.is_empty() and live_history is Array: account_history=live_history
		_faceit_microstats(ui,card,{"history":account_history,"match_archive":archive,"elo":elo if elo!=null else 0},maxi(int(account_peak) if account_peak is int or account_peak is float else 0,int(elo) if elo is int or elo is float else 0),int(season.get("own_start",0)) if int(season.get("number",0))==Rules.season_number(c) else 0)
	var status:=HFlowContainer.new()
	status.add_theme_constant_override("h_separation",5)
	card.add_child(status)
	chip(status,loc(ui,"ПРИВЯЗАН","CONNECTED") if connected else loc(ui,"НЕ ПРИВЯЗАН","NOT CONNECTED"),CYAN if connected else MUTED)
	if active: chip(status,loc(ui,"ВХОД ВЫПОЛНЕН","SIGNED IN"),Color("#8cdfaf"))
	var published := connected and LinkConnections.own_public(account)
	if connected: chip(status,loc(ui,"ПУБЛИЧНО","PUBLIC") if published else loc(ui,"ПРИВАТНО","PRIVATE"),CYAN if published else PURPLE)
	var wins: Variant=Accounts.value(c,slot,"wins",null)
	var losses: Variant=Accounts.value(c,slot,"losses",null)
	if (wins is int or wins is float) and (losses is int or losses is float) and float(wins)>=0.0 and float(losses)>=0.0 and float(wins)+float(losses)>0.0:
		var ratio: float=float(wins)/(float(wins)+float(losses))
		var result:=HBoxContainer.new()
		card.add_child(result)
		var count:=label(result,loc(ui,"%d побед · %d поражений","%d wins · %d losses")%[int(wins),int(losses)],11,MUTED)
		count.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		label(result,"%.1f%% WR"%(ratio*100.0),13,CYAN if ratio>=0.5 else RED)
		var track:=ProgressBar.new()
		track.max_value=1.0
		track.step=0.0
		track.value=ratio
		track.show_percentage=false
		track.custom_minimum_size.y=5
		var rail:=style(Color("#283348"),Color("#283348"))
		rail.set_content_margin_all(0)
		rail.set_corner_radius_all(3)
		var fill:=style(CYAN if ratio>=0.5 else RED,CYAN if ratio>=0.5 else RED)
		fill.set_content_margin_all(0)
		fill.set_corner_radius_all(3)
		track.add_theme_stylebox_override("background",rail)
		track.add_theme_stylebox_override("fill",fill)
		card.add_child(track)
	if not eligible:
		label(card,loc(ui,"Привязка недоступна: аккаунт заблокирован для операций, временно передан или владение не подтверждено.","Connection unavailable: account is locked, loaned or ownership is uncertain."),12,MUTED)
	var action:=button(ui,card,loc(ui,"Отвязать аккаунт","Disconnect account") if connected else loc(ui,"Привязать аккаунт","Connect account"),_link_change.bind(ui,slot,uid,not connected),CYAN if connected else PURPLE,not connected and eligible and active and registered)
	action.name="LinkAccountToggle_"+slot
	action.disabled=action.disabled or _link_busy(ui) or (not connected and (not eligible or not registered or not active))
	action.tooltip_text=loc(ui,"Личная привязка. Не публикует связь между аккаунтами.","Private connection. Does not publish account relationships.") if not action.disabled else loc(ui,"Для привязки войди в этот аккаунт FACEIT и создай профиль LINK.","Sign into this FACEIT account and register LINK before connecting.")
	LinkVisuals.decorate(action,"LINK",CYAN if connected else PURPLE,18)
	if connected:
		var visibility := button(ui,card,loc(ui,"Скрыть связь с LINK","Hide LINK connection") if published else loc(ui,"Показывать LINK в FACEIT","Show LINK on FACEIT"),_link_publish.bind(ui,slot,uid,not published),PURPLE)
		visibility.name="LinkAccountVisibility_"+slot
		visibility.disabled=visibility.disabled or _link_busy(ui) or (not published and (not active or not registered or not eligible))
		visibility.tooltip_text=loc(ui,"Публичная связь раскрывает только этот аккаунт. Остальные связи остаются приватными.","A public connection reveals only this account. Other connections remain private.")
	if active and eligible:
		var open_profile:=button(ui,card,loc(ui,"Открыть профиль FACEIT ↗","Open FACEIT profile ↗"),Callable(ui,"_open_profile").bind("you","FACEIT"),accent)
		open_profile.disabled=open_profile.disabled or _link_busy(ui)

# Read only the public primary account and the canonical person, never an alias.
# The current viewer explicitly chooses which owned account to disclose to
# the already opened LINK person. No FACEIT friendship is inferred.
static func _share_account(ui,slot: String,uid: String,recipient: String,disclose: bool) -> void:
	if _link_busy(ui) or ui.active_page!="SOCIAL" or ui.social_tab!="LINK_PROFILE" or str(ui.get_meta("link_public_identity","you"))!=recipient: return
	if disclose and not ui._faceit_can_resume(): return
	if LinkConnections.share_own(ui.career,slot,uid,recipient,disclose):
		ui._save_faceit_social()

static func _disclosure_card(ui,parent: Control,recipient: String,nickname: String) -> void:
	var c: Dictionary=ui.career
	var state := Accounts.state(c)
	var recipient_uid := LinkConnections.recipient_uid(c,recipient)
	if recipient_uid.is_empty(): return
	var box: VBoxContainer=null
	for slot in state["own"]:
		var account: Dictionary=state["own"][slot]
		var uid := str(account.get("account_uid",""))
		var grants: Variant=account.get("link_disclosure",{})
		var shared: bool=grants is Dictionary and grants.get(recipient_uid)==uid
		var can_share := str(state.get("active",""))==str(slot) and bool(state.get("signed_in",false)) and _link_connected(c,str(slot))
		if not shared and not can_share: continue
		if box==null:
			box=_identity_card(parent,PURPLE)
			box.name="LinkSelectiveDisclosure"
			label(box,loc(ui,"Выборочное раскрытие","Selective disclosure"),18,INK)
			label(box,loc(ui,"Разреши только этому пользователю увидеть связь с выбранным FACEIT-аккаунтом. Остальные связи не публикуются.","Allow only this LINK user to see the selected FACEIT connection. Other accounts stay private."),13,MUTED)
		var caption := str(account.get("name","FACEIT"))
		var action := button(ui,box,loc(ui,"Отозвать доступ: ","Revoke access: ")+caption if shared else loc(ui,"Раскрыть для ","Share with ")+nickname+" · "+caption,_share_account.bind(ui,str(slot),uid,recipient,not shared),PURPLE)
		action.name="LinkDisclosure_"+str(slot)
		action.disabled=action.disabled or _link_busy(ui) or (not shared and not can_share)

# A private acknowledgement is a social event, not an access toggle.
static func _acknowledge_disclosure(ui,subject: String,slot: String,uid: String) -> void:
	if _link_busy(ui) or ui.active_page!="SOCIAL" or ui.faceit_workspace or ui.social_tab!="LINK_PROFILE" or str(ui.get_meta("link_public_identity","you"))!=subject: return
	if DisclosureMemory.acknowledge(ui.career,"you",subject,slot,uid):
		ui._save_faceit_social()
	else:
		ui._show_page("SOCIAL")

static func _disclosure_memory_action(ui,parent: Control,subject: String,slot: String,uid: String,history: Dictionary) -> void:
	if not DisclosureMemory.current_grant(ui.career,"you",subject,slot,uid): return
	if history.has(uid):
		chip(parent,loc(ui,"ЛИЧНОЕ РАСКРЫТИЕ · ДЕНЬ %d","PRIVATE DISCLOSURE · DAY %d")%int(history[uid]),CYAN)
		return
	var action := button(ui,parent,loc(ui,"Запомнить личное раскрытие","Remember private disclosure"),_acknowledge_disclosure.bind(ui,subject,slot,uid),PURPLE)
	action.name="LinkRememberDisclosure_"+slot
	action.disabled=action.disabled or _link_busy(ui)
	action.tooltip_text=loc(ui,"Сохранить факт, что ты узнал об этой связи. Это не публикует аккаунт и не создаёт дружбу.","Remember that you learned this connection. This does not publish the account or create a friendship.")

static func public_identity_name(person: Dictionary) -> String:
	return LinkIdentity.npc_name(person)

# Public identity hub: never disclose hidden FACEIT aliases or private connections.
# Cosmetic defaults are tied to the stable LINK person, never a FACEIT slot,
# account nickname, hidden personality attribute or simulation RNG.
static func _npc_profile_look(person: Dictionary,id: String) -> Vector2i:
	var appearance := LinkIdentity.appearance(person,id)
	return Vector2i(int(appearance["accent"]),int(appearance["banner"]))

# Public highlights are facts, not invented personality traits or presence.
static func _identity_highlights(ui,parent: Control,id: String) -> void:
	var c: Dictionary=ui.career
	var honors: Dictionary=c.get("annual_awards",{}).get("honors",{}).get(id,{})
	var aim: Dictionary=c.get("aim_hub",{})
	var duels: Dictionary=aim if id=="you" else aim.get("npc_stats",{}).get(id,{})
	var items: Array=[]
	for entry in [["HLTV #1",honors.get("number_one",0),Color("#efc36c")],["HLTV TOP 20",honors.get("top20",0),Color("#79b5e8")],["MVP",honors.get("mvps",0),Color("#eaa1cb")],[loc(ui,"Титулы PRO","PRO titles"),honors.get("titles",0),Color("#efc36c")],[loc(ui,"Кубки AIM","AIM cups"),duels.get("titles" if id=="you" else "cup_titles",0),PURPLE]]:
		if (entry[1] is int or entry[1] is float) and is_finite(float(entry[1])) and int(entry[1])>0: items.append(entry)
	if items.is_empty(): return
	var highlights := HFlowContainer.new()
	highlights.name="LinkPublicHighlights"
	highlights.add_theme_constant_override("h_separation",6)
	highlights.add_theme_constant_override("v_separation",5)
	parent.add_child(highlights)
	for entry in items.slice(0,3):
		chip(highlights,str(entry[0])+" · ×"+str(int(entry[1])),entry[2])

static func public_identity(ui,parent: Control,id: String) -> void:
	if id.begins_with("npc_alt_"): return
	var p := World.profile(ui.career,id)
	if p.is_empty() or bool(p.get("is_alias",false)): return
	var person := Accounts.owner(ui.career,id)
	if person.is_empty(): person=p
	if bool(person.get("is_alias",false)): return
	if str(ui.get_meta("news_link_return",""))==id:
		button(ui,parent,loc(ui,"← К новостям","← Back to news"),func():
			ui.remove_meta("news_link_return")
			ui.remove_meta("link_public_identity")
			ui._open_career_page("NEWS"),PURPLE)
	elif str(ui.get_meta("character_platform_return_LINK",{}).get("id",""))==id:
		button(ui,parent,loc(ui,"← Назад","← Back"),func(): ui._return_from_character_platform("LINK",id),PURPLE)
	elif str(ui.get_meta("link_identity_origin",{}).get("id",""))==id:
		button(ui,parent,loc(ui,"← К переписке","← Back to conversation"),func(): ui._back_from_link_identity(id),PURPLE)
	else:
		button(ui,parent,loc(ui,"← Мой LINK","← My LINK"),func(): ui._set_social_tab("LINK_PROFILE"),PURPLE)
	var look := _npc_profile_look(person,id)
	var accent: Color=LINK_ACCENTS[look.x]
	var hero := _identity_card(parent,accent)
	var appearance := LinkIdentity.appearance(person,id)
	var motif_index := int(appearance["motif"])
	var banner := Art.view(_identity_banner(look.x,look.y,motif_index),Vector2(0,125))
	banner.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	banner.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_COVERED
	hero.add_child(banner)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation",14)
	hero.add_child(top)
	var avatar_frame := PanelContainer.new()
	avatar_frame.size_flags_horizontal=Control.SIZE_SHRINK_BEGIN
	avatar_frame.size_flags_vertical=Control.SIZE_SHRINK_CENTER
	var avatar_skin := style(Color("#151b28"),accent)
	avatar_skin.set_content_margin_all(3)
	avatar_skin.set_corner_radius_all(13)
	avatar_frame.add_theme_stylebox_override("panel",avatar_skin)
	top.add_child(avatar_frame)
	avatar_frame.add_child(LinkVisuals.avatar(Art.avatar(id),84))
	var info := VBoxContainer.new()
	info.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	top.add_child(info)
	label(info,"LINK / PLAYER IDENTITY",12,accent)
	var nickname := public_identity_name(person)
	if nickname.is_empty(): nickname=loc(ui,"Неизвестный игрок","Unknown player")
	var public_name := label(info,nickname,30,INK)
	public_name.name="LinkPublicNickname"
	public_name.autowrap_mode=TextServer.AUTOWRAP_OFF
	public_name.clip_text=true
	public_name.custom_minimum_size.y=38
	public_name.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	public_name.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
	public_name.tooltip_text=nickname
	public_name.mouse_filter=Control.MOUSE_FILTER_PASS
	label(info,loc(ui,"Единый профиль личности","Unified player identity"),14,MUTED)
	var status_api = preload("res://scripts/link_profile_status.gd")
	var live_bio := status_api.current(person,id,int(ui.career.get("day",1)))
	# Share the public-ownership check across the current card and history.
	var public_uid := ""
	if LinkConnections.public_npc(ui.career,p): public_uid=LinkConnections.primary_uid(p)
	if not live_bio.is_empty() and status_api.visible_status(live_bio,public_uid):
		var quote := panel(hero,Color("#151d2b"))
		var quote_skin := style(Color("#151d2b"),accent.darkened(0.55))
		quote_skin.border_width_left=3
		quote.get_parent().add_theme_stylebox_override("panel",quote_skin)
		label(quote,loc(ui,"О СЕБЕ","ABOUT ME"),12,accent)
		var status_text := label(quote,str(live_bio.get("ru" if ui.ui_language=="ru" else "en","")),16,INK)
		status_text.name="LinkNpcLiveBio"
		var bio_calendar = preload("res://scripts/career_calendar.gd")
		var bio_detail := str(live_bio.get("detail",""))
		label(quote,loc(ui,"Обновлено","Updated")+" · "+bio_calendar.date_text(int(live_bio["day"]))+(" · "+bio_detail if not bio_detail.is_empty() else ""),12,MUTED)
		chip(quote,_bio_topic_label(ui,str(live_bio["topic"])),accent)
	else:
		label(hero,loc(ui,"Описание пока не добавлено.","No profile description yet."),12,MUTED)
	var updated := int(appearance.get("updated",0))
	if updated>0 and updated<=int(ui.career.get("day",1)):
		var calendar = preload("res://scripts/career_calendar.gd")
		label(info,loc(ui,"Оформление обновлено","Appearance updated")+" · "+calendar.date_text(updated),12,accent)
		var reason := str(appearance.get("reason",""))
		if reason=="AWARD": label(info,loc(ui,"После нового карьерного достижения","After a new career achievement"),12,MUTED)
		elif reason=="TEAM": label(info,loc(ui,"После перехода в команду","After joining a team"),12,MUTED)
	if id!="you" and not load("res://scripts/link_private_inbox.gd").author(ui.career,id,true).is_empty():
		button(ui,hero,loc(ui,"Написать в LINK","Message on LINK"),Callable(ui,"_open_link_dm").bind(id),accent)
	var life: Dictionary=person.get("career_life",{})
	var club := str(life.get("club",""))
	if id=="you": club=str(ui.career.get("pro_career",{}).get("contract",{}).get("tag",""))
	var club_record: Dictionary=Pro.team(club,ui.career) if not club.is_empty() else {}
	var club_display:=str(club_record.get("name",loc(ui,"Неизвестная команда","Unknown team")))
	var facts := _responsive_columns(ui,hero,780.0,8)
	_identity_metric(facts,loc(ui,"КОМАНДА","TEAM"),club_display if not club.is_empty() else loc(ui,"Нет команды","No team"),accent)
	var day:=int(ui.career.get("day",1))
	var language:=str(ui.ui_language)
	var age:=AgeUI.caption(person,day,language)
	var age_value:=_identity_metric(facts,loc(ui,"ВОЗРАСТ","AGE"),age if not age.is_empty() else "—",CYAN)
	age_value.name="LinkPublicAge"
	age_value.tooltip_text=AgeUI.hint(person,day,language)
	age_value.mouse_filter=Control.MOUSE_FILTER_PASS
	var role:=str(person.get("role",""))
	if not role in RoleUI.ROLES: role=str(person.get("preferred_role",""))
	var role_value:=_identity_metric(facts,loc(ui,"РОЛЬ","ROLE"),RoleUI.title(role,language=="ru") if role in RoleUI.ROLES else "—",RoleUI.ink(role))
	role_value.name="LinkPublicRole"
	_identity_highlights(ui,hero,id)
	_disclosure_card(ui,parent,id,nickname)
	var remembered_disclosures := DisclosureMemory.history(ui.career,"you",id)
	if not remembered_disclosures.is_empty():
		var memory := _identity_card(parent,PURPLE)
		memory.name="LinkDisclosureMemory"
		label(memory,loc(ui,"Личная память","Private memory"),18,INK)
		label(memory,loc(ui,"Ранее узнанных связей с FACEIT: %d","Previously learned FACEIT connections: %d")%remembered_disclosures.size(),14,INK)
		label(memory,loc(ui,"Прошлое знание не даёт доступ к скрытым, проданным или отозванным аккаунтам.","Historical knowledge does not grant access to hidden, sold or revoked accounts."),12,MUTED)
	label(parent,loc(ui,"Игровые площадки","Gaming platforms"),22,INK)
	label(parent,loc(ui,"Рейтинги и история каждой площадки учитываются отдельно.","Ratings and history are tracked separately on each platform."),13,MUTED)
	var primary_visible := LinkConnections.npc_visible(ui.career,p,"you")
	var disclosed_alts := LinkConnections.visible_npc_alts(ui.career,id,"you")
	var has_faceit := primary_visible or not disclosed_alts.is_empty()
	# Compact equal-width platform summaries when no FACEIT account is
	# disclosed. Retain the wider match dashboard when there is real data.
	var cards := _responsive_columns(ui,parent,1140.0,10)
	cards.name="LinkPlatformCards"
	var face := _platform_card(cards,"faceit","FACEIT","COMPETITIVE / 5V5",Color("#ff864b"),Color("#181818"))
	var other_modes: Control=cards
	if has_faceit:
		face.get_parent().size_flags_stretch_ratio=1.5
		var stack := VBoxContainer.new()
		stack.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		stack.size_flags_vertical=Control.SIZE_SHRINK_BEGIN
		stack.add_theme_constant_override("separation",10)
		cards.add_child(stack)
		other_modes=stack
	if primary_visible:
		var published := LinkConnections.public_npc(ui.career,p)
		chip(face,loc(ui,"Публичная привязка","Public connection") if published else loc(ui,"Раскрыт вам лично","Shared privately with you"),CYAN if published else PURPLE)
		var face_rating: Variant=p.get("elo",null)
		var rating_row := HBoxContainer.new()
		face.add_child(rating_row)
		if (face_rating is int or face_rating is float) and int(face_rating)>=100:
			rating_row.add_child(load("res://scripts/faceit_level_badge.gd").make(int(face_rating),ui.ui_language=="ru",32.0))
		label(rating_row,"%s ELO"%str(face_rating) if face_rating!=null else "— ELO",26,INK)
		label(face,loc(ui,"Соревновательный аккаунт · 5×5","Competitive account · 5v5"),13,MUTED)
		var peak := int(p.get("peak_elo",0))
		if peak<100 and not p.has("faceit_account_payload"):
			peak=int(p.get("career_life",{}).get("peak_elo",0))
		var season: Dictionary=ui.career.get("faceit_season",{})
		var baseline := int(season.get("npc_start",{}).get(id,0)) if int(season.get("number",0))==Rules.season_number(ui.career) else 0
		_faceit_microstats(ui,face,p,maxi(peak,int(p.get("elo",0))),baseline)
		_platform_action(ui,face,loc(ui,"Открыть FACEIT ↗","Open FACEIT ↗"),Callable(ui,"_faceit_open_platform_profile").bind(id),Color("#ff864b"))
		_disclosure_memory_action(ui,face,id,id,LinkConnections.primary_uid(p),remembered_disclosures)
	if not disclosed_alts.is_empty():
		label(face,loc(ui,"Раскрытые аккаунты","Disclosed accounts"),15,INK)
		for alt in disclosed_alts:
			var account_card := _identity_card(face,Color("#ff864b"))
			var is_public := bool(alt.get("public",false))
			chip(account_card,loc(ui,"Публичный аккаунт","Public account") if is_public else loc(ui,"Раскрыт вам лично","Shared privately with you"),CYAN if is_public else PURPLE)
			label(account_card,str(alt["name"]),19,INK)
			var account_stats := HBoxContainer.new()
			account_card.add_child(account_stats)
			account_stats.add_child(load("res://scripts/faceit_level_badge.gd").make(int(alt["elo"]),ui.ui_language=="ru",28.0))
			label(account_stats,"%d ELO · "%int(alt["elo"])+loc(ui,"%d матчей","%d matches")%int(alt["matches"]),14,INK)
			_platform_action(ui,account_card,loc(ui,"Открыть аккаунт ↗","Open account ↗"),Callable(ui,"_faceit_open_platform_profile").bind(str(alt["slot"]),str(alt["uid"])),Color("#ff864b"))
			_disclosure_memory_action(ui,face,id,str(alt["slot"]),str(alt["uid"]),remembered_disclosures)
	elif not primary_visible:
		_platform_empty(ui,face,loc(ui,"Нет доступной привязки","No visible connection"),loc(ui,"Здесь появятся только публичные или лично раскрытые аккаунты FACEIT.","Only public or personally shared FACEIT accounts appear here."),Color("#ff864b"))
	_mode_connections(ui,other_modes,id,p)
	_achievement_showcase(ui,parent,id,p)
	_career_timeline(ui,parent,id,person)
	_comparison_card(ui,parent,id,p)
	_profile_wall(ui,parent,id,person)
	_appearance_history_card(ui,parent,id,person)
	_ambition_card(ui,parent,id,person,accent)
	_relationship_card(ui,parent,id,accent)
	_congratulations_card(ui,parent,id,person,accent)
	_bio_history_card(ui,parent,id,person,public_uid,accent)
	_activity_feed(ui,parent,id,p)
	_activity_calendar(ui,parent,id,p)
	if LinkConnections.npc_visible(ui.career,p,"you") and Accounts.signed_in(ui.career): _guide_personal(ui,parent,id)
	var bio_data: Dictionary=load("res://scripts/player_bio.gd").describe(p,str(ui.ui_language))
	var bio_text := str(bio_data.get("text","")).strip_edges()
	if not bio_text.is_empty() and str(bio_data.get("kind",""))!="PRIVATE":
		var biography := _identity_card(parent,accent)
		label(biography,loc(ui,"О личности","About the player"),22,INK)
		var historical := str(bio_data.get("kind",""))=="VERIFIED"
		chip(biography,loc(ui,"Историческая справка","Historical background") if historical else loc(ui,"Игровая биография","In-game biography"),accent)
		label(biography,bio_text,14,INK)
		if historical:
			label(biography,loc(ui,"История до начала карьеры не определяет текущую команду в симуляции.","Background history does not determine the current simulated team."),12,MUTED)


# All summaries are read-only views of already recorded mode-specific data.
# Public activity is a bounded projection, not a second persistent event log.
# Dates are real game days; events on the same day have no invented time.
# Public comparison uses one explicit current account per side; independent
# modes remain keyed by person ID. No combined score or hidden skill data.
# Distinct vector emblems are cached by kind, never by player or account.
static var _achievement_icons: Dictionary={}

static func _achievement_icon(kind: String,tint: Color) -> Texture2D:
	if _achievement_icons.has(kind): return _achievement_icons[kind]
	var shape := ""
	match kind:
		"faceit": shape="<path d='M32 13L50 22V42L32 51L14 42V22Z'/><path d='M24 39L32 23L40 39M27 33H37'/>"
		"dm": shape="<path d='M35 13L19 34H30L27 51L46 28H34Z' fill='currentColor' stroke='none'/>"
		"aim_peak": shape="<circle cx='32' cy='32' r='14'/><path d='M32 12V24M32 40V52M12 32H24M40 32H52'/><circle cx='32' cy='32' r='3' fill='currentColor'/>"
		"aim_cup": shape="<path d='M23 18H41V30Q41 40 32 40Q23 40 23 30ZM23 21H16V28Q16 35 25 35M41 21H48V28Q48 35 39 35M32 40V48M23 48H41'/>"
		"pro_title": shape="<path d='M14 24L24 31L32 17L40 31L50 24L44 43H20Z'/><path d='M21 48H43'/>"
		"mvp": shape="<path d='M32 15L37 26L49 28L40 37L42 49L32 43L22 49L24 37L15 28L27 26Z' fill='currentColor' fill-opacity='.25'/>"
		"top20": shape="<path d='M18 45Q7 29 20 17M46 45Q57 29 44 17M15 25L22 28M49 25L42 28M14 36L24 39M50 36L40 39M25 48H39'/><path d='M27 23H32V41M25 41H38'/>"
		"number_one": shape="<path d='M32 13L46 19V37L32 48L18 37V19Z'/><path d='M27 24L33 21V39M26 39H39'/><path d='M23 50L19 55M41 50L45 55'/>"
	if shape.is_empty(): return null
	var hex := "#"+tint.to_html(false)
	var svg := "<svg xmlns='http://www.w3.org/2000/svg' width='128' height='128' viewBox='0 0 64 64'><path d='M32 2L58 17V47L32 62L6 47V17Z' fill='#141a24' stroke='"+hex+"' stroke-opacity='.65'/><path d='M32 6L54 19V45L32 58L10 45V19Z' fill='"+hex+"' fill-opacity='.10'/><g stroke='"+hex+"' stroke-width='2.4' stroke-linejoin='round' stroke-linecap='round' fill='none'>"+shape.replace("currentColor",hex)+"</g></svg>"
	var image := Image.new()
	if image.load_svg_from_string(svg)!=OK: return null
	var texture := ImageTexture.create_from_image(image)
	_achievement_icons[kind]=texture
	return texture

static func _achievement_add(rows: Array,kind: String,caption: String,value: int,detail: String,tint: Color) -> void:
	if value>0: rows.append({"kind":kind,"caption":caption,"value":value,"detail":detail,"tint":tint})

# Read-only public career evidence. Retained history may be incomplete.
static func _career_event(rows: Array,seen: Dictionary,today: int,day: Variant,kind: String,caption: String,detail: String,key: String="") -> void:
	if not (day is int or day is float) or not is_finite(float(day)) or float(day)!=floorf(float(day)) or int(day)<1 or int(day)>today: return
	var token := "%d/%s/%s"%[int(day),kind,key if not key.is_empty() else detail]
	if seen.has(token): return
	seen[token]=true
	rows.append({"day":int(day),"kind":kind,"caption":caption,"detail":detail})

static func _career_timeline_rows(ui,c: Dictionary,id: String,person: Dictionary) -> Array:
	var today := int(c.get("day",1))
	var rows: Array=[]
	var seen := {}
	var destinations := {}
	var market: Array=c.get("club_market",{}).get("news",[])
	for raw in market:
		if not raw is Dictionary or raw.get("id")!=id or not raw.get("kind") in ["SIGN","TRANSFER","RELEASE","RETIREMENT"]: continue
		var origin := str(raw.get("from",""))
		var dest := str(raw.get("to",""))
		var day: Variant=raw.get("day")
		var kind := str(raw["kind"])
		var title := loc(ui,"Трансфер","Transfer") if kind=="TRANSFER" else loc(ui,"Контракт","Contract") if kind=="SIGN" else loc(ui,"Уход из команды","Left team")
		if kind=="RETIREMENT": title=loc(ui,"Завершение карьеры","Retirement")
		var detail := origin+" → "+dest if kind=="TRANSFER" else dest if kind=="SIGN" else origin
		if detail.is_empty(): continue
		_career_event(rows,seen,today,day,"team",title,detail,origin+"/"+dest)
		destinations[str(day)+"/"+("" if dest=="FREE" else dest)]=true
	if id=="you":
		var pro: Dictionary=c.get("pro_career",{})
		for raw in pro.get("transfer_history",[]):
			if not raw is Dictionary: continue
			var origin := str(raw.get("from",""))
			var dest := str(raw.get("to",""))
			if origin.is_empty() or dest.is_empty() or origin==dest: continue
			_career_event(rows,seen,today,raw.get("day"),"team",loc(ui,"Трансфер","Transfer"),origin+" → "+dest,origin+"/"+dest)
			destinations[str(raw.get("day"))+"/"+dest]=true
		var deal: Dictionary=pro.get("contract",{})
		var membership := preload("res://scripts/identity_pro_dossier.gd").membership(c,id)
		var tag := str(deal.get("tag",""))
		if membership.get("status")=="ACTIVE" and membership.get("team")==tag and not destinations.has(str(deal.get("start"))+"/"+tag):
			_career_event(rows,seen,today,deal.get("start"),"team",loc(ui,"Начало текущего контракта","Current contract started"),tag)
	else:
		# Chronicle rows are observations, not proof of the precise signing
		# date. Never interpret a recorded mix as a professional club.
		for raw in person.get("career_chronicle",{}).get("teams",[]):
			if not raw is Array or raw.size()!=2 or not raw[1] is String: continue
			var tag: String=raw[1]
			if tag.begins_with("MIX:") or destinations.has(str(raw[0])+"/"+tag): continue
			_career_event(rows,seen,today,raw[0],"team",loc(ui,"Команда в хронике","Recorded team"),tag if not tag.is_empty() else loc(ui,"Без профессиональной команды","No professional team"))
	# Named titles require actual event participation for the champion club.
	# Archive is bounded; aggregate honors stay in the achievement showcase.
	var events: Array=c.get("tournaments",{}).get("archive",[])
	for raw in events:
		if not raw is Dictionary or not bool(raw.get("finished",false)): continue
		var champion := str(raw.get("champion",""))
		var name := str(raw.get("name",""))
		var start: Variant=raw.get("start")
		if champion.is_empty() or name.is_empty() or not (start is int or start is float): continue
		var played: Dictionary=raw.get("award_players",{}).get(id,{})
		if int(played.get("clubs",{}).get(champion,0))<=0: continue
		_career_event(rows,seen,today,int(start)+3,"title",loc(ui,"Победа в турнире","Tournament victory"),name+" · "+champion,str(raw.get("tier",""))+"/"+str(raw.get("edition",""))+"/"+str(start))
	var awards: Dictionary=c.get("annual_awards",{})
	for bucket in awards.get("active",{}).values()+awards.get("years",{}).values():
		if not bucket is Dictionary: continue
		for raw in bucket.get("events",[]):
			if not raw is Dictionary or raw.get("mvp",{}).get("id")!=id: continue
			_career_event(rows,seen,today,raw.get("day"),"mvp","MVP",str(raw.get("name","")),str(raw.get("key","")))
	# Earliest retained official map is not necessarily the actual debut.
	var first := {}
	var latest := {}
	var evidence = preload("res://scripts/identity_pro_evidence.gd")
	for raw in c.get("pro_stats",{}).get("maps",[]):
		if not raw is Dictionary or not raw.get("rows") is Array: continue
		var day: Variant=raw.get("day")
		if not (day is int or day is float) or int(day)<1 or int(day)>today: continue
		var personal: Array=[]
		for row in raw["rows"]:
			if row is Array and row.size()>=11 and row[0]==id: personal=row
		if personal.is_empty(): continue
		var board: Array=[]
		for row in raw["rows"]:
			if not row is Array or row.size()<11: break
			board.append({"id":row[0],"team":row[2],"rating":row[9]})
		if not evidence.board_valid(board): continue
		var tag := str(raw.get("a" if int(personal[2])==0 else "b",""))
		var detail := tag+" · "+str(raw.get("event",""))+" · "+str(raw.get("map",""))
		var item := {"day":int(day),"detail":detail,"serial":int(raw.get("id",0))}
		if first.is_empty() or item["day"]<first["day"] or (item["day"]==first["day"] and item["serial"]<first["serial"]): first=item
		if latest.is_empty() or item["day"]>latest["day"] or (item["day"]==latest["day"] and item["serial"]>latest["serial"]): latest=item
	if not first.is_empty():
		_career_event(rows,seen,today,first["day"],"map",loc(ui,"Первая сохранённая официальная карта","Earliest retained official map"),first["detail"],str(first["serial"]))
	if not latest.is_empty() and latest!=first:
		_career_event(rows,seen,today,latest["day"],"map",loc(ui,"Последняя официальная карта","Latest official map"),latest["detail"],str(latest["serial"]))
	rows.sort_custom(func(a: Dictionary,b: Dictionary): return int(a["day"])>int(b["day"]) if a["day"]!=b["day"] else str(a["kind"])+str(a["detail"])<str(b["kind"])+str(b["detail"]))
	return rows

static func _career_timeline(ui,parent: Control,id: String,person: Dictionary) -> void:
	if not preload("res://scripts/identity_pro_evidence.gd").person_id(id): return
	var card := _identity_card(parent,Color("#79b5e8"))
	card.name="LinkCareerTimeline"
	label(card,loc(ui,"История карьеры","Career timeline"),22,INK)
	label(card,loc(ui,"Команды, официальные карты и турнирные награды. Только сохранившиеся записи.","Teams, official maps and tournament honors. Retained records only."),13,MUTED)
	var detail := VBoxContainer.new()
	var toggle := button(ui,card,loc(ui,"Открыть хронологию","Open timeline"),func(): pass,Color("#79b5e8"))
	card.add_child(detail)
	detail.hide()
	toggle.pressed.connect(func():
		if detail.visible:
			detail.hide()
			toggle.text=loc(ui,"Открыть хронологию","Open timeline")
			return
		for child in detail.get_children():
			detail.remove_child(child)
			child.queue_free()
		var rows := _career_timeline_rows(ui,ui.career,id,person)
		if rows.is_empty():
			label(detail,loc(ui,"Публичная история пока отсутствует.","No public career history yet."),14,MUTED)
		else:
			var calendar = preload("res://scripts/career_calendar.gd")
			var list := VBoxContainer.new()
			list.add_theme_constant_override("separation",6)
			detail.add_child(list)
			for event in rows.slice(0,40):
				var tint := Color("#efc36c") if event["kind"] in ["title","mvp"] else Color("#79b5e8") if event["kind"]=="map" else CYAN
				var tile := panel(list,Color("#151d2b"))
				var skin := style(Color("#151d2b"),tint.darkened(0.65))
				skin.border_width_left=3
				tile.get_parent().add_theme_stylebox_override("panel",skin)
				var row := HBoxContainer.new()
				row.add_theme_constant_override("separation",10)
				tile.add_child(row)
				var mark := TextureRect.new()
				var emblem := "pro_title" if event["kind"]=="title" else "mvp" if event["kind"]=="mvp" else "top20" if event["kind"]=="map" else "aim_peak"
				mark.texture=_achievement_icon(emblem,Color("#efc36c") if emblem=="pro_title" else Color("#eaa1cb") if emblem=="mvp" else Color("#79b5e8") if emblem=="top20" else PURPLE)
				mark.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
				mark.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
				mark.custom_minimum_size=Vector2(42,42)
				mark.mouse_filter=Control.MOUSE_FILTER_IGNORE
				row.add_child(mark)
				var info := VBoxContainer.new()
				info.size_flags_horizontal=Control.SIZE_EXPAND_FILL
				info.add_theme_constant_override("separation",2)
				row.add_child(info)
				label(info,calendar.date_text(int(event["day"])),12,MUTED)
				label(info,str(event["caption"]),15,tint)
				label(info,str(event["detail"]),14,INK)
			label(detail,loc(ui,"Показано %d из %d сохранённых записей","Showing %d of %d retained entries")%[mini(40,rows.size()),rows.size()],12,MUTED)
		detail.show()
		toggle.text=loc(ui,"Свернуть хронологию","Collapse timeline"))

static func _achievement_showcase(ui,parent: Control,id: String,p: Dictionary) -> void:
	if id.is_empty() or id.begins_with("npc_alt_") or bool(p.get("is_alias",false)): return
	var c: Dictionary=ui.career
	var rows: Array=[]
	var orange := Color("#ff864b")
	var gold := Color("#efc36c")
	# An account peak is not a personal award. Never use a previous holder's
	# person-wide peak or merge separate accounts; show the account nickname.
	if id=="you":
		for slot in c.get("faceit_accounts",{}).get("own",{}):
			var account: Variant=c["faceit_accounts"]["own"][slot]
			if not account is Dictionary or not LinkConnections.own_public(account) or not LinkConnections.own_connected(c,str(slot)): continue
			var peak: Variant=Accounts.value(c,str(slot),"peak_elo",0)
			var played: Variant=Accounts.value(c,str(slot),"matches",0)
			if (peak is int or peak is float) and int(peak)>=100 and (played is int or played is float) and int(played)>0:
				_achievement_add(rows,"faceit",loc(ui,"Пик FACEIT","FACEIT peak"),int(peak),str(account.get("name","FACEIT"))+" · ELO",orange)
	elif LinkConnections.public_npc(c,p):
		var peak: Variant=p.get("peak_elo",p.get("faceit_account_payload",{}).get("peak_elo",0))
		if (peak is int or peak is float) and int(peak)>=100 and int(p.get("matches",0))>0:
			_achievement_add(rows,"faceit",loc(ui,"Пик FACEIT","FACEIT peak"),int(peak),str(p.get("name","FACEIT"))+" · ELO",orange)
	var dm: Dictionary=c.get("cybershoke",{}).get("records",{}).get(id,{})
	if dm.get("id")==id and int(dm.get("combat_version",0))==2 and int(dm.get("day",0))>0 and int(dm.get("day",0))<=int(c.get("day",1)):
		_achievement_add(rows,"dm",loc(ui,"Рекорд DM","DM record"),int(dm.get("k",0)),str(dm.get("map",""))+" · "+str(dm.get("weapon",""))+" · "+loc(ui,"убийств / 15 мин.","kills / 15 min"),CYAN)
	var aim: Dictionary=c.get("aim_hub",{})
	var duels: Dictionary=aim if id=="you" else aim.get("npc_stats",{}).get(id,{})
	if int(duels.get("played",0))>0:
		_achievement_add(rows,"aim_peak",loc(ui,"Пик AIM HUB","AIM HUB peak"),int(duels.get("peak",0)),"ELO · 1×1",PURPLE)
	_achievement_add(rows,"aim_cup",loc(ui,"Кубки AIM HUB","AIM HUB cups"),int(duels.get("titles" if id=="you" else "cup_titles",0)),loc(ui,"Выигранные кубки","Cups won"),PURPLE)
	# Public professional honors already use person IDs, not account slots.
	var honors: Dictionary=c.get("annual_awards",{}).get("honors",{}).get(id,{})
	_achievement_add(rows,"pro_title",loc(ui,"Титулы HLTV / PRO","HLTV / PRO titles"),int(honors.get("titles",0)),loc(ui,"Официальные турниры","Official tournaments"),gold)
	_achievement_add(rows,"mvp","MVP",int(honors.get("mvps",0)),loc(ui,"Награды турниров","Tournament awards"),Color("#eaa1cb"))
	_achievement_add(rows,"top20","HLTV TOP 20",int(honors.get("top20",0)),loc(ui,"Годовой рейтинг","Annual rankings"),Color("#79b5e8"))
	_achievement_add(rows,"number_one","HLTV #1",int(honors.get("number_one",0)),loc(ui,"Лучший игрок года","Player of the year"),gold)
	# Editorial order only: prestigious actual honors first, then account
	# records. Do not rank players or compare unrelated units.
	var priority := ["number_one","pro_title","mvp","top20","aim_cup","dm","aim_peak","faceit"]
	var featured := 0
	if id=="you":
		var config: Variant=c.get("link_channels",{}).get("profile_style",{})
		if config is Dictionary: featured=clampi(int(config.get("showcase",0)),0,4)
	else:
		var person := Accounts.owner(c,id)
		if person.is_empty(): person=p
		featured=int(LinkIdentity.appearance(person,id)["showcase"])
	var groups := [[],["faceit"],["dm"],["aim_cup","aim_peak"],["number_one","pro_title","mvp","top20"]]
	var preferred: Array=groups[featured]
	for kind in preferred: priority.erase(kind)
	priority=preferred+priority
	rows.sort_custom(func(a: Dictionary,b: Dictionary): return priority.find(a["kind"])<priority.find(b["kind"]) if a["kind"]!=b["kind"] else str(a["detail"])<str(b["detail"]))
	var card := _identity_card(parent,gold)
	card.name="LinkAchievementShowcase"
	label(card,loc(ui,"Витрина достижений","Achievement showcase"),22,INK)
	label(card,loc(ui,"Только сохранённые публичные рекорды и награды. Пики ELO относятся к аккаунтам.","Recorded public records and honors only. ELO peaks belong to accounts."),13,MUTED)
	if rows.is_empty():
		label(card,loc(ui,"Пока нет доступных достижений.","No available achievements yet."),14,MUTED)
		return
	var grid := GridContainer.new()
	grid.columns=2
	grid.add_theme_constant_override("h_separation",8)
	grid.add_theme_constant_override("v_separation",8)
	card.add_child(grid)
	for achievement in rows:
		var tint: Color=achievement["tint"]
		var bg := Color("#141a24").lerp(tint,0.07)
		var tile := panel(grid,bg)
		var skin := style(bg,tint.darkened(0.55))
		skin.border_width_top=2
		skin.set_corner_radius_all(8)
		tile.get_parent().add_theme_stylebox_override("panel",skin)
		var mark := TextureRect.new()
		mark.texture=_achievement_icon(str(achievement["kind"]),tint)
		mark.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
		mark.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		mark.custom_minimum_size=Vector2(0,62)
		mark.mouse_filter=Control.MOUSE_FILTER_IGNORE
		tile.add_child(mark)
		var caption := label(tile,str(achievement["caption"]),14,tint)
		caption.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
		var number := label(tile,str(achievement["value"]),26,INK)
		number.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
		var detail := label(tile,str(achievement["detail"]),12,MUTED)
		detail.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	_responsive_grid(card,grid,4,2,720.0)

static func _comparison_ratio(n: int,d: int,scale: float=1.0) -> Variant:
	return float(n)*scale/float(d) if d>0 else null

static func _comparison_faceit(ui,p: Dictionary,allowed: bool) -> Dictionary:
	if not allowed: return {}
	var recent := preload("res://scripts/faceit_recent_stats.gd").stats(p)
	var count := int(recent.get("count",0))
	var elo: Variant=p.get("elo")
	return {"elo":elo if elo is int or elo is float else null,"count":count,"kd":recent["kd"] if bool(recent["kd_available"]) else null,"wr":recent["winrate"] if count>0 else null,"adr":recent["adr"] if float(recent["adr"])>=0 else null}

static func _comparison_dm(c: Dictionary,id: String) -> Dictionary:
	var report := preload("res://scripts/mode_daily_stats.gd").report(c.get("cybershoke",{}),id,int(c.get("day",1)),30)
	var minutes := 0
	var kills := 0
	var deaths := 0
	var hs := 0
	for entry in report["days"].values():
		for row in entry.get("weapons",{}).values():
			if not row is Array or row.size()<4: continue
			minutes+=int(row[0])
			kills+=int(row[1])
			deaths+=int(row[2])
			hs+=int(row[3])
	if minutes<=0: return {}
	return {"minutes":minutes,"kills":kills,"kd":_comparison_ratio(kills,deaths),"hs":_comparison_ratio(hs,kills,100.0),"kpm":_comparison_ratio(kills,minutes)}

static func _comparison_aim(c: Dictionary,p: Dictionary,id: String) -> Dictionary:
	var s: Dictionary=c.get("aim_hub",{})
	var r: Dictionary=s if id=="you" else s.get("npc_stats",{}).get(id,{})
	var played := int(r.get("played",0))
	var rating := int(preload("res://scripts/aim_hub.gd").rating(c,p))
	return {"elo":rating if rating>0 else null,"peak":r.get("peak") if played>0 else null,"played":played,"wr":_comparison_ratio(int(r.get("wins",0)),played,100.0),"titles":int(r.get("titles" if id=="you" else "cup_titles",0))}

static func _comparison_pro(c: Dictionary,id: String) -> Dictionary:
	var report := preload("res://scripts/identity_pro_dossier.gd").build(c,id)
	if report.is_empty(): return {}
	var maps := int(report.get("maps",0))
	return {"maps":maps,"wr":_comparison_ratio(int(report.get("wins",0)),maps,100.0),"rating":report.get("rating") if maps>0 else null,"titles":report.get("honors",{}).get("titles"),"mvps":report.get("honors",{}).get("mvps")}

static func _comparison_value(value: Variant,format: String) -> String:
	if value==null or not (value is int or value is float) or not is_finite(float(value)): return "—"
	return format%value

static func _comparison_section(ui,parent: Control,title: String,period: String,accent: Color,bg: Color,ours: Dictionary,theirs: Dictionary,metrics: Array) -> void:
	var card := _identity_card(parent,accent)
	var skin := style(bg,accent.darkened(0.65))
	skin.border_width_top=2
	card.get_parent().add_theme_stylebox_override("panel",skin)
	label(card,title,19,accent)
	label(card,period,12,MUTED)
	var head := HBoxContainer.new()
	card.add_child(head)
	for caption in [loc(ui,"ПОКАЗАТЕЛЬ","METRIC"),loc(ui,"ВЫ","YOU"),"NPC"]:
		var item := label(head,caption,12,MUTED)
		item.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		if caption!=loc(ui,"ПОКАЗАТЕЛЬ","METRIC"): item.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	for metric in metrics:
		var row := panel(card,bg.lightened(0.035))
		var line := HBoxContainer.new()
		line.add_theme_constant_override("separation",6)
		row.add_child(line)
		var caption := label(line,str(metric[0]),13,MUTED)
		caption.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		var left: Variant=ours.get(metric[1])
		var right: Variant=theirs.get(metric[1])
		var comparable := (left is int or left is float) and (right is int or right is float)
		for index in range(2):
			var value: Variant=left if index==0 else right
			var other: Variant=right if index==0 else left
			var tint := accent if comparable and float(value)>float(other) else INK
			var item := label(line,_comparison_value(value,str(metric[2])),18,tint if value!=null else MUTED)
			item.size_flags_horizontal=Control.SIZE_EXPAND_FILL
			item.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER

static func _comparison_card(ui,parent: Control,id: String,p: Dictionary) -> void:
	if id=="you" or id.is_empty() or id.begins_with("npc_alt_") or bool(p.get("is_alias",false)): return
	var card := _identity_card(parent,PURPLE)
	label(card,loc(ui,"Сравнение игроков","Player comparison"),22,INK)
	label(card,loc(ui,"Сравни свои показатели с этим игроком. Только публичные данные; площадки оцениваются отдельно.","Compare your stats with this player. Public data only; platforms remain separate."),13,MUTED)
	var toggle := button(ui,card,loc(ui,"Сравнить с собой","Compare with me"),func(): pass,PURPLE)
	toggle.name="LinkCompareToggle"
	var detail := VBoxContainer.new()
	detail.add_theme_constant_override("separation",8)
	card.add_child(detail)
	detail.hide()
	toggle.pressed.connect(func():
		if detail.visible:
			detail.hide()
			toggle.text=loc(ui,"Сравнить с собой","Compare with me")
			return
		for child in detail.get_children():
			detail.remove_child(child)
			child.queue_free()
		var c: Dictionary=ui.career
		var own := World.profile(c,"you")
		var slot := Accounts.active_id(c)
		var account: Variant=c.get("faceit_accounts",{}).get("own",{}).get(slot)
		var own_public := account is Dictionary and LinkConnections.own_public(account) and LinkConnections.own_connected(c,slot)
		var npc_public := LinkConnections.public_npc(c,p)
		var face_note := loc(ui,"Текущий аккаунт · последние 20 матчей","Current account · last 20 matches")
		if not own_public or not npc_public:
			face_note+=" · "+loc(ui,"Скрытые аккаунты: —","Hidden accounts: —")
		_comparison_section(ui,detail,"FACEIT",face_note,Color("#ff864b"),Color("#211916"),_comparison_faceit(ui,own,own_public),_comparison_faceit(ui,p,npc_public),[
			["ELO","elo","%d"],[loc(ui,"Матчи в выборке","Sample matches"),"count","%d"],["K/D","kd","%.2f"],["WR","wr","%.1f%%"],["ADR","adr","%.0f"]])
		_comparison_section(ui,detail,"CYBERSHOKE",loc(ui,"Последние 30 игровых дней · записанные тренировки","Last 30 game days · recorded training"),CYAN,Color("#102326"),_comparison_dm(c,"you"),_comparison_dm(c,id),[
			[loc(ui,"Минуты","Minutes"),"minutes","%d"],[loc(ui,"Убийства","Kills"),"kills","%d"],["K/D","kd","%.2f"],["HS%","hs","%.1f%%"],["K/MIN","kpm","%.2f"]])
		_comparison_section(ui,detail,"AIM HUB",loc(ui,"Карьерная статистика дуэлей","Career duel statistics"),PURPLE,Color("#20182d"),_comparison_aim(c,own,"you"),_comparison_aim(c,p,id),[
			["ELO","elo","%d"],[loc(ui,"Макс. ELO","Peak ELO"),"peak","%d"],[loc(ui,"Дуэли","Duels"),"played","%d"],["WR","wr","%.1f%%"],[loc(ui,"Кубки","Cups"),"titles","%d"]])
		_comparison_section(ui,detail,"HLTV / PRO",loc(ui,"Сохранённые официальные карты · награды","Retained official maps · honors"),Color("#79b5e8"),Color("#162332"),_comparison_pro(c,"you"),_comparison_pro(c,id),[
			[loc(ui,"Карты","Maps"),"maps","%d"],["WR","wr","%.1f%%"],["RATING","rating","%.2f"],[loc(ui,"Титулы","Titles"),"titles","%d"],["MVP","mvps","%d"]])
		label(detail,loc(ui,"— означает отсутствие доступных данных. Цвет выделяет большее значение, а не общего победителя.","— means unavailable data. Color highlights a larger value, not an overall winner."),12,MUTED)
		detail.show()
		toggle.text=loc(ui,"Свернуть сравнение","Collapse comparison"))

# A calendar cell summarizes retained public evidence, never offline status.
# Different units stay separate; the combined view counts active platforms.
static func _calendar_credit(days: Dictionary,day: Variant,key: String,amount: int,first: int,today: int) -> void:
	if not (day is int or day is float) or not is_finite(float(day)) or float(day)!=floorf(float(day)) or int(day)<first or int(day)>today or amount<=0: return
	var d := int(day)
	var entry: Dictionary=days.get(d,{})
	entry[key]=int(entry.get(key,0))+amount
	days[d]=entry

static func _calendar_data(c: Dictionary,id: String,p: Dictionary,first: int,today: int) -> Dictionary:
	var days := {}
	var daily = preload("res://scripts/mode_daily_stats.gd")
	for key in ["cybershoke","aim_hub"]:
		var report: Dictionary=daily.report(c.get(key,{}),id,today,90)["days"]
		for stamp in report:
			var entry: Variant=report[stamp]
			if not entry is Dictionary: continue
			if key=="cybershoke":
				var minutes := 0
				for row in entry.get("weapons",{}).values():
					if row is Array and row.size()>=4: minutes+=maxi(0,int(row[0]))
				_calendar_credit(days,int(stamp),"dm",minutes,first,today)
			else:
				_calendar_credit(days,int(stamp),"aim",int(entry.get("played",0)),first,today)
				_calendar_credit(days,int(stamp),"cups",int(entry.get("titles",0)),first,today)
	var histories: Array=[]
	if id=="you":
		for slot in c.get("faceit_accounts",{}).get("own",{}):
			var account: Variant=c["faceit_accounts"]["own"][slot]
			if account is Dictionary and LinkConnections.own_public(account) and LinkConnections.own_connected(c,str(slot)):
				histories.append(Accounts.value(c,str(slot),"history",[]))
	elif LinkConnections.public_npc(c,p):
		histories.append(p.get("history",[]))
	for history in histories:
		if not history is Array: continue
		for row in history:
			if not row is Dictionary or not row.get("won") is bool or bool(row.get("generated_history",false)) or row.has("prehistory_id"): continue
			_calendar_credit(days,row.get("day"),"faceit",1,first,today)
	var serials := {}
	var maps: Array=c.get("pro_stats",{}).get("maps",[])
	for raw in maps:
		if raw is Dictionary and (raw.get("id") is int or raw.get("id") is float):
			var serial := int(raw["id"])
			serials[serial]=int(serials.get(serial,0))+1
	var evidence = preload("res://scripts/identity_pro_evidence.gd")
	for raw in maps:
		if not raw is Dictionary or not raw.get("rows") is Array or int(raw.get("id",0))<=0 or int(serials.get(int(raw.get("id",0)),0))!=1: continue
		var day: Variant=raw.get("day")
		if not (day is int or day is float) or int(day)<first or int(day)>today: continue
		var board: Array=[]
		var played := false
		for row in raw["rows"]:
			if not row is Array or row.size()<11: break
			board.append({"id":row[0],"team":row[2],"rating":row[9]})
			if row[0]==id: played=true
		if played and evidence.board_valid(board): _calendar_credit(days,day,"pro",1,first,today)
	return days

static func _calendar_level(entry: Dictionary,mode: int) -> int:
	match mode:
		1: return mini(4,int(entry.get("faceit",0)))
		2:
			var minutes := int(entry.get("dm",0))
			return mini(4,ceili(float(minutes)/30.0))
		3: return mini(4,maxi(int(entry.get("aim",0)),int(entry.get("cups",0))))
		4: return mini(4,int(entry.get("pro",0)))
	var total := 0
	for key in ["faceit","dm","pro"]:
		total+=int(int(entry.get(key,0))>0)
	total+=int(int(entry.get("aim",0))>0 or int(entry.get("cups",0))>0)
	return total

static func _calendar_detail(ui,day: int,entry: Dictionary) -> String:
	var calendar = preload("res://scripts/career_calendar.gd")
	var date: String=calendar.display_date(day,str(ui.ui_language))
	if entry.is_empty(): return date+" · "+loc(ui,"Нет доступных записей","No available records")
	var parts := PackedStringArray()
	if entry.has("faceit"): parts.append("FACEIT: "+loc(ui,"%d матч.","%d matches")%int(entry["faceit"]))
	if entry.has("dm"): parts.append("DM: "+loc(ui,"%d мин.","%d min")%int(entry["dm"]))
	if entry.has("aim"): parts.append("AIM: "+loc(ui,"%d дуэлей","%d duels")%int(entry["aim"]))
	if entry.has("cups"): parts.append("AIM: "+loc(ui,"%d кубков","%d cups")%int(entry["cups"]))
	if entry.has("pro"): parts.append("HLTV: "+loc(ui,"%d карт","%d maps")%int(entry["pro"]))
	return date+" · "+" / ".join(parts)

static func _calendar_skin(tint: Color,level: int,focused: bool=false) -> StyleBoxFlat:
	var fill := Color("#202735") if level==0 else Color("#161e29").lerp(tint,0.22+0.19*level)
	var skin := style(fill,tint if focused else fill.lightened(0.10))
	skin.set_corner_radius_all(3)
	skin.set_content_margin_all(0)
	if focused:
		skin.draw_center=false
		skin.set_border_width_all(2)
	return skin

static func _activity_calendar(ui,parent: Control,id: String,p: Dictionary) -> void:
	if id.is_empty() or id.begins_with("npc_alt_") or bool(p.get("is_alias",false)): return
	var c: Dictionary=ui.career
	var today := int(c.get("day",1))
	var first := maxi(1,today-89)
	var data := _calendar_data(c,id,p,first,today)
	var card := _identity_card(parent,CYAN)
	card.name="LinkActivityCalendar"
	label(card,loc(ui,"Календарь активности","Activity calendar"),22,INK)
	var calendar = preload("res://scripts/career_calendar.gd")
	var dates = preload("res://scripts/career_dates.gd")
	label(card,calendar.date_text(first)+" — "+calendar.date_text(today)+" · "+loc(ui,"до 90 игровых дней","up to 90 game days"),13,MUTED)
	var filter := OptionButton.new()
	filter.name="LinkActivityCalendarFilter"
	for name in [loc(ui,"Все площадки","All platforms"),"FACEIT","CYBERSHOKE","AIM HUB","HLTV / PRO"]: filter.add_item(name)
	card.add_child(filter)
	var summary := label(card,"",15,INK)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_AUTO
	scroll.vertical_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	card.add_child(scroll)
	var graph := HBoxContainer.new()
	graph.add_theme_constant_override("separation",3)
	scroll.add_child(graph)
	var weekday_labels := VBoxContainer.new()
	weekday_labels.add_theme_constant_override("separation",3)
	graph.add_child(weekday_labels)
	var header := label(weekday_labels,"",12,MUTED)
	header.custom_minimum_size.y=22
	for name in (["Пн","Вт","Ср","Чт","Пт","Сб","Вс"] if ui.ui_language=="ru" else ["M","T","W","T","F","S","S"]):
		var day_label := label(weekday_labels,name,12,MUTED)
		day_label.custom_minimum_size.y=19
		day_label.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	var detail := Label.new()
	detail.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	detail.add_theme_color_override("font_color",INK)
	detail.add_theme_font_size_override("font_size",13)
	var cells := {}
	var start := first-int(dates.weekday(first))
	for week_start in range(start,today+1,7):
		var column := VBoxContainer.new()
		column.add_theme_constant_override("separation",3)
		graph.add_child(column)
		var d: Dictionary=dates.date(maxi(first,week_start))
		var month := str(d["month"]) if week_start==start or int(d["day"])<=7 else ""
		var month_label := label(column,month,12,MUTED)
		month_label.custom_minimum_size=Vector2(19,22)
		month_label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
		for offset in range(7):
			var day := week_start+offset
			if day<first or day>today:
				var blank := Control.new()
				blank.custom_minimum_size=Vector2(19,19)
				column.add_child(blank)
				continue
			var cell := Button.new()
			cell.custom_minimum_size=Vector2(19,19)
			cell.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
			var entry: Dictionary=data.get(day,{})
			var tip := _calendar_detail(ui,day,entry)
			cell.tooltip_text=tip
			cell.pressed.connect(func(): detail.text=tip)
			column.add_child(cell)
			cells[day]=cell
	card.add_child(detail)
	detail.text=_calendar_detail(ui,today,data.get(today,{}))
	var legend := label(card,"",12,MUTED)
	var refresh := func(mode: int):
		var tint: Color=[Color("#69d6a5"),Color("#ff864b"),CYAN,PURPLE,Color("#79b5e8")][mode]
		var active := 0
		for day in cells:
			var cell: Button=cells[day]
			var level := _calendar_level(data.get(day,{}),mode)
			active+=int(level>0)
			cell.add_theme_stylebox_override("normal",_calendar_skin(tint,level))
			cell.add_theme_stylebox_override("hover",_calendar_skin(tint,level))
			cell.add_theme_stylebox_override("pressed",_calendar_skin(tint,level))
			cell.add_theme_stylebox_override("focus",_calendar_skin(tint,level,true))
		summary.text=loc(ui,"Дней с записями: %d / %d","Days with records: %d / %d")%[active,today-first+1]
		var notes := [loc(ui,"Яркость: число площадок (1–4)","Intensity: active platforms (1–4)"),loc(ui,"Яркость: 1–4+ матчей","Intensity: 1–4+ matches"),loc(ui,"Яркость: интервалы по 30 мин., максимум 4","Intensity: 30-min bands, capped at 4"),loc(ui,"Яркость: дуэли или кубки (1–4+)","Intensity: duels or cups (1–4+)"),loc(ui,"Яркость: 1–4+ официальных карт","Intensity: 1–4+ official maps")]
		legend.text=str(notes[mode])+" · "+loc(ui,"Серый: нет доступных записей, не обязательно отдых.","Gray: no available records, not necessarily rest.")
	filter.item_selected.connect(refresh)
	refresh.call(0)

# Public wall posts are stored snapshots, not fabricated match histories.
static func _wall_text(ui,post: Dictionary) -> String:
	if post["kind"]=="TEXT": return str(post["text"])
	var voice := clampi(int(post.get("style",0)),0,2)
	if post["kind"]=="TEAM":
		var team := str(post["team"])
		var variants := [loc(ui,"Новая глава. Теперь в %s.","New chapter. Now with %s."),loc(ui,"Перехожу в %s. Время работать.","Joining %s. Time to work."),loc(ui,"Новый этап карьеры — %s.","Next career chapter — %s.")]
		return str(variants[voice])%team
	var parts := PackedStringArray()
	for item in [["titles",loc(ui,"Титулы","Titles")],["mvps","MVP"],["top20","HLTV TOP 20"]]:
		var count := int(post.get(item[0],0))
		if count>0: parts.append(str(item[1])+" +"+str(count))
	var intros := [loc(ui,"Новый результат в карьере.","A new career milestone."),loc(ui,"Работа продолжается.","The work continues."),loc(ui,"Ещё одна глава.","Another chapter.")]
	return str(intros[voice])+(" · "+" / ".join(parts) if not parts.is_empty() else "")

static func _relationship_peer(ui,parent: Control,row: Dictionary,kind: String,accent: Color) -> void:
	var tile := panel(parent,Color("#151d2b"))
	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation",8)
	tile.add_child(line)
	var peer := str(row["id"])
	line.add_child(LinkVisuals.avatar(Art.avatar("link_player" if peer=="you" else peer),40))
	var info := VBoxContainer.new()
	info.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	line.add_child(info)
	label(info,str(row["name"]),16,INK)
	var together := int(row["together"])
	var against := int(row["against"])
	var day := int(row["last_against"] if kind=="opponents" else row["last_together"])
	if kind=="opponents":
		label(info,loc(ui,"Карт друг против друга","Maps against each other")+" · "+str(against),13,accent)
		label(info,loc(ui,"Победы против него","Wins against peer")+" · "+str(row["against_wins"])+" / "+str(against),12,MUTED)
		if not str(row.get("last_opponent_team","")).is_empty(): label(info,loc(ui,"Последняя команда соперника","Last opposing team")+" · "+str(row["last_opponent_team"]),12,MUTED)
	else:
		label(info,loc(ui,"Совместных карт","Maps together")+" · "+str(together),13,accent)
		var team := str(row.get("current_team",row.get("last_team","")))
		if not team.is_empty(): label(info,team,12,MUTED)
		if together>0:
			label(info,loc(ui,"Победы вместе","Wins together")+" · "+str(row["wins"])+" / "+str(together),12,MUTED)
	if day>0:
		var calendar = preload("res://scripts/career_calendar.gd")
		label(info,loc(ui,"Последняя карта","Last map")+" · "+calendar.date_text(day),12,MUTED)
	if not bool(row.get("active",true)):
		chip(tile,loc(ui,"Завершил карьеру","Retired"),MUTED)
	elif peer=="you":
		chip(tile,loc(ui,"Это ты","You"),accent)
	else:
		button(ui,tile,loc(ui,"Профиль LINK  ›","LINK profile  ›"),Callable(ui,"_open_link_identity").bind(peer),accent)

static func _relationship_card(ui,parent: Control,id: String,accent: Color) -> void:
	var api = preload("res://scripts/link_profile_relationships.gd")
	var card := _identity_card(parent,accent)
	card.name="LinkRelationshipNetwork"
	label(card,loc(ui,"Игровое окружение","Competitive network"),22,INK)
	label(card,loc(ui,"Публичные составы и подтверждённые профессиональные карты. Это не список друзей.","Public rosters and verified professional maps. Not a friends list."),12,MUTED)
	var toggle := button(ui,card,loc(ui,"Посмотреть окружение","Show network"),func(): pass,accent)
	var body := VBoxContainer.new()
	body.add_theme_constant_override("separation",8)
	card.add_child(body)
	body.hide()
	toggle.pressed.connect(func():
		if body.visible:
			body.hide()
			toggle.text=loc(ui,"Посмотреть окружение","Show network")
			return
		if body.get_child_count()==0:
			var network := api.public_network(ui.career,id)
			label(body,loc(ui,"Подтверждённых карт в доступном архиве","Verified maps in retained archive")+" · "+str(network["maps"]),13,MUTED)
			var any := false
			for section in [["teammates",loc(ui,"Текущая команда","Current roster"),Color("#69d6a5")],["former",loc(ui,"Играли в одной команде","Played on the same side"),Color("#79b5e8")],["opponents",loc(ui,"Соперники по матчам","Match opponents"),Color("#efad89")]]:
				var rows: Array=network[section[0]]
				if rows.is_empty(): continue
				any=true
				label(body,section[1],17,section[2])
				for row in rows: _relationship_peer(ui,body,row,str(section[0]),section[2])
			if not any: label(body,loc(ui,"Пока нет подтверждённых публичных связей в PRO.","No verified public PRO connections yet."),14,MUTED)
		body.show()
		toggle.text=loc(ui,"Свернуть окружение","Collapse network"))
	if id=="you": return
	var inbox = preload("res://scripts/link_private_inbox.gd")
	if LinkIdentity.player_author(ui.career.get("link_channels",{})).is_empty(): return
	var contact := api.personal_contact(ui.career,id)
	var personal := panel(card,Color("#151d2b"))
	label(personal,loc(ui,"Ваше знакомство","Your connection"),17,accent)
	label(personal,loc(ui,"Видно только тебе · личный LINK","Only visible to you · personal LINK"),12,MUTED)
	if bool(contact.get("blocked",false)) or bool(contact.get("muted",false)):
		label(personal,loc(ui,"Общение ограничено твоими настройками.","Communication is restricted by your settings."),13,MUTED)
		return
	if bool(contact.get("reciprocal",false)):
		chip(personal,loc(ui,"Взаимное общение","Reciprocal conversation"),Color("#69d6a5"))
	elif int(contact.get("sent_read",0))+int(contact.get("received_read",0))>0:
		chip(personal,loc(ui,"Первый контакт","First contact"),accent)
	else:
		label(personal,loc(ui,"Нет подтверждённой истории общения.","No verified conversation history."),13,MUTED)
	if not contact.is_empty():
		label(personal,loc(ui,"Прочитано твоих сообщений","Your messages read")+" · "+str(contact["sent_read"]),13,MUTED)
		label(personal,loc(ui,"Прочитано тобой","Messages you read")+" · "+str(contact["received_read"]),13,MUTED)
		var stamp := int(contact["last_message_minute"])
		if stamp>=0:
			var calendar = preload("res://scripts/career_calendar.gd")
			label(personal,loc(ui,"Последнее подтверждённое сообщение","Last verified message")+" · "+calendar.date_text(floori(float(stamp)/1440.0)+1),12,MUTED)
	var saved := bool(contact.get("saved",false))
	if saved or not inbox.author(ui.career,id).is_empty():
		button(ui,personal,loc(ui,"Убрать из контактов","Remove contact") if saved else loc(ui,"Сохранить контакт","Save contact"),func():
			if not _link_busy(ui) and inbox.set_contact(ui.career,id,not saved): ui._save_faceit_social(),accent)
		label(personal,loc(ui,"Контакт не означает дружбу или приглашение в команду.","A saved contact does not imply friendship or a team invitation."),12,MUTED)

static func _saved_contacts_card(ui,parent: Control,accent: Color) -> void:
	var api = preload("res://scripts/link_profile_relationships.gd")
	if LinkIdentity.player_author(ui.career.get("link_channels",{})).is_empty(): return
	var card := _identity_card(parent,accent)
	card.name="LinkSavedContacts"
	label(card,loc(ui,"Мои контакты","My contacts"),20,INK)
	label(card,loc(ui,"Личная адресная книга LINK, не список друзей FACEIT.","Private LINK address book, not a FACEIT friends list."),12,MUTED)
	var rows := api.saved_contacts(ui.career)
	if rows.is_empty():
		label(card,loc(ui,"Сохраняй контакты через карточки знакомых.","Save contacts from other profiles."),14,MUTED)
		return
	var toggle := button(ui,card,loc(ui,"Показать контакты","Show contacts")+" · "+str(rows.size()),func(): pass,accent)
	var body := VBoxContainer.new()
	card.add_child(body)
	body.hide()
	var list := VBoxContainer.new()
	body.add_child(list)
	var controls := HBoxContainer.new()
	body.add_child(controls)
	var prev := button(ui,controls,"‹",func(): pass,accent)
	var page_label := label(controls,"",12,MUTED)
	page_label.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	page_label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	var next := button(ui,controls,"›",func(): pass,accent)
	var render_page := func(index: int):
		var pages := maxi(1,ceili(float(rows.size())/8.0))
		var page := clampi(index,0,pages-1)
		body.set_meta("page",page)
		for child in list.get_children():
			list.remove_child(child)
			child.queue_free()
		page_label.text="%d / %d"%[page+1,pages]
		prev.disabled=page==0
		next.disabled=page==pages-1
		for row in rows.slice(page*8,(page+1)*8):
			var peer := str(row["id"])
			var tile := panel(list,Color("#151d2b"))
			var line := HBoxContainer.new()
			tile.add_child(line)
			line.add_child(LinkVisuals.avatar(Art.avatar(peer),36))
			var info := VBoxContainer.new()
			info.size_flags_horizontal=Control.SIZE_EXPAND_FILL
			line.add_child(info)
			label(info,str(row["name"]),15,INK)
			if bool(row["active"]):
				button(ui,tile,loc(ui,"Профиль LINK","LINK profile"),Callable(ui,"_open_link_identity").bind(peer),accent)
			else:
				chip(info,loc(ui,"Завершил карьеру","Retired"),MUTED)
	prev.pressed.connect(func(): render_page.call(int(body.get_meta("page",0))-1))
	next.pressed.connect(func(): render_page.call(int(body.get_meta("page",0))+1))
	toggle.pressed.connect(func():
		if body.visible:
			body.hide()
			toggle.text=loc(ui,"Показать контакты","Show contacts")+" · "+str(rows.size())
			return
		render_page.call(int(body.get_meta("page",0)))
		body.show()
		toggle.text=loc(ui,"Свернуть контакты","Collapse contacts"))

static func _congratulations_card(ui,parent: Control,id: String,person: Dictionary,accent: Color) -> void:
	var api = preload("res://scripts/link_profile_relationships.gd")
	var owner: Dictionary=ui.career.get("link_channels",{}) if id=="you" else person.get(LinkIdentity.FIELD,{})
	if id=="you" and LinkIdentity.player_author(owner).is_empty(): return
	if id!="you" and LinkIdentity.npc_identity(person,id).is_empty(): return
	var rows := api.celebrations(owner,int(ui.career.get("day",1)))
	if rows.is_empty(): return
	var card := _identity_card(parent,accent)
	card.name="LinkPublicCongratulations"
	label(card,loc(ui,"Поздравления","Congratulations"),20,INK)
	label(card,loc(ui,"Публичные сообщения участников выигранных турниров","Public messages from participants in won tournaments"),12,MUTED)
	var toggle := button(ui,card,loc(ui,"Показать поздравления","Show congratulations")+" · "+str(rows.size()),func(): pass,accent)
	var body := VBoxContainer.new()
	body.add_theme_constant_override("separation",6)
	card.add_child(body)
	body.hide()
	toggle.pressed.connect(func():
		if body.visible:
			body.hide()
			toggle.text=loc(ui,"Показать поздравления","Show congratulations")+" · "+str(rows.size())
			return
		if body.get_child_count()==0:
			var calendar = preload("res://scripts/career_calendar.gd")
			for row in rows:
				var tile := panel(body,Color("#151d2b"))
				var head := HBoxContainer.new()
				tile.add_child(head)
				head.add_child(LinkVisuals.avatar(Art.avatar(str(row["author"])),36))
				var info := VBoxContainer.new()
				info.size_flags_horizontal=Control.SIZE_EXPAND_FILL
				head.add_child(info)
				label(info,str(row["author_name"]),15,INK)
				label(info,calendar.date_text(int(row["day"]))+" · "+str(row.get("name","")),12,MUTED)
				chip(tile,"MVP" if bool(row.get("mvp",false)) else loc(ui,"ТИТУЛ","TITLE"),Color("#efc36c"))
				label(tile,api.reaction_text(row,str(ui.ui_language)),15,INK)
		body.show()
		toggle.text=loc(ui,"Свернуть поздравления","Collapse congratulations"))

static func _ambition_label(ui,kind: String) -> String:
	match kind:
		"TOP1": return "HLTV #1"
		"TOP20": return "HLTV TOP 20"
		"TITLES": return loc(ui,"Турнирные титулы","Tournament titles")
		"T1_TITLES": return loc(ui,"Титулы Tier 1","Tier 1 titles")
		"MVP": return "MVP"
		"AIM_CUPS": return loc(ui,"Кубки AIM HUB","AIM HUB cups")
		"AIM_WINS": return loc(ui,"Победы в дуэлях","Duel wins")
		"DM_MINUTES": return loc(ui,"Минуты DM","DM minutes")
		"DM_KILLS": return loc(ui,"Убийства в DM","DM kills")
		"AIM_DUELS": return loc(ui,"Сыгранные дуэли AIM HUB","AIM HUB duels played")
		"TOP5": return "HLTV TOP 5"
		"FACEIT_WINS": return loc(ui,"Победы FACEIT","FACEIT wins")
	return kind

static func _ambition_outcome(ui,row: Dictionary) -> String:
	match str(row.get("outcome","")):
		"ACHIEVED": return loc(ui,"Достигнута","Achieved")
		"RECONSIDERED": return loc(ui,"Пересмотрена","Reconsidered")
		"CHANGED": return loc(ui,"Изменена игроком","Changed by player")
	return ""

static func _ambition_card(ui,parent: Control,id: String,person: Dictionary,accent: Color) -> void:
	var api = preload("res://scripts/link_profile_ambitions.gd")
	var own := id=="you"
	var owner: Dictionary
	if own:
		owner=Channels.state(ui.career)
		if LinkIdentity.player_author(owner).is_empty(): return
	else:
		if LinkIdentity.npc_identity(person,id).is_empty(): return
		owner=person.get(LinkIdentity.FIELD,{})
	var today := int(ui.career.get("day",1))
	var status_api = preload("res://scripts/link_profile_status.gd")
	var goal_evidence := api.faceit_evidence(ui.career,person,id,status_api.faceit_snapshot(ui.career))
	var current := api.view(ui.career,owner,id,today,goal_evidence)
	if not own and current.get("kind")=="FACEIT_WINS" and current.get("account_uid")!=goal_evidence.get("uid"): current={}
	var rows := api.history(owner,today,str(goal_evidence.get("uid","")))
	var card := _identity_card(parent,accent)
	card.name="LinkAmbitionCard"
	label(card,loc(ui,"Карьерная цель","Career ambition"),22,INK)
	label(card,loc(ui,"Личная цель · только реальные результаты","Personal goal · recorded results only"),12,MUTED)
	var calendar = preload("res://scripts/career_calendar.gd")
	if not current.is_empty():
		var tile := panel(card,Color("#151d2b"))
		var skin := style(Color("#151d2b"),accent.darkened(0.55))
		skin.border_width_left=3
		tile.get_parent().add_theme_stylebox_override("panel",skin)
		var progress := int(current["progress"])
		var target := int(current["target"])
		var achieved := progress>=target
		var tint := Color("#69d6a5") if achieved else accent
		label(tile,_ambition_label(ui,str(current["kind"])),19,tint)
		label(tile,loc(ui,"Цель поставлена","Goal set")+" · "+calendar.date_text(int(current["started"])),12,MUTED)
		if current["kind"]=="FACEIT_WINS": label(tile,loc(ui,"Привязано к публичному аккаунту","Bound to public account"),12,Color("#ff864b"))
		if progress>=0:
			label(tile,"%d / %d"%[progress,target],28,tint)
			var bar := ProgressBar.new()
			bar.max_value=target
			bar.value=progress
			bar.show_percentage=false
			bar.custom_minimum_size.y=8
			var track := style(Color("#283243"),Color("#283243"))
			var fill := style(tint,tint)
			track.set_corner_radius_all(4)
			fill.set_corner_radius_all(4)
			bar.add_theme_stylebox_override("background",track)
			bar.add_theme_stylebox_override("fill",fill)
			tile.add_child(bar)
			chip(tile,loc(ui,"ЦЕЛЬ ДОСТИГНУТА","GOAL ACHIEVED") if achieved else loc(ui,"В ПРОЦЕССЕ","IN PROGRESS"),tint)
			label(tile,loc(ui,"Учитываются результаты после постановки цели.","Only results after the goal was set count."),12,MUTED)
			if not achieved and progress>0 and int(current.get("progress_day",0))>=int(current["started"]) and int(current["progress_day"])<=today and not own:
				label(tile,loc(ui,"Последний отмеченный прогресс","Last observed progress")+" · "+calendar.date_text(int(current["progress_day"])),12,MUTED)
		else:
			label(tile,loc(ui,"Прогресс недоступен: исходный счётчик изменился.","Progress unavailable: the source counter changed."),13,MUTED)
	else:
		label(card,loc(ui,"Пока нет поставленной цели.","No goal has been set yet."),14,MUTED)
	if own:
		var kind := OptionButton.new()
		kind.name="LinkAmbitionKind"
		var kinds: Array=api.TARGETS.keys()
		if goal_evidence.is_empty(): kinds.erase("FACEIT_WINS")
		for value in kinds: kind.add_item(_ambition_label(ui,str(value)))
		input_style(kind)
		card.add_child(kind)
		var target_choice := OptionButton.new()
		target_choice.name="LinkAmbitionTarget"
		input_style(target_choice)
		card.add_child(target_choice)
		var refresh_targets := func(index: int):
			target_choice.clear()
			for amount in api.TARGETS[kinds[index]]:
				target_choice.add_item(str(amount))
				target_choice.set_item_metadata(target_choice.item_count-1,amount)
		kind.item_selected.connect(refresh_targets)
		if not current.is_empty():
			kind.select(maxi(0,kinds.find(current["kind"])))
		refresh_targets.call(kind.selected)
		if not current.is_empty():
			for i in range(target_choice.item_count):
				if int(target_choice.get_item_metadata(i))==int(current["target"]): target_choice.select(i)
		var note := label(card,loc(ui,"Новая цель считает только будущие результаты.","New goals count future results only."),12,MUTED)
		if goal_evidence.is_empty(): label(card,loc(ui,"Для цели FACEIT нужен активный публично подключённый аккаунт.","FACEIT goals require an active publicly connected account."),12,MUTED)
		var apply := button(ui,card,loc(ui,"Поставить цель","Set goal"),func(): pass,accent)
		apply.name="LinkAmbitionApply"
		kind.item_selected.connect(func(_index: int):
			apply.set_meta("confirm",false)
			apply.text=loc(ui,"Поставить цель","Set goal"))
		target_choice.item_selected.connect(func(_index: int):
			apply.set_meta("confirm",false)
			apply.text=loc(ui,"Поставить цель","Set goal"))
		apply.pressed.connect(func():
			if _link_busy(ui) or target_choice.selected<0: return
			if not current.is_empty() and not bool(apply.get_meta("confirm",false)):
				apply.set_meta("confirm",true)
				apply.text=loc(ui,"Подтвердить новую цель","Confirm new goal")
				return
			var latest_evidence := api.faceit_evidence(ui.career,person,id,status_api.faceit_snapshot(ui.career))
			if api.set_player(ui.career,owner,str(kinds[kind.selected]),int(target_choice.get_item_metadata(target_choice.selected)),int(ui.career.get("day",1)),latest_evidence):
				ui._save_faceit_social()
			else:
				note.text=loc(ui,"Не удалось изменить цель. Проверь выбранные параметры.","Could not change the goal. Check the selection.")
				apply.set_meta("confirm",false)
				apply.text=loc(ui,"Поставить цель","Set goal"))
	if rows.is_empty(): return
	var toggle := button(ui,card,loc(ui,"Архив целей","Goal archive")+" · "+str(rows.size()),func(): pass,accent)
	var archive := VBoxContainer.new()
	archive.add_theme_constant_override("separation",6)
	card.add_child(archive)
	archive.hide()
	toggle.pressed.connect(func():
		if archive.visible:
			archive.hide()
			toggle.text=loc(ui,"Архив целей","Goal archive")+" · "+str(rows.size())
			return
		if archive.get_child_count()==0:
			for row in rows:
				var entry := panel(archive,Color("#151d2b"))
				var tint := Color("#69d6a5") if row["outcome"]=="ACHIEVED" else MUTED
				label(entry,_ambition_label(ui,str(row["kind"])),15,INK)
				label(entry,"%d / %d · "%[int(row["progress"]),int(row["target"])]+_ambition_outcome(ui,row),14,tint)
				label(entry,calendar.date_text(int(row["started"]))+" — "+calendar.date_text(int(row["ended"])),12,MUTED)
		archive.show()
		toggle.text=loc(ui,"Свернуть архив","Collapse archive"))

static func _bio_topic_label(ui,topic: String) -> String:
	match topic:
		"WIN_MVP": return loc(ui,"Титул + MVP","Title + MVP")
		"WIN": return loc(ui,"Победа в турнире","Tournament victory")
		"LOSS": return loc(ui,"После турнира","After tournament")
		"MVP": return "MVP"
		"TOP1": return "HLTV #1"
		"TOP": return "HLTV TOP 20"
		"TEAM": return loc(ui,"Новая команда","New team")
		"FREE": return loc(ui,"Без клуба","Free agent")
		"FACEIT_UP","FACEIT_DOWN","FACEIT": return "FACEIT"
		"AIM_CUP": return loc(ui,"Кубок AIM HUB","AIM HUB cup")
		"AIM": return "AIM HUB"
		"DM": return "CYBERSHOKE"
		"PRO": return loc(ui,"Командная игра","Team play")
	return loc(ui,"Карьерные цели","Career goals")

static func _bio_history_card(ui,parent: Control,id: String,person: Dictionary,public_uid: String,accent: Color) -> void:
	var status_api = preload("res://scripts/link_profile_status.gd")
	var rows := status_api.history(person,id,int(ui.career.get("day",1)),public_uid)
	if rows.is_empty(): return
	var card := _identity_card(parent,accent)
	card.name="LinkBioHistory"
	label(card,loc(ui,"История описаний","Description history"),19,INK)
	label(card,loc(ui,"Предыдущие сохранённые статусы игрока","Previous saved player statuses"),12,MUTED)
	var toggle := button(ui,card,loc(ui,"Показать архив","Show archive")+" · "+str(rows.size()),func(): pass,accent)
	var list := VBoxContainer.new()
	list.add_theme_constant_override("separation",7)
	card.add_child(list)
	list.hide()
	toggle.pressed.connect(func():
		if list.visible:
			list.hide()
			toggle.text=loc(ui,"Показать архив","Show archive")+" · "+str(rows.size())
			return
		if list.get_child_count()==0:
			var calendar = preload("res://scripts/career_calendar.gd")
			for revision in rows:
				var topic := str(revision["topic"])
				var tint := Color("#efc36c") if topic in ["WIN","WIN_MVP","TOP1","TOP","MVP","AIM_CUP"] else Color("#ff864b") if topic.begins_with("FACEIT") else CYAN if topic=="DM" else accent
				var tile := panel(list,Color("#151d2b"))
				var skin := style(Color("#151d2b"),tint.darkened(0.65))
				skin.border_width_left=3
				tile.get_parent().add_theme_stylebox_override("panel",skin)
				label(tile,calendar.date_text(int(revision["day"])),12,MUTED)
				chip(tile,_bio_topic_label(ui,topic),tint)
				label(tile,str(revision["ru" if ui.ui_language=="ru" else "en"]),15,INK)
				var detail := str(revision.get("detail",""))
				if not detail.is_empty(): label(tile,detail,12,MUTED)
		list.show()
		toggle.text=loc(ui,"Свернуть архив","Collapse archive"))

static func _appearance_history_card(ui,parent: Control,id: String,person: Dictionary) -> void:
	var rows := LinkIdentity.appearance_history(person,id,int(ui.career.get("day",1)))
	if rows.is_empty(): return
	var card := _identity_card(parent,PURPLE)
	label(card,loc(ui,"История оформления","Appearance history"),19,INK)
	var toggle := button(ui,card,loc(ui,"Посмотреть прошлые обложки","View previous covers"),func(): pass,PURPLE)
	var list := VBoxContainer.new()
	list.add_theme_constant_override("separation",7)
	card.add_child(list)
	list.hide()
	toggle.pressed.connect(func():
		if list.visible:
			list.hide()
			toggle.text=loc(ui,"Посмотреть прошлые обложки","View previous covers")
			return
		if list.get_child_count()==0:
			var calendar = preload("res://scripts/career_calendar.gd")
			for revision in rows:
				var tint: Color=LINK_ACCENTS[int(revision["accent"])]
				var tile := panel(list,Color("#151d2b"))
				var art := Art.view(_identity_banner(int(revision["accent"]),int(revision["banner"]),int(revision["motif"])),Vector2(0,82))
				art.size_flags_horizontal=Control.SIZE_EXPAND_FILL
				art.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_COVERED
				tile.add_child(art)
				label(tile,calendar.date_text(int(revision["updated"])),13,tint)
				label(tile,loc(ui,"После карьерного достижения","After a career milestone") if revision["reason"]=="AWARD" else loc(ui,"После перехода в команду","After joining a team"),12,MUTED)
		list.show()
		toggle.text=loc(ui,"Свернуть историю","Collapse history"))

static func _profile_wall(ui,parent: Control,id: String,person: Dictionary) -> void:
	var own := id=="you"
	var owner: Dictionary
	if own:
		owner=Channels.state(ui.career)
		if LinkIdentity.player_author(owner).is_empty(): return
	else:
		if LinkIdentity.npc_identity(person,id).is_empty(): return
		owner=person.get("link_identity",{})
	var today := int(ui.career.get("day",1))
	var card := _identity_card(parent,PURPLE)
	card.name="LinkProfileWall"
	label(card,loc(ui,"Личная страница","Personal wall"),22,INK)
	label(card,loc(ui,"Публичные публикации · отдельно от личной переписки","Public posts · separate from private messages"),13,MUTED)
	var display_name := str(owner.get("nickname","")) if own else public_identity_name(person)
	var page_size := 8
	var rows := LinkIdentity.wall_rows(owner,today)
	var pin := int(owner.get("wall_pinned",0)) if own else 0
	if pin>0:
		for i in range(rows.size()):
			if int(rows[i]["serial"])==pin:
				var pinned: Dictionary=rows.pop_at(i)
				rows.push_front(pinned)
				break
	if own:
		var input := LineEdit.new()
		input.name="LinkWallComposer"
		input.max_length=280
		input.placeholder_text=loc(ui,"Поделиться новостью…","Share an update…")
		input_style(input)
		card.add_child(input)
		var status := label(card,"",12,MUTED)
		var publish := button(ui,card,loc(ui,"Опубликовать","Publish"),func():
			if _link_busy(ui): return
			if LinkIdentity.post_player(owner,input.text,int(ui.career.get("day",1))):
				input.clear()
				ui._save_faceit_social()
			else: status.text=loc(ui,"Введите текст публикации (до 280 символов).","Enter a post (up to 280 characters)."),PURPLE,true)
		publish.name="LinkWallPublish"
	if rows.is_empty():
		label(card,loc(ui,"Пока нет публикаций.","No posts yet."),14,MUTED)
		return
	var list := VBoxContainer.new()
	list.add_theme_constant_override("separation",8)
	card.add_child(list)
	var footer := HBoxContainer.new()
	card.add_child(footer)
	var prev := button(ui,footer,"‹",func(): pass,PURPLE)
	var count_label := label(footer,"",12,MUTED)
	count_label.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	count_label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	var next := button(ui,footer,"›",func(): pass,PURPLE)
	var calendar = preload("res://scripts/career_calendar.gd")
	var paint := func(page: int):
		var pages := maxi(1,ceili(float(rows.size())/page_size))
		page=clampi(page,0,pages-1)
		list.set_meta("wall_page",page)
		for child in list.get_children():
			list.remove_child(child)
			child.queue_free()
		count_label.text="%d / %d"%[page+1,pages]
		prev.disabled=page==0
		next.disabled=page==pages-1
		for post in rows.slice(page*page_size,mini(rows.size(),(page+1)*page_size)):
			var serial := int(post["serial"])
			var tint := Color("#efc36c") if post["kind"]=="AWARD" else CYAN if post["kind"]=="TEAM" else PURPLE
			var tile := panel(list,Color("#151d2b"))
			var skin := style(Color("#151d2b"),tint.darkened(0.65))
			skin.border_width_left=3
			tile.get_parent().add_theme_stylebox_override("panel",skin)
			var head := HBoxContainer.new()
			tile.add_child(head)
			head.add_child(LinkVisuals.avatar(Art.avatar("link_player" if own else id),36))
			var info := VBoxContainer.new()
			info.size_flags_horizontal=Control.SIZE_EXPAND_FILL
			head.add_child(info)
			label(info,display_name,14,INK)
			label(info,calendar.date_text(int(post["day"])),12,MUTED)
			if serial==pin: chip(tile,loc(ui,"ЗАКРЕПЛЕНО","PINNED"),Color("#efc36c"))
			if post["kind"]=="AWARD": chip(tile,loc(ui,"КАРЬЕРНОЕ ДОСТИЖЕНИЕ","CAREER MILESTONE"),tint)
			elif post["kind"]=="TEAM": chip(tile,loc(ui,"НОВАЯ КОМАНДА","NEW TEAM"),tint)
			label(tile,_wall_text(ui,post),15,INK)
			if bool(post.get("redesigned",false)):
				label(tile,loc(ui,"Обновил оформление профиля","Updated profile appearance"),12,MUTED)
			if own:
				var actions := HFlowContainer.new()
				tile.add_child(actions)
				button(ui,actions,loc(ui,"Открепить","Unpin") if serial==pin else loc(ui,"Закрепить","Pin"),func():
					if not _link_busy(ui) and LinkIdentity.pin_player(owner,serial,int(ui.career.get("day",1))): ui._save_faceit_social(),PURPLE)
				var remove := button(ui,actions,loc(ui,"Удалить","Delete"),func(): pass,RED)
				remove.pressed.connect(func():
					if _link_busy(ui): return
					if not bool(remove.get_meta("confirmed",false)):
						remove.set_meta("confirmed",true)
						remove.text=loc(ui,"Подтвердить удаление","Confirm deletion")
						return
					if LinkIdentity.delete_player_post(owner,serial): ui._save_faceit_social())
	prev.pressed.connect(func(): paint.call(int(list.get_meta("wall_page",0))-1))
	next.pressed.connect(func(): paint.call(int(list.get_meta("wall_page",0))+1))
	footer.visible=rows.size()>page_size
	paint.call(0)

static func _activity_feed(ui,parent: Control,id: String,p: Dictionary) -> void:
	var c: Dictionary=ui.career
	var today := int(c.get("day",1))
	var events: Array=[]
	var daily = preload("res://scripts/mode_daily_stats.gd")
	var dm: Dictionary=daily.report(c.get("cybershoke",{}),id,today,30)["days"]
	for key in dm:
		var entry: Dictionary=dm[key]
		var minutes := 0
		var kills := 0
		for row in entry.get("weapons",{}).values():
			if row is Array and row.size()>=4:
				minutes+=int(row[0])
				kills+=int(row[1])
		if minutes>0:
			events.append({"day":int(key),"site":"cybershoke","title":loc(ui,"Тренировка DM","DM training"),"detail":loc(ui,"%d мин. · %d убийств","%d min · %d kills")%[minutes,kills]})
	var aim: Dictionary=daily.report(c.get("aim_hub",{}),id,today,30)["days"]
	for key in aim:
		var entry: Dictionary=aim[key]
		var played := int(entry.get("played",0))
		var wins := int(entry.get("wins",0))
		if played>0:
			events.append({"day":int(key),"site":"aim","title":loc(ui,"Дуэли 1×1","1v1 duels"),"detail":loc(ui,"%d дуэлей · %d побед","%d duels · %d wins")%[played,wins]})
		var titles := int(entry.get("titles",0))
		if titles>0:
			events.append({"day":int(key),"site":"aim","title":loc(ui,"Победа в кубке","Cup victory"),"detail":loc(ui,"Кубки: %d","Cups: %d")%titles})
	var histories: Array=[]
	if id=="you":
		var inventory: Dictionary=c.get("faceit_accounts",{}).get("own",{})
		for slot in inventory:
			var account: Variant=inventory[slot]
			if account is Dictionary and LinkConnections.own_public(account) and LinkConnections.own_connected(c,str(slot)):
				histories.append({"name":str(account.get("name","FACEIT")),"rows":Accounts.value(c,str(slot),"history",[])})
	elif LinkConnections.public_npc(c,p):
		histories.append({"name":str(p.get("name","FACEIT")),"rows":p.get("history",[])})
	for account in histories:
		if not account["rows"] is Array: continue
		var by_day := {}
		for raw in account["rows"]:
			if not raw is Dictionary or not raw.get("won") is bool or bool(raw.get("generated_history",false)) or raw.has("prehistory_id"): continue
			var day := int(raw.get("day",0))
			if day<maxi(1,today-29) or day>today: continue
			var item: Array=by_day.get(day,[0,0])
			item[0]+=1
			item[1]+=int(raw["won"])
			by_day[day]=item
		for day in by_day:
			var item: Array=by_day[day]
			events.append({"day":day,"site":"faceit","title":loc(ui,"Матчи FACEIT","FACEIT matches"),"detail":str(account["name"])+" · "+loc(ui,"%d матч. · %d побед","%d matches · %d wins")%[item[0],item[1]]})
	events.sort_custom(func(a: Dictionary,b: Dictionary): return int(a["day"])>int(b["day"]) if a["day"]!=b["day"] else str(a["site"])+str(a["title"])<str(b["site"])+str(b["title"]))
	var card := _identity_card(parent,PURPLE)
	label(card,loc(ui,"Лента активности","Activity feed"),22,INK)
	label(card,loc(ui,"Последние 30 игровых дней · публичные записи","Last 30 game days · public records"),13,MUTED)
	if events.is_empty():
		label(card,loc(ui,"Пока нет доступных событий.","No available activity yet."),14,MUTED)
		return
	var list := VBoxContainer.new()
	list.add_theme_constant_override("separation",6)
	card.add_child(list)
	var art = preload("res://scripts/browser_site_art.gd")
	var calendar = preload("res://scripts/career_calendar.gd")
	var shown := mini(12,events.size())
	for i in range(shown):
		var event: Dictionary=events[i]
		var site := str(event["site"])
		var tint := Color("#ff864b") if site=="faceit" else CYAN if site=="cybershoke" else PURPLE
		var tile := panel(list,Color("#151b29"))
		var skin := style(Color("#151b29"),tint.darkened(0.65))
		skin.border_width_left=3
		tile.get_parent().add_theme_stylebox_override("panel",skin)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation",9)
		tile.add_child(row)
		var mark := TextureRect.new()
		mark.texture=art.icon(site)
		mark.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
		mark.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		mark.custom_minimum_size=Vector2(32,32)
		row.add_child(mark)
		var info := VBoxContainer.new()
		info.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		row.add_child(info)
		label(info,str(event["title"]),15,tint)
		label(info,str(event["detail"]),13,INK)
		label(info,calendar.date_text(int(event["day"])),12,MUTED)
	if events.size()>shown:
		label(card,loc(ui,"Показано %d из %d записей","Showing %d of %d entries")%[shown,events.size()],12,MUTED)

static func _mode_metric_grid(body: Control,values: Array,bg: Color,accent: Color) -> void:
	var grid := GridContainer.new()
	grid.columns=2
	grid.add_theme_constant_override("h_separation",5)
	grid.add_theme_constant_override("v_separation",5)
	body.add_child(grid)
	for entry in values:
		var tile := panel(grid,bg)
		var skin := style(bg,accent.darkened(0.72))
		skin.set_corner_radius_all(7)
		skin.set_content_margin_all(7)
		skin.border_width_left=2
		tile.get_parent().add_theme_stylebox_override("panel",skin)
		tile.get_parent().size_flags_horizontal=Control.SIZE_EXPAND_FILL
		tile.add_theme_constant_override("separation",2)
		label(tile,str(entry[0]),11,MUTED)
		var value := str(entry[1])
		var tint := accent if value!="—" else MUTED
		if str(entry[0])=="Δ ELO" and value!="—":
			tint=Color("#83d5a5") if value.begins_with("+") and value!="+0" else RED if value.begins_with("-") else INK
		var value_label := label(tile,value,20,tint)
		value_label.autowrap_mode=TextServer.AUTOWRAP_OFF
		value_label.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
		value_label.tooltip_text=value
		value_label.mouse_filter=Control.MOUSE_FILTER_PASS
	_responsive_grid(body,grid,3,2,340.0)

static func _dm_recent_metrics(ui,body: Control,id: String) -> void:
	var state: Dictionary=ui.career.get("cybershoke",{})
	var report := preload("res://scripts/mode_daily_stats.gd").report(state,id,int(ui.career.get("day",1)),30)
	var days: Dictionary=report.get("days",{})
	var kills := 0
	var deaths := 0
	var hs := 0
	var minutes := 0
	var best := 0
	var weapons := {}
	for day in days.values():
		for weapon in day.get("weapons",{}):
			var row: Array=day["weapons"][weapon]
			if row.size()<4: continue
			minutes+=int(row[0])
			kills+=int(row[1])
			deaths+=int(row[2])
			hs+=int(row[3])
			weapons[weapon]=int(weapons.get(weapon,0))+int(row[0])
		best=maxi(best,int(day.get("best",{}).get("k",0)))
	var favorite := "—"
	var favorite_minutes := 0
	for weapon in weapons:
		if int(weapons[weapon])>favorite_minutes:
			favorite=str(weapon)
			favorite_minutes=int(weapons[weapon])
	if days.is_empty():
		label(body,loc(ui,"Нет записей за последние 30 дней.","No records in the last 30 days."),12,MUTED)
		return
	label(body,loc(ui,"ПОСЛЕДНИЕ 30 ДНЕЙ · %d дн. с данными","LAST 30 DAYS · %d recorded days")%days.size(),11,MUTED)
	_mode_metric_grid(body,[
		["K/D","%.2f"%(float(kills)/deaths) if deaths>0 else "—"],
		["HS%","%.0f%%"%(100.0*hs/kills) if kills>0 else "—"],
		["K/MIN","%.1f"%(float(kills)/minutes) if minutes>0 else "—"],
		[loc(ui,"МИН.","MIN"),str(minutes) if minutes>0 else "—"],
		[loc(ui,"РЕКОРД 15М","BEST 15M"),str(best) if best>0 else "—"],
		[loc(ui,"ОРУЖИЕ","WEAPON"),favorite]],Color("#153034"),CYAN)

static func _aim_recent_metrics(ui,body: Control,id: String,recorded: Dictionary) -> void:
	var source: Variant=recorded.get("history" if id=="you" else "recent",[])
	var recent: Array=source.slice(0,20) if source is Array else []
	var count := 0
	var wins := 0
	var rounds_for := 0
	var rounds_against := 0
	var delta := 0
	var delta_count := 0
	var form := HFlowContainer.new()
	form.add_theme_constant_override("h_separation",3)
	form.add_theme_constant_override("v_separation",3)
	for raw in recent:
		if not raw is Dictionary: continue
		var duel: Dictionary=raw
		if not duel.get("won") is bool: continue
		count+=1
		var won := bool(duel["won"])
		wins+=int(won)
		rounds_for+=int(duel.get("our_score" if id=="you" else "score",0))
		rounds_against+=int(duel.get("enemy_score" if id=="you" else "against",0))
		var delta_key := "elo_delta" if id=="you" else "delta"
		if duel.has(delta_key):
			delta+=int(duel[delta_key])
			delta_count+=1
		var tint := Color("#8cdfaf") if won else RED
		var token := PanelContainer.new()
		var token_skin := style(tint.darkened(0.82),tint.darkened(0.50))
		token_skin.set_corner_radius_all(4)
		token_skin.set_content_margin_all(3)
		token.add_theme_stylebox_override("panel",token_skin)
		form.add_child(token)
		var result := label(token,"W" if won else "L",12,tint)
		result.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
		result.custom_minimum_size.x=12
		result.tooltip_text=str(duel.get("name",""))+" · "+str(duel.get("mode",""))
		token.tooltip_text=result.tooltip_text
	if count==0:
		form.free()
		label(body,loc(ui,"Нет сохранённых недавних дуэлей.","No retained recent duels."),12,MUTED)
		return
	label(body,loc(ui,"ПОСЛЕДНИЕ ДУЭЛИ · %d/20","RECENT DUELS · %d/20")%count,11,MUTED)
	_mode_metric_grid(body,[
		["WR","%.0f%%"%(100.0*wins/count) if count>0 else "—"],
		["W / L","%d / %d"%[wins,count-wins] if count>0 else "—"],
		["Δ ELO","%+d"%delta if count>0 and delta_count==count else "—"],
		[loc(ui,"РАУНДЫ +","ROUNDS +"),str(rounds_for) if count>0 else "—"],
		[loc(ui,"РАУНДЫ −","ROUNDS −"),str(rounds_against) if count>0 else "—"],
		[loc(ui,"СР. СЧЁТ","AVG SCORE"),"%.1f"%(float(rounds_for)/count) if count>0 else "—"]],Color("#2b203c"),PURPLE)
	if count>0:
		label(body,loc(ui,"ФОРМА · СВЕЖИЕ СЛЕВА","FORM · NEWEST FIRST"),11,MUTED)
		body.add_child(form)
		var track := ProgressBar.new()
		track.max_value=1.0
		track.step=0.0
		track.value=float(wins)/count
		track.show_percentage=false
		track.custom_minimum_size.y=6
		var rail := style(Color("#5a293b"),Color("#5a293b"))
		rail.set_content_margin_all(0)
		rail.set_corner_radius_all(3)
		var fill := style(Color("#72cc9d"),Color("#72cc9d"))
		fill.set_content_margin_all(0)
		fill.set_corner_radius_all(3)
		track.add_theme_stylebox_override("background",rail)
		track.add_theme_stylebox_override("fill",fill)
		body.add_child(track)

# An empty state must not reveal whether a private account exists.
static func _platform_empty(ui,body: Control,title: String,detail: String,accent: Color) -> void:
	var state := panel(body,accent.darkened(0.90))
	state.get_parent().name="PlatformEmptyState"
	var skin := style(accent.darkened(0.90),accent.darkened(0.68))
	skin.set_corner_radius_all(7)
	skin.set_content_margin_all(10)
	skin.border_width_left=3
	state.get_parent().add_theme_stylebox_override("panel",skin)
	state.add_theme_constant_override("separation",4)
	label(state,title,16,INK)
	label(state,detail,12,MUTED)

static func _mode_connections(ui,parent: Control,id: String,p: Dictionary) -> void:
	var dm := _platform_card(parent,"cybershoke","CYBERSHOKE","DEATHMATCH / TRAINING",CYAN,Color("#102326"))
	var totals: Dictionary=ui.career.get("cybershoke",{}).get("npc_totals",{}).get(id,{})
	if id=="you": totals=load("res://scripts/cybershoke.gd").personal(ui.career)
	var deaths := int(totals.get("d",0))
	var kills := int(totals.get("k",0))
	var minutes := int(totals.get("minutes",0))
	if kills>0 or deaths>0 or minutes>0:
		label(dm,loc(ui,"КАРЬЕРНЫЙ K/D","CAREER K/D"),11,MUTED)
		label(dm,("%.2f"%(float(kills)/deaths) if deaths>0 else "—"),32,CYAN)
		label(dm,loc(ui,"Убийства / смерти","Kills / deaths")+" · %d / %d"%[kills,deaths],13,MUTED)
		label(dm,loc(ui,"Тренировки: %d мин.","Training: %d min.")%minutes,13,MUTED)
	else:
		_platform_empty(ui,dm,loc(ui,"Нет карьерной статистики","No career statistics"),loc(ui,"Накопленные результаты тренировок пока отсутствуют.","No accumulated training results yet."),CYAN)
	_dm_recent_metrics(ui,dm,id)
	_platform_action(ui,dm,loc(ui,"Профиль DM ↗","DM profile ↗"),Callable(ui,"_dm_open_platform_profile").bind(id),CYAN)
	var aim := _platform_card(parent,"aim","AIM HUB","DUELS / 1V1",PURPLE,Color("#20182d"))
	var aim_state: Dictionary=ui.career.get("aim_hub",{})
	var recorded: Dictionary=aim_state if id=="you" else aim_state.get("npc_stats",{}).get(id,{})
	var rating := int(load("res://scripts/aim_hub.gd").rating(ui.career,p))
	var played := int(recorded.get("played",0))
	var wins := int(recorded.get("wins",0))
	var cups := int(recorded.get("titles" if id=="you" else "cup_titles",0))
	var peak := maxi(rating,int(recorded.get("peak",0)))
	if rating>0 or played>0 or wins>0 or cups>0 or peak>0:
		label(aim,loc(ui,"РЕЙТИНГ ДУЭЛЕЙ","DUEL RATING"),11,MUTED)
		label(aim,"%d ELO"%rating if rating>0 else loc(ui,"Без рейтинга","Unranked"),30,PURPLE)
		label(aim,loc(ui,"Записанные дуэли: %d","Recorded duels: %d")%played,13,MUTED)
		label(aim,loc(ui,"Победы: %d","Wins: %d")%wins+(" · %.1f%% WR"%(100.0*wins/played) if played>0 else ""),13,MUTED)
		label(aim,loc(ui,"Кубки: %d","Cups: %d")%cups,13,MUTED)
		label(aim,loc(ui,"Макс. ELO: %s","Peak ELO: %s")%(str(peak) if peak>0 else "—"),15,PURPLE)
	else:
		_platform_empty(ui,aim,loc(ui,"Без рейтинга","Unranked"),loc(ui,"Записанных результатов дуэлей пока нет.","No recorded duel results yet."),PURPLE)
	_aim_recent_metrics(ui,aim,id,recorded)
	_platform_action(ui,aim,loc(ui,"Профиль 1×1 ↗","1v1 profile ↗"),Callable(ui,"_aim_open_platform_profile").bind(id),PURPLE)

# Eight reusable thumbnail controls, loaded only when the gallery opens.
# Lazy cover thumbnails use exactly the same artwork as the profile hero.
static func _cover_gallery(ui,parent: Control,palette: OptionButton,cover: OptionButton,motif: OptionButton) -> void:
	var toggle := button(ui,parent,loc(ui,"Галерея обложек","Cover gallery"),func(): pass,PURPLE)
	toggle.name="LinkCoverGalleryToggle"
	toggle.toggle_mode=true
	var gallery := GridContainer.new()
	gallery.name="LinkCoverGallery"
	gallery.columns=2
	gallery.add_theme_constant_override("h_separation",6)
	gallery.add_theme_constant_override("v_separation",6)
	parent.add_child(gallery)
	gallery.hide()
	var tiles: Array[Button]=[]
	var previews: Array[TextureRect]=[]
	for i in range(LINK_COVER_COUNT):
		var tile := Button.new()
		tile.custom_minimum_size=Vector2(90,60)
		tile.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		tile.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
		tile.tooltip_text=cover.get_item_text(i)
		gallery.add_child(tile)
		var art := TextureRect.new()
		art.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
		art.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_COVERED
		art.mouse_filter=Control.MOUSE_FILTER_IGNORE
		tile.add_child(art)
		art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		art.offset_left=4
		art.offset_top=4
		art.offset_right=-4
		art.offset_bottom=-4
		tile.pressed.connect(func():
			cover.select(i)
			cover.item_selected.emit(i))
		tiles.append(tile)
		previews.append(art)
	var repaint := func():
		if not gallery.visible: return
		var tint: Color=LINK_ACCENTS[clampi(palette.selected,0,LINK_ACCENTS.size()-1)]
		for i in range(tiles.size()):
			previews[i].texture=_identity_banner(palette.selected,i,motif.selected)
			for state in ["normal","hover","pressed","focus"]:
				var skin := style(Color("#151b28"),tint if i==cover.selected or state!="normal" else Color("#39465b"))
				skin.set_content_margin_all(0)
				skin.set_corner_radius_all(5)
				skin.set_border_width_all(3 if i==cover.selected or state=="focus" else 1)
				if state=="focus": skin.draw_center=false
				tiles[i].add_theme_stylebox_override(state,skin)
	toggle.toggled.connect(func(open: bool):
		gallery.visible=open
		if open: repaint.call())
	palette.item_selected.connect(func(_index: int): repaint.call())
	cover.item_selected.connect(func(_index: int): repaint.call())
	motif.item_selected.connect(func(_index: int): repaint.call())

static func _avatar_gallery(ui,parent: Control,choice: OptionButton,accent: Color) -> void:
	var toggle:=button(ui,parent,loc(ui,"Галерея аватаров","Avatar gallery"),func(): pass,accent)
	toggle.name="LinkAvatarGalleryToggle"
	toggle.toggle_mode=true
	LinkVisuals.decorate(toggle,"LINK_PROFILE",accent,18)
	var gallery:=VBoxContainer.new()
	gallery.name="LinkAvatarGallery"
	gallery.hide()
	parent.add_child(gallery)
	var grid:=GridContainer.new()
	grid.columns=4
	grid.add_theme_constant_override("h_separation",5)
	grid.add_theme_constant_override("v_separation",5)
	gallery.add_child(grid)
	var tiles: Array[Button]=[]
	for i in range(8):
		var tile:=Button.new()
		tile.name="LinkAvatarTile%d"%i
		tile.custom_minimum_size=Vector2(42,58)
		tile.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		tile.expand_icon=true
		tile.add_theme_constant_override("icon_max_width",48)
		tile.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
		tile.pressed.connect(func():
			var index:=int(tile.get_meta("avatar_index",-1))
			if index<0 or index>=choice.item_count: return
			choice.select(index)
			choice.item_selected.emit(index))
		grid.add_child(tile)
		tiles.append(tile)
	var footer:=HBoxContainer.new()
	gallery.add_child(footer)
	var prev:=button(ui,footer,"‹",func(): pass,accent)
	var counter:=label(footer,"",12,MUTED)
	counter.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	counter.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	counter.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	var next:=button(ui,footer,"›",func(): pass,accent)
	for control in [prev,next]:
		control.size_flags_horizontal=Control.SIZE_SHRINK_CENTER
		control.custom_minimum_size.x=38
	var repaint:=func(page: int):
		var pages:=ceili(float(choice.item_count)/8.0)
		page=clampi(page,0,pages-1)
		gallery.set_meta("avatar_page",page)
		counter.text="%d / %d"%[page+1,pages]
		prev.disabled=page==0
		next.disabled=page==pages-1
		for i in range(tiles.size()):
			var index:=page*8+i
			var tile:=tiles[i]
			tile.visible=index<choice.item_count
			if not tile.visible: continue
			tile.set_meta("avatar_index",index)
			tile.tooltip_text=choice.get_item_text(index)
			tile.icon=Art.avatar("link_player",index-1)
			for state in ["normal","hover","pressed","focus"]:
				var skin:=style(Color("#25314b") if index==choice.selected else Color("#172033"),accent if index==choice.selected or state!="normal" else Color("#37445a"))
				skin.set_content_margin_all(4)
				skin.set_border_width_all(2 if index==choice.selected or state=="focus" else 1)
				if state=="focus": skin.draw_center=false
				tile.add_theme_stylebox_override(state,skin)
	toggle.toggled.connect(func(open: bool):
		gallery.visible=open
		if open: repaint.call(floori(float(choice.selected)/8.0)))
	prev.pressed.connect(func(): repaint.call(int(gallery.get_meta("avatar_page",0))-1))
	next.pressed.connect(func(): repaint.call(int(gallery.get_meta("avatar_page",0))+1))
	choice.item_selected.connect(func(index: int):
		if gallery.visible: repaint.call(floori(float(index)/8.0)))

static func identity(ui, parent: Control) -> void:
	var target := str(ui.get_meta("link_public_identity","you"))
	if target!="you":
		public_identity(ui,parent,target)
		return
	if str(ui.get_meta("character_platform_return_LINK",{}).get("id",""))=="you":
		button(ui,parent,loc(ui,"← Назад","← Back"),func(): ui._return_from_character_platform("LINK","you"),PURPLE)
	var s:=Channels.state(ui.career)
	var registered: bool=s["registered"]
	var config: Variant=s.get("profile_style",{})
	if not config is Dictionary: config={}
	var accent_index:=clampi(int(config.get("accent",0)),0,LINK_ACCENTS.size()-1)
	var avatar_index:=clampi(int(config.get("avatar",-1)),-1,29)
	var banner_index:=clampi(int(config.get("banner",0)),0,LINK_COVER_COUNT-1)
	var motif_index:=clampi(int(config.get("motif",0)),0,LINK_MOTIF_COUNT-1)
	var showcase_index:=clampi(int(config.get("showcase",0)),0,4)
	var accent: Color=LINK_ACCENTS[accent_index]
	var root:=VBoxContainer.new()
	root.name="LinkIdentityPanel"
	root.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	root.add_theme_constant_override("separation",12)
	parent.add_child(root)
	var hero:=_identity_card(root,accent)
	var banner:=Art.view(_identity_banner(accent_index,banner_index,motif_index),Vector2(0,125))
	banner.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	banner.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_COVERED
	hero.add_child(banner)
	var top:=HBoxContainer.new()
	top.add_theme_constant_override("separation",14)
	hero.add_child(top)
	var portrait_frame := PanelContainer.new()
	portrait_frame.size_flags_horizontal=Control.SIZE_SHRINK_BEGIN
	portrait_frame.size_flags_vertical=Control.SIZE_SHRINK_CENTER
	top.add_child(portrait_frame)
	var portrait:=LinkVisuals.avatar(Art.avatar("link_player",avatar_index),94)
	portrait_frame.add_child(portrait)
	var hero_photo:=portrait.get_child(0) as TextureRect
	var info:=VBoxContainer.new()
	info.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	top.add_child(info)
	var identity_tag:=label(info,"LINK  /  SOCIAL NETWORK",12,accent)
	var name:=label(info,str(s["nickname"]),32)
	name.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
	label(info,loc(ui,"Личный профиль","Personal profile") if registered else loc(ui,"Профиль ещё не создан","Profile not registered"),14,MUTED)
	var bio:=str(config.get("bio","")).strip_edges()
	var bio_label:=label(info,bio.left(240),14,INK)
	bio_label.visible=not bio.is_empty()
	var preview_status:=label(info,"",11,accent)
	preview_status.hide()
	if registered: _identity_highlights(ui,hero,"you")
	var private_nav := HFlowContainer.new()
	private_nav.add_theme_constant_override("h_separation",8)
	private_nav.add_theme_constant_override("v_separation",6)
	hero.add_child(private_nav)
	for entry in [["TRAINING","Развитие и состояние","Development & condition"],["CALENDAR","Календарь","Calendar"],["CAREER","HLTV · Контракт","HLTV · Contract"]]:
		button(ui,private_nav,loc(ui,str(entry[1]),str(entry[2])),Callable(ui,"_open_career_page").bind(str(entry[0])),accent)
	var inventory: Dictionary=Accounts.state(ui.career)["own"]
	var connected:=0
	for slot in inventory:
		if _link_connected(ui.career,str(slot)): connected+=1
	var overview:=_responsive_columns(ui,root,780.0,8)
	_identity_metric(overview,loc(ui,"ПРИВЯЗКИ FACEIT","FACEIT CONNECTIONS"),"%d / %d"%[connected,inventory.size()],accent)
	_identity_metric(overview,loc(ui,"СООБЩЕСТВА","COMMUNITIES"),"%d / %d"%[s["memberships"].size(),Rules.COMMUNITIES.size()],CYAN)
	_identity_metric(overview,loc(ui,"ВИДИМОСТЬ СВЯЗЕЙ","CONNECTION VISIBILITY"),loc(ui,"Личная","Private"),PURPLE)
	var workspace := _responsive_columns(ui,root,1040.0,12)
	var left:=VBoxContainer.new()
	left.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	left.size_flags_stretch_ratio=1.0
	workspace.add_child(left)
	var right:=VBoxContainer.new()
	right.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	right.size_flags_stretch_ratio=1.2
	workspace.add_child(right)
	var editor:=_identity_card(left,accent)
	label(editor,loc(ui,"Настройка профиля","Edit profile"),22)
	label(editor,loc(ui,"Изменения видны сразу в шапке. Сохрани, когда закончишь.","Preview changes in the header. Save when you're ready."),12,MUTED)
	label(editor,loc(ui,"Имя LINK","LINK name"),12,MUTED)
	var edit:=LineEdit.new()
	edit.name="LinkIdentityName"
	edit.text=str(s["nickname"])
	edit.max_length=32
	input_style(edit)
	editor.add_child(edit)
	label(editor,loc(ui,"Описание профиля LINK","LINK profile description"),12,MUTED)
	var about:=LineEdit.new()
	about.name="LinkIdentityBio"
	about.max_length=240
	about.text=bio.left(240)
	about.placeholder_text=loc(ui,"Например: AWP · ищу стак","e.g. AWP · looking for a stack")
	input_style(about)
	editor.add_child(about)
	var bio_count := label(editor,"%d / 240"%about.text.length(),12,MUTED)
	bio_count.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
	label(editor,loc(ui,"Описание сохраняется в твоём профиле. NPC обновляют свои описания самостоятельно.","Your description is saved in your profile. NPCs update their own descriptions autonomously."),12,MUTED)
	label(editor,loc(ui,"Цвет оформления","Profile accent"),12,MUTED)
	var palette:=OptionButton.new()
	palette.name="LinkIdentityAccent"
	for title in [loc(ui,"Аметист","Amethyst"),loc(ui,"Неон","Neon"),loc(ui,"Закат","Sunset"),loc(ui,"Малина","Rose"),loc(ui,"Лёд","Ice"),loc(ui,"Изумруд","Emerald"),loc(ui,"Золото","Gold"),loc(ui,"Титан","Titanium")]: palette.add_item(title)
	palette.select(accent_index)
	input_style(palette)
	editor.add_child(palette)
	var swatches:=GridContainer.new()
	swatches.columns=4
	swatches.add_theme_constant_override("h_separation",7)
	swatches.add_theme_constant_override("v_separation",7)
	editor.add_child(swatches)
	var color_buttons: Array[Button]=[]
	for i in range(LINK_ACCENTS.size()):
		var swatch:=Button.new()
		swatch.name="LinkThemeSwatch%d"%i
		swatch.custom_minimum_size=Vector2(36,30)
		swatch.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		swatch.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
		swatch.tooltip_text=palette.get_item_text(i)
		for state in ["normal","hover","pressed","focus"]:
			var skin:=style(LINK_ACCENTS[i].darkened(0.16) if state=="normal" else LINK_ACCENTS[i],LINK_ACCENTS[i].lightened(0.30))
			skin.set_content_margin_all(2)
			skin.set_corner_radius_all(7)
			if state=="focus":
				skin.draw_center=false
				skin.set_border_width_all(2)
			swatch.add_theme_stylebox_override(state,skin)
		swatch.add_theme_color_override("font_color",Color("#111827"))
		swatch.add_theme_color_override("font_hover_color",Color("#111827"))
		swatch.pressed.connect(func(): palette.select(i); palette.item_selected.emit(i))
		swatches.add_child(swatch)
		color_buttons.append(swatch)
	label(editor,loc(ui,"Стиль обложки","Cover style"),12,MUTED)
	var cover:=OptionButton.new()
	cover.name="LinkIdentityCover"
	for caption in [loc(ui,"Орбита","Orbit"),loc(ui,"Схема","Circuit"),loc(ui,"Волна","Wave"),loc(ui,"Импульс","Pulse"),loc(ui,"Прицел","Scope"),loc(ui,"Спектр","Spectrum")]:
		cover.add_item(caption)
	cover.select(banner_index)
	input_style(cover)
	editor.add_child(cover)
	label(editor,loc(ui,"Графический знак","Graphic motif"),12,MUTED)
	var motif:=OptionButton.new()
	motif.name="LinkIdentityMotif"
	for caption in [loc(ui,"Без знака","None"),loc(ui,"Гексагон","Hexagon"),loc(ui,"Вершина","Summit"),loc(ui,"Радар","Radar"),loc(ui,"Переплетение","Interlace")]: motif.add_item(caption)
	motif.select(motif_index)
	input_style(motif)
	editor.add_child(motif)
	_cover_gallery(ui,editor,palette,cover,motif)
	label(editor,loc(ui,"Главная витрина","Featured showcase"),12,MUTED)
	var showcase:=OptionButton.new()
	showcase.name="LinkIdentityShowcasePreference"
	for caption in [loc(ui,"Все достижения","All achievements"),"FACEIT","CYBERSHOKE","AIM HUB","HLTV / PRO"]: showcase.add_item(caption)
	showcase.select(showcase_index)
	input_style(showcase)
	editor.add_child(showcase)
	label(editor,loc(ui,"Выбранная площадка будет первой в витрине. Награды не скрываются.","The selected platform appears first. No honors are hidden."),12,MUTED)
	label(editor,loc(ui,"Аватар LINK","LINK avatar"),12,MUTED)
	var avatars:=HBoxContainer.new()
	editor.add_child(avatars)
	var preview:=Art.view(Art.avatar("link_player",avatar_index),Vector2(54,54))
	avatars.add_child(preview)
	var choice:=OptionButton.new()
	choice.name="LinkIdentityAvatar"
	choice.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	choice.add_item(loc(ui,"По умолчанию","Default"))
	for i in range(30): choice.add_item(loc(ui,"Аватар %d","Avatar %d")%(i+1))
	choice.select(avatar_index+1)
	input_style(choice)
	avatars.add_child(choice)
	var arrows:=HBoxContainer.new()
	editor.add_child(arrows)
	var prev:=button(ui,arrows,loc(ui,"‹  Предыдущий","‹  Previous"),func():
		var index:=posmod(choice.selected-1,choice.item_count)
		choice.select(index)
		choice.item_selected.emit(index),accent)
	var next:=button(ui,arrows,loc(ui,"Следующий  ›","Next  ›"),func():
		var index:=posmod(choice.selected+1,choice.item_count)
		choice.select(index)
		choice.item_selected.emit(index),accent)
	prev.alignment=HORIZONTAL_ALIGNMENT_CENTER
	next.alignment=HORIZONTAL_ALIGNMENT_CENTER
	_avatar_gallery(ui,editor,choice,accent)
	var notice:=label(editor,"",12,RED)
	notice.hide()
	var save_profile:=func():
		if _link_busy(ui): return
		if not Channels.register(ui.career,edit.text):
			notice.text=loc(ui,"Имя: от 2 до 32 символов.","Name: 2 to 32 characters.")
			notice.show()
			return
		Channels.state(ui.career)["profile_style"]={"accent":palette.selected,"avatar":choice.selected-1,"banner":cover.selected,"motif":motif.selected,"showcase":showcase.selected,"bio":about.text.strip_edges().left(240)}
		root.set_meta("link_edit_dirty",false)
		ui._save_faceit_social()
	var save:=button(ui,editor,loc(ui,"Сохранить профиль","Save profile") if registered else loc(ui,"Создать профиль","Create profile"),save_profile,accent,true)
	save.name="LinkIdentitySave"
	var reset:=button(ui,editor,loc(ui,"Отменить изменения","Discard changes"),func():
		edit.text=str(s["nickname"])
		about.text=bio.left(240)
		palette.select(accent_index)
		cover.select(banner_index)
		motif.select(motif_index)
		showcase.select(showcase_index)
		choice.select(avatar_index+1)
		palette.item_selected.emit(accent_index)
		cover.item_selected.emit(banner_index)
		motif.item_selected.emit(motif_index)
		choice.item_selected.emit(avatar_index+1)
		notice.hide(),MUTED)
	reset.name="LinkIdentityReset"
	var refresh_preview:=func():
		var selected:=clampi(palette.selected,0,LINK_ACCENTS.size()-1)
		var tint: Color=LINK_ACCENTS[selected]
		var dirty:=edit.text!=str(s["nickname"]) or about.text!=bio.left(240) or selected!=accent_index or choice.selected-1!=avatar_index or cover.selected!=banner_index or motif.selected!=motif_index or showcase.selected!=showcase_index
		root.set_meta("link_edit_dirty",dirty)
		name.text=edit.text.strip_edges() if not edit.text.strip_edges().is_empty() else "—"
		bio_count.text="%d / 240"%about.text.length()
		bio_label.text=about.text
		bio_label.visible=not about.text.strip_edges().is_empty()
		# Do not recreate styleboxes or fetch art on every text keystroke.
		var visual_key: String="%d:%d:%d"%[selected,cover.selected,motif.selected]
		if str(root.get_meta("link_visual_key",""))!=visual_key:
			root.set_meta("link_visual_key",visual_key)
			banner.texture=_identity_banner(selected,cover.selected,motif.selected)
			identity_tag.add_theme_color_override("font_color",tint)
			var portrait_skin := style(Color("#151b28"),tint)
			portrait_skin.set_content_margin_all(3)
			portrait_skin.set_corner_radius_all(13)
			portrait_frame.add_theme_stylebox_override("panel",portrait_skin)
			var frame:=hero.get_parent() as PanelContainer
			var skin:=style(Color("#141d31"),tint.darkened(0.55))
			skin.border_width_top=2
			frame.add_theme_stylebox_override("panel",skin)
			for i in range(color_buttons.size()): color_buttons[i].text="✓" if selected==i else ""
		if int(root.get_meta("link_avatar_preview",-99))!=choice.selected:
			root.set_meta("link_avatar_preview",choice.selected)
			var photo:=Art.avatar("link_player",choice.selected-1)
			preview.texture=photo
			hero_photo.texture=photo
		preview_status.text=loc(ui,"ПРЕДПРОСМОТР · НЕ СОХРАНЕНО","PREVIEW · UNSAVED")
		preview_status.visible=dirty
		preview_status.add_theme_color_override("font_color",tint)
		save.disabled=_link_busy(ui) or (registered and not dirty)
		reset.disabled=not dirty
	edit.text_changed.connect(func(_value: String): refresh_preview.call())
	about.text_changed.connect(func(_value: String): refresh_preview.call())
	palette.item_selected.connect(func(_index: int): refresh_preview.call())
	cover.item_selected.connect(func(_index: int): refresh_preview.call())
	motif.item_selected.connect(func(_index: int): refresh_preview.call())
	showcase.item_selected.connect(func(_index: int): refresh_preview.call())
	choice.item_selected.connect(func(_index: int): refresh_preview.call())
	refresh_preview.call()
	edit.text_submitted.connect(func(_value: String): 
		if not save.disabled: save.pressed.emit())
	var community:=_identity_card(left,CYAN)
	label(community,loc(ui,"Мои сообщества","My communities"),20)
	for group in Rules.COMMUNITIES:
		var row:=HBoxContainer.new()
		community.add_child(row)
		var title:=label(row,group,14,INK)
		title.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		var joined:=Channels.member(ui.career,group)
		chip(row,loc(ui,"Участник","Member") if joined else loc(ui,"Не вступил","Not joined"),CYAN if joined else MUTED)
		var go:=button(ui,row,"↗",func(): ui.set_meta("LinkClassicServer",group); ui._set_social_tab("COMMUNITY"),CYAN)
		go.size_flags_horizontal=Control.SIZE_SHRINK_END
		go.tooltip_text=loc(ui,"Открыть сообщество","Open community")
	var accounts:=_identity_card(right,Color("#ff9454"))
	label(accounts,loc(ui,"Привязанные аккаунты","Connected accounts"),23)
	label(accounts,loc(ui,"Управляй личными связями FACEIT. Вход в нужный аккаунт подтверждает доступ к нему.","Manage your private FACEIT connections. Sign into an account to confirm access."),13,MUTED)
	var manage:=button(ui,accounts,loc(ui,"Войти / выбрать аккаунт FACEIT ↗","Sign in / choose FACEIT account ↗"),func():
		if _link_busy(ui): return
		ui.faceit_login_required=not ui._faceit_can_resume()
		ui._set_faceit_tab("ACCOUNTS"),Color("#ff9454"))
	manage.name="LinkManageFaceit"
	manage.disabled=manage.disabled or _link_busy(ui)
	LinkVisuals.decorate(manage,"FACEIT",Color("#ff9454"),18)
	if inventory.is_empty(): label(accounts,loc(ui,"У тебя пока нет аккаунтов FACEIT.","You have no FACEIT accounts yet."),14,MUTED)
	var ordered_slots: Array=inventory.keys()
	ordered_slots.sort_custom(func(a,b):
		var a_active: bool=ui._faceit_can_resume() and Accounts.active_id(ui.career)==str(a)
		var b_active: bool=ui._faceit_can_resume() and Accounts.active_id(ui.career)==str(b)
		if a_active!=b_active: return a_active
		var a_connected:=_link_connected(ui.career,str(a))
		var b_connected:=_link_connected(ui.career,str(b))
		if a_connected!=b_connected: return a_connected
		return str(a)<str(b))
	for slot in ordered_slots:
		var record: Variant=inventory[slot]
		if record is Dictionary: _identity_account(ui,accounts,str(slot),record,registered)
	var modes := VBoxContainer.new()
	modes.add_theme_constant_override("separation",8)
	right.add_child(modes)
	_mode_connections(ui,modes,"you",World.profile(ui.career,"you"))
	_achievement_showcase(ui,right,"you",World.profile(ui.career,"you"))
	_career_timeline(ui,right,"you",{})
	_profile_wall(ui,right,"you",{})
	_activity_feed(ui,right,"you",World.profile(ui.career,"you"))
	_activity_calendar(ui,right,"you",World.profile(ui.career,"you"))
	_ambition_card(ui,right,"you",{},accent)
	_relationship_card(ui,right,"you",accent)
	_saved_contacts_card(ui,right,accent)
	_congratulations_card(ui,right,"you",{},accent)
	var privacy:=_identity_card(right,PURPLE)
	label(privacy,loc(ui,"Приватность и личность","Privacy & identity"),19)
	chip(privacy,loc(ui,"ТОЛЬКО ТЕБЕ","ONLY YOU"),PURPLE)
	label(privacy,loc(ui,"Привязки приватны по умолчанию. Ты можешь отдельно опубликовать связь конкретного аккаунта. ELO, друзья и история матчей не объединяются. Диалоги и приглашения работают через текущий FACEIT-профиль.","Connections are private by default. You can publish a specific account connection separately. Elo, friends and match history remain separate. Messages and invites use the current FACEIT profile."),13,MUTED)

static func hq(ui, parent: Control) -> void:
	var tabs := HBoxContainer.new()
	parent.add_child(tabs)
	var planning: bool=ui.get_meta("LinkHQPlanning",false)
	var team_tab := button(ui,tabs,loc(ui,"#  команда","#  team"),func(): ui.set_meta("LinkHQPlanning",false); ui._set_social_tab("PARTNERS"),CYAN,not planning)
	team_tab.name="LinkHQTeam"
	team_tab.custom_minimum_size.x=150
	var practice_tab := button(ui,tabs,loc(ui,"#  напарники и тренировки","#  partners and practice"),func(): ui.set_meta("LinkHQPlanning",true); ui._set_social_tab("PARTNERS"),CYAN,planning)
	practice_tab.name="LinkHQPlanning"
	practice_tab.custom_minimum_size.x=240
	if planning:
		Sessions.build(ui,parent)
		return
	var row := columns(ui,parent)
	row.name="LinkHQWorkspace"
	var center := panel(row,Color("#151a26"),1.65)
	var roster := panel(row,Color("#111622"),1.0)
	var pro := Contract.state(ui.career)
	var tag := str(pro["contract"].get("tag",""))
	var players: Array=[]
	var name := loc(ui,"Моя пати FACEIT","My FACEIT party")
	if not tag.is_empty():
		var team := Pro.team(tag,ui.career)
		if not team.is_empty():
			name=str(team.get("name",tag))
			players=Pro.lineup(ui.career,team,int(pro["bench_since"])==0)
	if players.is_empty():
		for id in ["you"]+ui.party_ids:
			var p := World.profile(ui.career,str(id))
			if not p.is_empty(): players.append(p)
	var hero := panel(center,Color("#172631"))
	var hero_skin := style(Color("#172631"),Color("#31535d"))
	hero_skin.border_width_left=3
	hero_skin.content_margin_top=14
	hero_skin.content_margin_bottom=14
	(hero.get_parent() as PanelContainer).add_theme_stylebox_override("panel",hero_skin)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation",12)
	hero.add_child(head)
	if not tag.is_empty(): head.add_child(Art.view(Art.logo(tag),Vector2(62,62)))
	else: Studio.art(head,"HQ",Vector2(94,52))
	var team_copy := VBoxContainer.new()
	team_copy.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	head.add_child(team_copy)
	label(team_copy,loc(ui,"КОМАНДНЫЙ ШТАБ","TEAM WORKSPACE"),11,CYAN)
	label(team_copy,name,27)
	chip(head,"ESPORTS HQ",CYAN)
	if not tag.is_empty():
		var club := button(ui,hero,loc(ui,"Открыть клуб","Open club"),Callable(ui,"_open_club_page").bind(tag),CYAN)
		LinkVisuals.decorate(club,"ARROW",CYAN,18)
	var team_chat := button(ui,hero,loc(ui,"Чат команды","Team chat"),func():
		var key := preload("res://scripts/link_group_store.gd").team_key(ui.career)
		ui.set_meta("LinkGroupRoom",key if not key.is_empty() else "team:none")
		ui._set_social_tab("GROUPS"),CYAN,true)
	team_chat.name="LinkHQChat"
	LinkVisuals.decorate(team_chat,"MESSAGES",CYAN,18)
	var metrics := HBoxContainer.new()
	hero.add_child(metrics)
	for stat in [[str(players.size())+"/5",loc(ui,"Состав","Roster")],[str(roundi(Pro.average(players))),loc(ui,"Средний Elo","Average Elo")],[str(Sessions.state(ui.career)["plans"].size()),loc(ui,"Договорённости","Sessions")]]:
		var tile := panel(metrics,Color("#151b26"))
		label(tile,str(stat[0]),26,CYAN)
		label(tile,str(stat[1]),12,MUTED)
	label(roster,loc(ui,"Состав команды","Team roster"),20)
	slots(roster,players.size(),CYAN)
	divider(roster)
	for p in players:
		var player_card := panel(roster,Color("#1a202d"))
		profile(ui,player_card,p,"%s · %d Elo"%[str(p.get("role",p.get("preferred_role","—"))),int(p.get("elo",0))])
	for i in range(players.size(),5):
		var slot := panel(roster,Color("#171a25"))
		var empty := HBoxContainer.new()
		slot.add_child(empty)
		if tag.is_empty():
			var invite := button(ui,empty,loc(ui,"Свободное место","Open slot"),Callable(ui,"_set_social_tab").bind("LFG"),CYAN)
			invite.tooltip_text=loc(ui,"Найти игрока","Find player")
			invite.add_theme_stylebox_override("normal",StyleBoxEmpty.new())
			LinkVisuals.decorate(invite,"PLUS",CYAN,18)
		else:
			chip(empty,"+",CYAN)
			label(empty,loc(ui,"Свободное место","Open slot"),14,MUTED)
	if tag.is_empty():
		label(center,loc(ui,"У тебя пока нет контракта с профессиональной командой.","You are not signed to a professional club yet."),14,MUTED)
		button(ui,center,loc(ui,"Найти тиммейтов","Find teammates"),Callable(ui,"_set_social_tab").bind("LFG"),CYAN)
	var session := Sessions.state(ui.career)
	divider(center)
	label(center,loc(ui,"Совместные игры","Upcoming sessions"),20)
	for id in session["plans"]:
		var plan: Dictionary=session["plans"][id]
		var p := World.profile(ui.career,str(id))
		if p.is_empty(): continue
		var event := panel(center,Color("#192a35"))
		label(event,str(p["name"])+" · "+Sessions.time_text(int(plan["at"])),18,CYAN)
		label(event,loc(ui,"До %d матчей · по доступности NPC","Up to %d matches · subject to NPC availability")%int(plan.get("target",0)),13,MUTED)
	if session["plans"].is_empty():
		var empty := panel(center,Color("#191f2b"))
		label(empty,loc(ui,"Нет запланированных игр","No scheduled sessions"),18)
		label(empty,loc(ui,"Договорись с напарником заранее — время и доступность проверяются симуляцией.","Arrange a session with a teammate — timing and availability are checked by the simulation."),14,MUTED)
	button(ui,center,loc(ui,"Договориться о тренировке или матчах","Schedule practice or games"),func(): ui.set_meta("LinkHQPlanning",true); ui._set_social_tab("PARTNERS"),CYAN,true)
	button(ui,center,loc(ui,"Календарь карьеры","Career calendar"),Callable(ui,"_show_page").bind("CALENDAR"),CYAN)
	career_opportunities(ui,center)

static func career_opportunities(ui,parent: Control) -> void:
	var card := panel(parent,Color("#18212c"))
	card.name="LinkHQOpportunities"
	label(card,loc(ui,"Карьерные возможности","Career opportunities"),19,CYAN)
	var opportunities: Array=[]
	for letter in ui.career.get("player_mail",{}).get("messages",[]):
		if letter is Dictionary and not CareerMail.opportunity(ui.career,letter).is_empty(): opportunities.append(letter)
	if opportunities.is_empty():
		label(card,loc(ui,"Нет активных приглашений. Новые предложения появляются только из событий карьеры.","No active invitations. New opportunities arise only from career events."),13,MUTED)
	else:
		for letter in opportunities.slice(0,3):
			var row := HBoxContainer.new()
			card.add_child(row)
			var kind := str(letter.get("kind",""))
			var titles := {"TRIAL":loc(ui,"Просмотр","Trial"),"OFFER":loc(ui,"Контракт","Contract"),"INTRO":loc(ui,"Рекомендация","Introduction"),"MIX":loc(ui,"Микс","Mix invitation")}
			label(row,str(letter.get("sender",""))+" · "+str(titles.get(kind,kind)),14).size_flags_horizontal=Control.SIZE_EXPAND_FILL
			chip(row,loc(ui,"до дня %d","until day %d")%int(letter.get("expires",0)),CYAN)
	var inbox := button(ui,card,loc(ui,"Открыть приглашения (%d)","Open invitations (%d)")%opportunities.size(),Callable(ui.browser_shell,"open_site").bind("mail"),CYAN,not opportunities.is_empty())
	inbox.name="LinkHQCareerMail"
	LinkVisuals.decorate(inbox,"ARROW",CYAN,18)

static func lfg(ui, parent: Control) -> void:
	var layout := columns(ui,parent)
	var body := panel(layout,Color("#151722"),2.3)
	body.name="LinkLFGWorkspace"
	var side := panel(layout,Color("#111622"),0.9)
	label(side,loc(ui,"Быстрый поиск","Quick search"),20)
	var top := HBoxContainer.new()
	body.add_child(top)
	Studio.art(top,"LFG",Vector2(76,42))
	var title := label(top,"UNDERGROUND",25)
	title.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	chip(top,"LFG / FACEIT",RED)
	label(body,loc(ui,"Живые объявления · единая очередь FACEIT · вступление по согласию","Live adverts · shared FACEIT queue · consent required"),13,MUTED)
	var tools := VBoxContainer.new()
	side.add_child(tools)
	var search := LineEdit.new()
	search.name="LinkLFGSearch"
	search.placeholder_text=loc(ui,"Ник игрока","Player nickname")
	input_style(search)
	search.text=str(ui.get_meta("LinkLFGQuery",""))
	tools.add_child(search)
	label(tools,loc(ui,"Средний Elo группы","Average party Elo"),12,MUTED)
	var elo := OptionButton.new()
	for value in [0,1000,1500,2000,2500,3000]: elo.add_item(loc(ui,"Любой Elo","Any Elo") if value==0 else "%d+ Elo"%value,value)
	elo.add_item(loc(ui,"До 1000 Elo","Under 1000 Elo"),-1)
	elo.add_item(loc(ui,"Мой диапазон","My range"),-2)
	elo.select(clampi(int(ui.get_meta("LinkLFGElo",0)),0,elo.item_count-1))
	input_style(elo)
	tools.add_child(elo)
	label(tools,loc(ui,"Роль участника","Member role"),12,MUTED)
	var role := OptionButton.new()
	for value in ["ANY","RIFLER","AWP","SUPPORT","IGL","ENTRY"]: role.add_item(loc(ui,"Любая роль","Any role") if value=="ANY" else value)
	role.select(clampi(int(ui.get_meta("LinkLFGRole",0)),0,role.item_count-1))
	input_style(role)
	tools.add_child(role)
	button(ui,tools,loc(ui,"Обновить","Refresh"),Callable(ui,"_set_social_tab").bind("LFG"),RED)
	divider(side)
	label(side,loc(ui,"Моя пати","My party"),20)
	slots(side,ui.party_ids.size()+1,RED)
	for id in ["you"]+ui.party_ids:
		var p := World.profile(ui.career,str(id))
		if not p.is_empty(): profile(ui,side,p,"%d Elo"%int(p.get("elo",0)))
	label(side,loc(ui,"Объявления живут в общей очереди. Состав и согласие проверяются при отклике. Большая разница ELO запрещена.","Adverts use the shared queue. Lineup and consent are checked on request. Large Elo gaps are blocked."),13,MUTED)
	if not ui.party_ids.is_empty() and is_instance_valid(ui.browser_shell):
		button(ui,side,loc(ui,"Перейти в FACEIT","Open FACEIT"),Callable(ui,"_faceit_open_play"),CYAN,true)
	var status := label(body,"",13,MUTED)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size.y=clampf(ui.page_scroll.size.y*0.48,180.0,480.0)
	scroll.size_flags_vertical=Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	body.add_child(scroll)
	var rows := VBoxContainer.new()
	rows.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	rows.add_theme_constant_override("separation",8)
	scroll.add_child(rows)
	var groups := []
	var registry=load("res://scripts/underground_lfg.gd")
	for advert in registry.public_rows(ui.career):
		var ids: Array=advert["members"]
		var players: Array=[]
		for id in ids:
			var p := World.profile(ui.career,str(id))
			if not p.is_empty(): players.append(p)
		if players.size()==ids.size():
			groups.append({"ids":ids,"players":players,"avg":roundi(Pro.average(players)),"reason":Rules.join_party_reason(ui.career,ids,true),"phase":advert["phase"],"role":advert["role"],"matches":int(advert.get("matches",0))})
	groups.sort_custom(func(a,b): return (str(a["reason"]).is_empty() and not str(b["reason"]).is_empty()) if str(a["reason"]).is_empty()!=str(b["reason"]).is_empty() else absi(int(a["avg"])-int(ui.career["elo"]))<absi(int(b["avg"])-int(ui.career["elo"])))
	var render := func():
		for child in rows.get_children(): rows.remove_child(child); child.queue_free()
		var count := 0
		var query := search.text.strip_edges().to_lower()
		for g in groups:
			var band:=elo.get_selected_id()
			if band==-1 and int(g["avg"])>=1000: continue
			if band==-2 and not registry.compatible_elo(int(g["avg"]),int(ui.career["elo"])): continue
			if band>=0 and int(g["avg"])<band: continue
			if not query.is_empty() and not g["players"].any(func(p): return str(p["name"]).to_lower().contains(query)): continue
			if role.selected>0 and str(g["role"])!=role.get_item_text(role.selected) and not g["players"].any(func(p): return str(p.get("preferred_role",""))==role.get_item_text(role.selected)): continue
			count+=1
			if count>40: continue
			var card := panel(rows,Color("#191d29"))
			var line := HBoxContainer.new()
			line.add_theme_constant_override("separation",10)
			card.add_child(line)
			var leader := VBoxContainer.new()
			leader.size_flags_horizontal=Control.SIZE_EXPAND_FILL
			leader.size_flags_stretch_ratio=0.9
			line.add_child(leader)
			var first: Dictionary=g["players"][0]
			profile(ui,leader,first,"LVL %d · %d Elo"%[Rules.level(int(first["elo"])),int(first["elo"])])
			var info := VBoxContainer.new()
			info.size_flags_horizontal=Control.SIZE_EXPAND_FILL
			info.size_flags_stretch_ratio=1.1
			line.add_child(info)
			var queued: bool=g["phase"]=="QUEUED"
			label(info,loc(ui,"Дуэт · в поиске","Duo · searching") if queued else loc(ui,"Ищет напарника","Looking for teammate"),16,CYAN if queued else INK)
			var tags := HBoxContainer.new()
			info.add_child(tags)
			chip(tags,str(first.get("preferred_role","—")),role_color(str(first.get("preferred_role",""))))
			if not queued: chip(tags,loc(ui,"Ищет ","Needs ")+str(g["role"]),role_color(str(g["role"])))
			if int(g["matches"])>0: chip(tags,loc(ui,"Сыграно: %d","Played: %d")%int(g["matches"]),CYAN)
			chip(tags,"%d Elo"%g["avg"],MUTED)
			var lineup := HBoxContainer.new()
			lineup.add_theme_constant_override("separation",5)
			info.add_child(lineup)
			for member in g["players"].slice(1):
				var portrait := LinkVisuals.avatar(Art.account_avatar(ui.career,str(member["id"])),26)
				portrait.tooltip_text=str(member["name"])
				portrait.mouse_filter=Control.MOUSE_FILTER_STOP
				lineup.add_child(portrait)
			var names := PackedStringArray()
			for member in g["players"].slice(1): names.append(str(member["name"]))
			var others := label(lineup,", ".join(names),12,MUTED)
			others.size_flags_horizontal=Control.SIZE_EXPAND_FILL
			others.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
			others.autowrap_mode=TextServer.AUTOWRAP_OFF
			others.clip_text=true
			slots(info,g["ids"].size(),RED)
			var reason := str(g["reason"])
			var ids: Array=g["ids"]
			var join := button(ui,line,loc(ui,"Откликнуться","Request to join"),func():
				if registry.members(ui.career,str(ids[0]))!=ids:
					ui.social_notice=loc(ui,"Состав изменился. Обнови поиск.","Party changed. Refresh search.")
					ui._set_social_tab("LFG")
				else: ui._request_join_npc_party(str(ids[0]),true),RED,true)
			join.name="LinkLFGJoin"
			join.size_flags_horizontal=Control.SIZE_SHRINK_END
			join.size_flags_vertical=Control.SIZE_SHRINK_CENTER
			join.custom_minimum_size=Vector2(168,38)
			join.alignment=HORIZONTAL_ALIGNMENT_CENTER
			LinkVisuals.decorate(join,"ARROW",RED,16)
			join.disabled=join.disabled or not reason.is_empty() or not ui.party_ids.is_empty() or ui.room_open
			if not reason.is_empty(): label(card,ui._t(reason),12,MUTED)
		status.text=loc(ui,"Групп: %d · показано: %d","Groups: %d · displayed: %d")%[count,mini(count,40)]
		if count==0: label(rows,loc(ui,"Подходящих групп сейчас нет. Попробуй изменить фильтры.","No matching groups right now. Try changing filters."),15,MUTED)
	search.text_changed.connect(func(value): ui.set_meta("LinkLFGQuery",value); render.call())
	elo.item_selected.connect(func(index): ui.set_meta("LinkLFGElo",index); render.call())
	role.item_selected.connect(func(index): ui.set_meta("LinkLFGRole",index); render.call())
	render.call()


static func communication_guide(ui, parent: Control) -> void:
	var body := panel(parent,Color("#10141f"))
	body.name="LinkCommunicationGuide"
	body.add_theme_constant_override("separation",12)
	var hero := panel(body,Color("#201b35"))
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation",14)
	hero.add_child(top)
	emblem(top,"?",PURPLE,64)
	var intro := VBoxContainer.new()
	intro.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	top.add_child(intro)
	chip(intro,"LINK  /  KNOWLEDGE BASE",PURPLE)
	label(intro,loc(ui,"Справочник общения","Communication guide"),28)
	label(intro,loc(ui,"Находи общий язык с игроками","Find common ground with players"),15,MUTED)
	var metrics := VBoxContainer.new()
	top.add_child(metrics)
	label(metrics,"35",30,CYAN)
	label(metrics,loc(ui,"ТЕМ  /  6 РАЗДЕЛОВ","TOPICS  /  6 SECTIONS"),11,MUTED)
	label(hero,loc(ui,"Выбери вопрос, скопируй его и отправь в личном диалоге. NPC отвечают с учётом характера, отношений и доступности.","Choose a prompt, copy it and send it in a direct message. NPC replies depend on personality, relationships and availability."),15)
	var groups: Array = [["Тренировки","Practice","#56dce2",[["TRAIN","Подход к тренировкам","Practice approach"],["AIM","Советы по точности","Accuracy advice"],["AWP","Игра со снайперской винтовкой","Sniper advice"],["UTILITY","Гранаты и тайминги","Utility and timing"],["MOVEMENT","Остановки и пики","Movement and peeks"],["MAP","Изучение карт","Map knowledge"],["DEMO","Разбор ошибок","Review mistakes"],["EQUIPMENT","Настройки и оборудование","Settings and gear"]]],["Тактика и роли","Tactics & roles","#a890ff",[["ROLE","Выбор позиции","Choose a role"],["IGL","Капитанские решения","Calling decisions"],["ECONOMY","Закупки и экономика раунда","Round economy"],["CLUTCH","Решения в меньшинстве","Clutch decisions"],["COMMUNICATION","Обмен информацией","Team information"],["ENTRY","Первый контакт","Opening duels"],["SUPPORT","Помощь тиммейтам","Supporting teammates"],["LURK","Игра на отрезании","Lurking"]]],["Карьера и результаты","Career & results","#efad89",[["TEAM","Выбор состава","Roster choices"],["EVENT","Подготовка к турнирам","Tournament preparation"],["ELO","Подход к рейтингу","Rating advice"],["RANK","Прогресс по рангу","Rank progression"],["GOALS","Личные цели","Personal goals"],["FEEDBACK","Общие советы по игре","General feedback"],["CELEBRATE","Обсудить успех","Discuss success"],["LOSS","Обсудить поражение","Discuss a loss"]]],["Жизнь и расписание","Life & schedule","#9dcc9a",[["SCHEDULE","Когда удобно общаться или играть","Availability discussion"],["REST","Восстановление","Recovery"],["STREAM","Обсудить стримы","Discuss streaming"],["WORK","Обсудить работу","Discuss work"],["STUDY","Обсудить учёбу","Discuss studies"],["TILT","Справляться с эмоциями","Manage tilt"],["PLAY","Обсудить совместную игру; не автоматический инвайт","Discuss playing; not an automatic invite"]]],["Отношения","Relationships","#ee718b",[["HELLO","Начать разговор","Start a conversation"],["FRIEND","Обсудить знакомство","Discuss friendship"],["PRAISE","Выразить уважение","Show appreciation"],["APOLOGY","Попытаться сгладить конфликт","Try to ease conflict"]]]]
	groups.append(["Совместная игра","Party guide","#ed985b",[]])
	var selected := clampi(int(ui.get_meta("LinkGuideCategory",0)),0,groups.size()-1)
	var tabs := GridContainer.new()
	tabs.columns=3 if ui.page_scroll.size.x>=1180 else 2
	tabs.add_theme_constant_override("h_separation",8)
	tabs.add_theme_constant_override("v_separation",8)
	body.add_child(tabs)
	var marks := ["01","02","03","04","05","06"]
	for i in range(groups.size()):
		var category: Array=groups[i]
		var nav := button(ui,tabs,marks[i]+"  "+loc(ui,category[0],category[1])+("  ·  GUIDE" if i==5 else "  ·  "+str(category[3].size())),func(): ui.set_meta("LinkGuideCategory",i); ui._set_social_tab("LINK_GUIDE"),Color(category[2]),i==selected)
		nav.custom_minimum_size.y=48
		nav.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		nav.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
	var group: Array=groups[selected]
	var accent := Color(group[2])
	var section := HBoxContainer.new()
	body.add_child(section)
	label(section,loc(ui,group[0],group[1]),22,accent).size_flags_horizontal=Control.SIZE_EXPAND_FILL
	chip(section,loc(ui,"МЕХАНИКА","MECHANICS") if selected==5 else loc(ui,"%d вопросов","%d prompts")%group[3].size(),accent)
	if selected==5 or selected==4: _guide_mechanics(ui,body,selected==5,accent)
	if selected==4: label(body,loc(ui,"Примеры сообщений","Message examples"),20,accent)
	var bank = preload("res://scripts/npc_dialogue_situations.gd")
	var search := LineEdit.new()
	input_style(search)
	search.placeholder_text=loc(ui,"Поиск по всем 35 темам…","Search all 35 topics…")
	search.clear_button_enabled=true
	body.add_child(search)
	var results := label(body,"",13,MUTED)
	var empty := panel(body,Color("#191f2d"))
	label(empty,loc(ui,"Ничего не найдено","No matching topics"),20,PURPLE)
	label(empty,loc(ui,"Попробуй короткое слово: аим, пати, доверие, тренировка.","Try a short keyword: aim, party, trust, practice."),14,MUTED)
	button(ui,empty,loc(ui,"Очистить поиск","Clear search"),func(): search.clear(); search.text_changed.emit(""),PURPLE)
	var empty_frame := empty.get_parent() as Control
	empty_frame.hide()
	var grid := GridContainer.new()
	grid.columns=2 if ui.page_scroll.size.x>=1100 else 1
	grid.add_theme_constant_override("h_separation",10)
	grid.add_theme_constant_override("v_separation",10)
	body.add_child(grid)
	var render := func(value: String):
		for child in grid.get_children():
			grid.remove_child(child)
			child.queue_free()
		var query := value.strip_edges().to_lower()
		var entries: Array=[]
		for category in groups:
			if query.is_empty() and category!=group: continue
			for item in category[3]:
				var topic: Dictionary=bank.TOPICS[item[0]]
				var haystack := (str(item)+" "+str(topic["ru"])+" "+str(topic["en"])+" "+str(category[0])+" "+str(category[1])).to_lower()
				if query.is_empty() or haystack.contains(query): entries.append([item,Color(category[2]),loc(ui,category[0],category[1])])
		results.text=loc(ui,"Найдено тем: %d","Topics found: %d")%entries.size() if not query.is_empty() else ""
		results.visible=not query.is_empty()
		empty_frame.visible=not query.is_empty() and entries.is_empty()
		grid.visible=not entries.is_empty()
		var number := 0
		for entry in entries:
			var item: Array=entry[0]
			var card_accent: Color=entry[1]
			number+=1
			var topic: Dictionary=bank.TOPICS[item[0]]
			var phrases: Array=topic["ru" if ui.ui_language=="ru" else "en"]
			var phrase := str(phrases[0])
			var tile := panel(grid,Color("#191f2d"))
			var skin := style(Color("#191f2d"),card_accent.darkened(0.65))
			skin.border_width_left=3
			tile.get_parent().add_theme_stylebox_override("panel",skin)
			tile.add_theme_constant_override("separation",7)
			var heading := HBoxContainer.new()
			tile.add_child(heading)
			chip(heading,"%02d"%number,card_accent)
			label(heading,str(entry[2]),12,card_accent)
			var bubble := panel(tile,Color("#222938"))
			label(bubble,phrase,17)
			label(tile,loc(ui,"ЗАЧЕМ ПИСАТЬ","WHY ASK"),11,card_accent)
			label(tile,loc(ui,item[1],item[2]),14,INK)
			var copy := button(ui,tile,loc(ui,"Копировать вопрос  ›","Copy prompt  ›"),func(): DisplayServer.clipboard_set(phrase),card_accent)
			copy.custom_minimum_size.y=38
			copy.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
			copy.pressed.connect(func(): copy.text=loc(ui,"Скопировано ✓","Copied ✓"))
			if phrases.size()>1:
				var alternate := str(phrases[1])
				label(tile,loc(ui,"Другой вариант","Alternative wording"),12,MUTED)
				var alt := button(ui,tile,alternate,func(): DisplayServer.clipboard_set(alternate),card_accent)
				alt.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
				alt.custom_minimum_size.y=36
				alt.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
				alt.tooltip_text=alternate
				alt.pressed.connect(func(): alt.text=loc(ui,"Скопировано ✓","Copied ✓"))
	search.text_changed.connect(render)
	render.call("")
	var note := panel(body,Color("#171c29"))
	label(note,loc(ui,"Важно: общение не гарантирует ответ, приглашение в пати или прирост навыков. Не спамь одинаковыми вопросами.","Note: messaging does not guarantee a reply, party invitation or skill gain. Avoid repeating the same questions."),13,MUTED)


static func _guide_mechanics(ui, parent: Control, party: bool, accent: Color) -> void:
	var rows: Array
	if party:
		rows=[
			["01","Найди игрока","Find a player","В LINK открой диалоги или поиск пати Underground. Войди в FACEIT, проверь статус игрока и свободные места: максимум пять человек вместе с тобой.","Open LINK messages or Underground LFG. Sign into FACEIT, check presence and available slots: five players including you."],
			["02","Предложи сыграть","Invite to play","Используй приглашение в пати или напиши «Го FACEIT в пати?». Сообщение может запустить реальное приглашение, если система распознает намерение и разрешит действие.","Use a party invite or write 'Want to queue FACEIT?'. A recognized message can trigger a real invite when the action is allowed."],
			["03","Почему могут отказать","Why players decline","Разница Elo, занятость, усталость, низкое доверие, конфликт, заполненное лобби и лимит повторных приглашений влияют на результат. Незнакомые игроки оценивают интерес к совместной игре отдельно.","Elo gap, availability, fatigue, low trust, conflict, a full lobby and invite cooldown affect the result. Strangers also evaluate their interest in playing together."],
			["04","После отказа","After a decline","Не повторяй приглашение сразу. Подожди, пока игрок освободится, развивай знакомство и выбирай подходящих по рейтингу партнёров. Перерисовка меню не меняет решение NPC.","Do not immediately repeat an invite. Wait until the player is available, build rapport and choose compatible partners. Reopening the UI does not reroll consent."]
		]
	else:
		rows=[
			["01","Доверие и контакт","Trust and contact","Для друзей доступны действия общения: похвала, обсуждение тактики, обычный контакт и извинение. Между такими действиями должно пройти 60 игровых минут; это не лимит обычных сообщений.","Friends have social actions: praise, tactics, check-in and apology. These actions share a 60 in-game minute cooldown, separate from ordinary messages."],
			["02","Сыгранность","Chemistry","Совместные матчи без конфликтов повышают сыгранность. Победы и хорошая личная игра помогают доверию; споры о ролях и сильный стресс ухудшают отношения.","Shared matches without conflict improve chemistry. Wins and good personal performance help trust; role disputes and high stress damage relations."],
			["03","Восстановление отношений","Repair relationships","Извинение как социальное действие снижает напряжение, если оно есть. Не спамь сообщениями и не требуй ответа от занятого игрока.","The apology social action reduces existing tension. Avoid message spam and demanding replies from busy players."],
			["04","Долгая дружба","Long-term friendship","Уровни дружбы зависят от времени, доверия, совместных матчей или отдельных дней позитивного общения. Одних сообщений недостаточно; конфликт может временно отключить преимущества дружбы.","Friendship levels depend on time, trust, shared matches or distinct days of positive contact. Message volume alone is insufficient; conflict can suspend friendship benefits."]
		]
	var layout := GridContainer.new()
	layout.columns=2 if ui.page_scroll.size.x>=1180 else 1
	layout.add_theme_constant_override("h_separation",10)
	layout.add_theme_constant_override("v_separation",10)
	parent.add_child(layout)
	for item in rows:
		var tile := panel(layout,Color("#191f2d"))
		var skin := style(Color("#191f2d"),accent.darkened(0.55))
		skin.border_width_top=3
		tile.get_parent().add_theme_stylebox_override("panel",skin)
		var head := HBoxContainer.new()
		tile.add_child(head)
		emblem(head,item[0],accent,38)
		label(head,loc(ui,item[1],item[2]),18,accent)
		label(tile,loc(ui,item[3],item[4]),15)
	if party:
		var status := panel(parent,Color("#252019"))
		label(status,loc(ui,"ТВОЁ ЛОББИ","YOUR LOBBY"),12,accent)
		var occupancy := clampi(ui.party_ids.size()+1,1,5)
		label(status,loc(ui,"%d из 5 игроков","%d of 5 players")%occupancy,24,INK)
		slots(status,occupancy,accent)
		label(status,loc(ui,"Свободных мест: %d","Open slots: %d")%(5-occupancy),14,MUTED)
		button(ui,parent,loc(ui,"Открыть поиск пати  ›","Open party finder  ›"),Callable(ui,"_set_social_tab").bind("LFG"),accent,true).disabled=not Accounts.signed_in(ui.career) or ui.match_busy or ui.activity_busy or ui.planner_running
	else:
		_guide_action_cards(ui,parent)
		var progress := panel(parent,Color("#201b35"))
		label(progress,loc(ui,"Уровни дружбы · обычный путь","Friendship levels · standard path"),19,PURPLE)
		for step in [["2","7","50","5","3"],["3","30","65","12","8"],["4","90","75","25","15"]]:
			var stage := panel(progress,Color("#191b2b"))
			var line := HBoxContainer.new()
			stage.add_child(line)
			emblem(line,step[0],PURPLE,44)
			var detail := VBoxContainer.new()
			detail.size_flags_horizontal=Control.SIZE_EXPAND_FILL
			line.add_child(detail)
			label(detail,loc(ui,"Уровень %s · от %s дней","Level %s · from %s days")%[step[0],step[1]],17)
			label(detail,loc(ui,"Доверие от %s · %s матчей ИЛИ %s дней общения","Trust %s+ · %s matches OR %s contact days")%[step[2],step[3],step[4]],14,MUTED)
		label(progress,loc(ui,"Для активности преимуществ нужно доверие от 45 и напряжение ниже 40. У друзей детства есть отдельные условия.","Active benefits require trust of at least 45 and tension below 40. Childhood friends have separate conditions."),13,MUTED)


static func _guide_action_cards(ui, parent: Control) -> void:
	label(parent,loc(ui,"Что улучшает отношения","What improves relationships"),20,RED)
	label(parent,loc(ui,"Специальные действия с друзьями · не обычные текстовые сообщения","Friend-only social actions · not ordinary text messages"),13,MUTED)
	var grid := GridContainer.new()
	grid.columns=2 if ui.page_scroll.size.x>=1180 else 1
	grid.add_theme_constant_override("h_separation",10)
	grid.add_theme_constant_override("v_separation",10)
	parent.add_child(grid)
	for item in [["Похвала","Praise","+2","0","−1"],["Тактика","Tactics","+1","+2","−2"],["Обычный контакт","Check-in","+1","0","0"],["Извинение при конфликте","Apology during conflict","+4","0","−12"]]:
		var tile := panel(grid,Color("#191f2d"))
		label(tile,loc(ui,item[0],item[1]),17)
		var values := HBoxContainer.new()
		tile.add_child(values)
		for j in range(3):
			var cell := VBoxContainer.new()
			cell.size_flags_horizontal=Control.SIZE_EXPAND_FILL
			values.add_child(cell)
			label(cell,item[j+2],23,Color("#9dcc9a") if item[j+2]!="0" else MUTED)
			label(cell,[loc(ui,"Доверие","Trust"),loc(ui,"Сыгранность","Chemistry"),loc(ui,"Напряжение","Tension")][j],12,MUTED)


static func _guide_personal(ui, parent: Control, id: String) -> void:
	var social: Dictionary=Rules.social(ui.career)
	var friend: bool=id in social.get("friends",[])
	var blocked: bool=id in social.get("blocked",[])
	var muted: bool=id in social.get("muted",[])
	var bond: Dictionary=social.get("bonds",{}).get(id,{})
	var card := _identity_card(parent,RED)
	chip(card,loc(ui,"ЛИЧНАЯ ПОДСКАЗКА","PERSONAL GUIDE"),RED)
	label(card,loc(ui,"Как развивать знакомство","Build your relationship"),22)
	label(card,loc(ui,"Только для тебя · текущий аккаунт FACEIT","Only you · current FACEIT account"),12,MUTED)
	if blocked or muted:
		label(card,loc(ui,"Общение ограничено настройками контакта.","Communication is restricted by contact settings."),15,RED)
		return
	if bond.is_empty() and not friend:
		label(card,loc(ui,"Пока нет истории отношений. Начни с обычного знакомства или совместной игры.","No relationship history yet. Start with a conversation or a shared game."),15)
	else:
		var trust := clampi(int(bond.get("trust",40)),0,100)
		var chemistry := clampi(int(bond.get("chemistry",0)),0,100)
		var tension := clampi(int(bond.get("tension",0)),0,100)
		var metrics := columns(ui,card)
		for entry in [[loc(ui,"Доверие","Trust"),trust,CYAN],[loc(ui,"Сыгранность","Chemistry"),chemistry,PURPLE],[loc(ui,"Напряжение","Tension"),tension,RED]]:
			var tile := panel(metrics,Color("#191f2d"))
			label(tile,entry[0],13,MUTED)
			label(tile,"%d / 100"%entry[1],24,entry[2])
			var bar := ProgressBar.new()
			bar.max_value=100
			bar.value=entry[1]
			bar.show_percentage=false
			bar.custom_minimum_size.y=7
			var fill := StyleBoxFlat.new()
			fill.bg_color=entry[2]
			fill.set_corner_radius_all(4)
			bar.add_theme_stylebox_override("fill",fill)
			tile.add_child(bar)
		var advice := loc(ui,"Поддерживай контакт и играй вместе без конфликтов.","Stay in touch and play together without conflict.")
		if tension>=40:
			advice=loc(ui,"Отношения напряжены. Дай собеседнику время; если вы друзья, используй извинение при конфликте.","Relations are strained. Give them time; if you are friends, use the apology action after conflict.")
		elif not friend:
			advice=loc(ui,"Вы пока не друзья. Общайся без давления и предложи дружбу, когда знакомство станет устойчивее.","You are not friends yet. Talk without pressure and offer friendship once rapport improves.")
		elif trust<45:
			advice=loc(ui,"Доверие пока невысокое. Помогают спокойное общение и совместные матчи.","Trust is still low. Calm conversations and shared matches can help.")
		elif chemistry<40:
			advice=loc(ui,"Развивай сыгранность через совместные матчи и обсуждение тактики.","Build chemistry through shared matches and tactical discussion.")
		label(card,loc(ui,"РЕКОМЕНДАЦИЯ","RECOMMENDATION"),12,RED)
		label(card,advice,15)
	button(ui,card,loc(ui,"Открыть справочник отношений  ›","Open relationship guide  ›"),func(): ui.set_meta("LinkGuideCategory",4); ui._set_social_tab("LINK_GUIDE"),RED,true)
