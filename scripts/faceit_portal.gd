extends RefCounted

const ProfileFinish = preload("res://scripts/faceit_profile_finish.gd")
const ProfileHUD = preload("res://scripts/faceit_profile_hud.gd")
const MatchmakingDesign = preload("res://scripts/faceit_matchmaking_design.gd")
const AgeUI = preload("res://scripts/player_age_ui.gd")
const UISizes = preload("res://scripts/interface_ui.gd")
const GameBrand = preload("res://scripts/game_brand.gd")
const Matchroom = preload("res://scripts/matchroom_layout.gd")
const LevelBadge = preload("res://scripts/faceit_level_badge.gd")
const ProfileName = preload("res://scripts/profile_name_badge.gd")
const NPCParties = preload("res://scripts/npc_parties.gd")
const Special = preload("res://scripts/special_npc.gd")

const Art = preload("res://scripts/visual_assets.gd")
const SharedSkin = preload("res://scripts/interface_ui.gd")
const Accounts = preload("res://scripts/faceit_accounts.gd")
const World = preload("res://scripts/faceit_world.gd")
const Rules = preload("res://scripts/faceit_rules.gd")
const Moderation = preload("res://scripts/faceit_moderation.gd")
const Charts = preload("res://scripts/profile_charts.gd")
const Roles = preload("res://scripts/role_system.gd")
const SurfacePolish = preload("res://scripts/ui_surface_polish.gd")
const Palette = preload("res://scripts/ui_neutral_palette.gd")
const ORANGE := Palette.FACEIT_ORANGE
const WHITE := Palette.FACEIT_TEXT
const MUTED := Palette.FACEIT_MUTED
const BG := Palette.FACEIT_BG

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
	var surface: StyleBoxFlat = ui._make_style(Color("#172539"),Color("#345071"),7)
	if not heading.is_empty(): surface.border_width_left=2
	box.add_theme_stylebox_override("panel",SurfacePolish.card(surface,ORANGE,not heading.is_empty()))
	parent.add_child(box)
	var margin := MarginContainer.new()
	for edge in ["left","right","top","bottom"]:
		margin.add_theme_constant_override("margin_"+edge,12)
	box.add_child(margin)
	var content := VBoxContainer.new()
	content.add_theme_constant_override("separation",8)
	margin.add_child(content)
	if not heading.is_empty():
		line(ui,content,heading,13,MUTED,true)
	return content

static func decorate_button(ui, button: Button, selected: bool) -> void:
	var normal: StyleBoxFlat = ui._make_style(ORANGE if selected else Palette.FACEIT_RAISED,ORANGE if selected else Palette.FACEIT_LINE,4)
	if selected: normal.border_width_bottom = 2
	button.add_theme_stylebox_override("normal",normal)
	button.add_theme_stylebox_override("hover",ui._make_style(Color("#ff7433") if selected else Color("#303030"),ORANGE,6))
	var pressed: StyleBoxFlat = ui._make_style(Color("#d74600") if selected else Color("#38271e"),ORANGE,5)
	button.add_theme_stylebox_override("pressed",pressed)
	button.add_theme_stylebox_override("hover_pressed",pressed)
	var ink := Color("#18100b") if selected else WHITE
	for state in ["font_color","font_hover_color","font_pressed_color","font_hover_pressed_color","font_focus_color"]:
		button.add_theme_color_override(state,ink)
	button.custom_minimum_size.y = UISizes.BUTTON_HEIGHT
	button.add_theme_stylebox_override("disabled",ui._make_style(Color("#202020"),Color("#303030"),4))
	button.add_theme_color_override("font_disabled_color",Color("#808080"))
	SharedSkin.SurfaceDetails.action(button,ORANGE)
	button.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND

static func orange_button(ui, title: String, action: Callable, selected: bool = true) -> Button:
	var button: Button = ui._button(title,action,false)
	decorate_button(ui,button,selected)
	return button

static func header(ui) -> void:
	var c: Dictionary = ui.career
	var profile := World.player_profile(c)
	var banner := panel(ui,ui.page_container)
	banner.name = "FaceitPortalBanner"
	var logged_in: bool=Accounts.signed_in(c) and not ui.faceit_login_required
	var frame := banner.get_parent().get_parent() as PanelContainer
	frame.add_theme_stylebox_override("panel",SurfacePolish.card(ui._make_style(Color("#192a40"),Color("#46362e"),6),ORANGE,true))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation",12)
	banner.add_child(row)
	row.add_child(Art.view(Art.account_avatar(c,"you"),Vector2(82,82) if logged_in else Vector2(128,128)))
	var text := VBoxContainer.new()
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(text)
	line(ui,text,"FACEIT  /  CS2",12,ORANGE,true)
	if (Accounts.signed_in(c) and not ui.faceit_login_required):
		var name_row:=HBoxContainer.new()
		name_row.add_theme_constant_override("separation",5)
		text.add_child(name_row)
		name_row.add_child(LevelBadge.make(int(profile["elo"]),ui.ui_language=="ru",LevelBadge.PROFILE_SIZE))
		line(ui,name_row,Accounts.nickname(c),25,WHITE,true)
		AgeUI.chip(name_row,profile,int(c.get("day",1)),ui.ui_language,Color("#ffb37b"))
	else:
		line(ui,text,words(ui,"Enter the arena","Твой путь на FACEIT начинается здесь"),34,WHITE,true)
		line(ui,text,words(ui,"Choose your account to access competitive matchmaking.","Выбери аккаунт, чтобы открыть соревновательный матчмейкинг."),16,MUTED)
	if (Accounts.signed_in(c) and not ui.faceit_login_required):
		line(ui,text,"%s · %d ELO · EU CENTRAL" % ["LVL %d"%LevelBadge.level(int(profile["elo"])),int(profile["elo"])],14,ORANGE,true)
		line(ui,text,words(ui,"LOCAL PLATFORM SESSION","ЛОКАЛЬНАЯ СЕССИЯ ПЛАТФОРМЫ"),10,MUTED)
	else:
		line(ui,text,words(ui,"Your career and account data stay saved.","Данные карьеры и аккаунтов сохраняются."),12,MUTED)
	var art := Art.view(Art.faceit_banner(),Vector2(175,88) if logged_in else Vector2(220,128))
	row.add_child(art)
	var nav := HFlowContainer.new()
	banner.add_child(nav)
	if (Accounts.signed_in(c) and not ui.faceit_login_required) and ui.faceit_tab != "PLAY":
		for item in [["ACCOUNTS",words(ui,"ACCOUNTS","АККАУНТЫ")],["AVATARS",words(ui,"AVATAR","АВАТАРКА")]]:
			var tab: Button = orange_button(ui,str(item[1]),Callable(ui,"_set_faceit_tab").bind(str(item[0])),ui.faceit_tab==item[0])
			tab.name = "FaceitAccountTab" + str(item[0])
			tab.disabled = ui.match_busy or ui.activity_busy or ui.room_open
			nav.add_child(tab)

