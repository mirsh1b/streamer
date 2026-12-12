extends RefCounted

const UISizes = preload("res://scripts/interface_ui.gd")
const Injuries = preload("res://scripts/player_injuries.gd")
const Mail = preload("res://scripts/player_mail.gd")
const Network = preload("res://scripts/career_network.gd")
const Accounts = preload("res://scripts/faceit_accounts.gd")
const Rules = preload("res://scripts/faceit_rules.gd")
const Cal = preload("res://scripts/career_calendar.gd")
const Strings = preload("res://scripts/interface_ui.gd")

static func loc(_ui,_en: String,ru: String) -> String:
	return ru

static func subject(ui,m: Dictionary) -> String:
	match str(m.get("subject","")):
		"WELCOME_MAIL": return "Добро пожаловать в карьерную почту"
		"TRIAL_INVITE": return "Просмотр по рекомендации" if m.get("terms",{}).get("source","")=="NETWORK" else "Приглашение на просмотр"
		"NETWORK_INTRO": return "Знакомство через друга"
		"NETWORK_MIX": return "Приглашение в FACEIT-микс"
		"CONTRACT_OFFER": return "Предложение контракта"
		"EXPIRY_REMINDER": return "Срок предложения истекает завтра"
		"FACEIT_ELO_REFUND": return "FACEIT: возврат ELO"
		"FACEIT: ELO correction", "FACEIT_ELO_REVOKED": return "FACEIT: корректировка ELO"
		"CAREER_UPDATE": return "Новости карьеры"
		"DM_PRO_ONLINE": return "Профессионалы онлайн на DM"
		"DM_ELITE_DROP": return "ELITE: тебе выпал скин!"
		"MEDICAL_INJURY": return "Травма игрока"
		"MEDICAL_RETURNED": return "Возвращение к игре"
		"MEDICAL_RECOVERED": return "Полное восстановление"
		"BIRTHDAY": return "С днём рождения!"
		"SALARY": return "Ведомость зарплаты"
		"AIM_MONTHLY_RESULT": return "AIM HUB: итоги месяца"
		"DM_MONTHLY_RESULT": return "CYBERSHOKE: итоги сезона"
	return ui._t(str(m.get("subject","")))

static func sender(ui,m: Dictionary) -> String:
	var name := str(m.get("sender",""))
	return "Карьерный центр" if name=="Career office" else name

static func status_text(ui,m: Dictionary,active: Dictionary) -> String:
	if not active.is_empty(): return "Ожидает ответа"
	match str(m.get("status","")):
		"ACCEPTED": return "Принято"
		"DECLINED": return "Отклонено"
		"EXPIRED": return "Срок истёк"
		"CLOSED": return "Больше недоступно"
	return ""

static func is_connection(m: Dictionary) -> bool:
	return str(m.get("kind","")) in ["INTRO","MIX"] or m.get("terms",{}).get("source","")=="NETWORK"

# Original compact vector icons. Cache one texture per letter category.
static var _letter_icons: Dictionary = {}

static func letter_category(m: Dictionary) -> String:
	if str(m.get("kind","")) in ["OFFER","TRIAL"]: return "contract"
	if is_connection(m): return "network"
	if str(m.get("subject","")) in ["FACEIT: ELO correction","FACEIT_ELO_REVOKED"]: return "security"
	if str(m.get("subject","")).begins_with("MEDICAL_"): return "medical"
	if str(m.get("subject","")) in ["SALARY","DM_ELITE_DROP","FACEIT_ELO_REFUND","AIM_MONTHLY_RESULT","DM_MONTHLY_RESULT"]: return "reward"
	return "message"

static func letter_tint(category: String) -> Color:
	return Color(str({"contract":"#ffd073","network":"#64d9e3","medical":"#f08db6","security":"#f18b91","reward":"#51d9a5","message":"#86b7fa"}.get(category,"#86b7fa")))

