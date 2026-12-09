extends RefCounted
const Mail = preload("res://scripts/player_mail.gd")
const Cal = preload("res://scripts/career_calendar.gd")
const Strings = preload("res://scripts/interface_ui.gd")

static func loc(ui,en: String,ru: String) -> String:
	return ru if ui.ui_language=="ru" else en

static func subject(ui,m: Dictionary) -> String:
	match str(m.get("subject","")):
		"WELCOME_MAIL": return loc(ui,"Welcome to your career mailbox","Добро пожаловать в карьерную почту")
		"TRIAL_INVITE": return loc(ui,"Invitation to trial","Приглашение на просмотр")
		"CONTRACT_OFFER": return loc(ui,"First-team contract offer","Предложение контракта")
		"EXPIRY_REMINDER": return loc(ui,"Offer expires tomorrow","Срок предложения истекает завтра")
		"CAREER_UPDATE": return loc(ui,"Career update","Новости карьеры")
		"BIRTHDAY": return loc(ui,"Happy birthday!","С днём рождения!")
		"SALARY": return loc(ui,"Salary statement","Ведомость зарплаты")
	return ui._t(str(m.get("subject","")))

static func sender(ui,m: Dictionary) -> String:
	var name := str(m.get("sender",""))
	return loc(ui,"Career office","Карьерный центр") if name=="Career office" else name

static func status_text(ui,m: Dictionary,active: Dictionary) -> String:
	if not active.is_empty(): return loc(ui,"Awaiting response","Ожидает ответа")
	match str(m.get("status","")):
		"ACCEPTED": return loc(ui,"Accepted","Принято")
		"DECLINED": return loc(ui,"Declined","Отклонено")
		"EXPIRED": return loc(ui,"Expired","Срок истёк")
		"CLOSED": return loc(ui,"No longer available","Больше недоступно")
	return ""

static func button(ui,parent: Control,title: String,id: String,callback: Callable,accent: bool = false) -> Button:
	var b: Button = ui._button(title,callback,accent)
	b.name=id
	b.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
	parent.add_child(b)
	return b

