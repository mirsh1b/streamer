extends RefCounted

const Art = preload("res://scripts/visual_assets.gd")
const Accounts = preload("res://scripts/faceit_accounts.gd")
const World = preload("res://scripts/faceit_world.gd")
const Rules = preload("res://scripts/faceit_rules.gd")
const Moderation = preload("res://scripts/faceit_moderation.gd")
const ORANGE := Color("#ff641d")
const WHITE := Color("#ececee")
const MUTED := Color("#a5a5a9")
const BG := Color("#1b1b1d")

static func words(ui, en: String, ru: String) -> String:
	return ru if str(ui.ui_language)=="ru" else en

static func line(ui, parent: Control, value: String, size: int = 12, tint: Color = WHITE, strong: bool = false) -> Label:
	var item: Label = ui._label(value,size,tint,strong)
	item.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	parent.add_child(item)
	return item

static func panel(ui, parent: Control, heading: String = "", minimum: float = 0.0) -> VBoxContainer:
	var box := PanelContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.custom_minimum_size.x = minimum
	box.add_theme_stylebox_override("panel",ui._make_style(BG,Color("#343436"),6))
	parent.add_child(box)
	var margin := MarginContainer.new()
	for edge in ["left","right","top","bottom"]:
		margin.add_theme_constant_override("margin_"+edge,10)
	box.add_child(margin)
	var content := VBoxContainer.new()
	content.add_theme_constant_override("separation",7)
	margin.add_child(content)
	if not heading.is_empty():
		line(ui,content,heading,13,MUTED,true)
	return content

static func orange_button(ui, title: String, action: Callable, selected: bool = true) -> Button:
	var button: Button = ui._button(title,action,false)
	button.add_theme_stylebox_override("normal",ui._make_style(ORANGE if selected else Color("#28282a"),ORANGE if selected else Color("#424244"),4))
	button.add_theme_stylebox_override("hover",ui._make_style(Color("#ff8549") if selected else Color("#38383b"),ORANGE,4))
	button.add_theme_stylebox_override("pressed",ui._make_style(Color("#d94709"),ORANGE,4))
	button.add_theme_color_override("font_color",WHITE)
	button.add_theme_color_override("font_hover_color",WHITE)
	button.add_theme_color_override("font_pressed_color",WHITE)
	button.custom_minimum_size.y = 34
	return button

static func header(ui) -> void:
	var c: Dictionary = ui.career
	var profile := World.player_profile(c)
	var banner := panel(ui,ui.page_container)
	banner.name = "FaceitPortalBanner"
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation",12)
	banner.add_child(row)
	row.add_child(Art.view(Art.account_avatar(c,"you"),Vector2(82,82)))
	var text := VBoxContainer.new()
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(text)
	line(ui,text,"FACEIT  /  CS2",12,ORANGE,true)
	line(ui,text,Accounts.nickname(c) if Accounts.signed_in(c) else words(ui,"SIGN IN","ВОЙТИ В АККАУНТ"),25,WHITE,true)
	if Accounts.signed_in(c):
		line(ui,text,"%s · %d ELO · EU CENTRAL" % [Rules.label(int(profile["elo"])),int(profile["elo"])],14,ORANGE,true)
		line(ui,text,words(ui,"LOCAL PLATFORM SESSION","ЛОКАЛЬНАЯ СЕССИЯ ПЛАТФОРМЫ"),10,MUTED)
	else:
		line(ui,text,words(ui,"Your career and account data stay saved.","Данные карьеры и аккаунтов сохраняются."),12,MUTED)
	var art := Art.view(Art.faceit_banner(),Vector2(175,88))
	row.add_child(art)
	var nav := HFlowContainer.new()
	banner.add_child(nav)
	if Accounts.signed_in(c):
		for item in [["PLAY",words(ui,"PLAY 5V5","ИГРАТЬ 5V5")],["ACCOUNTS",words(ui,"ACCOUNTS","АККАУНТЫ")],["AVATARS",words(ui,"AVATAR","АВАТАРКА")],["REPORTS",words(ui,"REPORTS","ЖАЛОБЫ")]]:
			var tab: Button = orange_button(ui,str(item[1]),Callable(ui,"_set_faceit_tab").bind(str(item[0])),ui.faceit_tab==item[0])
			tab.disabled = ui.match_busy or ui.activity_busy
			nav.add_child(tab)
		for item in [[words(ui,"MY PROFILE","МОЙ ПРОФИЛЬ"),Callable(ui,"_open_profile").bind("you")],[words(ui,"LADDER","РЕЙТИНГ"),Callable(ui,"_show_page").bind("LADDER")],[words(ui,"FRIENDS","ДРУЗЬЯ"),Callable(ui,"_show_page").bind("SOCIAL")],[words(ui,"MATCH HISTORY","ИСТОРИЯ"),Callable(ui,"_show_page").bind("STATS")]]:
			var link: Button = orange_button(ui,str(item[0]),item[1],false)
			link.disabled = ui.match_busy or ui.activity_busy
			nav.add_child(link)