static func accounts(ui) -> void:
	var c: Dictionary = ui.career
	var state := Accounts.state(c)
	var card := panel(ui,ui.page_container,words(ui,"CHOOSE ACCOUNT","ВЫБЕРИ АККАУНТ"))
	MatchmakingDesign.surface(card)
	card.name = "FaceitAccountPicker"
	line(ui,card,words(ui,"Local simulation only. Do not enter real FACEIT credentials.","Это внутриигровая авторизация. Не вводи реальные пароли FACEIT."),12,MUTED)
	var busy: bool = ui._faceit_account_busy()
	var confirmed: bool = Accounts.signed_in(c) and not ui.faceit_login_required
	var slots := HBoxContainer.new()
	slots.add_theme_constant_override("separation",12)
	card.add_child(slots)
	var ranked: Array = state["own"].keys()
	ranked.sort_custom(func(a, b):
		var ea := int(Accounts.value(c,str(a),"elo",650))
		var eb := int(Accounts.value(c,str(b),"elo",650))
		return ea>eb if ea!=eb else str(a)<str(b))
	var positions: Array = []
	if not ranked.is_empty():
		positions.append(ranked[1] if ranked.size()>1 else "")
		positions.append(ranked[0])
		positions.append(ranked[2] if ranked.size()>2 else "")
	else:
		positions=["","",""]
	for slot in range(positions.size()):
		var key := str(positions[slot])
		if key.is_empty():
			var empty := panel(ui,slots,words(ui,"FREE SLOT","СВОБОДНЫЙ СЛОТ"),220)
			var empty_frame := empty.get_parent().get_parent() as PanelContainer
			empty_frame.add_theme_stylebox_override("panel",ui._make_style(Color("#19181c"),Color("#3b2b31"),9))
			var empty_space := Control.new()
			empty_space.size_flags_vertical=Control.SIZE_EXPAND_FILL
			empty.add_child(empty_space)
			var placeholder := line(ui,empty,"＋",42,Color("#80616a"),true)
			placeholder.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
			line(ui,empty,words(ui,"New account","Новый аккаунт"),18,MUTED,true).horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
			line(ui,empty,words(ui,"Registration · $100","Регистрация · $100"),12,ORANGE).horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
			var bottom_space := Control.new()
			bottom_space.size_flags_vertical=Control.SIZE_EXPAND_FILL
			empty.add_child(bottom_space)
			continue
		var account: Dictionary = state["own"][key]
		var entry := panel(ui,slots,"",220)
		var elo := int(Accounts.value(c,key,"elo",650))
		var featured := slot==1
		var level := LevelBadge.level(elo)
		var accent := Color("#c77a83") if featured else Color("#98717a")
		var frame := entry.get_parent().get_parent() as PanelContainer
		var skin: StyleBoxFlat = ui._make_style(Color("#1b191d").lerp(accent,0.07 if featured else 0.025),accent if featured else accent.darkened(0.55),9)
		skin.border_width_top=2 if featured else 1
		skin.shadow_color=Color(accent,0.08 if featured else 0.02)
		skin.shadow_size=3 if featured else 1
		frame.add_theme_stylebox_override("panel",skin)
		line(ui,entry,words(ui,"HIGHEST ELO","МАКСИМАЛЬНЫЙ ELO") if featured else words(ui,"ACCOUNT","АККАУНТ"),12,accent,true)
		var row := HBoxContainer.new()
		entry.add_child(row)
		row.add_child(Art.view(Art.account_avatar(c,"you",key),Vector2(96,96) if featured else Vector2(76,76)))
		var info := VBoxContainer.new()
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(info)
		line(ui,info,str(account["name"]),19,WHITE,true)
		line(ui,info,words(ui,"MAIN ACCOUNT","ОСНОВНОЙ АККАУНТ") if key=="main" else words(ui,"ALT ACCOUNT","ДОПОЛНИТЕЛЬНЫЙ"),11,MUTED)
		line(ui,info,words(ui,"LEVEL %d","УРОВЕНЬ %d")%level,14,accent,true)
		var totals: Dictionary = Accounts.value(c,key,"stats_totals",{})
		var deaths := int(totals.get("deaths",0))
		var kd := "%.2f" % (float(totals.get("kills",0))/deaths) if deaths>0 else "—"
		var account_rating:=HBoxContainer.new()
		entry.add_child(account_rating)
		account_rating.add_child(LevelBadge.make(elo,ui.ui_language=="ru",42.0))
		line(ui,account_rating,"%d ELO"%elo,28 if featured else 22,WHITE,true).size_flags_vertical=Control.SIZE_SHRINK_CENTER
		var metrics := HBoxContainer.new()
		metrics.add_theme_constant_override("separation",8)
		entry.add_child(metrics)
		var kd_tile := panel(ui,metrics,"K/D")
		line(ui,kd_tile,kd,20,MUTED if deaths<=0 else Color("#65d6a0") if float(kd)>=1.15 else Color("#ef7885") if float(kd)<0.85 else WHITE,true)
		var match_tile := panel(ui,metrics,words(ui,"MATCHES","МАТЧИ"))
		line(ui,match_tile,str(int(Accounts.value(c,key,"matches",0))),20,WHITE,true)
		var spacer := Control.new()
		spacer.size_flags_vertical=Control.SIZE_EXPAND_FILL
		entry.add_child(spacer)
		var active: bool = key==state["active"] and confirmed
		var status_text := words(ui,"● SIGNED IN","● В СЕТИ") if active else words(ui,"● LAST USED","● ПОСЛЕДНИЙ ВХОД") if key==state["active"] else words(ui,"○ READY TO SIGN IN","○ ГОТОВ К ВХОДУ")
		line(ui,entry,status_text,11,Color("#65d6a0") if active else ORANGE if key==state["active"] else MUTED,true)
		var has_pin := not str(account.get("pin_digest","")).is_empty()
		var pin: LineEdit = null
		var actions := VBoxContainer.new()
		entry.add_child(actions)
		if has_pin and not active:
			pin = LineEdit.new()
			pin.secret = true
			pin.max_length = 8
			pin.placeholder_text = "PIN (4–8)"
			actions.add_child(pin)
		var login := orange_button(ui,words(ui,"ACTIVE","АКТИВЕН") if active else words(ui,"SIGN IN","ВОЙТИ"),Callable(ui,"_faceit_sign_in_input").bind(key,pin),not active)
		login.name = "FaceitLogin_" + key
		login.custom_minimum_size.y=46
		login.add_theme_font_size_override("font_size",18)
		MatchmakingDesign.cta(login,false)
		login.add_theme_stylebox_override("normal",ui._make_style(Color("#843e4b"),Color("#a65a66"),7))
		login.add_theme_stylebox_override("hover",ui._make_style(Color("#9b4b59"),Color("#bd727d"),7))
		login.add_theme_stylebox_override("pressed",ui._make_style(Color("#68313c"),Color("#92505c"),7))
		login.disabled = active or busy
		SharedSkin.set_button_hint(login,ui._t("Already signed in.") if active else ui._t("Finish the current activity first."))
		actions.add_child(login)
		var remove := orange_button(ui,words(ui,"DELETE","УДАЛИТЬ"),Callable(ui,"_faceit_delete_input").bind(key),false)
		remove.name = "FaceitDelete_" + key
		remove.custom_minimum_size.y=30
		remove.add_theme_font_size_override("font_size",12)
		remove.add_theme_stylebox_override("normal",ui._make_style(Color("#1a2639"),Color("#50333a"),4))
		remove.add_theme_stylebox_override("hover",ui._make_style(Color("#cf4049"),Color("#ef646c"),4))
		remove.add_theme_stylebox_override("pressed",ui._make_style(Color("#822029"),Color("#a92d35"),4))
		remove.disabled = busy or bool(account.get("locked", false))
		SharedSkin.set_button_hint(remove,words(ui,"Borrowed account must be returned to its owner.","Временный аккаунт нужно вернуть владельцу.") if bool(account.get("locked",false)) else ui._t("Finish the current activity first."))
		actions.add_child(remove)
		if active:
			line(ui,entry,words(ui,"PIN enabled","PIN включён") if has_pin else words(ui,"No local PIN","Без локального PIN"),11,MUTED)
	var create_card := panel(ui,card,words(ui,"NEW ACCOUNT","НОВЫЙ АККАУНТ"))
	MatchmakingDesign.surface(create_card)
	var funds := HBoxContainer.new()
	create_card.add_child(funds)
	var wallet := line(ui,funds,words(ui,"Balance: $%d","Баланс: $%d") % int(c.get("pro_career",{}).get("balance",0)),16,Color("#65d6a0") if Accounts.can_afford_registration(c) else Color("#efad79"),true)
	wallet.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	line(ui,funds,words(ui,"Registration fee · $100","Стоимость регистрации · $100"),13,ORANGE,true)
	var capacity := ProgressBar.new()
	capacity.max_value=Accounts.LIMIT
	capacity.value=state["own"].size()
	capacity.show_percentage=false
	capacity.custom_minimum_size.y=6
	capacity.add_theme_stylebox_override("background",ui._make_style(Color("#1d1b20"),Color("#3c2c33"),3))
	capacity.add_theme_stylebox_override("fill",ui._make_style(Color("#a65a66"),Color("#b76b76"),3))
	create_card.add_child(capacity)
	line(ui,create_card,words(ui,"Slots used: %d / %d","Занято слотов: %d / %d") % [state["own"].size(),Accounts.LIMIT],12,MUTED,true)
	var nick := LineEdit.new()
	nick.placeholder_text = words(ui,"New FACEIT nickname","Новый ник FACEIT")
	nick.max_length = 20
	var registration_row := HBoxContainer.new()
	registration_row.add_theme_constant_override("separation",10)
	create_card.add_child(registration_row)
	nick.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	nick.custom_minimum_size.y=42
	registration_row.add_child(nick)
	var create := orange_button(ui,words(ui,"REGISTER · $100","РЕГИСТРАЦИЯ · $100"),Callable(ui,"_faceit_create_input").bind(nick))
	create.name = "FaceitRegisterAccount"
	create.custom_minimum_size.y=42
	create.disabled = busy or state["own"].size()>=Accounts.LIMIT or not Accounts.can_afford_registration(c)
	var registration_reason: String = ui._t("Finish the current activity first.") if busy else ui._t("No free account slots.") if state["own"].size()>=Accounts.LIMIT else words(ui,"You need $100 to register.","Для регистрации необходимо $100.")
	SharedSkin.set_button_hint(create,registration_reason)
	if state["own"].size()>=Accounts.LIMIT:
		line(ui,create_card,ui._t("No free account slots."),12,MUTED)
	if not Accounts.can_afford_registration(c):
		line(ui,create_card,words(ui,"You need $100 to register.","Для регистрации необходимо $100."),12,MUTED)
	create.custom_minimum_size.x=190
	registration_row.add_child(create)
	if confirmed and Accounts.active_id(c)=="main" and int(c["matches"])==0:
		var rename := orange_button(ui,words(ui,"SET MAIN NICKNAME","ИЗМЕНИТЬ ОСНОВНОЙ НИК"),Callable(ui,"_faceit_rename_input").bind(nick),false)
		rename.disabled = busy
		SharedSkin.set_button_hint(rename,ui._t("Finish the current activity first."))
		create_card.add_child(rename)
	if confirmed:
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
		SharedSkin.set_button_hint(change,ui._t("Finish the current activity first."))
		security.add_child(change)
		var logout := orange_button(ui,words(ui,"SIGN OUT","ВЫЙТИ ИЗ АККАУНТА"),Callable(ui,"_faceit_sign_out"),false)
		logout.name = "FaceitSignOut"
		logout.disabled = busy
		SharedSkin.set_button_hint(logout,ui._t("Finish the current activity first."))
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
		button.name = "FaceitAvatar" + str(i)
		button.icon = Art.avatar(key,i)
		button.expand_icon = true
		button.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		button.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
		button.add_theme_constant_override("icon_max_width",76)
		button.custom_minimum_size = Vector2(102,106)
		button.disabled = ui.match_busy or ui.activity_busy or ui.room_open
		grid.add_child(button)