static func build(ui,parent: Control) -> void:
	Mail.sync(ui.career)
	var box: VBoxContainer = ui._card(parent,loc(ui,"PLAYER MAIL","ПОЧТА ИГРОКА"),loc(ui,"Club correspondence and personal notices","Переписка с клубами и личные уведомления"),0)
	box.name="PlayerMailbox"
	var bar := HFlowContainer.new()
	box.add_child(bar)
	for spec in [["ALL","Все","All"],["UNREAD","Непрочитанные","Unread"],["OFFERS","Предложения","Offers"],["ARCHIVE","Архив","Archive"]]:
		button(ui,bar,loc(ui,str(spec[2]),str(spec[1])),"MailFilter_"+str(spec[0]),Callable(ui,"_mail_filter").bind(str(spec[0])),ui.mail_filter==spec[0])
	button(ui,bar,loc(ui,"Read all","Прочитать все"),"MailReadAll",Callable(ui,"_mail_read_all")).disabled=Mail.unread(ui.career)==0
	box.add_child(ui._label(loc(ui,"Unread: %d","Непрочитанных: %d")%Mail.unread(ui.career),13,ui.MUTED,true))
	var selected := Mail.find(ui.career,ui.mail_selected)
	if not selected.is_empty():
		var detail: VBoxContainer=ui._card(box,subject(ui,selected),sender(ui,selected)+" · "+Cal.date_text(int(selected["day"])),0)
		detail.name="MailDetail"
		var active := Mail.opportunity(ui.career,selected)
		var status := status_text(ui,selected,active)
		if not status.is_empty(): detail.add_child(ui._label(status,13,ui.ACCENT,true))
		var content := ""
		match str(selected["subject"]):
			"WELCOME_MAIL": content=loc(ui,"Clubs will send actual trial invitations and contracts here. Check your mail after advancing time.","Сюда будут приходить реальные приглашения на просмотр и контракты клубов. Проверяй почту после перемотки времени.")
			"TRIAL_INVITE": content=loc(ui,"We invite you to a three-map trial. Your performance will determine whether you receive a contract.","Приглашаем тебя на просмотр из трёх карт. По результатам решим, предложить ли контракт.")
			"CONTRACT_OFFER": content=loc(ui,"We would like to offer you a place in our roster. Review the current terms below.","Хотим предложить тебе место в составе. Ознакомься с условиями ниже.")
			"EXPIRY_REMINDER": content=loc(ui,"Review your current opportunities before the deadline.","Проверь актуальные предложения до истечения срока.")
			"BIRTHDAY": content=loc(ui,"Congratulations! You are now %s.","Поздравляем! Тебе исполнилось %s.")%str(selected["detail"])
			"SALARY": content=loc(ui,"Salary credited: $%s.","Начислена зарплата: $%s.")%str(selected["detail"])
			_: content=Strings.event_text(str(selected.get("detail","")),ui.ui_language)
		var text: Label=ui._label(content,15,ui.TEXT,false)
		text.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
		detail.add_child(text)
		if int(selected.get("expires",0))>0:
			detail.add_child(ui._label(loc(ui,"Respond before ","Ответить до ")+Cal.date_text(int(selected["expires"])),13,ui.MUTED,false))
		if selected["kind"]=="OFFER":
			var terms: Dictionary=active if not active.is_empty() else selected.get("terms",{})
			detail.add_child(ui._label(loc(ui,"Salary $%d/day · win bonus $%d · %d days","Зарплата $%d/день · бонус $%d · срок %d дн.")%[int(terms.get("daily",0)),int(terms.get("win_bonus",0)),int(terms.get("duration",0))],14,ui.TEXT,true))
		var actions := HFlowContainer.new()
		detail.add_child(actions)
		if not active.is_empty():
			var accept := button(ui,actions,loc(ui,"Accept trial","Принять приглашение") if selected["kind"]=="TRIAL" else loc(ui,"Sign contract","Подписать контракт"),"MailAccept",Callable(ui,"_mail_action").bind("accept",int(selected["id"])),true)
			var p: Dictionary=ui.career.get("pro_career",{})
			accept.disabled=ui.match_busy or ui.activity_busy or ui.planner_running or (not p.get("trial",{}).is_empty() if selected["kind"]=="TRIAL" else not p.get("loan",{}).is_empty())
			button(ui,actions,loc(ui,"Decline","Отклонить"),"MailDecline",Callable(ui,"_mail_action").bind("decline",int(selected["id"]))).disabled=ui.match_busy or ui.activity_busy or ui.planner_running
			button(ui,actions,loc(ui,"Compare / negotiate","Сравнить / обсудить условия"),"MailTransfers",Callable(ui,"_show_page").bind("CAREER"))
		button(ui,actions,loc(ui,"Restore","Вернуть во входящие") if bool(selected.get("archived",false)) else loc(ui,"Archive","В архив"),"MailArchive",Callable(ui,"_mail_action").bind("archive",int(selected["id"]))).disabled=not active.is_empty()
		button(ui,actions,loc(ui,"Close letter","Закрыть письмо"),"MailClose",Callable(ui,"_mail_open").bind(0))
	var visible: Array=[]
	for m in Mail.state(ui.career)["messages"]:
		if not m is Dictionary: continue
		if bool(m.get("archived",false))!=(ui.mail_filter=="ARCHIVE"): continue
		if ui.mail_filter=="UNREAD" and bool(m.get("read",false)): continue
		if ui.mail_filter=="OFFERS" and str(m.get("kind","")) not in ["OFFER","TRIAL"]: continue
		visible.append(m)
	var pages := maxi(1,ceili(float(visible.size())/12.0))
	ui.mail_page=clampi(ui.mail_page,0,pages-1)
	for m in visible.slice(ui.mail_page*12,(ui.mail_page+1)*12):
		var row := HBoxContainer.new()
		box.add_child(row)
		var title := ("● " if not bool(m.get("read",false)) else "")+sender(ui,m)+" · "+subject(ui,m)
		var open := button(ui,row,title,"MailOpen_"+str(m["id"]),Callable(ui,"_mail_open").bind(int(m["id"])),not bool(m.get("read",false)))
		open.alignment=HORIZONTAL_ALIGNMENT_LEFT
		open.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		open.clip_text=true
		var date: Label=ui._label(Cal.date_text(int(m["day"])),12,ui.MUTED,false)
		row.add_child(date)
	if visible.is_empty(): box.add_child(ui._label(loc(ui,"No letters in this folder.","В этой папке нет писем."),14,ui.MUTED,false))
	var pager := HBoxContainer.new()
	box.add_child(pager)
	button(ui,pager,"‹","MailPrev",Callable(ui,"_mail_page").bind(-1)).disabled=ui.mail_page<=0
	pager.add_child(ui._label("%d / %d"%[ui.mail_page+1,pages],12,ui.MUTED,false))
	button(ui,pager,"›","MailNext",Callable(ui,"_mail_page").bind(1)).disabled=ui.mail_page+1>=pages