static func accounts(ui) -> void:
	var c: Dictionary = ui.career
	var state := Accounts.state(c)
	var card := panel(ui,ui.page_container,words(ui,"CHOOSE ACCOUNT","ВЫБЕРИ АККАУНТ"))
	card.name = "FaceitAccountPicker"
	line(ui,card,words(ui,"Local simulation only. Do not enter real FACEIT credentials.","Это внутриигровая авторизация. Не вводи реальные пароли FACEIT."),12,MUTED)
	var busy: bool = ui.match_busy or ui.activity_busy or ui.room_open
	for id in state["own"]:
		var key := str(id)
		var account: Dictionary = state["own"][key]
		var entry := panel(ui,card)
		var row := HBoxContainer.new()
		entry.add_child(row)
		row.add_child(Art.view(Art.account_avatar(c,"you",key),Vector2(52,52)))
		var info := VBoxContainer.new()
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(info)
		line(ui,info,str(account["name"]),19,WHITE,true)
		line(ui,info,"%s · %d ELO · %d %s" % [words(ui,"MAIN","ОСНОВНОЙ") if key=="main" else words(ui,"ALT","ДОПОЛНИТЕЛЬНЫЙ"),int(Accounts.value(c,key,"elo",650)),int(Accounts.value(c,key,"matches",0)),words(ui,"MATCHES","МАТЧЕЙ")],12,MUTED)
		var active: bool = key==state["active"] and Accounts.signed_in(c)
		var has_pin := not str(account.get("pin_digest","")).is_empty()
		var pin: LineEdit = null
		var actions := HFlowContainer.new()
		entry.add_child(actions)
		if has_pin and not active:
			pin = LineEdit.new()
			pin.secret = true
			pin.max_length = 8
			pin.placeholder_text = "PIN (4–8)"
			actions.add_child(pin)
		var login := orange_button(ui,words(ui,"ACTIVE","АКТИВЕН") if active else words(ui,"SIGN IN","ВОЙТИ"),Callable(ui,"_faceit_sign_in_input").bind(key,pin),not active)
		login.disabled = active or busy
		actions.add_child(login)
		if active:
			line(ui,entry,words(ui,"PIN enabled","PIN включён") if has_pin else words(ui,"No local PIN","Без локального PIN"),11,MUTED)
	var create_card := panel(ui,card,words(ui,"NEW ACCOUNT","НОВЫЙ АККАУНТ"))
	line(ui,create_card,"%d / %d" % [state["own"].size(),Accounts.LIMIT],12,ORANGE,true)
	var nick := LineEdit.new()
	nick.placeholder_text = words(ui,"New FACEIT nickname","Новый ник FACEIT")
	nick.max_length = 20
	create_card.add_child(nick)
	var create := orange_button(ui,words(ui,"REGISTER ALT ACCOUNT","СОЗДАТЬ АККАУНТ"),Callable(ui,"_faceit_create_input").bind(nick))
	create.disabled = busy or state["own"].size()>=Accounts.LIMIT
	create_card.add_child(create)
	if Accounts.signed_in(c) and Accounts.active_id(c)=="main" and int(c["matches"])==0:
		var rename := orange_button(ui,words(ui,"SET MAIN NICKNAME","ИЗМЕНИТЬ ОСНОВНОЙ НИК"),Callable(ui,"_faceit_rename_input").bind(nick),false)
		rename.disabled = busy
		create_card.add_child(rename)
	if Accounts.signed_in(c):
		var security := panel(ui,card,words(ui,"LOCAL ACCOUNT PIN","ЛОКАЛЬНЫЙ PIN"))
		line(ui,security,words(ui,"Optional convenience lock, not secure online authentication. Leave new PIN blank to remove it.","Необязательная локальная блокировка, не интернет-авторизация. Пустой новый PIN удаляет блокировку."),11,MUTED)
		var old_pin := LineEdit.new()
		old_pin.secret = true
		old_pin.max_length = 8
		old_pin.placeholder_text = words(ui,"Current PIN (if set)","Текущий PIN (если есть)")
		security.add_child(old_pin)
		var new_pin := LineEdit.new()
		new_pin.secret = true
		new_pin.max_length = 8
		new_pin.placeholder_text = words(ui,"New PIN, 4–8 digits","Новый PIN, 4–8 цифр")
		security.add_child(new_pin)
		var change := orange_button(ui,words(ui,"SAVE PIN","СОХРАНИТЬ PIN"),Callable(ui,"_faceit_pin_input").bind(old_pin,new_pin),false)
		change.disabled = busy
		security.add_child(change)
		var logout := orange_button(ui,words(ui,"SIGN OUT","ВЫЙТИ ИЗ АККАУНТА"),Callable(ui,"_faceit_sign_out"),false)
		logout.disabled = busy
		card.add_child(logout)
	if not ui.social_notice.is_empty():
		line(ui,card,str(ui.social_notice),13,ORANGE,true)