static func profile_banner(ui, profile: Dictionary, rank: int, club_tag: String = "", club_name: String = "") -> void:
	var link_ui = load("res://scripts/link_sections.gd")
	var linked: bool=link_ui.faceit_connection(ui.career,profile)
	var person_visible: bool=str(profile["id"])=="you" or linked
	var alias_owner: String=load("res://scripts/link_faceit_connections.gd").linked_alias_person(ui.career,profile)
	# Only the explicit LINK shortcut is unlocked; the alias remains an account profile.
	linked=linked or not alias_owner.is_empty()
	if not person_visible:
		club_tag=""
		club_name=""
	var card := panel(ui,ui.page_container)
	card.name = "FaceitProfileBanner"
	ProfileHUD.shell(ui,card,Color("#a34c25"),Color("#14171c"),12)
	var backdrop := ProfileHUD.new()
	backdrop.crest=Art.logo(club_tag) if not club_tag.is_empty() else LevelBadge.texture(int(profile["elo"]))
	var surface := card.get_parent().get_parent() as PanelContainer
	surface.clip_contents=true
	surface.add_child(backdrop)
	surface.move_child(backdrop,0)
	var compact: bool = ui.get_viewport_rect().size.y<820.0
	var margin := card.get_parent() as MarginContainer
	margin.add_theme_constant_override("margin_top",7 if compact else 10)
	margin.add_theme_constant_override("margin_bottom",7 if compact else 10)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation",14)
	card.add_child(row)
	var portrait_size := 88.0 if compact else 112.0
	var portrait := Art.view(Art.account_avatar(ui.career,str(profile["id"])),Vector2(portrait_size,portrait_size))
	if Special.is_identity(str(profile["id"])): portrait.name="EvilArthasAvatar"
	ProfileFinish.portrait(row,portrait)
	var text := VBoxContainer.new()
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(text)
	text.add_theme_constant_override("separation",3)
	line(ui,text,words(ui,"FACEIT  /  PLAYER PROFILE","FACEIT  /  ПРОФИЛЬ ИГРОКА"),11,ProfileHUD.ORANGE,true)
	ProfileName.add(ui,text,profile,str(profile["name"]),28 if compact else 34,WHITE,280.0)
	var identity_meta := HFlowContainer.new()
	identity_meta.add_theme_constant_override("h_separation",8)
	text.add_child(identity_meta)
	var rank_line := line(ui,identity_meta,"LVL %d · EU %s" % [LevelBadge.level(int(profile["elo"])),"#%d" % rank if rank>0 else "—"],14,ORANGE,true)
	rank_line.autowrap_mode=TextServer.AUTOWRAP_OFF
	rank_line.size_flags_horizontal=Control.SIZE_SHRINK_BEGIN
	if person_visible: AgeUI.chip(identity_meta,profile,int(ui.career.get("day",1)),ui.ui_language,Color("#ffb37b"),13)
	if person_visible and Special.is_identity(str(profile["id"])):
		var signature := line(ui,identity_meta,"♛ "+Special.profile_status(profile,int(ui.career.get("day",1)),ui.ui_language),12,Color("#e6bc7c"),true)
		signature.name="EvilArthasStatus"
		signature.tooltip_text=words(ui,"Fictional character signature, not a real-world statement.","Шуточный статус игрового персонажа, не цитата реального человека.")
	var buttons := HFlowContainer.new()
	buttons.name="ProfileHudPrimaryActions"
	buttons.add_theme_constant_override("h_separation",6)
	text.add_child(buttons)
	if str(profile["id"])=="you" and Accounts.signed_in(ui.career):
		var edit := orange_button(ui,words(ui,"CHANGE AVATAR","СМЕНИТЬ АВАТАРКУ"),Callable(ui,"_set_faceit_tab").bind("AVATARS"),false)
		edit.disabled = ui.match_busy or ui.activity_busy or ui.room_open
		buttons.add_child(edit)
	elif str(profile["id"])!="you" and Accounts.signed_in(ui.career):
		var id := str(profile["id"])
		var status := Rules.friend_status(ui.career,id)
		var friend := status == "FRIEND"
		var reason := Rules.friend_request_reason(ui.career,id)
		var label := "REMOVE FRIEND" if friend else ("CANCEL REQUEST" if status == "PENDING" else ("ACCEPT FRIEND REQUEST" if status == "INCOMING" else "SEND FRIEND REQUEST"))
		var action := Callable(ui,"_set_friend").bind(id,not friend)
		if status == "PENDING":
			action = Callable(ui,"_cancel_friend_request").bind(id)
		elif status == "INCOMING":
			action = Callable(ui,"_respond_friend_request").bind(id,true)
			reason = Rules.friend_accept_reason(ui.career,id)
		var add := orange_button(ui,ui._t(label),action,not friend and status != "PENDING")
		add.disabled = ui.match_busy or ui.activity_busy or (not friend and status != "PENDING" and not reason.is_empty())
		add.tooltip_text = ui._t(reason) if not reason.is_empty() else ui._t(Rules.impression_label(ui.career,id))
		buttons.add_child(add)
	if not club_tag.is_empty() and not club_name.is_empty():
		var team_link: Button = orange_button(ui,club_name+"  ↗",Callable(ui,"_open_club_page").bind(club_tag),false)
		team_link.name = "FaceitProfileTeamLink"
		team_link.icon=Art.logo(club_tag)
		team_link.add_theme_constant_override("icon_max_width",22)
		team_link.expand_icon=true
		team_link.custom_minimum_size.x=clampf(team_link.get_theme_font("font").get_string_size(team_link.text,HORIZONTAL_ALIGNMENT_LEFT,-1,team_link.get_theme_font_size("font_size")).x+38.0,124.0,260.0)
		team_link.disabled = ui.match_busy or ui.activity_busy or ui.planner_running or ui.room_open or ui.role_selecting or ui.dm_waiting
		team_link.tooltip_text = words(ui,"Open club profile","Открыть страницу команды")
		buttons.add_child(team_link)
	for control in buttons.get_children():
		if control is Button: ProfileHUD.button(ui,control,control.name!="FaceitProfileTeamLink" and str(profile["id"])!="you")
	# Resolve the exact current account again at click time.
	var link_id := str(profile["id"])
	var link_account_uid := str(profile.get("account_uid",link_id))
	var link := Button.new()
	link.name="FaceitProfileLink"
	link.text=words(ui,"LINK profile ↗","Профиль LINK ↗") if linked else words(ui,"LINK not disclosed","Связь с LINK не раскрыта")
	link.icon=Art.nav_icon("LINK",false)
	link.add_theme_constant_override("icon_max_width",17)
	link.expand_icon=true
	link.custom_minimum_size=Vector2(145,30)
	link.disabled=not linked or ui.match_busy or ui.activity_busy or ui.planner_running or ui.room_open or ui.role_selecting or ui.dm_waiting
	link.tooltip_text=words(ui,"Open linked identity","Открыть привязанный профиль личности") if linked else words(ui,"No public connection for this account","У этого аккаунта нет доступной привязки LINK")
	buttons.add_child(link)
	ProfileHUD.button(ui,link,false)
	var accent := Color("#b39aff") if linked else Color("#91a6be")
	for state in ["normal","hover","pressed","disabled"]:
		var ink := accent if state=="hover" and linked else accent.darkened(0.55)
		link.add_theme_stylebox_override(state,ui._make_style(Color("#20283c") if linked else Color("#142131"),ink,6))
	link.add_theme_color_override("font_color",accent)
	link.add_theme_color_override("font_disabled_color",Color("#91a6be"))
	link.pressed.connect(func():
		if ui.active_page!="PROFILE" or ui.profile_id!=link_id or not ui.faceit_workspace: return
		var current := World.profile(ui.career,link_id)
		if link_id.begins_with("npc_alt_"):
			if str(current.get("account_uid",link_id))==link_account_uid and not load("res://scripts/link_faceit_connections.gd").linked_alias_person(ui.career,current).is_empty(): ui._open_link_identity(link_id,link_account_uid)
		elif link_ui.faceit_connection(ui.career,current): ui._open_link_identity(link_id))
	var elo_box := VBoxContainer.new()
	elo_box.custom_minimum_size.x=124 if compact else 160
	elo_box.size_flags_vertical=Control.SIZE_SHRINK_CENTER
	row.add_child(elo_box)
	var elo_caption := ProfileHUD.label(ui,elo_box,"FACEIT ELO",11,ProfileHUD.MUTED,true)
	elo_caption.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
	var elo_value := ProfileHUD.label(ui,elo_box,str(int(profile["elo"])),34 if compact else 46,ProfileHUD.ORANGE,true)
	elo_value.name="ProfileHudElo"
	elo_value.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
	var gain := Rules.season_gain(ui.career,profile)
	var season := ProfileHUD.label(ui,elo_box,words(ui,"Season %+d","Сезон %+d")%gain,12,ProfileHUD.GREEN if gain>0 else ProfileHUD.RED if gain<0 else ProfileHUD.MUTED,true)
	season.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
	ProfileFinish.rank_meter(elo_box,int(profile["elo"]),ui.ui_language=="ru")
	var social := VBoxContainer.new()
	social.name="ProfileHudSocialSlot"
	social.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	card.add_child(social)

