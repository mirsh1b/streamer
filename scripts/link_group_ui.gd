extends RefCounted

const G = preload("res://scripts/link_group_store.gd")
const S = preload("res://scripts/link_sections.gd")
const C = preload("res://scripts/link_channel_store.gd")
const Art = preload("res://scripts/visual_assets.gd")
const V = preload("res://scripts/link_visuals.gd")
const Rules = preload("res://scripts/faceit_rules.gd")
const Accounts = preload("res://scripts/faceit_accounts.gd")
const World = preload("res://scripts/faceit_world.gd")
const TINT := Color("#a890ff")
const GOLD := Color("#e8bf79")
const TEAL := Color("#56dce2")
const MUTED := Color("#a3aec5")

static func title(ui, key: String) -> String:
	if key=="team:none": return S.loc(ui,"Чат команды","Team chat")
	if key.begins_with("elo:"): return key.trim_prefix("elo:")+"+ Elo"
	if key.begins_with("tier:"): return key.trim_prefix("tier:")+" · PRO"
	if key.begins_with("team:"):
		var name := str(ui.career.get("pro_career",{}).get("amateur",{}).get("name","")) if key.begins_with("team:amateur:") else key.trim_prefix("team:")
		return S.loc(ui,"Команда · ","Team · ")+name
	return str(G.state(ui.career)["groups"].get(key,{}).get("name",S.loc(ui,"Чат команды","Team chat")))

static func select_room(ui, key: String) -> void:
	ui.set_meta("LinkGroupRoom",key)
	ui._set_social_tab("GROUPS")

static func busy(ui) -> bool:
	return ui.match_busy or ui.activity_busy or ui.planner_running

static func room_button(ui, parent: Control, key: String, selected: String, tint: Color) -> void:
	var b := S.button(ui,parent,title(ui,key),func(): select_room(ui,key),tint,key==selected)
	b.name="LinkRoom_"+key.replace(":","_")
	V.decorate(b,"TEAM" if key.begins_with("team:") else "FRIENDS" if key.begins_with("group:") else "COMMUNITY",tint if G.allowed(ui.career,key) else MUTED,18)
	if not G.allowed(ui.career,key):
		b.text += "  ·  "+S.loc(ui,"Закрыт","Locked")
		b.tooltip_text=S.loc(ui,"Для доступа необходимо выполнить условие канала","Channel access requires eligibility")

