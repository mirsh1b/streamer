extends RefCounted
const ClubBadge = preload("res://scripts/professional_club_badge.gd")

const G = preload("res://scripts/link_group_store.gd")
const Living = preload("res://scripts/link_living_groups.gd")
const S = preload("res://scripts/link_sections.gd")
const C = preload("res://scripts/link_channel_store.gd")
const Art = preload("res://scripts/visual_assets.gd")
const V = preload("res://scripts/link_visuals.gd")
const Rules = preload("res://scripts/faceit_rules.gd")
const Accounts = preload("res://scripts/faceit_accounts.gd")
const World = preload("res://scripts/faceit_world.gd")
const Sessions = preload("res://scripts/party_sessions.gd")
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
	b.alignment=HORIZONTAL_ALIGNMENT_LEFT
	var room_skin := StyleBoxFlat.new()
	room_skin.bg_color=Color("#28243b") if key==selected else Color.TRANSPARENT
	room_skin.border_color=tint
	room_skin.border_width_left=3 if key==selected else 0
	room_skin.set_content_margin_all(7)
	b.add_theme_stylebox_override("normal",room_skin)
	var hover := room_skin.duplicate() as StyleBoxFlat
	hover.bg_color=Color("#242a3a")
	b.add_theme_stylebox_override("hover",hover)
	V.decorate(b,"TEAM" if key.begins_with("team:") else "FRIENDS" if key.begins_with("group:") else "COMMUNITY",tint if G.allowed(ui.career,key) else MUTED,18)
	if G.pending(ui.career,key):
		b.text += "  ·  "+S.loc(ui,"Инвайт","Invite")
		b.tooltip_text=S.loc(ui,"NPC пригласил тебя в группу","An NPC invited you to a group")
	elif G.unread(ui.career,key)>0:
		b.text += "  (%d)"%G.unread(ui.career,key)
	elif not G.allowed(ui.career,key):
		b.text += "  ·  "+S.loc(ui,"Закрыт","Locked")
		b.tooltip_text=S.loc(ui,"Для доступа необходимо выполнить условие канала","Channel access requires eligibility")