static func _room_extras(ui,box: Control,p: Dictionary) -> void:
	var id := str(p.get("id",""))
	var visible: bool=load("res://scripts/link_faceit_connections.gd").person_fields_visible(ui.career,p)
	if visible: ui._add_prospect_badge(box,preload("res://scripts/player_attributes.gd").prospect_kind(p))
	# Private psychology is not a public account flag. Use the actual
	# account's recent loss streak as an observable warning instead.
	var recent: Dictionary=World.stats(p)
	var history: Array=p.get("history",[])
	var losses:=0
	for index in range(history.size()-1,-1,-1):
		var row: Variant=history[index]
		if not row is Dictionary or not row.has("won") or bool(row["won"]): break
		losses+=1
		if losses>=3: break
	if losses>=3 and int(recent.get("count",0))>=3:
		var tilt := line(ui,box,words(ui,"POSSIBLE TILT","ВОЗМОЖЕН ТИЛЬТ"),11,ORANGE,true)
		tilt.name="TiltBadge"
		tilt.tooltip_text=words(ui,"Three recent losses; possible tilt, not a confirmed mental state.","Три недавних поражения: возможный тильт, не подтверждённое состояние.")

static func room_overview(ui, lobby: Dictionary, live: bool, parent: Control = null) -> VBoxContainer:
	var root := Matchroom.column(ui.page_container if parent==null else parent)
	root.name="FaceitRoomOverview"
	var wide: bool=ui.get_viewport_rect().size.x>=1000
	var cols := Matchroom.layout(root,wide)
	var frame:=cols[0].get_parent() as BoxContainer
	# Restore the original symmetric team / map / team columns.
	frame.add_theme_constant_override("separation",12 if wide else 8)
	for index in [0,2]:
		cols[index].add_theme_constant_override("separation",5)
	for col in cols:
		col.size_flags_stretch_ratio=1.0
	cols[0].name="FaceitTeam0"
	cols[2].name="FaceitTeam1"
	for side in range(2):
		if not live:
			var a:=int(ui.room_result.get("our_score",-1))
			var b:=int(ui.room_result.get("enemy_score",-1))
			var result_row:=Matchroom.horizontal(cols[side*2],6)
			var team_label:=Matchroom.label(result_row,words(ui,"YOUR TEAM","ВАША КОМАНДА") if side==0 else words(ui,"OPPONENTS","СОПЕРНИКИ"),12,Matchroom.MUTED)
			team_label.size_flags_horizontal=Control.SIZE_EXPAND_FILL
			Matchroom.ResultBadge.make(result_row,a if side==0 else b,b if side==0 else a,ui.ui_language=="ru")
		var roster: Array=lobby.get("ours" if side==0 else "theirs",[])
		for p in roster:
			if not p is Dictionary: continue
			var player: Dictionary=p.duplicate(false)
			player["captain"]=p==roster[0]
			player["name_tint"]=NPCParties.tint(lobby,str(p["id"]),WHITE)
			player["name"]=NPCParties.label(lobby,str(p["id"]))+str(p["name"])
			Matchroom.compact_player(ui,cols[side*2],player,p.get("stats",{}),Callable(ui,"_open_profile").bind(str(p["id"])),func(box,payload): _room_extras(ui,box,payload),side)
	var middle: VBoxContainer=cols[1]
	Matchroom.map_panel(ui,middle,str(lobby.get("map","MIRAGE")),lobby.get("map_votes",{}))
	Matchroom.label(middle,"EU CENTRAL  ·  ELO %+d / %+d"%[int(lobby.get("gain",0)),int(lobby.get("loss",0))],12,Matchroom.MUTED)
	if not live:
		Matchroom.action(middle,words(ui,"WATCH DEMO","СМОТРЕТЬ РАУНДЫ"),Callable(ui,"_select_page_section").bind("EVENTS"))
		Matchroom.action(middle,words(ui,"BACK TO MATCHMAKING","В МАТЧМЕЙКИНГ"),Callable(ui,"_close_room"),true)
		Matchroom.action(middle,words(ui,"CONTACT / REPORT PLAYER","ЖАЛОБА НА ИГРОКА"),Callable(ui,"_select_page_section").bind("SOCIAL"))
	elif not ui.role_selecting:
		Matchroom.action(middle,words(ui,"LIVE SCOREBOARD","ТАБЛИЦА МАТЧА"),Callable(ui,"_select_page_section").bind("BOARD"),true)
		Matchroom.label(middle,words(ui,"The match will result automatically.","Матч завершится автоматически."),12,Matchroom.MUTED)
	# Player actions remain available through pages inside their own panel.
	var contacts_frame:=Matchroom.column(middle)
	contacts_frame.hide()
	ui._add_match_friend_notice(contacts_frame)
	var contacts:=UISizes.bounded_list(contacts_frame,136,"MatchroomContacts")
	var toggle := Matchroom.action(middle,words(ui,"PLAYER ACTIONS","ДЕЙСТВИЯ С ИГРОКАМИ"),func(): contacts_frame.visible=not contacts_frame.visible)
	toggle.name="MatchroomPlayerActions"
	middle.move_child(toggle,contacts_frame.get_index())
	for p in lobby.get("ours",[])+lobby.get("theirs",[]):
		if str(p.get("id",""))=="you": continue
		contacts.add_child(ui._nickname_button(str(p.get("id","")),str(p.get("name","")),12,Color("#e8edf4")))
		ui._add_match_friend_action(contacts,str(p.get("id","")))
	if not ui.party_ids.is_empty():
		var party := Matchroom.panel(middle)
		Matchroom.label(party,words(ui,"PARTY","ПАТИ")+"  %d / 5"%(ui.party_ids.size()+1),13)
		for id in ui.party_ids:
			var person := World.profile(ui.career,str(id))
			if not person.is_empty(): party.add_child(ui._nickname_button(str(id),str(person["name"]),12,Matchroom.MUTED))
	return middle

# Dedicated platform chrome. The career shell remains alive but hidden.
static func _clear(parent: Control) -> void:
	for child in parent.get_children():
		parent.remove_child(child)
		child.queue_free()