static func avatars(ui) -> void:
	var c: Dictionary = ui.career
	var card := panel(ui,ui.page_container,words(ui,"CHOOSE YOUR AVATAR","ВЫБЕРИ АВАТАРКУ"))
	card.name = "FaceitAvatarPicker"
	line(ui,card,words(ui,"30 unique variants for this account. Changes do not affect your other accounts.","30 вариантов для этого аккаунта. Другие аккаунты не меняются."),12,MUTED)
	var state := Accounts.state(c)
	var key := "you:"+str(c.get("player_name","ROOKIE"))+":"+str(state["active"])
	var grid := HFlowContainer.new()
	grid.add_theme_constant_override("h_separation",8)
	grid.add_theme_constant_override("v_separation",8)
	card.add_child(grid)
	var labels := [words(ui,"ANIME","АНИМЕ"),words(ui,"MASCOT","МАСКОТ"),words(ui,"EMBLEM","ЭМБЛЕМА"),words(ui,"PIXEL","ПИКСЕЛЬ"),words(ui,"CYBER","КИБЕР")]
	var selected := Accounts.avatar_choice(c)
	for i in range(Accounts.AVATAR_CHOICES):
		var button := orange_button(ui,"%s %02d" % [labels[i%5],i+1],Callable(ui,"_faceit_set_avatar").bind(i),selected==i)
		button.icon = Art.avatar(key,i)
		button.expand_icon = true
		button.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		button.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
		button.add_theme_constant_override("icon_max_width",76)
		button.custom_minimum_size = Vector2(102,106)
		button.disabled = ui.match_busy or ui.activity_busy or ui.room_open
		grid.add_child(button)

static func profile_banner(ui, profile: Dictionary, rank: int) -> void:
	var card := panel(ui,ui.page_container)
	card.name = "FaceitProfileBanner"
	var row := HBoxContainer.new()
	card.add_child(row)
	row.add_child(Art.view(Art.account_avatar(ui.career,str(profile["id"])),Vector2(78,78)))
	var text := VBoxContainer.new()
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(text)
	line(ui,text,"FACEIT / "+str(profile["name"]),23,WHITE,true)
	line(ui,text,"%d ELO · %s · EU %s" % [int(profile["elo"]),Rules.label(int(profile["elo"])),"#%d" % rank if rank>0 else "—"],14,ORANGE,true)
	var buttons := HFlowContainer.new()
	text.add_child(buttons)
	if str(profile["id"])=="you" and Accounts.signed_in(ui.career):
		var edit := orange_button(ui,words(ui,"CHANGE AVATAR","СМЕНИТЬ АВАТАРКУ"),Callable(ui,"_set_faceit_tab").bind("AVATARS"),false)
		edit.disabled = ui.match_busy or ui.activity_busy or ui.room_open
		buttons.add_child(edit)
	elif str(profile["id"])!="you" and Accounts.signed_in(ui.career):
		var friend := Rules.is_friend(ui.career,str(profile["id"]))
		var add := orange_button(ui,words(ui,"REMOVE FRIEND","УДАЛИТЬ ИЗ ДРУЗЕЙ") if friend else words(ui,"ADD FRIEND","ДОБАВИТЬ В ДРУЗЬЯ"),Callable(ui,"_set_friend").bind(str(profile["id"]),not friend),not friend)
		add.disabled = ui.match_busy or ui.activity_busy or Rules.is_blocked(ui.career,str(profile["id"])) or (profile.has("retired_day") and not friend)
		buttons.add_child(add)
	row.add_child(Art.view(Art.faceit_banner(),Vector2(140,72)))