static func build(ui, parent: Control, social: Dictionary) -> void:
	C.state(ui.career)
	var data := G.state(ui.career)
	var team := G.team_key(ui.career)
	var selected := str(ui.get_meta("LinkGroupRoom","elo:2000"))
	if not selected in G.ROOMS and selected!=team and not data["groups"].has(selected) and selected!="team:none": selected="elo:2000"
	var layout := S.columns(ui,parent)
	layout.name="LinkGroupsWorkspace"
	var nav := S.panel(layout,Color("#111622"),0.85)
	var body := S.panel(layout,Color("#151a26"),1.85)
	var side := S.panel(layout,Color("#111622"),1.0)
	S.label(nav,S.loc(ui,"Групповые чаты","Group chats"),21)
	S.label(nav,S.loc(ui,"МОИ ГРУППЫ","MY GROUPS"),11,MUTED)
	var make := S.button(ui,nav,S.loc(ui,"Создать чат","Create chat"),func(): create_dialog(ui,nav),TINT,true)
	make.name="LinkCreateGroup"
	V.decorate(make,"PLUS",TINT,18)
	make.disabled=make.disabled or not G.registered(ui.career) or data["groups"].size()>=G.MAX_GROUPS
	var list_scroll := ScrollContainer.new()
	list_scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	list_scroll.custom_minimum_size.y=88
	list_scroll.size_flags_vertical=Control.SIZE_EXPAND_FILL
	nav.add_child(list_scroll)
	var list := VBoxContainer.new()
	list.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	list_scroll.add_child(list)
	for key in data["groups"]: room_button(ui,list,str(key),selected,TINT)
	if data["groups"].is_empty(): S.label(list,S.loc(ui,"Создай первую группу для друзей.","Create your first group for friends."),13,MUTED)
	S.divider(nav)
	S.label(nav,S.loc(ui,"РЕЙТИНГОВЫЕ КАНАЛЫ","RANKED CHANNELS"),11,MUTED)
	for key in G.ROOMS.slice(0,2): room_button(ui,nav,key,selected,TEAL)
	S.label(nav,S.loc(ui,"ПРОФЕССИОНАЛЬНАЯ СЦЕНА","PRO SCENE"),11,MUTED)
	for key in G.ROOMS.slice(2): room_button(ui,nav,key,selected,GOLD)
	S.divider(nav)
	room_button(ui,nav,team if not team.is_empty() else "team:none",selected,TEAL)
	var header := HBoxContainer.new()
	body.add_child(header)
	var mark := Art.view(V.icon("FRIENDS"),Vector2(28,28))
	mark.modulate=TINT
	header.add_child(mark)
	S.label(header,title(ui,selected),22).size_flags_horizontal=Control.SIZE_EXPAND_FILL
	S.chip(header,"LINK",TINT)
	var refresh := S.button(ui,header,S.loc(ui,"Обновить","Refresh"),func(): select_room(ui,selected),MUTED)
	refresh.size_flags_horizontal=Control.SIZE_SHRINK_END
	refresh.custom_minimum_size.x=96
	refresh.alignment=HORIZONTAL_ALIGNMENT_CENTER
	S.divider(body)
	var open := G.allowed(ui.career,selected)
	S.label(side,S.loc(ui,"О канале","About channel"),19)
	S.chip(side,S.loc(ui,"Доступ открыт","Access granted") if open else S.loc(ui,"Закрытый канал","Locked channel"),TEAL if open else GOLD)
	if not open:
		var lock := S.panel(body,Color("#1b2130"))
		S.label(lock,S.loc(ui,"Доступ ограничен","Access restricted"),24,GOLD)
		var reason := S.loc(ui,"Создай публичный профиль LINK.","Create a public LINK profile.") if not G.registered(ui.career) else S.loc(ui,"Вступи в команду, чтобы открыть её приватный чат.","Join a team to unlock its private chat.") if selected.begins_with("team:") else S.loc(ui,"Нужен Elo основного аккаунта не ниже ","Primary account Elo required: ")+selected.trim_prefix("elo:") if selected.begins_with("elo:") else S.loc(ui,"Доступен только игрокам текущего тира ","Only players in the current tier ")+selected.trim_prefix("tier:")
		S.label(lock,reason,15,MUTED)
		if not G.registered(ui.career): S.button(ui,lock,S.loc(ui,"Создать профиль LINK","Create LINK profile"),Callable(ui,"_set_social_tab").bind("LINK_PROFILE"),TINT,true)
		S.label(side,S.loc(ui,"История и состав недоступны до выполнения условия.","History and members are hidden until eligible."),14,MUTED)
		return
	S.label(body,S.loc(ui,"История сообщений · игровая сеть","Message history · in-game network"),12,MUTED)
	var scroll := ScrollContainer.new()
	scroll.name="LinkGroupHistory"
	scroll.custom_minimum_size.y=280
	scroll.size_flags_vertical=Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	body.add_child(scroll)
	var history := VBoxContainer.new()
	history.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	history.add_theme_constant_override("separation",8)
	scroll.add_child(history)
	for msg in G.messages(ui.career,selected):
		var id := str(msg.get("id",""))
		if id in social.get("blocked",[]) or id in social.get("muted",[]): continue
		var row := HBoxContainer.new()
		history.add_child(row)
		row.add_child(V.avatar(Art.avatar("link_player" if id=="you" else id),38))
		var bubble := S.panel(row,Color("#18313b") if id=="you" else Color("#202636"))
		var at := int(msg.get("at",0))
		S.label(bubble,"%s  ·  D%d %02d:%02d"%[str(msg.get("name","")),floori(float(at)/1440.0)+1,floori(float(posmod(at,1440))/60.0),posmod(at,60)],13,TEAL if id=="you" else TINT)
		S.label(bubble,C.message(msg,ui.ui_language),15)
	if history.get_child_count()==0:
		S.label(history,S.loc(ui,"Начало переписки","Start of the conversation"),21,TINT)
		S.label(history,S.loc(ui,"Напиши сообщение. NPC могут поделиться результатом реально сыгранного матча.","Send a message. NPCs may share results of actual matches."),14,MUTED)
	scroll.get_v_scroll_bar().changed.connect(func(): scroll.set_deferred("scroll_vertical",int(scroll.get_v_scroll_bar().max_value)),CONNECT_ONE_SHOT)
	var drafts: Dictionary=ui.get_meta("LinkGroupDrafts",{})
	var composer := HBoxContainer.new()
	body.add_child(composer)
	var input := LineEdit.new()
	input.name="LinkGroupInput"
	input.max_length=300
	input.placeholder_text=S.loc(ui,"Написать сообщение…","Write a message…")
	input.text=str(drafts.get(selected,""))
	input.editable=not busy(ui)
	input.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	S.input_style(input)
	composer.add_child(input)
	var submit := func():
		if not busy(ui) and G.send(ui.career,selected,input.text):
			drafts.erase(selected)
			ui.set_meta("LinkGroupDrafts",drafts)
			ui._save_faceit_social()
	var send := S.button(ui,composer,"",submit,TINT,true)
	send.name="LinkGroupSend"
	send.size_flags_horizontal=Control.SIZE_SHRINK_END
	send.custom_minimum_size=Vector2(48,38)
	send.icon_alignment=HORIZONTAL_ALIGNMENT_CENTER
	V.decorate(send,"SEND",TINT,24)
	send.disabled=send.disabled or input.text.strip_edges().is_empty()
	input.text_changed.connect(func(value): drafts[selected]=value; ui.set_meta("LinkGroupDrafts",drafts); send.disabled=busy(ui) or str(value).strip_edges().is_empty())
	input.text_submitted.connect(func(_value): submit.call())
	members(ui,side,selected,social)