static func chrome(ui, sidebar: ScrollContainer, top: HBoxContainer) -> void:
	var c: Dictionary = ui.career
	var busy: bool = ui.match_busy or ui.activity_busy
	var logged_in: bool = Accounts.signed_in(c) and not ui.faceit_login_required
	var account_text := Accounts.nickname(c) if logged_in else words(ui,"SIGN IN","ВОЙТИ")
	var account_icon := Art.account_avatar(c,"you")
	# Preserve existing controls, focus and search input when a data refresh
	# leaves the surrounding FACEIT navigation unchanged.
	var signature: Array = [ui.active_page,ui.faceit_tab,ui.ui_language,busy,logged_in,ui.room_open,ui.ladder_search if ui.active_page=="LADDER" else "",account_text,account_icon,int(c.get("elo",650)) if logged_in else 0,sidebar.get_instance_id()]
	if top.get_meta("nr_chrome_signature",[])==signature and sidebar.get_child_count()==(1 if logged_in else 0) and top.get_child_count()==(3 if logged_in else 2):
		return
	_clear(sidebar)
	_clear(top)
	top.set_meta("nr_chrome_signature",signature)
	if not logged_in:
		# These controls live outside stabilize_layout(page_container).
		# Explicit widths prevent zero-width buttons and one-letter wrapping.
		var brand:=line(ui,top,"FACEIT  /  CS2",19,ORANGE,true)
		brand.autowrap_mode=TextServer.AUTOWRAP_OFF
		brand.custom_minimum_size.x=135
		brand.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		brand.size_flags_vertical=Control.SIZE_SHRINK_CENTER
		var back:=orange_button(ui,words(ui,"← BACK TO CAREER","← В КАРЬЕРУ"),Callable(ui,"_exit_faceit_workspace"),false)
		back.name="ExitFaceit"
		back.disabled=busy
		back.custom_minimum_size.x=155
		back.text_overrun_behavior=TextServer.OVERRUN_NO_TRIMMING
		back.clip_text=false
		top.add_child(back)
		return
	var margin := MarginContainer.new()
	margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	margin.size_flags_vertical = Control.SIZE_EXPAND_FILL
	for edge in ["left","right","top","bottom"]:
		margin.add_theme_constant_override("margin_"+edge,8)
	sidebar.add_child(margin)
	var nav := VBoxContainer.new()
	nav.add_theme_constant_override("separation",5)
	margin.add_child(nav)
	line(ui,nav,"FACEIT",27,WHITE,true)
	line(ui,nav,"CS2  ·  EU CENTRAL",11,MUTED,true)
	
	var items := [
		["PLAY",words(ui,"Play","Играть"),Callable(ui,"_faceit_open_play")],
		["PROFILE",words(ui,"Profile","Профиль"),Callable(ui,"_faceit_profile")],
		["LADDER",words(ui,"Ranking","Рейтинг"),Callable(ui,"_show_page").bind("LADDER")],
		["STATS",words(ui,"Track","Статистика"),Callable(ui,"_show_page").bind("STATS")],
		["MATCHES",words(ui,"Match history","История матчей"),Callable(ui,"_set_faceit_tab").bind("MATCHES")],
		["SOCIAL",words(ui,"Friends","Друзья"),Callable(ui,"_show_page").bind("SOCIAL")],
		["LIVE",words(ui,"LIVE matches","LIVE · Матчи"),Callable(ui,"_open_live_list")],
		["FACEIT_MONTHLY",words(ui,"Monthly ladder","Ладдер месяца"),Callable(ui,"_show_page").bind("FACEIT_MONTHLY")],
		["FACEIT_SEASON",words(ui,"Season","Сезон"),Callable(ui,"_show_page").bind("FACEIT_SEASON")],
		["REPORTS",words(ui,"Reports","Жалобы"),Callable(ui,"_set_faceit_tab").bind("REPORTS")]
	]
	for item in items:
		var key := str(item[0])
		var selected: bool = ui.active_page==key or (ui.active_page=="FACEIT" and ui.faceit_tab==key)
		var button := orange_button(ui,str(item[1]),item[2],false)
		button.name = "FaceitNav" + key
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.custom_minimum_size.y = 40
		button.clip_text = true
		button.icon = Art.nav_icon("FACEIT" if key in ["HOME","PLAY"] else ("PROFILE" if key in ["ACCOUNTS","AVATARS"] else ("SOCIAL" if key=="REPORTS" else "CALENDAR" if key=="MATCHES" else key)),false)
		button.add_theme_color_override("icon_normal_color",ORANGE if selected else WHITE)
		button.add_theme_constant_override("icon_max_width",17)
		var nav_style: StyleBoxFlat=ui._make_style(Color("#322119") if selected else Color("#191919"),Color("#8f421f") if selected else Color("#262626"),5)
		if selected:
			nav_style.border_width_left=3
			nav_style.border_color=ORANGE
		button.add_theme_stylebox_override("normal",nav_style)
		button.add_theme_color_override("font_color",ORANGE if selected else WHITE)
		button.disabled = busy or (not logged_in and key!="PLAY")
		button.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		SharedSkin.set_button_hint(button,ui._t("Finish the current activity first.") if busy else ui._t("Sign in to FACEIT first."))
		nav.add_child(button)
	var exit_button := orange_button(ui,words(ui,"← BACK TO CAREER","← В КАРЬЕРУ"),Callable(ui,"_exit_faceit_workspace"),false)
	exit_button.name = "ExitFaceit"
	exit_button.disabled = busy
	SharedSkin.set_button_hint(exit_button,ui._t("Finish the current activity first."))
	nav.add_child(exit_button)
	
	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	nav.add_child(spacer)
	nav.add_child(GameBrand.view(Vector2(0,54),false,"FaceitCareerBrand"))

	var search := LineEdit.new()
	search.name = "FaceitSearch"
	search.placeholder_text = words(ui,"Search FACEIT · Enter","Поиск в FACEIT · Enter")
	if ui.active_page == "LADDER":
		search.text = ui.ladder_search
	search.custom_minimum_size.x = 180
	search.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	search.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	search.editable = not busy and logged_in
	search.text_submitted.connect(_submit_search.bind(ui,search))
	top.add_child(search)
	var account := orange_button(ui,account_text,Callable(ui,"_set_faceit_tab").bind("ACCOUNTS"),false)
	account.name = "FaceitTopAccount"
	account.icon = account_icon
	account.add_theme_constant_override("icon_max_width",26)
	account.custom_minimum_size.x = 100
	account.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	account.disabled = busy or ui.room_open
	top.add_child(account)
	if logged_in:
		var elo_label := line(ui,top,"%d ELO" % int(c["elo"]),13,ORANGE,true)
		elo_label.name = "FaceitTopElo"
		elo_label.autowrap_mode = TextServer.AUTOWRAP_OFF
		elo_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		elo_label.custom_minimum_size.x = 76

static func _submit_search(_value: String, ui, entry: LineEdit) -> void:
	ui._faceit_search_player(entry)

static func _flow(parent: Control) -> HFlowContainer:
	var flow := HFlowContainer.new()
	flow.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	flow.add_theme_constant_override("h_separation",9)
	flow.add_theme_constant_override("v_separation",9)
	parent.add_child(flow)
	return flow

static func _column(parent: Control, minimum: float, ratio: float = 1.0) -> VBoxContainer:
	var column := VBoxContainer.new()
	column.custom_minimum_size.x = minimum
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.size_flags_stretch_ratio = ratio
	column.add_theme_constant_override("separation",9)
	parent.add_child(column)
	return column

static func _metric_row(ui, parent: Control, profile: Dictionary, stats: Dictionary) -> void:
	var row := _flow(parent)
	var rated := int(stats["count"])>0
	for item in [["Rating","%.2f" % float(stats["rating"]) if float(stats["rating"])>=0 else "—"],["K/D","%.2f" % float(stats["kd"]) if rated else "—"],["ADR","%.1f" % float(stats["adr"]) if float(stats["adr"])>=0 else "—"],["HS%","%.0f%%" % float(stats["hs"]) if rated else "—"],[words(ui,"Win rate","Победы, %"),"%.0f%%" % float(stats["winrate"]) if rated else "—"]]:
		var frame := PanelContainer.new()
		frame.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		frame.custom_minimum_size.x=54
		var skin: StyleBoxFlat=ui._make_style(Color("#16273b"),Color("#34506d"),7)
		skin.border_width_top=2
		frame.add_theme_stylebox_override("panel",skin)
		row.add_child(frame)
		var tile := _column(frame,48)
		tile.add_theme_constant_override("separation",2)
		var caption := line(ui,tile,str(item[0]),10,MUTED)
		caption.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
		var number := line(ui,tile,str(item[1]),19,ORANGE if str(item[0])=="Rating" else WHITE,true)
		number.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER

static func _trend(ui, parent: Control, profile: Dictionary) -> void:
	var samples: Array = []
	var entries: Array = profile.get("history",[])
	for item in entries.slice(maxi(0,entries.size()-20)):
		if item is Dictionary and (item.get("rating") is float or item.get("rating") is int) and float(item["rating"])>=0:
			samples.append(float(item["rating"]))
	var chart := Charts.new()
	chart.configure("TREND",samples,PackedStringArray([words(ui,"NO MATCH DATA","НЕТ ДАННЫХ МАТЧЕЙ"),words(ui,"LAST 20 MATCHES","ПОСЛЕДНИЕ 20 МАТЧЕЙ")]))
	parent.add_child(chart)

static func _results(ui, parent: Control, profile: Dictionary) -> void:
	var results := HBoxContainer.new()
	parent.add_child(results)
	var history: Array = profile.get("history",[])
	if history.is_empty():
		line(ui,results,words(ui,"No matches yet","Матчей пока нет"),12,MUTED)
	for item in history.slice(maxi(0,history.size()-5)):
		var won := bool(item.get("won",false))
		var chip := PanelContainer.new()
		chip.custom_minimum_size = Vector2(28,27)
		chip.add_theme_stylebox_override("panel",ui._make_style(Color("#173623") if won else Color("#401c20"),Color("#24482d") if won else Color("#642b31"),4))
		results.add_child(chip)
		var text := line(ui,chip,"W" if won else "L",13,Color("#61d66c") if won else Color("#f27479"),true)
		text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

static func _friends(ui, parent: Control) -> void:
	var c: Dictionary = ui.career
	var social := Rules.social(c)
	var card := panel(ui,parent,words(ui,"FRIENDS","ДРУЗЬЯ")+" · "+str(social["friends"].size()))
	var count := 0
	var live := World.live_ids(c)
	for id in social["friends"]:
		if count>=5:
			break
		var player := World.profile(c,str(id))
		if player.is_empty():
			continue
		var row := HBoxContainer.new()
		card.add_child(row)
		row.add_child(Art.view(Art.account_avatar(c,str(id)),Vector2(UISizes.LIST_AVATAR,UISizes.LIST_AVATAR)))
		var info := _column(row,85)
		var show_person: bool=load("res://scripts/link_faceit_connections.gd").person_fields_visible(c,player)
		var caption := AgeUI.append_caption(str(player["name"]),player,int(c.get("day",1)),ui.ui_language) if show_person else str(player["name"])
		var friend_name := line(ui,info,caption,13,WHITE,true)
		if show_person: friend_name.tooltip_text=AgeUI.hint(player,int(c.get("day",1)),ui.ui_language)
		var status := Rules.public_presence(c,str(id),Rules.presence(c,str(id),ui.party_ids,live))
		var detail := Rules.public_presence_detail(c,str(id),status)
		var tint := Color("#61d66c") if status in ["ONLINE","PARTY","QUEUED FOR FACEIT"] else (Color("#ffb35a") if status in ["IN TOURNAMENT","PREPARING FOR TOURNAMENT","TEAM MATCH DAY","IN MATCH","TEAM PRACTICE","STREAMING"] else MUTED)
		line(ui,info,ui._t(status)+(" · "+detail if not detail.is_empty() else ""),11,tint)
		var action := orange_button(ui,"›",Callable(ui,"_open_profile").bind(str(id)),false)
		action.disabled = ui.match_busy or ui.activity_busy
		row.add_child(action)
		count += 1
	if count==0:
		line(ui,card,words(ui,"Find players in the ladder or after a match.","Найди игроков в рейтинге или после матча."),12,MUTED)
	var all_friends := orange_button(ui,words(ui,"ALL FRIENDS","ВСЕ ДРУЗЬЯ"),Callable(ui,"_show_page").bind("SOCIAL"),false)
	all_friends.disabled = ui.match_busy or ui.activity_busy
	card.add_child(all_friends)
	var pending_in := 0
	var pending_out := 0
	for request in social["friend_requests"].values():
		pending_in += int(request.get("status","")=="INCOMING")
		pending_out += int(request.get("status","")=="PENDING")
	for item in [["INCOMING",pending_in,"INCOMING REQUESTS"],["OUTGOING",pending_out,"OUTGOING REQUESTS"]]:
		var request_button := orange_button(ui,ui._t(str(item[2]))+" · "+str(item[1]),Callable(ui,"_set_social_tab").bind(str(item[0])),false)
		request_button.disabled = ui.match_busy or ui.activity_busy
		card.add_child(request_button)

const MatchDetails = preload("res://scripts/profile_match_details_ui.gd")

static func _history_list(ui, parent: Control, profile: Dictionary, hud: bool=false, trend_chart=null) -> void:
	var card := panel(ui,parent,words(ui,"RECENT MATCHES","ПОСЛЕДНИЕ МАТЧИ"))
	if hud:
		card.name="ProfileHudMatches"
		ProfileHUD.shell(ui,card)
		var heading:=HBoxContainer.new()
		card.add_child(heading)
		ProfileHUD.label(ui,heading,words(ui,"MAP / SCORE","КАРТА / СЧЁТ"),11,ProfileHUD.MUTED).size_flags_horizontal=Control.SIZE_EXPAND_FILL
		var kd_head := ProfileHUD.label(ui,heading,"K/D",11,ProfileHUD.MUTED)
		kd_head.custom_minimum_size.x=60
		kd_head.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
		var rt_head := ProfileHUD.label(ui,heading,"RTG",11,ProfileHUD.MUTED)
		rt_head.custom_minimum_size.x=48
		rt_head.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
		if str(profile["id"])=="you": ProfileHUD.label(ui,heading,"Δ ELO",11,ProfileHUD.MUTED).custom_minimum_size.x=48
		ProfileHUD.label(ui,heading," ",11,ProfileHUD.MUTED).custom_minimum_size.x=14
	var history: Array = profile.get("history",[])
	if history.is_empty():
		line(ui,card,words(ui,"Play a match to see your results.","Сыграй матч, чтобы увидеть результаты."),12,MUTED)
	for i in range(history.size()-1,maxi(-1,history.size()-6),-1):
		var item: Dictionary=history[i]
		var row:=HBoxContainer.new()
		var detail:=MatchDetails.history_entry(ui,profile,i)
		var won:=bool(item.get("won",false))
		var result_known: bool=item.get("won") is bool
		var tint:=ProfileHUD.GREEN if result_known and won else ProfileHUD.RED if result_known else ProfileHUD.MUTED
		var map_name:=str(detail.get("map",""))
		var score:=str(detail.get("score",""))
		var delta: String="%+d"%int(detail["delta"]) if detail.has("delta") else "—"
		if map_name in Art.MAPS:
			var picture:=Art.view(Art.map_art(map_name),Vector2(66,38) if hud else Vector2(46,27))
			if hud: picture.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_COVERED
			row.add_child(picture)
		elif hud:
			var empty_art:=Control.new()
			empty_art.custom_minimum_size=Vector2(66,38)
			row.add_child(empty_art)
		var result_chip := PanelContainer.new()
		result_chip.custom_minimum_size.x=74
		result_chip.add_theme_stylebox_override("panel",ui._make_style(Color("#1b252d").lerp(tint,0.12),Color("#39434e").lerp(tint,0.40),4))
		result_chip.size_flags_vertical=Control.SIZE_SHRINK_CENTER
		row.add_child(result_chip)
		var outcome:=line(ui,result_chip,(words(ui,"WIN","ПОБЕДА") if won else words(ui,"LOSS","ПОРАЖЕНИЕ")) if result_known else "—",11,tint,true)
		outcome.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
		if hud and result_known: ProfileFinish.result_badge(outcome,won)
		if hud:
			var map_info:=VBoxContainer.new()
			map_info.size_flags_horizontal=Control.SIZE_EXPAND_FILL
			map_info.size_flags_vertical=Control.SIZE_SHRINK_CENTER
			map_info.add_theme_constant_override("separation",0)
			row.add_child(map_info)
			var map_label:=line(ui,map_info,map_name if not map_name.is_empty() else words(ui,"Match","Матч"),11,MUTED,true)
			map_label.autowrap_mode=TextServer.AUTOWRAP_OFF
			map_label.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
			var score_label:=line(ui,map_info,score if not score.is_empty() else "—",17,WHITE,true)
			score_label.autowrap_mode=TextServer.AUTOWRAP_OFF
			score_label.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
		else:
			var desc:=line(ui,row,("%s  %s"%[map_name,score]).strip_edges() if not (map_name+score).is_empty() else words(ui,"Match","Матч"),12,WHITE)
			desc.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		var kd_label := line(ui,row,"%d/%d" % [int(item.get("kills",0)),int(item.get("deaths",0))] if item.has("kills") else "—",12,MUTED)
		var rating:=ProfileHUD.Insights.rating_of(item)
		var rt_label:=line(ui,row,"%.2f"%rating if rating>=0.0 else "—",15 if hud else 13,ProfileHUD.GREEN if rating>=1.0 else ProfileHUD.RED if rating>=0.0 else MUTED,true)
		if hud:
			kd_label.custom_minimum_size.x=60
			kd_label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
			rt_label.custom_minimum_size.x=48
			rt_label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
			for l in [kd_label,rt_label]:
				l.autowrap_mode=TextServer.AUTOWRAP_OFF
				l.size_flags_vertical=Control.SIZE_SHRINK_CENTER
		if str(profile["id"])=="you":
			var change := line(ui,row,delta+" ELO" if delta!="—" else delta,13,Color("#79cf98") if delta.begins_with("+") else Color("#eb7878") if delta.begins_with("-") else MUTED,true)
			change.custom_minimum_size.x=64
			change.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
			if hud: change.custom_minimum_size.x=48
		detail["map"] = map_name
		detail["score"] = score
		MatchDetails.wrap(ui,card,row,profile,detail,i)
		if hud:
			var hit:=card.get_child(card.get_child_count()-1) as Button
			ProfileHUD.button(ui,hit)
			hit.custom_minimum_size.y=48
			var match_style:=hit.get_theme_stylebox("normal").duplicate() as StyleBoxFlat
			match_style.bg_color=Color("#1a232d").lerp(tint,0.045)
			match_style.border_width_left=3
			match_style.border_color=Color("#39434e").lerp(tint,0.43)
			var selected_style:=match_style.duplicate() as StyleBoxFlat
			selected_style.bg_color=Color("#203641")
			selected_style.border_color=ProfileHUD.CYAN
			var hover_style:=selected_style.duplicate() as StyleBoxFlat
			hover_style.bg_color=Color("#29434e")
			var pressed_style:=hover_style.duplicate() as StyleBoxFlat
			pressed_style.bg_color=Color("#314c58")
			hit.add_theme_stylebox_override("normal",match_style)
			hit.add_theme_stylebox_override("hover",hover_style)
			hit.add_theme_stylebox_override("pressed",pressed_style)
			if trend_chart!=null:
				var chart_index:=i-maxi(0,history.size()-20)
				hit.mouse_entered.connect(trend_chart.preview_match.bind(chart_index))
				hit.mouse_exited.connect(trend_chart.preview_match.bind(-1))
				var select_row:=func(index: int):
					hit.add_theme_stylebox_override("normal",selected_style if index==chart_index else match_style)
				trend_chart.match_highlighted.connect(select_row)
				select_row.call(trend_chart.highlighted_index())
	if str(profile["id"])=="you" and (not ui.faceit_workspace or ui.faceit_tab!="MATCHES"):
		var route:=Callable(ui,"_set_faceit_tab").bind("MATCHES") if ui.faceit_workspace else Callable(ui,"_show_page").bind("STATS")
		var more := orange_button(ui,words(ui,"ALL MATCHES","ВСЕ МАТЧИ"),route,false)
		more.disabled = ui.match_busy or ui.activity_busy
		card.add_child(more)