static func letter_icon(category: String) -> Texture2D:
	if _letter_icons.has(category): return _letter_icons[category]
	var paths := {"security":"<path d='M16 4 26 8v8c0 6-5 10-10 13-5-3-10-7-10-13V8zM16 10v8m0 4h.1'/>","contract":"<rect x='9' y='6' width='14' height='20' rx='2'/><path d='M12 12h8m-8 4h8m-8 4h5'/>","network":"<circle cx='10' cy='12' r='3'/><circle cx='22' cy='12' r='3'/><path d='M4 23v-2q0-5 6-5t6 5v2m1 0v-2q0-5 5-5t6 5v2'/>","medical":"<path d='M13 7h6v6h6v6h-6v6h-6v-6H7v-6h6z'/>","reward":"<path d='M6 12h20v15H6zM4 8h24v4H4zM16 8v19M16 8q-10 0-7-5 4-2 7 5 3-7 7-5 3 5-7 5z'/>","message":"<rect x='5' y='8' width='22' height='16' rx='3'/><path d='m6 10 10 8 10-8'/>"}
	var hex := letter_tint(category).to_html(false)
	var svg := "<svg xmlns='http://www.w3.org/2000/svg' width='32' height='32'><rect x='1' y='1' width='30' height='30' rx='7' fill='#%s' fill-opacity='.12'/><g stroke='#%s' fill='none' stroke-width='1.7' stroke-linejoin='round' stroke-linecap='round'>%s</g></svg>" % [hex,hex,paths.get(category,paths["message"])]
	var image := Image.new()
	if image.load_svg_from_string(svg)!=OK: return null
	var art := ImageTexture.create_from_image(image)
	_letter_icons[category]=art
	return art

static func letter_style(tint: Color, fresh: bool, hover: bool = false) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color("#1d3550") if hover else (Color("#172b42") if fresh else Color("#132135"))
	style.border_color = tint if hover else Color("#263c4f").lerp(tint,0.32 if fresh else 0.0)
	style.set_border_width_all(0)
	style.border_width_bottom=1
	style.border_width_left = 3 if fresh else 0
	style.set_corner_radius_all(7)
	style.content_margin_left=8
	style.content_margin_right=8
	style.content_margin_top=8
	style.content_margin_bottom=8
	return style

static func button(ui,parent: Control,title: String,id: String,callback: Callable,accent: bool = false) -> Button:
	var b: Button = ui._button(title,callback,accent)
	b.name=id
	b.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
	parent.add_child(b)
	return b

static func pane_style(color: Color=Color("#101e30"),edge: Color=Color("#304b68"),padding: int=14) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color=color
	s.border_color=edge
	s.set_border_width_all(1)
	s.set_corner_radius_all(10)
	s.set_content_margin_all(padding)
	return s