static func create_dialog(ui, parent: Control) -> void:
	if busy(ui) or not G.registered(ui.career): return
	var dialog := ConfirmationDialog.new()
	dialog.title=S.loc(ui,"Новый групповой чат","New group chat")
	dialog.ok_button_text=S.loc(ui,"Создать","Create")
	dialog.cancel_button_text=S.loc(ui,"Отмена","Cancel")
	parent.add_child(dialog)
	var box := VBoxContainer.new()
	box.custom_minimum_size.x=420
	dialog.add_child(box)
	S.label(box,S.loc(ui,"Название группы","Group name"),15)
	var field := LineEdit.new()
	field.name="LinkGroupName"
	field.max_length=32
	field.placeholder_text=S.loc(ui,"Например, вечерняя пати","For example, evening party")
	S.input_style(field)
	box.add_child(field)
	dialog.get_ok_button().disabled=true
	field.text_changed.connect(func(value): dialog.get_ok_button().disabled=str(value).strip_edges().length()<2)
	dialog.confirmed.connect(func():
		if busy(ui): return
		var key := G.create(ui.career,field.text)
		if not key.is_empty():
			ui.set_meta("LinkGroupRoom",key)
			ui._save_faceit_social()
		else: ui.social_notice=S.loc(ui,"Не удалось создать группу: проверь название и лимит.","Cannot create group: check name and limit."); ui._set_social_tab("GROUPS"))
	dialog.canceled.connect(dialog.queue_free)
	dialog.popup_centered()
	field.grab_focus()