# FACEIT Play: the real platform's central party, skill strip and matchmaking
# controls. All actions keep the existing simulated game handlers.
# One matchmaking route, no nested copies of the platform navigation.
static func dashboard(ui) -> void:
	var c: Dictionary=ui.career
	var profile:=World.player_profile(c)
	var stats:=World.stats(profile)
	var rank:=World.account_rank(c,"you")
	var main:=VBoxContainer.new()
	main.name="FaceitPortalBanner"
	main.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	main.add_theme_constant_override("separation",6)
	ui.page_container.add_child(main)
	var hero:=panel(ui,main)
	MatchmakingDesign.compact_surface(hero,true)
	var header_row:=HFlowContainer.new()
	header_row.add_theme_constant_override("h_separation",10)
	header_row.add_theme_constant_override("v_separation",4)
	hero.add_child(header_row)
	var intro:=VBoxContainer.new()
	intro.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	intro.add_theme_constant_override("separation",2)
	header_row.add_child(intro)
	var title:=line(ui,intro,words(ui,"COMPETITIVE MATCHMAKING","СОРЕВНОВАТЕЛЬНЫЙ МАТЧМЕЙКИНГ"),21,WHITE,true)
	title.name="FaceitPlayTitle"
	line(ui,intro,"CS2  ·  EU CENTRAL  ·  5V5  ·  "+words(ui,"RANKED","РЕЙТИНГ"),13,MUTED)
	var rating_row:=HBoxContainer.new()
	rating_row.size_flags_vertical=Control.SIZE_SHRINK_CENTER
	header_row.add_child(rating_row)
	var elo:=int(c["elo"])
	var hero_badge:=LevelBadge.make(elo,ui.ui_language=="ru",40.0,rank)
	hero_badge.modulate=Color(1.25,1.25,1.25,1.0)
	rating_row.add_child(hero_badge)
	var rank_info:=VBoxContainer.new()
	rank_info.add_theme_constant_override("separation",0)
	rating_row.add_child(rank_info)
	line(ui,rank_info,"%d ELO"%elo,23,WHITE,true)
	line(ui,rank_info,"LVL %d  ·  EU %s"%[LevelBadge.level(elo),"#%d"%rank if rank>0 else "—"],12,ORANGE,true)
	# One preparation workspace and one search button. On wide screens
	# the queue console stays next to the roster, not below the fold.
	var available_width: float=ui.page_scroll.size.x-28.0 if is_instance_valid(ui.page_scroll) and ui.page_scroll.size.x>100.0 else ui.get_viewport_rect().size.x-180.0
	var wide: bool=available_width>=1100.0
	# Keep the sole matchmaking action outside the scrolling workspace.
	var action_card:=panel(ui,ui.fixed_page_bar)
	action_card.name="FaceitQueueAction"
	MatchmakingDesign.compact_surface(action_card,true)
	var setup: BoxContainer=HBoxContainer.new() if wide else VBoxContainer.new()
	setup.name="FaceitMatchSetup"
	setup.add_theme_constant_override("separation",7)
	main.add_child(setup)
	var maps_col:=_column(setup,600.0 if wide else 0.0,1.65)
	var queue_col:=_column(setup,400.0 if wide else 0.0,1.0)
	for col in [maps_col,queue_col]: col.add_theme_constant_override("separation",6)
	var party:=panel(ui,maps_col)
	party.name="FaceitPartyCard"
	MatchmakingDesign.compact_surface(party)
	ui._build_faceit_party(party)
	ui._build_map_cards(maps_col)
	var action_row: BoxContainer=HBoxContainer.new() if wide else VBoxContainer.new()
	action_row.add_theme_constant_override("separation",10)
	action_card.add_child(action_row)
	# Keep telemetry in the main workspace, not in the fixed action strip.
	# The fixed strip stays one row even during search.
	ui.queue_console=MatchmakingDesign.search_console(ui,maps_col,true)
	var queue:=panel(ui,queue_col,words(ui,"MATCH READINESS","ГОТОВНОСТЬ К МАТЧУ"))
	queue.name="FaceitMatchSettings"
	MatchmakingDesign.compact_surface(queue)
	ui._build_faceit_queue(queue)
	var status: Label=ui.match_status_label
	var search_button: Button=ui.find_match_button
	status.reparent(action_row,false)
	status.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	status.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	search_button.reparent(action_row,false)
	search_button.custom_minimum_size=Vector2(252 if wide else 0,38)
	search_button.size_flags_horizontal=Control.SIZE_FILL if wide else Control.SIZE_EXPAND_FILL
	var market:=panel(ui,queue_col,words(ui,"LIVE QUEUE","ОЧЕРЕДЬ LIVE"))
	market.name="FaceitQueueMarket"
	MatchmakingDesign.compact_surface(market)
	ui._build_faceit_activity(market)
	var count: Label=ui.queue_count_label
	count.reparent(market,false)
	# Search details already have their own console; keep the market's
	# overall online snapshot without repeating the same queue summary.
	count.visible=not ui.match_busy
	var recap:=panel(ui,queue_col)
	recap.name="FaceitSkillStrip"
	MatchmakingDesign.compact_surface(recap)
	var recap_row:=HFlowContainer.new()
	recap_row.add_theme_constant_override("h_separation",12)
	recap_row.add_theme_constant_override("v_separation",3)
	recap.add_child(recap_row)
	var form:=VBoxContainer.new()
	form.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	recap_row.add_child(form)
	line(ui,form,words(ui,"RECENT FORM","ПОСЛЕДНЯЯ ФОРМА"),11,MUTED,true)
	_results(ui,form,profile)
	var rate:=VBoxContainer.new()
	recap_row.add_child(rate)
	line(ui,rate,"RATING · "+words(ui,"LAST 20","ПОСЛЕДНИЕ 20"),11,MUTED,true)
	var rtg:=float(stats.get("rating",-1.0))
	line(ui,rate,"%.2f"%rtg if rtg>=0.0 else "—",22,WHITE,true)
	var season:=Rules.sync_season(c)
	var season_info:=VBoxContainer.new()
	recap_row.add_child(season_info)
	line(ui,season_info,words(ui,"SEASON %d","СЕЗОН %d")%int(season["number"]),11,MUTED,true)
	var change:=elo-int(season["own_start"])
	line(ui,season_info,"%+d ELO"%change,22,Color("#91e6ad") if change>0 else Color("#f39aa5") if change<0 else WHITE,true)
	line(ui,season_info,words(ui,"%d days left","Осталось дней: %d")%Rules.season_days_left(c),11,MUTED)
	var last: Dictionary=c.get("last_match",{})
	if not last.get("lobby",{}).is_empty():
		var recent_match:=orange_button(ui,words(ui,"LAST MATCH","ПОСЛЕДНИЙ МАТЧ")+"  ·  %d:%d"%[int(last.get("our_score",0)),int(last.get("enemy_score",0))],Callable(ui,"_open_previous_room"),false)
		recent_match.disabled=ui.match_busy or ui.activity_busy
		recent_match.custom_minimum_size.y=32
		recent_match.size_flags_vertical=Control.SIZE_SHRINK_CENTER
		recap.add_child(recent_match)