static func build(ui,parent: Control) -> void:
	Mail.sync(ui.career)
	var box: VBoxContainer = ui._card(parent,"","",0)
	box.name="PlayerMailbox"
	box.add_theme_constant_override("separation",10)
	var shell := box.get_parent().get_parent() as PanelContainer
	if shell!=null:
		shell.add_theme_stylebox_override("panel",pane_style(Color("#152238"),Color("#344f70"),0))
	var selected := Mail.find(ui.career,ui.mail_selected)
	var wide: bool=is_instance_valid(ui.page_scroll) and ui.page_scroll.size.x>=1080.0
	var pane_height := clampf(ui.page_scroll.size.y-205.0,320.0,850.0) if is_instance_valid(ui.page_scroll) else 420.0
	if not selected.is_empty() and not wide:
		letter_view(ui,box,selected)
		return
	if selected.is_empty(): ui.mail_selected=0
	var bar := HFlowContainer.new()
	bar.name="MailFolders"
	bar.add_theme_constant_override("h_separation",6)
	bar.add_theme_constant_override("v_separation",4)
	box.add_child(bar)
	var unread := Mail.unread(ui.career)
	var pending_offers := 0
	var pending_network := 0
	for m in Mail.state(ui.career)["messages"]:
		if not m is Dictionary or bool(m.get("archived",false)) or Mail.opportunity(ui.career,m).is_empty():
			continue
		pending_offers += int(m.get("kind","") in ["TRIAL","OFFER"])
		pending_network += int(is_connection(m))
	# Mail is an editorial list, not a dashboard of interchangeable KPI cards.
	var masthead := HFlowContainer.new()
	masthead.add_theme_constant_override("h_separation",16)
	masthead.add_theme_constant_override("v_separation",4)
	box.add_child(masthead)
	box.move_child(masthead,0)
	var identity := VBoxContainer.new()
	identity.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	identity.add_theme_constant_override("separation",1)
	masthead.add_child(identity)
	identity.add_child(ui._label("КАРЬЕРНАЯ ПЕРЕПИСКА  /  MAIL CENTER",12,Color("#86b7fa"),true))
	identity.add_child(ui._label("Входящие и предложения",26,Color("#e0edff"),true))
	var count_line: Label = ui._label("Непрочитанные: %d    ·    Активные предложения: %d    ·    Новые связи: %d"%[unread,pending_offers,pending_network],14,Color("#a7c1df"),false)
	count_line.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	identity.add_child(count_line)
	var emblem := TextureRect.new()
	emblem.texture=letter_icon("message")
	emblem.custom_minimum_size=Vector2(48,48)
	emblem.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	emblem.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	emblem.mouse_filter=Control.MOUSE_FILTER_IGNORE
	masthead.add_child(emblem)
	var rule := HSeparator.new()
	box.add_child(rule)
	box.move_child(rule,1)
	for spec in [["ALL","Входящие","Inbox"],["UNREAD","Непрочитанные","Unread"],["OFFERS","Предложения","Offers"],["NETWORK","Связи","Connections"],["ARCHIVE","Архив","Archive"]]:
		var caption := loc(ui,str(spec[2]),str(spec[1]))
		if spec[0]=="UNREAD" and unread>0: caption += " (%d)"%unread
		if spec[0]=="OFFERS" and pending_offers>0: caption += " (%d)"%pending_offers
		if spec[0]=="NETWORK" and pending_network>0: caption += " (%d)"%pending_network
		var folder := button(ui,bar,caption,"MailFilter_"+str(spec[0]),Callable(ui,"_mail_filter").bind(str(spec[0])),ui.mail_filter==spec[0])
		folder.custom_minimum_size.y=36
		folder.add_theme_stylebox_override("normal",pane_style(Color("#24496d") if ui.mail_filter==spec[0] else Color("#1a2c43"),Color("#78b0f8") if ui.mail_filter==spec[0] else Color("#344b65"),7))
		folder.add_theme_stylebox_override("hover",pane_style(Color("#29496b"),Color("#82b9ff"),7))
	var read_all := button(ui,bar,"Прочитать все","MailReadAll",Callable(ui,"_mail_read_all"))
	var busy: bool = ui.match_busy or ui.activity_busy or ui.planner_running
	read_all.custom_minimum_size.y=36
	read_all.disabled=Mail.bulk_unread(ui.career)==0 or busy
	UISizes.set_button_hint(read_all,ui._t("Finish the current activity first.") if busy else "Нет обычных непрочитанных писем; награды нужно открыть.")
	for m in Mail.state(ui.career)["messages"]:
		if m is Dictionary and Mail.requires_open(m):
			box.add_child(ui._label("Открой письмо о награде ELITE, чтобы отметить его прочитанным.",13,ui.ACCENT,true))
			break
	var visible: Array=[]
	for m in Mail.state(ui.career)["messages"]:
		if not m is Dictionary: continue
		if bool(m.get("archived",false))!=(ui.mail_filter=="ARCHIVE"): continue
		if ui.mail_filter=="UNREAD" and bool(m.get("read",false)): continue
		if ui.mail_filter=="OFFERS" and str(m.get("kind","")) not in ["OFFER","TRIAL"]: continue
		if ui.mail_filter=="NETWORK" and not is_connection(m): continue
		visible.append(m)
	var pages := maxi(1,ceili(float(visible.size())/12.0))
	ui.mail_page=clampi(ui.mail_page,0,pages-1)
	var workspace: Control=box
	if wide:
		var columns:=HBoxContainer.new()
		columns.name="MailWorkspace"
		columns.custom_minimum_size.y=pane_height
		columns.add_theme_constant_override("separation",12)
		box.add_child(columns)
		workspace=columns
	var list_frame:=PanelContainer.new()
	list_frame.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	if wide:
		list_frame.custom_minimum_size.x=300
		list_frame.size_flags_vertical=Control.SIZE_EXPAND_FILL
	else:
		list_frame.custom_minimum_size.y=pane_height
	list_frame.add_theme_stylebox_override("panel",pane_style())
	workspace.add_child(list_frame)
	var list := VBoxContainer.new()
	list.name="MailList"
	list.add_theme_constant_override("separation",4)
	list_frame.add_child(list)
	var list_head:=HBoxContainer.new()
	list.add_child(list_head)
	var folder_names := {"ALL":"Входящие","UNREAD":"Непрочитанные","OFFERS":"Предложения","NETWORK":"Связи","ARCHIVE":"Архив"}
	var folder_title: Label=ui._label(str(folder_names.get(ui.mail_filter,"Входящие")),21,Color("#e0edff"),true)
	folder_title.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	list_head.add_child(folder_title)
	list_head.add_child(ui._label("%d писем"%visible.size(),13,Color("#93acc9"),false))
	list.add_child(HSeparator.new())
	var rows := VBoxContainer.new()
	rows.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	rows.size_flags_vertical=Control.SIZE_EXPAND_FILL
	rows.add_theme_constant_override("separation",5)
	if wide and not visible.is_empty():
		var scroller := ScrollContainer.new()
		scroller.name="MailListScroll"
		scroller.size_flags_vertical=Control.SIZE_EXPAND_FILL
		scroller.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
		list.add_child(scroller)
		scroller.add_child(rows)
	else:
		list.add_child(rows)
	for m in visible.slice(ui.mail_page*12,(ui.mail_page+1)*12):
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation",10)
		rows.add_child(row)
		var fresh := not bool(m.get("read",false))
		var title := ("●  " if fresh else "")+sender(ui,m)+"\n"+subject(ui,m)
		var open := button(ui,row,title,"MailOpen_"+str(m["id"]),Callable(ui,"_mail_open").bind(int(m["id"])))
		open.alignment=HORIZONTAL_ALIGNMENT_LEFT
		open.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		open.clip_text=true
		open.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
		open.custom_minimum_size.y = maxi(UISizes.BUTTON_HEIGHT,62)
		open.tooltip_text=title
		var category := letter_category(m)
		var tint := letter_tint(category)
		open.icon=letter_icon(category)
		open.add_theme_constant_override("icon_max_width",26)
		open.add_theme_constant_override("h_separation",9)
		var row_skin:=letter_style(tint,fresh)
		if not selected.is_empty() and int(m["id"])==int(selected["id"]):
			row_skin.bg_color=Color("#233f60")
			row_skin.border_color=Color("#86b7fa")
			row_skin.border_width_left=3
		open.add_theme_stylebox_override("normal",row_skin)
		open.add_theme_stylebox_override("hover",letter_style(tint,fresh,true))
		var pressed := letter_style(tint,fresh,true)
		open.add_theme_stylebox_override("pressed",pressed)
		open.add_theme_stylebox_override("hover_pressed",pressed)
		open.add_theme_color_override("font_color",ui.TEXT if fresh else ui.MUTED)
		open.add_theme_color_override("font_hover_color",ui.TEXT)
		open.add_theme_color_override("font_pressed_color",ui.TEXT)
		open.add_theme_color_override("font_hover_pressed_color",ui.TEXT)
		open.disabled=busy
		UISizes.set_button_hint(open,ui._t("Finish the current activity first."),title)
		var active := Mail.opportunity(ui.career,m)
		var remaining := int(m.get("expires",0))-int(ui.career.get("day",1))
		if not active.is_empty():
			var deadline: Label=ui._label("%d дн."%remaining,12,ui.RED if remaining<=1 else ui.ACCENT,true)
			deadline.name="MailDeadline_"+str(m["id"])
			deadline.tooltip_text="Ожидает ответа · срок"
			deadline.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
			row.add_child(deadline)
		var date: Label=ui._label(Cal.date_text(int(m["day"])),12,ui.MUTED,false)
		date.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
		row.add_child(date)
	if visible.is_empty():
		var empty := VBoxContainer.new()
		empty.name="MailEmptyState"
		empty.custom_minimum_size.y=180
		empty.size_flags_vertical=Control.SIZE_EXPAND_FILL
		empty.alignment=BoxContainer.ALIGNMENT_CENTER
		empty.add_theme_constant_override("separation",4)
		rows.add_child(empty)
		var glyph := TextureRect.new()
		glyph.texture=letter_icon("message")
		glyph.custom_minimum_size=Vector2(62,62)
		glyph.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
		glyph.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		glyph.size_flags_horizontal=Control.SIZE_SHRINK_CENTER
		empty.add_child(glyph)
		var heading: Label=ui._label("Здесь пока нет писем",19,Color("#dceaff"),true)
		heading.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
		empty.add_child(heading)
		var hints := {"UNREAD":"Все сообщения прочитаны.","OFFERS":"Новые предложения появятся здесь.","NETWORK":"Знакомства и приглашения в миксы появятся здесь.","ARCHIVE":"Здесь будут письма из архива."}
		var note: Label=ui._label(str(hints.get(str(ui.mail_filter),"Почта обновляется по событиям карьеры. Приглашения, контракты и уведомления появятся здесь.")),14,Color("#9db4cf"),false)
		note.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
		note.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
		empty.add_child(note)
	# No pagination chrome for a single page.
	if pages>1:
		var pager := HBoxContainer.new()
		list.add_child(pager)
		var prev := button(ui,pager,"‹","MailPrev",Callable(ui,"_mail_page").bind(-1))
		prev.disabled=ui.mail_page<=0
		UISizes.set_button_hint(prev,"Первая страница","Предыдущая страница")
		pager.add_child(ui._label("%d / %d"%[ui.mail_page+1,pages],12,ui.MUTED,false))
		var next := button(ui,pager,"›","MailNext",Callable(ui,"_mail_page").bind(1))
		next.disabled=ui.mail_page+1>=pages
		UISizes.set_button_hint(next,"Последняя страница","Следующая страница")

	if wide:
		var reader_frame:=PanelContainer.new()
		reader_frame.name="MailReadingPane"
		reader_frame.custom_minimum_size=Vector2(380,pane_height)
		reader_frame.size_flags_vertical=Control.SIZE_EXPAND_FILL
		reader_frame.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		reader_frame.size_flags_stretch_ratio=1.6
		reader_frame.add_theme_stylebox_override("panel",pane_style(Color("#101e30"),Color("#304b68"),20))
		workspace.add_child(reader_frame)
		var reader:=VBoxContainer.new()
		reader.add_theme_constant_override("separation",12)
		reader.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		reader.size_flags_vertical=Control.SIZE_EXPAND_FILL
		var reader_scroll := ScrollContainer.new()
		reader_scroll.name="MailReaderScroll"
		reader_scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
		reader_scroll.size_flags_vertical=Control.SIZE_EXPAND_FILL
		reader_frame.add_child(reader_scroll)
		reader_scroll.add_child(reader)
		if selected.is_empty():
			reader.alignment=BoxContainer.ALIGNMENT_CENTER
			var emblem_empty:=TextureRect.new()
			emblem_empty.texture=letter_icon("message")
			emblem_empty.custom_minimum_size=Vector2(76,76)
			emblem_empty.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
			emblem_empty.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			emblem_empty.size_flags_horizontal=Control.SIZE_SHRINK_CENTER
			reader.add_child(emblem_empty)
			var empty_title: Label=ui._label("Центр сообщений",25,Color("#e0edff"),true)
			empty_title.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
			reader.add_child(empty_title)
			var empty_note: Label=ui._label("Выбери письмо слева, чтобы прочитать его, проверить условия или ответить.",15,Color("#9db4cf"),false)
			empty_note.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
			empty_note.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
			reader.add_child(empty_note)
		else:
			letter_view(ui,reader,selected)