static func build(ui, parent: Control, social: Dictionary) -> void:
	C.state(ui.career)
	var data := G.state(ui.career)
	social=load("res://scripts/link_private_inbox.gd").existing_state(ui.career)
	var team := G.team_key(ui.career)
	var selected := str(ui.get_meta("LinkGroupRoom","elo:2000"))
	var visible := G.visible_keys(ui.career)
	var ranking := {}
	for key in visible:
		var entries := G.messages(ui.career,str(key))
		ranking[key]=[int(G.pending(ui.career,str(key))),int(G.unread(ui.career,str(key))>0),int(entries.back().get("seq",0)) if not entries.is_empty() else 0]
	visible.sort_custom(func(a,b):
		for n in range(3):
			if ranking[a][n]!=ranking[b][n]: return ranking[a][n]>ranking[b][n]
		return str(a)<str(b))
	if not selected in G.ROOMS and selected!=team and not selected in visible and selected!="team:none": selected="elo:2000"
	ui.set_meta("LinkGroupRoom",selected)
	var layout := S.columns(ui,parent)
	layout.name="LinkGroupsWorkspace"
	var nav := S.panel(layout,Color("#111622"),0.85)
	var body := S.panel(layout,Color("#151a26"),1.85)
	var side := S.panel(layout,Color("#111622"),1.0)
	S.label(nav,S.loc(ui,"Групповые чаты","Group chats"),21)
	S.label(nav,S.loc(ui,"МОИ ГРУППЫ · %d","MY GROUPS · %d")%visible.size(),11,MUTED)
	var make := S.button(ui,nav,S.loc(ui,"Создать чат","Create chat"),func(): create_dialog(ui,nav),TINT,true)
	make.name="LinkCreateGroup"
	V.decorate(make,"PLUS",TINT,18)
	make.disabled=make.disabled or not G.registered(ui.career) or G.owned_count(ui.career)>=G.MAX_GROUPS
	var list_scroll := ScrollContainer.new()
	list_scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	list_scroll.custom_minimum_size.y=clampf(float(visible.size())*43.0,54.0,160.0)
	list_scroll.size_flags_vertical=Control.SIZE_FILL
	nav.add_child(list_scroll)
	var list := VBoxContainer.new()
	list.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	list_scroll.add_child(list)
	for key in visible: room_button(ui,list,str(key),selected,TEAL if Living.npc_group(data["groups"][key]) else TINT)
	if visible.is_empty(): S.label(list,S.loc(ui,"Создай первую группу для друзей.","Create your first group for friends."),13,MUTED)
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
	if G.pending(ui.career,selected):
		var invitation := S.panel(body,Color("#1b2b35"))
		var group: Dictionary=data["groups"][selected]
		var p := World.profile(ui.career,str(group["inviter"]))
		S.label(invitation,S.loc(ui,"Тебя пригласили в группу","You have a group invitation"),24,TEAL)
		S.label(invitation,S.loc(ui,"Приглашение от ","Invitation from ")+str(p.get("name",group["inviter"])),16)
		S.label(invitation,S.loc(ui,"Группа возникла после реальных совместных матчей NPC. История до вступления скрыта.","The group formed after actual NPC party matches. Pre-join history stays private."),14,MUTED)
		var buttons := HBoxContainer.new()
		invitation.add_child(buttons)
		S.button(ui,buttons,S.loc(ui,"Вступить","Join"),func():
			if not busy(ui) and G.accept(ui.career,selected): ui._save_faceit_social(),TEAL,true).name="LinkGroupAccept"
		S.button(ui,buttons,S.loc(ui,"Отклонить","Decline"),func():
			if not busy(ui) and G.decline(ui.career,selected): ui.set_meta("LinkGroupRoom","elo:2000"); ui._save_faceit_social(),GOLD).name="LinkGroupDecline"
		S.label(side,S.loc(ui,"Действует до дня %d","Valid until day %d")%int(group["invite_until"]),14,MUTED)
		return
	if not open:
		var lock := S.panel(body,Color("#1b2130"))
		S.label(lock,S.loc(ui,"Доступ ограничен","Access restricted"),24,GOLD)
		var reason := S.loc(ui,"Создай публичный профиль LINK.","Create a public LINK profile.") if not G.registered(ui.career) else S.loc(ui,"Вступи в команду, чтобы открыть её приватный чат.","Join a team to unlock its private chat.") if selected.begins_with("team:") else S.loc(ui,"Нужен Elo основного аккаунта не ниже ","Primary account Elo required: ")+selected.trim_prefix("elo:") if selected.begins_with("elo:") else S.loc(ui,"Доступен только игрокам текущего тира ","Only players in the current tier ")+selected.trim_prefix("tier:")
		S.label(lock,reason,15,MUTED)
		if not G.registered(ui.career): S.button(ui,lock,S.loc(ui,"Создать профиль LINK","Create LINK profile"),Callable(ui,"_set_social_tab").bind("LINK_PROFILE"),TINT,true)
		S.label(side,S.loc(ui,"История и состав недоступны до выполнения условия.","History and members are hidden until eligible."),14,MUTED)
		return
	var search := LineEdit.new()
	search.name="LinkGroupHistorySearch"
	search.placeholder_text=S.loc(ui,"Поиск по истории…","Search history…")
	var search_drafts: Dictionary=ui.get_meta("LinkGroupSearch",{})
	search.text=str(search_drafts.get(selected,""))
	S.input_style(search)
	body.add_child(search)
	var rows_for_search: Array=[]
	var quote_drafts: Dictionary=ui.get_meta("LinkGroupQuotes",{})
	var reply_preview := HBoxContainer.new()
	var preview := Label.new()
	var clear_quote := Button.new()
	var refresh_quote := func():
		var quote := G.message_by_seq(ui.career,selected,int(quote_drafts.get(selected,0)))
		reply_preview.visible=not quote.is_empty()
		if quote.is_empty(): quote_drafts.erase(selected); ui.set_meta("LinkGroupQuotes",quote_drafts)
		preview.text=S.loc(ui,"Ответ: ","Reply: ")+str(quote.get("name",""))+" · "+C.message(quote,ui.ui_language).left(80)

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
	var new_count:=S.label(body,S.loc(ui,"Новых: %d","Unread: %d")%G.unread(ui.career,selected),12,TEAL)
	var observer=load("res://scripts/chat_read_visibility.gd").attach(ui,history,func(serials: Array) -> Dictionary:
		if str(ui.get_meta("LinkGroupRoom",""))!=selected or ui.social_tab!="GROUPS": return {}
		var changed:=G.mark_visible(ui.career,selected,serials,int(load("res://scripts/chat_read_visibility.gd").stamp(ui.career)))
		var remaining:=G.unread(ui.career,selected)
		new_count.text=S.loc(ui,"Новых: %d","Unread: %d")%remaining
		var room:=nav.find_child("LinkRoom_"+selected.replace(":","_"),true,false) as Button
		if room!=null: room.text=title(ui,selected)+("  (%d)"%remaining if remaining>0 else "")
		var total:=G.total_unread(ui.career)+G.invite_count(ui.career)
		var nav_button:=ui.page_container.find_child("LinkGroupsNav",true,false) as Button
		if nav_button!=null: nav_button.text=S.loc(ui,"Групповые чаты","Group chats")+(" (%d)"%total if total>0 else "")
		return {"changed":changed,"confirmed":load("res://scripts/chat_read_visibility.gd").confirmed(G.messages(ui.career,selected),serials,"seq",func(row): return G.player_read(ui.career,selected,row))})
	for msg in G.messages(ui.career,selected):
		var id := str(msg.get("id",""))
		if id in social.get("blocked",[]) or id in social.get("muted",[]): continue
		var row := HBoxContainer.new()
		row.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		row.alignment=BoxContainer.ALIGNMENT_END if id=="you" else BoxContainer.ALIGNMENT_BEGIN
		history.add_child(row)
		var avatar := V.avatar(Art.avatar("link_player" if id=="you" else id),38)
		if id!="you": row.add_child(avatar)
		var bubble := S.panel(row,Color("#18313b") if id=="you" else Color("#202636"))
		var bubble_frame := bubble.get_parent() as PanelContainer
		bubble_frame.size_flags_horizontal=Control.SIZE_SHRINK_BEGIN
		bubble_frame.custom_minimum_size.x=minf(520.0,maxf(220.0,ui.page_scroll.size.x*0.55))
		var bubble_skin := bubble_frame.get_theme_stylebox("panel").duplicate() as StyleBoxFlat
		bubble_skin.set_corner_radius_all(10)
		bubble_skin.border_width_left=1 if id=="you" else 3
		bubble_skin.border_width_right=3 if id=="you" else 1
		bubble_skin.border_color=TEAL if id=="you" else TINT
		bubble_frame.add_theme_stylebox_override("panel",bubble_skin)
		if id=="you": row.add_child(avatar)
		bubble.add_theme_constant_override("separation",5)
		var at := int(msg.get("at",0))
		var heading := HBoxContainer.new()
		bubble.add_child(heading)
		var sender: Button = ui._nickname_button(id,str(msg.get("name","")),13,TEAL if id=="you" else TINT)
		heading.add_child(sender)
		S.label(heading,"D%d %02d:%02d"%[floori(float(at)/1440.0)+1,floori(float(posmod(at,1440))/60.0),posmod(at,60)],12,MUTED)
		if msg.get("event","")=="DISCUSSION": S.chip(heading,S.loc(ui,"Ответ","Reply"),TEAL)
		var seq := int(msg.get("seq",0))
		if seq>0:
			var actions := MenuButton.new()
			actions.name="LinkGroupMessageActions_%d"%seq
			actions.text="···"
			actions.tooltip_text=S.loc(ui,"Действия с сообщением","Message actions")
			actions.disabled=busy(ui)
			heading.add_child(actions)
			actions.get_popup().add_item(S.loc(ui,"Ответить","Reply"),0)
			actions.get_popup().add_item("+1",1)
			actions.get_popup().add_item("GG",2)
			actions.get_popup().id_pressed.connect(func(choice):
				if busy(ui): return
				if choice==0:
					quote_drafts[selected]=seq
					ui.set_meta("LinkGroupQuotes",quote_drafts)
					refresh_quote.call()
				elif G.toggle_reaction(ui.career,selected,seq,"+1" if choice==1 else "GG"): ui._save_faceit_social())
		if msg.has("reply_to"):
			var quote: Dictionary=msg["reply_to"]
			var cited := S.panel(bubble,Color("#151a26"))
			S.label(cited,"↳ "+str(quote.get("name","")),12,TINT)
			S.label(cited,C.message(quote,ui.ui_language).left(160),12,MUTED)
		S.message_body(ui,bubble,msg)
		if not G.player_read(ui.career,selected,msg): observer.watch(bubble,seq,bubble)
		if id=="you" and selected.begins_with("group:"):
			var receipt:=G.reader_summary(msg)
			var total:=int(receipt["count"])
			var status:=S.label(bubble,S.loc(ui,"Прочитали: %d","Read by: %d")%total if total>0 else S.loc(ui,"Отправлено","Sent"),11,TEAL if total>0 else MUTED)
			if total>0:
				var at_read:=int(receipt["last"])
				status.tooltip_text=S.loc(ui,"Просмотры: %d · ответы: %d · последняя отметка D%d %02d:%02d","Visits: %d · replies: %d · latest receipt D%d %02d:%02d")%[int(receipt["visits"]),int(receipt["replies"]),floori(float(at_read)/1440.0)+1,floori(float(posmod(at_read,1440))/60.0),posmod(at_read,60)]
		if msg.has("reaction"): S.chip(bubble,str(msg["reaction"]),TEAL)
		rows_for_search.append({"node":row,"text":(str(msg.get("name",""))+" "+C.message(msg,ui.ui_language)).to_lower()})
	var apply_search := func(value):
		var query := str(value).strip_edges().to_lower()
		if query.is_empty(): search_drafts.erase(selected)
		else: search_drafts[selected]=str(value)
		ui.set_meta("LinkGroupSearch",search_drafts)
		for item in rows_for_search: item["node"].visible=query.is_empty() or str(item["text"]).contains(query)
	search.text_changed.connect(apply_search)
	apply_search.call(search.text)
	if rows_for_search.is_empty():
		S.label(history,S.loc(ui,"Начало переписки","Start of the conversation"),21,TINT)
		S.label(history,S.loc(ui,"Напиши сообщение. NPC могут поделиться результатом реально сыгранного матча.","Send a message. NPCs may share results of actual matches."),14,MUTED)
	observer.navigation(body,scroll)
	S.remember_chat_scroll(ui,scroll,"group:"+selected)
	body.add_child(reply_preview)
	preview.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	preview.clip_text=true
	preview.add_theme_color_override("font_color",TINT)
	reply_preview.add_child(preview)
	clear_quote.text="×"
	reply_preview.add_child(clear_quote)
	clear_quote.pressed.connect(func(): quote_drafts.erase(selected); ui.set_meta("LinkGroupQuotes",quote_drafts); refresh_quote.call())
	refresh_quote.call()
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
		if not busy(ui) and G.send(ui.career,selected,input.text,int(quote_drafts.get(selected,0))):
			quote_drafts.erase(selected)
			ui.set_meta("LinkGroupQuotes",quote_drafts)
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
	if selected.begins_with("group:"):
		quick_actions(ui,body,selected)
		S.label(body,S.loc(ui,"Ответы не гарантированы: у каждого свои дела и планы.","Replies are optional: everyone has their own schedule."),11,MUTED)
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
		var npc_owned := Living.npc_group(group)
		var appointments: Dictionary=Sessions.state(ui.career)["plans"]
		for raw in ids:
			var id := str(raw)
			if not appointments.has(id): continue
			var appointment: Dictionary=appointments[id]
			var meeting := S.panel(side,Color("#152b32"))
			S.label(meeting,S.loc(ui,"СОГЛАСОВАННАЯ ИГРА","AGREED GAME"),11,TEAL)
			S.label(meeting,str(World.profile(ui.career,id).get("name",id))+" · "+Sessions.time_text(int(appointment["at"])),14)
			S.label(meeting,S.loc(ui,"Приглашение при доступности · окно 90 мин.","Invite if available · 90 min window"),11,MUTED)
			var cancel := S.button(ui,meeting,S.loc(ui,"Отменить встречу","Cancel appointment"),func():
				if busy(ui): return
				Sessions.cancel(ui.career,id)
				ui._save_faceit_social(),MUTED)
			cancel.disabled=busy(ui)

		S.label(side,S.loc(ui,"Участников: %d","Members: %d")%(ids.size()+1) if npc_owned else "%d / %d"%[ids.size()+1,G.MAX_MEMBERS],14,TEAL)
		var owner := World.profile(ui.career,str(group.get("owner","you"))) if npc_owned else {}
		side.add_child(ui._nickname_button(str(group.get("owner","")) if npc_owned else "you",(str(owner.get("name",group.get("owner",""))) if npc_owned else str(C.state(ui.career)["nickname"]))+" · "+S.loc(ui,"Владелец","Owner"),14,TINT))
		if npc_owned:
			S.chip(side,S.loc(ui,"Создан NPC","Created by NPC"),TEAL)
			var plan: Dictionary=group.get("plan",{})
			var status := Living.plan_status(group,int(ui.career.get("day",1)),int(ui.career.get("calendar",{}).get("minute",0)))
			if status!="NONE":
				var event := S.panel(side,Color("#192a35"))
				S.label(event,S.loc(ui,"Совместная игра","Party session"),16,TEAL)
				S.label(event,S.loc(ui,"День %d · 18:00–22:00","Day %d · 18:00–22:00")%int(plan["day"]),13)
				var description := S.loc(ui,"Ожидается · по доступности","Pending · subject to availability") if status=="PENDING" else S.loc(ui,"Матч сыгран","Match played") if status=="PLAYED" else S.loc(ui,"Не состоялась","Did not take place")
				S.label(event,description,13,MUTED)
			S.label(side,S.loc(ui,"Сыгранных договорённостей: %d","Completed sessions: %d")%int(group.get("played_sessions",0)),12,MUTED)
		var member_scroll := ScrollContainer.new()
		member_scroll.custom_minimum_size.y=120
		member_scroll.size_flags_vertical=Control.SIZE_EXPAND_FILL
		member_scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
		side.add_child(member_scroll)
		var member_list := VBoxContainer.new()
		member_list.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		member_scroll.add_child(member_list)
		var self_row := HBoxContainer.new()
		member_list.add_child(self_row)
		self_row.add_child(V.avatar(Art.avatar("link_player"),32))
		S.label(self_row,str(C.state(ui.career)["nickname"])+" · "+S.loc(ui,"Ты","You"),14,TEAL).size_flags_horizontal=Control.SIZE_EXPAND_FILL
		for id in ids:
			var p := World.profile(ui.career,str(id))
			var row := HBoxContainer.new()
			member_list.add_child(row)
			row.add_child(V.avatar(Art.avatar(str(id)),32))
			var person_link: Button=ui._nickname_button(str(id),str(p.get("name",id)),14,TINT)
			row.add_child(person_link)
			ClubBadge.attach_current(ui,person_link,str(id),true)
			if npc_owned: continue
			var remove := S.button(ui,row,"×",func():
				if not busy(ui) and G.remove(ui.career,key,str(id)): ui._save_faceit_social(),MUTED)
			remove.size_flags_horizontal=Control.SIZE_SHRINK_END
			remove.custom_minimum_size.x=38
			remove.alignment=HORIZONTAL_ALIGNMENT_CENTER
			remove.tooltip_text=S.loc(ui,"Удалить участника","Remove member")
		S.divider(side)
		if npc_owned:
			S.button(ui,side,S.loc(ui,"Покинуть группу","Leave group"),func():
				if not busy(ui) and G.leave(ui.career,key): ui.set_meta("LinkGroupRoom","elo:2000"); ui._save_faceit_social(),Color("#ee718b")).name="LinkGroupLeave"
			return
		S.label(side,S.loc(ui,"Пригласить собеседника LINK","Invite a LINK contact"),15)
		var picker := OptionButton.new()
		picker.name="LinkGroupInvitePicker"
		var options: Array[String]=[]
		var inbox=load("res://scripts/link_private_inbox.gd")
		for id in G.invite_candidates(ui.career):
			if id in ids: continue
			var identity: Dictionary=inbox.author(ui.career,str(id))
			if identity.is_empty(): continue
			options.append(str(id))
			picker.add_item(str(identity["name"]))
		picker.disabled=options.is_empty() or ids.size()>=G.MAX_MEMBERS-1 or busy(ui)
		side.add_child(picker)
		var invite := S.button(ui,side,S.loc(ui,"Пригласить","Invite"),func():
			if not busy(ui) and picker.selected>=0 and picker.selected<options.size() and G.invite(ui.career,key,options[picker.selected]): ui._save_faceit_social(),TEAL,true)
		invite.name="LinkGroupInvite"
		invite.disabled=invite.disabled or picker.disabled
		S.label(side,S.loc(ui,"Нужна взаимная переписка LINK и нормальные отношения. FACEIT не требуется.","Requires reciprocal LINK messages and acceptable relations. FACEIT is not required."),12,MUTED)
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

