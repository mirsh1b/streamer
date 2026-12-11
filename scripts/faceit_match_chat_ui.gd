extends RefCounted

const Chat = preload("res://scripts/faceit_match_chat.gd")
const Rules = preload("res://scripts/faceit_rules.gd")
const Broadcast = preload("res://scripts/matchroom_broadcast.gd")
const INK := Color("#edf3fc")
const MUTED := Color("#a6b1c1")
const ORANGE := Color("#ff9a59")

static func _loc(ui,ru: String,en: String) -> String:
	return ru if ui.ui_language=="ru" else en

static func _label(parent: Control,caption: String,px: int,tint: Color,strong: bool=false) -> Label:
	var label := Label.new()
	label.text=caption
	label.add_theme_font_size_override("font_size",px)
	label.add_theme_color_override("font_color",tint)
	label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	label.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	if strong: label.add_theme_font_size_override("font_size",px+1)
	parent.add_child(label)
	return label

static func build(ui,parent: Control,result: Dictionary,live: bool,spectator: bool=false,compact: bool=false) -> VBoxContainer:
	var panel := PanelContainer.new()
	panel.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	panel.add_theme_stylebox_override("panel",Broadcast.skin(Color("#18212b"),ORANGE,10,true))
	parent.add_child(panel)
	var root := VBoxContainer.new()
	root.name="FaceitChatPreview" if compact else ("FaceitSpectatorChat" if spectator else "FaceitMatchChat")
	root.add_theme_constant_override("separation",7)
	panel.add_child(root)
	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation",8)
	root.add_child(header)
	_label(header,_loc(ui,"ЧАТ МАТЧА","MATCH CHAT"),13,ORANGE,true)
	var count := _label(header,"",11,MUTED)
	count.name="ChatCount"
	count.size_flags_horizontal=Control.SIZE_SHRINK_END
	count.autowrap_mode=TextServer.AUTOWRAP_OFF
	if compact:
		var button := Button.new()
		button.text=_loc(ui,"Открыть чат","Open chat")
		button.custom_minimum_size.y=30
		button.pressed.connect(Callable(ui,"_select_page_section").bind("CHAT"))
		header.add_child(button)
	var hint := _label(root,_loc(ui,"Публичные сообщения игроков • только зритель","Public player messages • spectator only") if spectator else _loc(ui,"Общий чат и сообщения своей команды • локальная симуляция","All chat and your team messages • local simulation"),11,MUTED)
	hint.name="ChatHint"
	var messages := VBoxContainer.new()
	messages.name="ChatMessages"
	messages.add_theme_constant_override("separation",5)
	root.add_child(messages)
	if live and not spectator and not compact and int(result.get("match_chat_version",0))==Chat.VERSION:
		var composer := HBoxContainer.new()
		composer.add_theme_constant_override("separation",6)
		root.add_child(composer)
		var channels := OptionButton.new()
		channels.name="ChatChannel"
		channels.add_item(_loc(ui,"Команда","Team"),0)
		channels.add_item(_loc(ui,"Все","All"),1)
		composer.add_child(channels)
		var input := LineEdit.new()
		input.name="ChatInput"
		input.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		input.custom_minimum_size.y=36
		input.max_length=120
		input.placeholder_text=_loc(ui,"Написать сообщение…","Type a message…")
		composer.add_child(input)
		var send := Button.new()
		send.name="ChatSend"
		send.text=_loc(ui,"Отправить","Send")
		send.custom_minimum_size.y=36
		composer.add_child(send)
		var notice := _label(root,_loc(ui,"Одно ваше сообщение за раунд. Общий лимит — до 10 сообщений.","One message from you per round. Total match limit: up to 10."),11,MUTED)
		notice.name="ChatNotice"
		var submit := func():
			if not ui.match_busy or ui.room_simulator==null: return
			var channel := "TEAM" if channels.get_selected_id()==0 else "ALL"
			if ui.room_simulator.send_match_chat(input.text,channel):
				input.clear()
				notice.text=_loc(ui,"Сообщение отправлено.","Message sent.")
				ui._refresh_match_chat()
			else:
				notice.text=_loc(ui,"Лимит, повтор или пустое сообщение. Попробуй в следующем раунде.","Limit, duplicate or empty message. Try next round.")
		send.pressed.connect(submit)
		input.text_submitted.connect(func(_value: String): submit.call())
	refresh(ui,root,result,live,spectator,compact)
	return root

