extends RefCounted

# Dedicated FACEIT social surfaces. No gameplay state, timers, or networking.
const Art = preload("res://scripts/visual_assets.gd")
const Icons = preload("res://scripts/link_visuals.gd")
const Accounts = preload("res://scripts/faceit_accounts.gd")
const Rules = preload("res://scripts/faceit_rules.gd")
const INK := Color("#f4f3f1")
const MUTED := Color("#a8a6a4")
const ORANGE := Color("#ff8b4e")
const ONLINE := Color("#63d6a1")
const SURFACE := Color("#1d2027")
const EDGE := Color("#343942")

static func skin(bg: Color, edge: Color, x: float = 12.0, y: float = 9.0) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color=bg
	s.border_color=edge
	s.set_border_width_all(1)
	s.set_corner_radius_all(10)
	# Same opt-out used by the matchmaking panel: preserve deliberate local accents.
	s.set_meta("lobby_surface",true)
	s.content_margin_left=x
	s.content_margin_right=x
	s.content_margin_top=y
	s.content_margin_bottom=y
	return s

static func surface(parent: Control, bg: Color = SURFACE, edge: Color = EDGE, x: float = 12.0, y: float = 9.0) -> VBoxContainer:
	var panel := PanelContainer.new()
	panel.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	panel.add_theme_stylebox_override("panel",skin(bg,edge,x,y))
	parent.add_child(panel)
	var body := VBoxContainer.new()
	body.add_theme_constant_override("separation",6)
	panel.add_child(body)
	return body

static func caption(ui, value: String, size: int, tint: Color = INK, strong: bool = false) -> Label:
	var l: Label=ui._label(value,size,tint,strong)
	l.add_theme_color_override("font_color",tint)
	l.add_theme_font_size_override("font_size",size)
	return l

static func action(button: Button, primary: bool = false, glyph: String = "") -> void:
	var normal := skin(Color("#f36a30") if primary else Color("#252a33"),Color("#ff9258") if primary else EDGE,12,7)
	button.add_theme_stylebox_override("normal",normal)
	button.add_theme_stylebox_override("hover",skin(Color("#ff884a") if primary else Color("#303743"),ORANGE,12,7))
	var pressed := skin(Color("#d75122") if primary else Color("#3d302a"),ORANGE,12,7)
	button.add_theme_stylebox_override("pressed",pressed)
	button.add_theme_stylebox_override("hover_pressed",pressed)
	button.add_theme_stylebox_override("disabled",skin(Color("#20232a"),Color("#30343c"),12,7))
	button.add_theme_stylebox_override("focus",skin(Color.TRANSPARENT,ORANGE,12,7))
	for key in ["font_color","font_hover_color","font_pressed_color","font_hover_pressed_color","font_focus_color"]:
		button.add_theme_color_override(key,Color("#17100b") if primary else INK)
	button.add_theme_color_override("font_disabled_color",Color("#80848c"))
	button.custom_minimum_size.y=36
	button.size_flags_vertical=Control.SIZE_SHRINK_CENTER
	button.add_theme_font_size_override("font_size",14)
	if not glyph.is_empty(): Icons.decorate(button,glyph,Color("#17100b") if primary else ORANGE,16)
	button.tooltip_text=button.text if button.tooltip_text.is_empty() else button.tooltip_text

static func flow(parent: Control) -> HFlowContainer:
	var row := HFlowContainer.new()
	row.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	row.add_theme_constant_override("h_separation",8)
	row.add_theme_constant_override("v_separation",7)
	parent.add_child(row)
	return row

static func metric(ui, row: Control, title: String, key: String, tint: Color) -> VBoxContainer:
	var card := surface(row,Color("#232730").lerp(tint,0.055),EDGE.lerp(tint,0.13),12,8)
	var frame := card.get_parent() as PanelContainer
	frame.custom_minimum_size.x=124
	card.add_child(caption(ui,title,12,MUTED,true))
	var value := caption(ui,"—",25,tint,true)
	value.name=key
	card.add_child(value)
	return card

static func refresh(ui, contacts: Array) -> void:
	var friends := 0
	var online := 0
	for contact in contacts:
		if not bool(contact.get("friend",true)): continue
		friends+=1
		online+=int(contact["status"] in ["ONLINE","PARTY","QUEUED FOR FACEIT"])
	for item in [["SocialPresenceSummary",str(friends)],["SocialOnlineCount",str(online)],["SocialPartyCount","%d / 5" % (ui.party_ids.size()+1)]]:
		var label := ui.page_container.find_child(item[0],true,false) as Label
		if is_instance_valid(label) and label.text!=item[1]: label.text=item[1]
	var slots := ui.page_container.find_child("SocialPartySlots",true,false) as HBoxContainer
	if is_instance_valid(slots):
		for i in range(slots.get_child_count()):
			var dot := slots.get_child(i) as Panel
			var active: bool=i<=ui.party_ids.size()
			dot.add_theme_stylebox_override("panel",skin(ORANGE if active else Color("#303640"),ORANGE if active else EDGE,0,0))