static func members(ui, side: Control, key: String, social: Dictionary) -> void:
	S.divider(side)
	S.label(side,S.loc(ui,"Участники","Members"),19)
	var people: Array=[]
	var all: Array=ui.career.get("faceit_players",[])
	if key.begins_with("group:"):
		var group: Dictionary=G.state(ui.career)["groups"][key]
		var ids: Array=group["members"]
		S.label(side,"%d / %d"%[ids.size()+1,G.MAX_MEMBERS],14,TEAL)
		S.label(side,str(C.state(ui.career)["nickname"])+" · "+S.loc(ui,"Владелец","Owner"),14,TINT)
		var member_scroll := ScrollContainer.new()
		member_scroll.custom_minimum_size.y=120
		member_scroll.size_flags_vertical=Control.SIZE_EXPAND_FILL
		member_scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
		side.add_child(member_scroll)
		var member_list := VBoxContainer.new()
		member_list.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		member_scroll.add_child(member_list)
		for id in ids:
			var p := World.profile(ui.career,str(id))
			var row := HBoxContainer.new()
			member_list.add_child(row)
			row.add_child(V.avatar(Art.avatar(str(id)),32))
			S.label(row,str(p.get("name",id)),14).size_flags_horizontal=Control.SIZE_EXPAND_FILL
			var remove := S.button(ui,row,"×",func():
				if not busy(ui) and G.remove(ui.career,key,str(id)): ui._save_faceit_social(),MUTED)
			remove.size_flags_horizontal=Control.SIZE_SHRINK_END
			remove.custom_minimum_size.x=38
			remove.alignment=HORIZONTAL_ALIGNMENT_CENTER
			remove.tooltip_text=S.loc(ui,"Удалить участника","Remove member")
		S.divider(side)
		S.label(side,S.loc(ui,"Пригласить друга","Invite a friend"),15)
		var picker := OptionButton.new()
		picker.name="LinkGroupInvitePicker"
		var options: Array[String]=[]
		for id in social.get("friends",[]):
			if id in ids or not G.invite_reason(ui.career,str(id)).is_empty(): continue
			var p := World.profile(ui.career,str(id))
			if p.is_empty(): continue
			options.append(str(id))
			picker.add_item(str(p["name"]))
		picker.disabled=options.is_empty() or ids.size()>=G.MAX_MEMBERS-1 or busy(ui)
		side.add_child(picker)
		var invite := S.button(ui,side,S.loc(ui,"Пригласить","Invite"),func():
			if not busy(ui) and picker.selected>=0 and picker.selected<options.size() and G.invite(ui.career,key,options[picker.selected]): ui._save_faceit_social(),TEAL,true)
		invite.name="LinkGroupInvite"
		invite.disabled=invite.disabled or picker.disabled
		S.label(side,S.loc(ui,"Друзья могут отказаться при низком доверии. Альт-аккаунты не связываются с владельцами.","Friends may decline when trust is low. Alternate accounts are not linked to owners."),12,MUTED)
		S.button(ui,side,S.loc(ui,"Удалить группу","Delete group"),func():
			var dialog := ConfirmationDialog.new()
			dialog.title=S.loc(ui,"Удалить групповой чат?","Delete group chat?")
			dialog.dialog_text=S.loc(ui,"История этой группы будет удалена.","This group's history will be deleted.")
			side.add_child(dialog)
			dialog.confirmed.connect(func():
				if not busy(ui) and G.delete(ui.career,key):
					ui.set_meta("LinkGroupRoom","elo:2000")
					ui._save_faceit_social())
			dialog.canceled.connect(dialog.queue_free)
			dialog.popup_centered(),Color("#ee718b"))
		return
	for p in all:
		if p.has("retired_day") or str(p.get("id","")) in social.get("blocked",[]): continue
		if key.begins_with("elo:") and not bool(p.get("faceit_no_account",false)) and int(p.get("elo",0))>=int(key.trim_prefix("elo:")): people.append(p)
		elif key.begins_with("tier:") and G.club_tier(ui.career,str(p.get("career_life",{}).get("club","")))==key.trim_prefix("tier:"): people.append(p)
		elif key.begins_with("team:") and G.team_member(ui.career,key,p): people.append(p)
	S.label(side,S.loc(ui,"Участников: %d","Members: %d")%(people.size()+1),14,TEAL)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size.y=260
	scroll.size_flags_vertical=Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	side.add_child(scroll)
	var list := VBoxContainer.new()
	list.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	scroll.add_child(list)
	for p in people.slice(0,24): S.profile(ui,list,Accounts.primary_profile(p),"%d Elo"%int(p.get("elo",0)))
	if people.size()>24: S.label(side,S.loc(ui,"Показаны первые 24","First 24 shown"),12,MUTED)
