extends RefCounted

const Inbox = preload("res://scripts/link_private_inbox.gd")
const Sections = preload("res://scripts/link_sections.gd")
const Art = preload("res://scripts/visual_assets.gd")
const Visuals = preload("res://scripts/link_visuals.gd")
const Connections = preload("res://scripts/link_faceit_connections.gd")
const Disclosure = preload("res://scripts/identity_disclosure_memory.gd")
const PURPLE := Color("#a890ff")
const CYAN := Color("#56dce2")
const MUTED := Color("#a3aec5")
const INK := Color("#e9edf7")

static func _loc(ui,ru: String,en: String) -> String:
	return Sections.loc(ui,ru,en)

static func _button(ui,parent: Control,title: String,action: Callable,active: bool=false,tint: Color=PURPLE) -> Button:
	return Sections.button(ui,parent,title,action,tint,active)

static func _busy(ui) -> bool:
	return ui.match_busy or ui.activity_busy or ui.planner_running or ui.room_open

static func _status(ui,id: String) -> String:
	return ui._t(Inbox.presence(ui.career,id))

static func _refresh(ui) -> void:
	if is_instance_valid(ui) and ui.active_page=="SOCIAL" and not ui.faceit_workspace and ui.social_tab=="LINK_DM":
		ui._show_page("SOCIAL")

static func _select(ui,id: String) -> void:
	if _busy(ui): return
	ui.link_dm_peer=id
	_refresh.call_deferred(ui)

static func _save(ui) -> void:
	if is_instance_valid(ui): ui._save_link_private()

static func _send(ui,id: String,input: LineEdit) -> void:
	if not is_instance_valid(input) or _busy(ui) or ui.link_dm_peer!=id: return
	if not input.editable: return
	if Inbox.send(ui.career,id,input.text):
		input.editable=false
		var drafts: Dictionary=ui.get_meta("link_dm_drafts",{})
		drafts.erase(id)
		ui.set_meta("link_dm_drafts",drafts)
		_save.call_deferred(ui)

# Present only explicit current recipient grants, never private inventory
# counts or past evidence as an active connection. The profile rechecks access.
static func _shared_accounts(ui,parent: Control,id: String) -> void:
	var person := Inbox.person(ui.career,id)
	if person.is_empty(): return
	var rows: Array=[]
	var uid := Connections.primary_uid(person)
	if Disclosure.current_grant(ui.career,"you",id,id,uid):
		rows.append({"name":str(person.get("faceit_name",person.get("name","FACEIT"))),"elo":int(person.get("elo",650))})
	for alt in Connections.visible_npc_alts(ui.career,id,"you"):
		if Disclosure.current_grant(ui.career,"you",id,str(alt["slot"]),str(alt["uid"])):
			rows.append(alt)
	if rows.is_empty(): return
	var card := Sections.panel(parent,Color("#211d32"))
	card.name="LinkPrivateAccountAccess"
	Sections.chip(card,_loc(ui,"ЛИЧНОЕ РАСКРЫТИЕ","SHARED WITH YOU"),PURPLE)
	for row in rows:
		var details := HBoxContainer.new()
		card.add_child(details)
		details.add_child(load("res://scripts/faceit_level_badge.gd").make(int(row["elo"]),ui.ui_language=="ru",24.0))
		var title := Sections.label(details,str(row["name"])+"  ·  %d ELO"%int(row["elo"]),14,INK)
		title.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	Sections.label(card,_loc(ui,"Доступ может быть отозван. Другие аккаунты не раскрываются автоматически.","Access may be revoked. Other accounts are not automatically disclosed."),12,MUTED)
	var open := _button(ui,card,_loc(ui,"Посмотреть в профиле LINK","View in LINK profile"),func():
		if _busy(ui) or ui.link_dm_peer!=id: return
		ui._open_link_identity(id))
	open.disabled=open.disabled or _busy(ui)