static func header(ui, contacts: Array) -> void:
	var titles := {"FRIENDS":"Друзья и сообщество","MESSAGES":"Диалоги FACEIT","INCOMING":"Входящие заявки","OUTGOING":"Исходящие заявки","INVITES":"Приглашения","COMMUNITY":"Сообщества","FILTERS":"Фильтры общения"}
	var hero := surface(ui.page_container,Color("#1b2028"),Color("#454039"),14,11)
	hero.name="SocialCommandCenter"
	var frame := hero.get_parent() as PanelContainer
	var hero_skin := skin(Color("#1b2028"),Color("#454039"),14,11)
	hero_skin.border_width_left=3
	hero_skin.border_color=Color("#a7643d")
	frame.add_theme_stylebox_override("panel",hero_skin)
	var commands := flow(hero)
	var heading := VBoxContainer.new()
	heading.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	heading.add_theme_constant_override("separation",2)
	commands.add_child(heading)
	heading.add_child(caption(ui,"FACEIT  /  СОЦИАЛЬНЫЙ ЦЕНТР",12,ORANGE,true))
	heading.add_child(caption(ui,str(titles.get(ui.social_tab,"Друзья и сообщество")),29,INK,true))
	var search: Button=ui._button("Найти игроков",Callable(ui,"_show_page").bind("LADDER"),true)
	action(search,true,"LFG")
	commands.add_child(search)
	var back: Button=ui._button("К матчмейкингу",Callable(ui,"_faceit_open_play"),false)
	back.name="FaceitSocialBack"
	back.disabled=ui.match_busy or ui.activity_busy
	action(back,false,"FACEIT")
	commands.add_child(back)
	if ui.social_tab=="FRIENDS":
		var link: Button=ui._button("Мой LINK",Callable(ui,"_set_social_tab").bind("LINK_DM"),false)
		action(link,false,"LINK")
		commands.add_child(link)
	var stats := flow(hero)
	metric(ui,stats,"ДРУЗЬЯ","SocialPresenceSummary",INK)
	metric(ui,stats,"ДОСТУПНЫ","SocialOnlineCount",ONLINE)
	var party := metric(ui,stats,"ГРУППА","SocialPartyCount",ORANGE)
	var slots := HBoxContainer.new()
	slots.name="SocialPartySlots"
	slots.add_theme_constant_override("separation",4)
	party.add_child(slots)
	for i in range(5):
		var slot := Panel.new()
		slot.custom_minimum_size=Vector2(12,5)
		slots.add_child(slot)
	var account := surface(stats,Color("#232730"),EDGE,12,8)
	(account.get_parent() as Control).custom_minimum_size.x=214
	account.add_child(caption(ui,"ТВОЙ АККАУНТ",12,MUTED,true))
	var user := HBoxContainer.new()
	user.add_theme_constant_override("separation",8)
	account.add_child(user)
	user.add_child(Icons.avatar(Art.account_avatar(ui.career,"you"),36))
	var identity := VBoxContainer.new()
	identity.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	identity.add_theme_constant_override("separation",1)
	user.add_child(identity)
	var nick := caption(ui,Accounts.nickname(ui.career),17,INK,true)
	nick.clip_text=true
	nick.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
	nick.tooltip_text=nick.text
	identity.add_child(nick)
	var elo := int(ui.career["elo"])
	identity.add_child(caption(ui,"LVL %d  ·  %d ELO" % [Rules.level(elo),elo],13,ORANGE,true))
	var mixed := Rules.mixed_party(ui.career,ui.party_ids)
	var rules := caption(ui,"Пати: разница до 1000 ELO, если кто-то ниже 2000. Для группы 2000+ лимита нет." if not mixed else "Смешанная группа: применяется уменьшенный ELO за матч.",13,ORANGE if mixed else MUTED)
	rules.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	rules.tooltip_text="Если хотя бы один участник ниже 2000 ELO, разница между самым низким и высоким рейтингом не более 1000. При 2000+ у всех — без лимита. Близкие друзья иногда могут играть с большей разницей рейтинга."
	hero.add_child(rules)
	if ui.social_tab=="FRIENDS":
		var note := caption(ui,"Друзья привязаны к этому аккаунту FACEIT. При продаже аккаунта сохрани нужные контакты в LINK.",13,MUTED)
		note.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
		hero.add_child(note)
	if not ui.social_notice.is_empty():
		var notice := caption(ui,ui.social_notice,13,ONLINE,true)
		notice.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
		hero.add_child(notice)
	refresh(ui,contacts)

# Measure the real scroll viewport, not a stale page width at construction.
# Reflow existing controls in place: search, selection and drafts survive.
static func responsive_columns(workspace: BoxContainer, viewport: Control) -> void:
	if not is_instance_valid(workspace) or not is_instance_valid(viewport): return
	var vertical := viewport.size.x<780.0
	if workspace.vertical!=vertical: workspace.vertical=vertical

static func contact_style(button: Button, selected: bool) -> void:
	var normal := skin(Color("#372b26") if selected else Color("#20252d"),ORANGE if selected else EDGE,0,0)
	if selected: normal.border_width_left=3
	button.add_theme_stylebox_override("normal",normal)
	button.add_theme_stylebox_override("hover",skin(Color("#30353f"),ORANGE,0,0))
	button.add_theme_stylebox_override("pressed",skin(Color("#493329"),ORANGE,0,0))
	button.add_theme_stylebox_override("focus",skin(Color.TRANSPARENT,ORANGE,0,0))
	button.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND

static func relation_meter(ui, parent: Control, name: String, value: int, tint: Color) -> void:
	var metric_box := surface(parent,Color("#232730"),EDGE,9,7)
	(metric_box.get_parent() as Control).custom_minimum_size.x=104
	metric_box.add_child(caption(ui,name,12,MUTED))
	metric_box.add_child(caption(ui,str(value)+" / 100",16,tint,true))
	var bar := ProgressBar.new()
	bar.show_percentage=false
	bar.max_value=100
	bar.value=clampi(value,0,100)
	bar.custom_minimum_size.y=6
	bar.add_theme_stylebox_override("background",skin(Color("#353b45"),Color("#353b45"),0,0))
	bar.add_theme_stylebox_override("fill",skin(tint,tint,0,0))
	metric_box.add_child(bar)