# Preset messages are explicit player actions; nothing is sent on selection.
static func quick_actions(ui,parent: Control,key: String) -> void:
	var row := HBoxContainer.new()
	parent.add_child(row)
	var presets := OptionButton.new()
	presets.name="LinkGroupQuickPrompts"
	presets.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	var choices := [
		["Кто когда свободен?","When is everyone free?","AVAILABILITY"],
		["Кто чем занят?","What is everyone doing?","BUSY"],
		["Кто сегодня в FACEIT?","Anyone on FACEIT today?","QUEUE"],
		["Есть время на пару каток?","Time for a couple games?","QUEUE"],
		["Кто будет вечером?","Anyone around tonight?","AVAILABILITY"],
		["Как тренировки?","How is training going?","TRAIN"],
		["Какую карту лучше потренить?","Which map should we practice?","MAP"],
		["Кто хочет разобрать демку?","Anyone want to review a demo?","DEMO"],
		["Как настроение после игр?","How are you feeling after the games?","TILT"],
		["Какие планы на завтра?","Any plans tomorrow?","AVAILABILITY"]]
	for choice in choices: presets.add_item(S.loc(ui,choice[0],choice[1]))
	row.add_child(presets)
	var send := S.button(ui,row,S.loc(ui,"Спросить","Ask"),func():
		if busy(ui) or presets.selected<0: return
		var choice: Array=choices[presets.selected]
		if G.send(ui.career,key,S.loc(ui,choice[0],choice[1]),0,choice[2]): ui._save_faceit_social(),TINT)
	send.name="LinkGroupAskPreset"
	send.disabled=busy(ui)
	var plan := S.button(ui,row,S.loc(ui,"Назначить игру","Schedule game"),func(): appointment_dialog(ui,parent,key),TEAL)
	plan.name="LinkGroupSchedule"
	plan.disabled=busy(ui)