static func build(ui,parent: Control) -> void:
	var s := Inbox.state(ui.career)
	var head := Sections.panel(parent,Color("#171426"))
	Sections.chip(head,"LINK / PRIVATE",PURPLE)
	Sections.label(head,_loc(ui,"Личные сообщения","Private messages"),34,INK)
	Sections.label(head,_loc(ui,"Контакты и история принадлежат твоей личности, а не аккаунту FACEIT.","Contacts and history belong to your LINK identity, not a FACEIT account."),13,MUTED)
	if s.is_empty():
		var prompt := Sections.panel(parent)
		Sections.label(prompt,_loc(ui,"Войди в LINK или создай профиль.","Register your LINK identity to start messaging."),18,INK)
		_button(ui,prompt,_loc(ui,"Открыть профиль LINK","Open LINK profile"),Callable(ui,"_set_social_tab").bind("LINK_PROFILE"),true)
		return
	var workspace: BoxContainer=HBoxContainer.new() if ui.page_scroll.size.x>=850.0 else VBoxContainer.new()
	workspace.name="LinkPrivateWorkspace"
	workspace.size_flags_vertical=Control.SIZE_EXPAND_FILL
	workspace.add_theme_constant_override("separation",10)
	parent.add_child(workspace)
	var sidebar := Sections.panel(workspace,Color("#181827"),0.40)
	sidebar.custom_minimum_size.x=238
	Sections.label(sidebar,_loc(ui,"Диалоги","Conversations"),20,INK)
	var search := LineEdit.new()
	search.name="LinkPrivateSearch"
	search.placeholder_text=_loc(ui,"Найти по имени LINK…","Search LINK nickname…")
	search.text=str(ui.get_meta("link_dm_query",""))
	search.max_length=32
	Sections.input_style(search)
	sidebar.add_child(search)
	search.text_submitted.connect(func(value: String):
		ui.set_meta("link_dm_query",value.strip_edges())
		_refresh.call_deferred(ui))
	var filters := HBoxContainer.new()
	sidebar.add_child(filters)
	_button(ui,filters,_loc(ui,"Найти","Search"),func():
		ui.set_meta("link_dm_query",search.text.strip_edges())
		_refresh.call_deferred(ui),true)
	_button(ui,filters,_loc(ui,"Сброс","Clear"),func():
		ui.remove_meta("link_dm_query")
		_refresh.call_deferred(ui))
	var ids := Inbox.known(ui.career,s)
	var query := str(ui.get_meta("link_dm_query",""))
	if not query.is_empty():
		ids=ids.filter(func(raw): return str(Inbox.author(ui.career,str(raw),true).get("name","")).to_lower().contains(query.to_lower()))
		for a in Inbox.search(ui.career,query):
			if not a["id"] in ids: ids.append(a["id"])
	elif not ui.link_dm_peer.is_empty() and not ui.link_dm_peer in ids and not Inbox.author(ui.career,ui.link_dm_peer,true).is_empty():
		ids.push_front(ui.link_dm_peer)
	var latest := {}
	for raw in ids:
		var thread: Array=s["dm_threads"].get(raw,[])
		latest[raw]=int(thread[0].get("serial",0)) if not thread.is_empty() else 0
	ids.sort_custom(func(a,b): return latest[a]>latest[b] if latest[a]!=latest[b] else str(a)<str(b))
	Sections.label(sidebar,(_loc(ui,"КОНТАКТЫ И ДИАЛОГИ","CONTACTS & THREADS") if query.is_empty() else _loc(ui,"РЕЗУЛЬТАТЫ ПОИСКА","SEARCH RESULTS"))+"  ·  "+str(ids.size()),12,MUTED)
	var list := ItemList.new()
	list.name="LinkPrivateContacts"
	list.size_flags_vertical=Control.SIZE_EXPAND_FILL
	list.custom_minimum_size.y=200
	list.add_theme_font_size_override("font_size",15)
	list.add_theme_constant_override("v_separation",10)
	list.add_theme_stylebox_override("panel",Sections.style(Color("#11141d"),Color("#282d3c")))
	list.add_theme_stylebox_override("selected",Sections.style(Color("#33294b"),PURPLE))
	list.add_theme_stylebox_override("selected_focus",Sections.style(Color("#33294b"),PURPLE))
	sidebar.add_child(list)
	for raw in ids:
		var id := str(raw)
		var a := Inbox.author(ui.career,id,true)
		if a.is_empty(): continue
		var unread := Inbox.Dialogue.unread(s,id)
		var marker := "⊘  " if id in s["blocked"] else ("◌  " if id in s["muted"] else "")
		var index := list.add_item(marker+str(a["name"])+( "  ·  %d"%unread if unread>0 else ""))
		list.set_item_metadata(index,id)
		list.set_item_tooltip(index,str(a["name"])+" · "+_status(ui,id))
		if unread>0: list.set_item_custom_fg_color(index,CYAN)
		if id==ui.link_dm_peer: list.select(index)
	list.item_selected.connect(func(index: int): _select(ui,str(list.get_item_metadata(index))))
	if ids.is_empty(): Sections.label(sidebar,_loc(ui,"Введите минимум 2 символа имени. Старые диалоги остались в FACEIT.","Enter at least 2 nickname characters. Legacy dialogs remain in FACEIT."),13,MUTED)
	var chat := Sections.panel(workspace,Color("#151823"),1.0)
	var id: String=ui.link_dm_peer
	var peer := Inbox.author(ui.career,id,true)
	if peer.is_empty():
		Sections.label(chat,_loc(ui,"Твоё личное пространство","Your personal space"),22,INK)
		Sections.label(chat,_loc(ui,"Выбери собеседника или найди его по имени LINK. Привязка FACEIT не нужна.","Select a contact or search by LINK nickname. No FACEIT connection required."),15,MUTED)
		return
	var title := HBoxContainer.new()
	title.add_theme_constant_override("separation",10)
	chat.add_child(title)
	title.add_child(Visuals.avatar(Art.avatar(id),52,PURPLE))
	var info := VBoxContainer.new()
	info.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	title.add_child(info)
	Sections.label(info,str(peer["name"]),23,INK)
	Sections.label(info,"●  "+_status(ui,id),13,CYAN)
	var exchange := Inbox.contact_history(ui.career,"you",id)
	var sent_read := int(exchange["sent_read"])
	var received_read := int(exchange["received_read"])
	var reciprocal: bool=exchange["reciprocal"]
	var summary := HFlowContainer.new()
	summary.name="LinkPrivateContactHistory"
	summary.add_theme_constant_override("h_separation",8)
	summary.add_theme_constant_override("v_separation",4)
	chat.add_child(summary)
	Sections.chip(summary,_loc(ui,"ВЗАИМНОЕ ЗНАКОМСТВО","MUTUAL CONTACT") if reciprocal else _loc(ui,"НЕТ ПОДТВЕРЖДЁННОГО ОБМЕНА","NO CONFIRMED EXCHANGE"),CYAN if reciprocal else MUTED)
	var counts := Sections.label(summary,_loc(ui,"Прочитано: %d исход. / %d вход.","Read: %d sent / %d received")%[sent_read,received_read],12,MUTED)
	counts.tooltip_text=_loc(ui,"Только подтверждённые сообщения в сохранённой истории, не статистика за всю карьеру.","Only verified messages in retained history, not lifetime statistics.")
	var last_message := int(exchange["last_message_minute"])
	if last_message>=0:
		Sections.label(summary,_loc(ui,"Последнее из прочитанных: день %d","Latest read message: day %d")%(floori(float(last_message)/1440.0)+1),12,MUTED)
	var remembered := Inbox.DisclosureMemory.history(ui.career,"you",id)
	if not remembered.is_empty():
		Sections.chip(summary,_loc(ui,"ЛИЧНЫЕ РАСКРЫТИЯ: %d","PRIVATE DISCLOSURES: %d")%remembered.size(),PURPLE)
	var tools := HFlowContainer.new()
	chat.add_child(tools)
	var profile := _button(ui,tools,_loc(ui,"Профиль LINK","LINK profile"),Callable(ui,"_open_link_identity").bind(id))
	profile.disabled=profile.disabled or _busy(ui)
	var saved: bool=id in s["contacts"]
	var contact := _button(ui,tools,_loc(ui,"Убрать контакт","Remove contact") if saved else _loc(ui,"＋ Контакт","＋ Contact"),func():
		if Inbox.set_contact(ui.career,id,not saved): _save.call_deferred(ui),saved)
	contact.disabled=contact.disabled or _busy(ui) or (not saved and (id in s["blocked"] or Inbox.author(ui.career,id).is_empty()))
	for key in ["muted","blocked"]:
		var enabled: bool=id in s[key]
		var caption := _loc(ui,"Включить звук","Unmute") if enabled else _loc(ui,"Без звука","Mute")
		if key=="blocked": caption=_loc(ui,"Разблокировать","Unblock") if enabled else _loc(ui,"Заблокировать","Block")
		var restriction := _button(ui,tools,caption,func():
			if not _busy(ui) and Inbox.restrict(ui.career,id,key,not enabled): _save.call_deferred(ui),false,MUTED)
		restriction.disabled=restriction.disabled or _busy(ui)
	var contact_target: Control=chat
	# Only the already-authorized contact identity and disclosure controls move.
	# No account resolution or new personal information is added by the layout.
	if not workspace.vertical and ui.page_scroll.size.x>=1300.0:
		var contact_panel:=Sections.panel(workspace,Color("#181827"),0.38)
		contact_panel.custom_minimum_size.x=214
		Sections.label(contact_panel,_loc(ui,"Контакт","Contact"),20,INK)
		var portrait:=Visuals.avatar(Art.avatar(id),80,PURPLE)
		portrait.size_flags_horizontal=Control.SIZE_SHRINK_CENTER
		contact_panel.add_child(portrait)
		Sections.label(contact_panel,str(peer["name"]),21,INK)
		Sections.label(contact_panel,"●  "+_status(ui,id),13,CYAN)
		Sections.divider(contact_panel)
		summary.reparent(contact_panel)
		contact_target=contact_panel
	_shared_accounts(ui,contact_target,id)
	Sections.divider(chat)
	var scroll := ScrollContainer.new()
	scroll.name="LinkPrivateHistory"
	scroll.size_flags_vertical=Control.SIZE_EXPAND_FILL
	scroll.custom_minimum_size.y=240
	scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	chat.add_child(scroll)
	var messages := VBoxContainer.new()
	messages.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	messages.add_theme_constant_override("separation",10)
	scroll.add_child(messages)
	var history := Inbox.Dialogue.thread_messages(s,id)
	history.reverse()
	var read_summary:=Sections.label(chat,"",12,CYAN)
	var update_count:=func():
		var unread:=Inbox.Dialogue.unread(s,id)
		read_summary.text=_loc(ui,"Новых: %d","Unread: %d")%unread
		var total:=Inbox.Dialogue.total_unread(s)
		var nav:=ui.page_container.find_child("LinkPrivateNav",true,false) as Button
		if nav!=null: nav.text=_loc(ui,"▣  Личные сообщения","▣  Private messages")+(" (%d)"%total if total>0 else "")
		var updated:=Inbox.contact_history(ui.career,"you",id)
		counts.text=_loc(ui,"Прочитано: %d исход. / %d вход.","Read: %d sent / %d received")%[int(updated["sent_read"]),int(updated["received_read"])]
		for index in range(list.item_count):
			if str(list.get_item_metadata(index))!=id: continue
			var marker:="⊘  " if id in s["blocked"] else ("◌  " if id in s["muted"] else "")
			list.set_item_text(index,marker+str(peer["name"])+("  ·  %d"%unread if unread>0 else ""))
			list.set_item_custom_fg_color(index,CYAN if unread>0 else INK)
	update_count.call()
	var observer=load("res://scripts/chat_read_visibility.gd").attach(ui,messages,func(serials: Array) -> Dictionary:
		if ui.link_dm_peer!=id or ui.social_tab!="LINK_DM" or ui.faceit_workspace or not is_same(s,Inbox.existing_state(ui.career)): return {}
		var changed:=Inbox.mark_visible(ui.career,id,serials)
		update_count.call()
		return {"changed":changed,"confirmed":load("res://scripts/chat_read_visibility.gd").confirmed(Inbox.Dialogue.thread_messages(s,id),serials,"serial",func(row): return Inbox.Dialogue.owner_read(s,id,row))})
	if history.is_empty(): Sections.label(messages,_loc(ui,"Это начало личной переписки.","This is the start of your private conversation."),14,MUTED)
	for row in history:
		var mine: bool=row.get("source","")=="PLAYER"
		var line := HBoxContainer.new()
		line.alignment=BoxContainer.ALIGNMENT_END if mine else BoxContainer.ALIGNMENT_BEGIN
		messages.add_child(line)
		var bubble := PanelContainer.new()
		bubble.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		var bubble_style:=Sections.style(Color("#302542") if mine else Color("#1b2433"),Color("#514474") if mine else Color("#344357"))
		bubble_style.border_width_right=3 if mine else 1
		bubble_style.border_width_left=1 if mine else 3
		bubble.add_theme_stylebox_override("panel",bubble_style)
		line.add_child(bubble)
		var column := VBoxContainer.new()
		bubble.add_child(column)
		var stamp := int(row.get("minute",0))
		var stamp_text := "%s  ·  %s %d  ·  %02d:%02d"%[str(row.get("author_name",_loc(ui,"Ты","You") if mine else peer["name"])),_loc(ui,"День","Day"),floori(float(stamp)/1440.0)+1,floori(float(posmod(stamp,1440))/60.0),posmod(stamp,60)]
		if mine: stamp_text+="  ·  "+str(load("res://scripts/chat_read_visibility.gd").delivery(ui.ui_language=="ru",row.get("delivery","")=="READ",row.get("read_minute")))
		Sections.label(column,stamp_text,12,PURPLE if mine else CYAN)
		if not mine and not Inbox.Dialogue.owner_read(s,id,row): observer.watch(bubble,int(row.get("serial",0)),column)
		Sections.label(column,Inbox.Dialogue.message_text(row,str(ui.ui_language)),15,INK)
		if mine and row.get("link_request_result") in ["SHARED","NO_NEW_ACCESS"]:
			var shared: bool=row["link_request_result"]=="SHARED"
			Sections.chip(column,_loc(ui,"ДОСТУП ПРЕДОСТАВЛЕН","ACCESS GRANTED") if shared else _loc(ui,"НОВЫЙ ДОСТУП НЕ ПРЕДОСТАВЛЕН","NO NEW ACCESS GRANTED"),CYAN if shared else MUTED)
			if shared: Sections.label(column,_loc(ui,"На момент ответа. Текущий доступ — в профиле LINK.","At the time of reply. See LINK profile for current access."),11,MUTED)
	observer.navigation(chat,scroll)
	Sections.remember_chat_scroll(ui,scroll,"private:"+id)
	var compose := HBoxContainer.new()
	chat.add_child(compose)
	var input := LineEdit.new()
	input.name="LinkPrivateInput"
	input.placeholder_text=_loc(ui,"Напиши сообщение…","Write a message…")
	input.max_length=300
	input.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	var drafts: Dictionary=ui.get_meta("link_dm_drafts",{})
	input.text=str(drafts.get(id,""))
	input.editable=not _busy(ui) and Inbox.can_message(ui.career,id)
	Sections.input_style(input)
	compose.add_child(input)
	var send := _button(ui,compose,_loc(ui,"Отправить","Send"),func(): _send(ui,id,input),true)
	send.size_flags_horizontal=Control.SIZE_SHRINK_END
	send.disabled=not input.editable or input.text.strip_edges().is_empty()
	# Draft-only shortcut: no request is sent or relationship modified until
	# the player actually presses Send.
	var request := _button(ui,chat,_loc(ui,"Попросить профиль FACEIT","Ask for FACEIT profile"),func():
		if not is_instance_valid(input) or not input.editable or _busy(ui) or ui.link_dm_peer!=id or not input.text.strip_edges().is_empty(): return
		input.text=_loc(ui,"Скинь свой фейсит","Send your FACEIT profile")
		input.text_changed.emit(input.text)
		input.grab_focus()
		input.caret_column=input.text.length(),false,MUTED)
	request.disabled=not input.editable or not input.text.strip_edges().is_empty()
	input.text_changed.connect(func(value: String):
		drafts[id]=value
		ui.set_meta("link_dm_drafts",drafts)
		send.disabled=not input.editable or value.strip_edges().is_empty()
		request.disabled=not input.editable or not value.strip_edges().is_empty())
	input.text_submitted.connect(func(_value: String): _send(ui,id,input))
	if not input.editable: Sections.label(chat,_loc(ui,"Сообщения недоступны: проверь блокировку, состояние собеседника или текущую активность.","Messaging is unavailable: check restrictions, the recipient or current activity."),12,MUTED)
	Sections.label(chat,_loc(ui,"Контакт LINK не создаёт дружбу или приглашение в FACEIT.","A LINK contact does not create a FACEIT friendship or invitation."),12,MUTED)