static func letter_view(ui,box: VBoxContainer,selected: Dictionary) -> void:
	var nav := HBoxContainer.new()
	box.add_child(nav)
	button(ui,nav,"←  К письмам","MailClose",Callable(ui,"_mail_open").bind(0))
	var detail := VBoxContainer.new()
	detail.name="MailDetail"
	detail.add_theme_constant_override("separation",12)
	box.add_child(detail)
	var heading: Label=ui._label(subject(ui,selected),28,ui.TEXT,true)
	heading.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	var title_row := HBoxContainer.new()
	title_row.add_theme_constant_override("separation",10)
	detail.add_child(title_row)
	var badge := TextureRect.new()
	badge.texture=letter_icon(letter_category(selected))
	badge.custom_minimum_size=Vector2(40,40)
	badge.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	badge.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	badge.mouse_filter=Control.MOUSE_FILTER_IGNORE
	title_row.add_child(badge)
	heading.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	heading.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	title_row.add_child(heading)
	var terms_for_sender: Dictionary = selected.get("terms",{})
	var sender_id := str(selected.get("tag","")) if selected.get("kind","")=="INTRO" else str(terms_for_sender.get("sponsor","")) if selected.get("kind","")=="MIX" else ""
	if not sender_id.is_empty():
		var sender_row := HBoxContainer.new()
		detail.add_child(sender_row)
		sender_row.add_child(ui._nickname_button(sender_id,sender(ui,selected),13,ui.TEXT))
		sender_row.add_child(ui._label(Cal.date_text(int(selected["day"])),13,ui.MUTED,false))
	else:
		var meta: Label=ui._label(sender(ui,selected)+"  ·  "+Cal.date_text(int(selected["day"])),13,ui.MUTED,false)
		meta.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
		detail.add_child(meta)
	detail.add_child(HSeparator.new())
	var active := Mail.opportunity(ui.career,selected)
	var status := status_text(ui,selected,active)
	if not status.is_empty(): detail.add_child(ui._label(status,13,ui.ACCENT if not active.is_empty() else ui.MUTED,true))
	var content := ""
	match str(selected["subject"]):
		"WELCOME_MAIL": content="Сюда будут приходить реальные приглашения на просмотр и контракты клубов. Проверяй почту после перемотки времени."
		"TRIAL_INVITE":
			content="Приглашаем тебя на просмотр из трёх карт. По результатам решим, предложить ли контракт."
			if selected.get("terms",{}).get("source","")=="NETWORK":
				content="%s порекомендовал тебя нашему тренерскому штабу. "%str(selected["terms"].get("recommended_name",""))+content
		"NETWORK_INTRO":
			content="%s рассказал мне о тебе. Давай добавимся и будем на связи."%str(selected.get("terms",{}).get("recommended_name",""))
		"NETWORK_MIX":
			content="Го сыграем FACEIT-микс? Пати: %s. Присоединяйся, когда все свободны. Действуют обычные правила поиска."%" + ".join(PackedStringArray(selected.get("terms",{}).get("names",[])))
		"CONTRACT_OFFER": content="Хотим предложить тебе место в составе. Ознакомься с условиями ниже."
		"EXPIRY_REMINDER": content="Проверь актуальные предложения до истечения срока."
		"MEDICAL_INJURY":
			var injury: Dictionary = selected.get("terms",{})
			content = "%s. Полное восстановление: %s. Возвращение к игре: %s. Пока идёт восстановление, эффективность тренировок и игр снижена." % [Injuries.title(injury,ui.ui_language=="ru"),Cal.date_text(int(injury.get("end",selected["day"]))),Cal.date_text(int(injury.get("leave_until",selected["day"])))]
		"MEDICAL_RETURNED": content="Можно снова играть и тренироваться. Готовность постепенно вернётся в норму."
		"MEDICAL_RECOVERED": content="Травма больше не влияет на твою эффективность."
		"DM_ELITE_DROP":
			var reward: Dictionary = selected.get("terms",{})
			content = "Редкий подарок за реальную тренировку на CYBERSHOKE (%s): %s (%s). Стоимость на момент получения: $%d игровых денег. Предмет уже в твоём инвентаре. Можешь оставить его или продать; это бонус, а не регулярный доход."%[str(reward.get("map","")),str(reward.get("name",selected.get("detail",""))),str(reward.get("wear","")),int(reward.get("value",0))]
		"DM_PRO_ONLINE": content="На момент уведомления %s тренировались на %s. Открой CYBERSHOKE, чтобы проверить, кто сейчас на сервере."%[str(selected.get("detail","")),str(selected.get("tag",""))]
		"BIRTHDAY": content="Поздравляем! Тебе исполнилось %s."%str(selected["detail"])
		"FACEIT_ELO_REFUND":
			var terms: Dictionary = selected.get("terms", {})
			content = "Жалоба №%d подтверждена. +%d Elo возвращено на аккаунт %s. Матчей с компенсацией: %d. Результаты матчей не изменены." % [int(terms.get("case", 0)), int(terms.get("elo", 0)), str(terms.get("account", "")), int(terms.get("matches", 0))]
		"SALARY": content="Начислена зарплата: $%s."%str(selected["detail"])
		"AIM_MONTHLY_RESULT":
			var terms: Dictionary = selected.get("terms",{})
			var dates: Script = load("res://scripts/career_dates.gd")
			content = "%s: место #%d, %d Elo месяца, %d рейтинговых дуэлей. Начислено: $%d. Новый месяц начинается с нуля; общий AIM Elo сохранён."%[dates.month_title(int(terms.get("month",1)),ui.ui_language),int(terms.get("rank",0)),int(terms.get("elo",0)),int(terms.get("played",0)),int(terms.get("prize",0))]
		"DM_MONTHLY_RESULT":
			var terms: Dictionary=selected.get("terms",{})
			var dates: Script=load("res://scripts/career_dates.gd")
			content="%s: место #%d, %d очков. Начислено: $%d. Новый сезон начался; общая статистика DM сохранена."%[dates.month_title(int(terms.get("month",1)),ui.ui_language),int(terms.get("rank",0)),int(terms.get("points",0)),int(terms.get("prize",0))]
		_: content=Strings.event_text(str(selected.get("detail","")),ui.ui_language)
	var text: Label=ui._label(content,17,Color("#d7e5f6"),false)
	text.add_theme_constant_override("line_spacing",5)
	text.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	detail.add_child(text)
	if int(selected.get("expires",0))>0:
		var remaining := int(selected["expires"])-int(ui.career["day"])
		var deadline := "Срок: "+Cal.date_text(int(selected["expires"]))
		if not active.is_empty():
			deadline += " · осталось %d дн."%remaining
		var expiry: Label=ui._label(deadline,13,ui.RED if not active.is_empty() and remaining<=1 else ui.MUTED,true)
		expiry.name="MailExpiryDetail"
		expiry.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
		detail.add_child(expiry)
	if selected["kind"]=="OFFER" and is_connection(selected):
		var credit: Label=ui._label("Рекомендовал: %s"%str(selected.get("terms",{}).get("recommended_name","—")),13,ui.ACCENT,true)
		credit.name="MailReferralCredit"
		credit.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
		detail.add_child(credit)
	if selected["kind"]=="OFFER":
		var terms: Dictionary=active if not active.is_empty() else selected.get("terms",{})
		var summary: Label=ui._label("Зарплата $%d/день · бонус $%d · срок %d дн."%[int(terms.get("daily",0)),int(terms.get("win_bonus",0)),int(terms.get("duration",0))],14,ui.TEXT,true)
		summary.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
		detail.add_child(summary)
	var actions := HFlowContainer.new()
	detail.add_child(actions)
	var busy: bool = ui.match_busy or ui.activity_busy or ui.planner_running
	var busy_reason: String = ui._t("Finish the current activity first.")
	if not active.is_empty():
		var titles := {"TRIAL":"Принять приглашение","OFFER":"Подписать контракт","INTRO":"Принять заявку","MIX":"Вступить в микс"}
		var accept := button(ui,actions,str(titles[selected["kind"]]),"MailAccept",Callable(ui,"_mail_action").bind("accept",int(selected["id"])),true)
		var p: Dictionary=ui.career.get("pro_career",{})
		var reason := ""
		match str(selected["kind"]):
			"TRIAL":
				if not p.get("trial",{}).is_empty(): reason="Уже идёт просмотр"
			"OFFER":
				if not p.get("loan",{}).is_empty(): reason="Действует аренда"
			"INTRO":
				reason="Войди в основной аккаунт FACEIT" if Accounts.active_id(ui.career)!="main" or not Accounts.signed_in(ui.career) else ui._t(Rules.friend_accept_reason(ui.career,str(selected["tag"])))
			"MIX":
				if not ui.party_ids.is_empty():
					reason="Сначала выйди из текущей пати"
				else:
					var blocked := Network.mix_reason(ui.career,active)
					if not blocked.is_empty():
						reason="Игроки заняты или правила поиска не позволяют вступить. Попробуй позже."
		accept.disabled=busy or not reason.is_empty()
		UISizes.set_button_hint(accept,busy_reason if busy else reason)
		if not reason.is_empty():
			var explanation: Label = ui._label(reason,12,ui.MUTED,false)
			explanation.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			detail.add_child(explanation)
		var decline := button(ui,actions,"Отклонить","MailDecline",Callable(ui,"_mail_action").bind("decline",int(selected["id"])))
		decline.disabled=busy or (selected["kind"]=="INTRO" and (Accounts.active_id(ui.career)!="main" or not Accounts.signed_in(ui.career)))
		UISizes.set_button_hint(decline,busy_reason if busy else "Войди в основной аккаунт FACEIT")
		if selected["kind"] in ["TRIAL","OFFER"]:
			button(ui,actions,"Сравнить / обсудить условия","MailTransfers",Callable(ui,"_show_page").bind("CAREER")).disabled=ui.match_busy or ui.activity_busy or ui.planner_running
		elif selected["kind"]=="INTRO" and Accounts.active_id(ui.career)=="main" and Accounts.signed_in(ui.career):
			button(ui,actions,"Открыть профиль","MailContact",Callable(ui,"_open_profile").bind(str(selected["tag"]),"SOCIAL")).disabled=ui.match_busy or ui.activity_busy or ui.planner_running
	var archive := button(ui,actions,"Вернуть во входящие" if bool(selected.get("archived",false)) else "В архив","MailArchive",Callable(ui,"_mail_action").bind("archive",int(selected["id"])))
	archive.disabled=not active.is_empty() or busy or Mail.requires_open(selected)
	UISizes.set_button_hint(archive,busy_reason if busy else "Сначала ответь на действующее предложение.")
