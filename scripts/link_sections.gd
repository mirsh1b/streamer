extends RefCounted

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
	if size>=16: l.add_theme_font_override("font",heading_font())
	l.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	parent.add_child(l)
	return l

static var _heading: FontVariation
static func heading_font() -> FontVariation:
	if _heading==null:
		_heading=FontVariation.new()
		_heading.base_font=ThemeDB.fallback_font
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
	if parent is HBoxContainer: p.size_flags_vertical=Control.SIZE_EXPAND_FILL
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

static func columns(ui, parent: Control) -> BoxContainer:
	var row: BoxContainer=HBoxContainer.new() if ui.page_scroll.size.x>=1180 else VBoxContainer.new()
	row.add_theme_constant_override("separation",10)
	row.size_flags_vertical=Control.SIZE_EXPAND_FILL
	parent.add_child(row)
	return row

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
	scroll.custom_minimum_size.y=300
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

static func general(ui, body: Control, s: Dictionary, group: String, joined: bool) -> void:
	divider(body)
	var scroll := ScrollContainer.new()
	scroll.name="LinkPublicHistory"
	scroll.size_flags_vertical=Control.SIZE_EXPAND_FILL
	scroll.custom_minimum_size.y=250
	scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	body.add_child(scroll)
	var history := VBoxContainer.new()
	history.add_theme_constant_override("separation",10)
	history.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	scroll.add_child(history)
	var shown := 0
	for msg in Channels.posts(ui.career,group):
		if not msg is Dictionary: continue
		var id := str(msg.get("id",""))
		if id!="you" and (id in s["blocked"] or id in s["muted"]): continue
		var row := HBoxContainer.new()
		history.add_child(row)
		row.add_child(LinkVisuals.avatar(Art.avatar("link_player" if id=="you" else id),38))
		var bubble := panel(row,Color("#193039") if id=="you" else Color("#202636"))
		var at := int(msg.get("at",0))
		label(bubble,"%s  ·  D%d %02d:%02d"%[str(msg.get("name","")),floori(float(at)/1440.0)+1,floori(float(posmod(at,1440))/60.0),posmod(at,60)],14,CYAN if id=="you" else PURPLE)
		label(bubble,Channels.message(msg,ui.ui_language),15)
		shown+=1
	if shown==0:
		label(history,loc(ui,"Начало истории канала","Start of channel history"),20,PURPLE)
		label(history,loc(ui,"Здесь появляются сообщения участников после реально завершённых матчей. Вступи, чтобы написать первым.","Members post here after actual completed matches. Join to start the conversation."),14,MUTED)
	scroll.get_v_scroll_bar().changed.connect(func(): scroll.set_deferred("scroll_vertical",int(scroll.get_v_scroll_bar().max_value)),CONNECT_ONE_SHOT)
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

static func identity(ui, parent: Control) -> void:
	var card := panel(parent,Color("#151a26"))
	card.name="LinkIdentityPanel"
	var s := Channels.state(ui.career)
	label(card,loc(ui,"ПРОФИЛЬ LINK","LINK PROFILE"),24,PURPLE)
	card.add_child(LinkVisuals.avatar(Art.avatar("link_player"),80))
	label(card,loc(ui,"Отдельная публичная личность","Independent public identity"),19)
	label(card,loc(ui,"Имя и публичные сообщества LINK хранятся отдельно от аккаунтов FACEIT. Личные диалоги и приглашения пока используют текущий FACEIT-профиль.","LINK name and public communities are stored separately from FACEIT accounts. Private messages and party invitations still use the current FACEIT profile."),14,MUTED)
	var edit := LineEdit.new()
	edit.name="LinkIdentityName"
	edit.text=str(s["nickname"])
	edit.max_length=32
	edit.custom_minimum_size.y=42
	card.add_child(edit)
	var notice := label(card,"",13,RED)
	var save := button(ui,card,loc(ui,"Сохранить имя","Save name") if bool(s["registered"]) else loc(ui,"Создать профиль","Create profile"),func():
		if ui.match_busy or ui.activity_busy or ui.planner_running: return
		if Channels.register(ui.career,edit.text): ui._save_faceit_social()
		else: notice.text=loc(ui,"Имя: от 2 до 32 символов.","Name: 2 to 32 characters."),PURPLE,true)
	save.name="LinkIdentitySave"
	label(card,loc(ui,"Сообщества: %d / %d","Communities: %d / %d")%[s["memberships"].size(),Rules.COMMUNITIES.size()],15,CYAN)
	button(ui,card,loc(ui,"Открыть LINK Classic","Open LINK Classic"),Callable(ui,"_set_social_tab").bind("COMMUNITY"),PURPLE)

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
	label(body,loc(ui,"Реальные доступные группы · запрос вступления требует согласия","Real available groups · joining requires consent"),13,MUTED)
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
	label(side,loc(ui,"Группы обновляются по текущему игровому времени. Состав и согласие повторно проверяются при запросе.","Groups reflect current game time. Lineup and consent are rechecked on request."),13,MUTED)
	var status := label(body,"",13,MUTED)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size.y=320
	scroll.size_flags_vertical=Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	body.add_child(scroll)
	var rows := VBoxContainer.new()
	rows.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	rows.add_theme_constant_override("separation",8)
	scroll.add_child(rows)
	var groups := []
	for ids in World.open_npc_parties(ui.career):
		var players: Array=[]
		for id in ids:
			var p := World.profile(ui.career,str(id))
			if not p.is_empty(): players.append(p)
		if players.size()==ids.size(): groups.append({"ids":ids,"players":players,"avg":roundi(Pro.average(players)),"reason":Rules.join_party_reason(ui.career,ids)})
	groups.sort_custom(func(a,b): return (str(a["reason"]).is_empty() and not str(b["reason"]).is_empty()) if str(a["reason"]).is_empty()!=str(b["reason"]).is_empty() else absi(int(a["avg"])-int(ui.career["elo"]))<absi(int(b["avg"])-int(ui.career["elo"])))
	var render := func():
		for child in rows.get_children(): rows.remove_child(child); child.queue_free()
		var count := 0
		var query := search.text.strip_edges().to_lower()
		for g in groups:
			if int(g["avg"])<elo.get_selected_id(): continue
			if not query.is_empty() and not g["players"].any(func(p): return str(p["name"]).to_lower().contains(query)): continue
			if role.selected>0 and not g["players"].any(func(p): return str(p.get("preferred_role",""))==role.get_item_text(role.selected)): continue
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
			label(info,loc(ui,"Открытая группа","Open party"),16,INK)
			var tags := HBoxContainer.new()
			info.add_child(tags)
			chip(tags,str(first.get("preferred_role","—")),role_color(str(first.get("preferred_role",""))))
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
				if World.npc_party(ui.career,str(ids[0]))!=ids:
					ui.social_notice=loc(ui,"Состав изменился. Обнови поиск.","Party changed. Refresh search.")
					ui._set_social_tab("LFG")
				else: ui._request_join_npc_party(str(ids[0])),RED,true)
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