static func refresh(ui,root: Control,result: Dictionary,live: bool,spectator: bool=false,compact: bool=false) -> void:
	if not is_instance_valid(root): return
	var messages := root.get_node_or_null("ChatMessages") as VBoxContainer
	if messages==null: return
	var available := Chat.visible(result,spectator)
	var visible: Array=[]
	for message in available:
		var id := str(message.get("speaker_id",""))
		if id!="you" and (Rules.is_muted(ui.career,id) or Rules.is_blocked(ui.career,id)): continue
		visible.append(message)
	var full_count := visible.size()
	var revision := str([visible,ui.ui_language,live,compact])
	if root.get_meta("chat_revision","")==revision: return
	root.set_meta("chat_revision",revision)
	var count := root.find_child("ChatCount",true,false) as Label
	if count!=null:
		count.text=_loc(ui,"%d сообщ.","%d messages")%full_count
		if not spectator and int(result.get("match_chat_version",0))==Chat.VERSION:
			count.tooltip_text=_loc(ui,"Лимит всей игры: %d сообщений, включая скрытый командный чат.","Whole-match limit: %d messages, including hidden team chat.")%int(result.get("match_chat_limit",10))
	if compact: visible=visible.slice(maxi(0,visible.size()-3))
	for node in messages.get_children():
		messages.remove_child(node)
		node.queue_free()
	if visible.is_empty():
		var empty := _loc(ui,"Пока тихо. Игроки сосредоточены на матче.","Quiet for now. Players are focused on the match.") if live and int(result.get("match_chat_version",0))==Chat.VERSION else _loc(ui,"Записанных сообщений нет.","No recorded messages.")
		_label(messages,empty,12,MUTED)
	for message in visible:
		var tint := Broadcast.team_tint(int(message.get("side",0)))
		var card := PanelContainer.new()
		card.add_theme_stylebox_override("panel",Broadcast.skin(Color("#202a36"),tint,7,true))
		messages.add_child(card)
		var body := VBoxContainer.new()
		body.add_theme_constant_override("separation",2)
		card.add_child(body)
		var meta := HBoxContainer.new()
		meta.add_theme_constant_override("separation",8)
		body.add_child(meta)
		var r := int(message.get("round",0))
		var time := _loc(ui,"РАЗМИНКА","WARMUP") if r==0 else "R%02d"%r
		var scope := _loc(ui,"КОМАНДА","TEAM") if message.get("channel")=="TEAM" else _loc(ui,"ВСЕ","ALL")
		if int(message.get("reply_to",0))>0: scope+=" · "+_loc(ui,"ОТВЕТ","REPLY")
		var tag := _label(meta,time+" · "+scope,10,MUTED)
		tag.size_flags_horizontal=Control.SIZE_SHRINK_BEGIN
		tag.autowrap_mode=TextServer.AUTOWRAP_OFF
		var name := _label(meta,str(message.get("name","")),12,tint,true)
		name.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
		name.autowrap_mode=TextServer.AUTOWRAP_OFF
		if message.get("speaker_id")=="you": name.text+=" · "+_loc(ui,"ВЫ","YOU")
		var lang := "ru" if ui.ui_language=="ru" else "en"
		_label(body,str(message.get(lang,"")),13,INK)
	var send := root.find_child("ChatSend",true,false) as Button
	var input := root.find_child("ChatInput",true,false) as LineEdit
	var locked := not live or result.get("match_chat",[]).size()>=int(result.get("match_chat_limit",10))
	if send!=null: send.disabled=locked
	if input!=null: input.editable=not locked