static func match_history(ui) -> void:
	var root:=panel(ui,ui.page_container)
	MatchmakingDesign.surface(root,true)
	line(ui,root,"FACEIT  /  CS2",11,ORANGE,true)
	line(ui,root,words(ui,"MATCH HISTORY","ИСТОРИЯ МАТЧЕЙ"),26,WHITE,true)
	line(ui,root,words(ui,"Recorded matches · newest first. Click a match number to open its scoreboard.","Сохранённые матчи · сначала новые. Нажми на номер, чтобы открыть табло."),12,MUTED)
	var archive_ui=load("res://scripts/stats_ui.gd")
	if archive_ui.build_match_archive(ui,ui.page_container,"FACEIT")==0:
		# Older saves can have recent personal records without a detailed archive.
		var profile:=World.player_profile(ui.career)
		if not profile.get("history",[]).is_empty(): _history_list(ui,ui.page_container,profile,true)

static func profile_metrics(ui, parent: Control, profile: Dictionary, stats: Dictionary, rank: int) -> void:
	var card := panel(ui,parent,words(ui,"CURRENT GAME","СЕЙЧАС ИГРАЕТ В"))
	card.name = "ProfileIdentity"
	var row := HBoxContainer.new()
	card.add_child(row)
	row.add_child(Art.view(Art.map_art("MIRAGE"),Vector2(88,64)))
	var text := _column(row,130)
	line(ui,text,"CS2 5V5",19,WHITE,true)
	line(ui,text,"%d ELO · LVL %d · EU %s" % [int(profile["elo"]),LevelBadge.level(int(profile["elo"])),"#%d" % rank if rank>0 else "—"],16,ORANGE,true)
	line(ui,text,words(ui,"Matches","Матчи")+": "+str(profile["matches"]),12,MUTED)
	_metric_row(ui,card,profile,stats)
	_results(ui,card,profile)
	var status := panel(ui,parent,words(ui,"ACCOUNT STATUS","СТАТУС АККАУНТА"))
	if Moderation.banned(ui.career,str(profile["id"])):
		line(ui,status,words(ui,"MATCHMAKING SUSPENDED","МАТЧМЕЙКИНГ ЗАБЛОКИРОВАН"),14,Color("#f27479"),true)
		line(ui,status,words(ui,"Until day","До дня")+": "+str(Moderation.ban_until(ui.career,str(profile["id"]))),12,MUTED)
	else:
		line(ui,status,words(ui,"No active restriction","Нет активной блокировки"),13,Color("#61d66c"),true)
	_history_list(ui,parent,profile)

static func profile_sidebar(ui, parent: Control) -> void:
	var c: Dictionary = ui.career
	var s := Accounts.state(c)
	var card := panel(ui,parent,words(ui,"MY ACCOUNTS","МОИ АККАУНТЫ")+" · %d/%d" % [s["own"].size(),Accounts.LIMIT])
	for key in s["own"]:
		var id := str(key)
		var row := HBoxContainer.new()
		card.add_child(row)
		row.add_child(Art.view(Art.account_avatar(c,"you",id),Vector2(35,35)))
		var info := _column(row,90)
		line(ui,info,str(s["own"][key]["name"]),13,ORANGE if key==s["active"] else WHITE,true)
		line(ui,info,"%d ELO" % int(Accounts.value(c,id,"elo",650)),11,MUTED)
	var manage := orange_button(ui,words(ui,"MANAGE ACCOUNTS","УПРАВЛЕНИЕ АККАУНТАМИ"),Callable(ui,"_set_faceit_tab").bind("ACCOUNTS"),false)
	manage.disabled = ui.match_busy or ui.activity_busy or ui.room_open
	card.add_child(manage)
	_friends(ui,parent)
	var avatar_card := panel(ui,parent,words(ui,"AVATAR SETTINGS","НАСТРОЙКА АВАТАРКИ"))
	var grid := _flow(avatar_card)
	var key := "you:"+str(c.get("player_name","ROOKIE"))+":"+Accounts.active_id(c)
	for i in range(6):
		var button := orange_button(ui,"",Callable(ui,"_faceit_set_avatar").bind(i),Accounts.avatar_choice(c)==i)
		button.icon = Art.avatar(key,i)
		button.expand_icon = true
		button.custom_minimum_size = Vector2(48,48)
		button.add_theme_constant_override("icon_max_width",40)
		button.disabled = ui.match_busy or ui.activity_busy or ui.room_open
		grid.add_child(button)
	var picker := orange_button(ui,words(ui,"ALL AVATARS","ВСЕ АВАТАРКИ"),Callable(ui,"_set_faceit_tab").bind("AVATARS"))
	picker.disabled = ui.match_busy or ui.activity_busy or ui.room_open
	avatar_card.add_child(picker)

static var _platform_theme: Theme
static func _native_surface(fill: Color,edge: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color=fill
	style.border_color=edge
	style.set_border_width_all(1)
	style.set_corner_radius_all(4)
	return style

static func platform_theme() -> Theme:
	if is_instance_valid(_platform_theme):
		return _platform_theme
	var skin := Theme.new()
	skin.default_font_size = UISizes.FONT_BODY
	for type in ["Button","LineEdit","OptionButton","CheckButton","Label","TextEdit","ItemList"]:
		skin.set_color("font_color",type,WHITE)
		skin.set_color("font_hover_color",type,ORANGE)
		skin.set_color("font_pressed_color",type,ORANGE)
		skin.set_color("font_disabled_color",type,MUTED)
	for type in ["Button","LineEdit","OptionButton","TextEdit","ItemList","PopupMenu"]:
		for state in ["normal","hover","pressed","focus","panel","read_only"]:
			var style := StyleBoxFlat.new()
			style.bg_color = Palette.FACEIT_PANEL if state!="hover" else Palette.FACEIT_RAISED
			style.border_color = ORANGE if state in ["focus","pressed"] else Palette.FACEIT_LINE
			style.set_border_width_all(1)
			style.set_corner_radius_all(6)
			style.content_margin_left = 7
			style.content_margin_right = 7
			style.content_margin_top = 6
			style.content_margin_bottom = 6
			skin.set_stylebox(state,type,style)
	SharedSkin.apply_control_skin(skin, BG, Palette.FACEIT_RAISED, Palette.FACEIT_LINE, ORANGE, WHITE, MUTED)
	Palette.finish_faceit_theme(skin)
	# Exact graphite base after shared helpers have applied their career tint.
	skin.set_stylebox("panel","PanelContainer",_native_surface(Palette.FACEIT_PANEL,Palette.FACEIT_LINE))
	skin.set_stylebox("panel","Panel",_native_surface(Palette.FACEIT_PANEL,Palette.FACEIT_LINE))
	skin.set_stylebox("panel","TabContainer",_native_surface(BG,Palette.FACEIT_LINE))
	_platform_theme = skin
	return skin

# Art crops from the approved design mockups. All labels, stats and actions are native controls.
static func _mockup_art(path: String, minimum: Vector2) -> TextureRect:
	var texture: Texture2D = null
	if ResourceLoader.exists(path):
		texture = ResourceLoader.load(path) as Texture2D
	if texture == null:
		texture = Art.faceit_banner()
	var picture := Art.view(texture,minimum)
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	picture.size_flags_vertical = Control.SIZE_EXPAND_FILL
	return picture