static func room_overview(ui, lobby: Dictionary, live: bool) -> void:
	var layout := HFlowContainer.new()
	layout.name = "FaceitRoomOverview"
	layout.add_theme_constant_override("h_separation",8)
	layout.add_theme_constant_override("v_separation",8)
	ui.page_container.add_child(layout)
	for column in range(3):
		if column==1:
			var middle := panel(ui,layout,words(ui,"MATCH DETAILS","ДЕТАЛИ МАТЧА"),190)
			line(ui,middle,"CS2  ·  5V5  ·  BO1",15,WHITE,true)
			line(ui,middle,words(ui,"SERVER","СЕРВЕР"),11,MUTED,true)
			line(ui,middle,"EU CENTRAL",15,WHITE,true)
			var map_name := str(lobby.get("map","MIRAGE"))
			line(ui,middle,words(ui,"MAP","КАРТА"),11,MUTED,true)
			middle.add_child(Art.view(Art.map_art(map_name),Vector2(140,78)))
			line(ui,middle,map_name,18,ORANGE,true)
			line(ui,middle,"ELO %+d / %+d" % [int(lobby.get("gain",0)),int(lobby.get("loss",0))],13,ORANGE,true)
			if not live:
				middle.add_child(orange_button(ui,words(ui,"BACK TO MATCHMAKING","В МАТЧМЕЙКИНГ"),Callable(ui,"_close_room")))
			else:
				line(ui,middle,words(ui,"Live statistics update below.","Статистика обновляется ниже."),11,MUTED)
			continue
		var side := 0 if column==0 else 1
		var heading := words(ui,"YOUR TEAM","ТВОЯ КОМАНДА") if side==0 else words(ui,"OPPONENTS","СОПЕРНИКИ")
		var team_box := panel(ui,layout,heading,245)
		team_box.name = "FaceitTeam"+str(side)
		for player in lobby.get("ours" if side==0 else "theirs",[]):
			if not player is Dictionary:
				continue
			var entry := panel(ui,team_box)
			var row := HBoxContainer.new()
			entry.add_child(row)
			var id := str(player.get("id",""))
			row.add_child(Art.view(Art.account_avatar(ui.career,id,str(player.get("account_id",""))),Vector2(35,35)))
			var info := VBoxContainer.new()
			info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			row.add_child(info)
			var nick: Button = ui._button(str(player.get("name","—")),Callable(ui,"_open_profile").bind(id),false)
			nick.custom_minimum_size.y = 24
			nick.clip_text = true
			nick.disabled = live or id.is_empty()
			info.add_child(nick)
			line(ui,info,"%d ELO · %s · #%d" % [int(player.get("elo",0)),Rules.label(int(player.get("elo",650))),int(player.get("rank",0))],11,ORANGE,true)
			var stats: Dictionary = player.get("stats",{})
			line(ui,entry,"%d %s · %s" % [int(player.get("matches",0)),words(ui,"MATCHES","МАТЧЕЙ"),str(player.get("role",player.get("preferred_role","")))],11,MUTED)
			if int(stats.get("count",0))>0:
				line(ui,entry,"20: %.0f%% WR · %.1f K · %.2f K/D · %.0f%% HS" % [float(stats.get("winrate",0)),float(stats.get("avg_kills",0)),float(stats.get("kd",0)),float(stats.get("hs",0))],11,WHITE)
			else:
				line(ui,entry,words(ui,"No recent match data","Нет данных последних матчей"),11,MUTED)