static func appointment_dialog(ui,parent: Control,key: String) -> void:
	if busy(ui) or not G.allowed(ui.career,key): return
	var group: Dictionary=G.state(ui.career)["groups"].get(key,{})
	var dialog := ConfirmationDialog.new()
	dialog.title=S.loc(ui,"Договориться о катке","Arrange a match")
	dialog.ok_button_text=S.loc(ui,"Предложить","Propose")
	parent.add_child(dialog)
	var box := VBoxContainer.new()
	box.custom_minimum_size.x=420
	dialog.add_child(box)
	S.label(box,S.loc(ui,"Выбери участника и игровое время. NPC вправе отказаться.","Choose a member and game time. NPCs may decline."),14,MUTED)
	var people := OptionButton.new()
	var ids: Array[String]=[]
	for raw in group.get("members",[]):
		var id := str(raw)
		if not Sessions.eligible(ui.career,id): continue
		ids.append(id)
		people.add_item(str(World.profile(ui.career,id).get("name",id)))
	box.add_child(people)
	var day := OptionButton.new()
	day.add_item(S.loc(ui,"Сегодня","Today"))
	day.add_item(S.loc(ui,"Завтра","Tomorrow"))
	day.add_item(S.loc(ui,"Послезавтра","In two days"))
	box.add_child(day)
	var time := OptionButton.new()
	for hour in range(8,24):
		for minute in [0,30]: time.add_item("%02d:%02d"%[hour,minute])
	time.select(20)
	box.add_child(time)
	dialog.get_ok_button().disabled=ids.is_empty()
	if ids.is_empty(): S.label(box,S.loc(ui,"Нет друзей, доступных для договорённости.","No eligible friends to arrange a game with."),13,GOLD)
	dialog.confirmed.connect(func():
		if busy(ui) or not G.allowed(ui.career,key) or people.selected<0 or people.selected>=ids.size():
			dialog.queue_free()
			return
		var id := ids[people.selected]
		if not id in G.state(ui.career)["groups"].get(key,{}).get("members",[]):
			dialog.queue_free()
			return
		var at := (int(ui.career.get("day",1))-1+day.selected)*1440+480+time.selected*30
		var now := (int(ui.career.get("day",1))-1)*1440+int(ui.career.get("calendar",{}).get("minute",0))
		if at<=now:
			ui.social_notice=S.loc(ui,"Выбранное время уже прошло.","That time has already passed.")
			dialog.queue_free()
			ui._set_social_tab("GROUPS")
			return
		var name := str(World.profile(ui.career,id).get("name",id))
		var caption := Sessions.time_text(at)
		if G.send(ui.career,key,S.loc(ui,"%s, сыграем в %s?","%s, play at %s?")%[name,caption],0,"PLAN"):
			var accepted := Sessions.schedule(ui.career,id,0,0,at)
			var reply_ru := "Договорились, попробую быть в "+caption+"." if accepted else "На это время договориться не получится."
			var reply_en := "Agreed, I'll try to make "+caption+"." if accepted else "Can't agree to that time."
			# This is an actual decision from Party Sessions, not a generated promise.
			G.append(ui.career,key,{"id":id,"name":name,"at":now,"kind":"NPC","event":"APPOINTMENT","ru":reply_ru,"en":reply_en})

			ui.social_notice=S.loc(ui,"Встреча согласована: ","Appointment agreed: ")+caption if accepted else S.loc(ui,"Договориться не удалось: время, доступность или желание NPC.","No agreement: time, availability or willingness.")
			dialog.queue_free()
			ui._save_faceit_social()
		else: dialog.queue_free())
	dialog.canceled.connect(dialog.queue_free)
	dialog.popup_centered()
