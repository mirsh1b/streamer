extends VBoxContainer
# Shared read-only contract view. It never simulates matches or changes money.
const EloChart = preload("res://scripts/darknet_contract_chart.gd")
const Room = preload("res://scripts/darknet_contract_room.gd")
const BG := Color("#12141b")
const EDGE := Color("#343a48")
const TEXT := Color("#eef1f7")
const MUTED := Color("#a6adbb")
const GREEN := Color("#83d3a3")
const AMBER := Color("#eab875")
const RED := Color("#f35c66")
var ru := true

static func metrics(row: Dictionary,progress: Dictionary,day: int) -> Dictionary:
	var goal:=maxi(0,int(row.get("target",0))-int(row.get("start",0)))
	var earned:=clampi(int(progress.get("achieved",0)),0,goal)
	var accepted:=int(row.get("accepted",day))
	var deadline:=int(row.get("deadline",day))
	var duration:=maxi(1,deadline-accepted)
	var elapsed:=clampi(day-accepted,0,duration)
	var expected:=floori(float(goal)*elapsed/duration)
	var maps:=maxi(0,int(progress.get("maps",0)))
	var state:=str(progress.get("status","MISSING"))
	var pace:="WAITING" if elapsed<3 else ("BEHIND" if earned<expected else "ON_TRACK")
	if state!="ACTIVE": pace=state
	elif earned>=goal and maps<3: pace="MIN_MAPS"
	var shift: Dictionary=row.get("work_shift",{})
	var minutes:=0
	if int(shift.get("day",0))==day:
		minutes=maxi(0,int(shift.get("planned_minutes",int(shift.get("end",0))-int(shift.get("start",0)))))
	return {"goal":goal,"earned":earned,"expected":expected,"maps":maps,"remaining":maxi(0,deadline-day),"duration":duration,"elapsed":elapsed,"pace":pace,"shift_minutes":minutes}

func _tr(a: String,b: String) -> String:
	return a if ru else b

func _label(parent: Control,content: String,points: int=13,ink: Color=TEXT) -> Label:
	var node:=Label.new()
	node.text=content
	node.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	node.add_theme_font_size_override("font_size",points)
	node.add_theme_color_override("font_color",ink)
	parent.add_child(node)
	return node

func _style(bg: Color,stroke: Color,radius: int=8) -> StyleBoxFlat:
	var style:=StyleBoxFlat.new()
	style.bg_color=bg
	style.border_color=stroke
	style.set_border_width_all(1)
	style.set_corner_radius_all(radius)
	return style

func _flow(parent: Control) -> HFlowContainer:
	var flow:=HFlowContainer.new()
	flow.add_theme_constant_override("h_separation",8)
	flow.add_theme_constant_override("v_separation",8)
	parent.add_child(flow)
	return flow

func _cell(parent: Control,heading: String,value: String,ink: Color=TEXT) -> void:
	var card:=PanelContainer.new()
	card.custom_minimum_size.x=124
	card.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	card.add_theme_stylebox_override("panel",_style(BG,EDGE))
	parent.add_child(card)
	var margin:=MarginContainer.new()
	for edge in ["left","right","top","bottom"]: margin.add_theme_constant_override("margin_"+edge,10)
	card.add_child(margin)
	var content:=VBoxContainer.new()
	content.add_theme_constant_override("separation",3)
	margin.add_child(content)
	_label(content,heading,11,MUTED)
	_label(content,value,22,ink)

func _meter(parent: Control,title: String,value: int,limit: int,ink: Color,node_name: String) -> void:
	var heading:=HBoxContainer.new()
	parent.add_child(heading)
	_label(heading,title,12,MUTED).size_flags_horizontal=Control.SIZE_EXPAND_FILL
	_label(heading,"%d / %d"%[value,limit],12,TEXT).autowrap_mode=TextServer.AUTOWRAP_OFF
	var bar:=ProgressBar.new()
	bar.name=node_name
	bar.max_value=maxi(1,limit)
	bar.value=clampi(value,0,maxi(1,limit))
	bar.show_percentage=false
	bar.custom_minimum_size.y=9
	bar.add_theme_stylebox_override("background",_style(BG,EDGE,4))
	bar.add_theme_stylebox_override("fill",_style(ink,ink,4))
	parent.add_child(bar)

func setup(row: Dictionary,progress: Dictionary,day: int,customer: bool,language: String) -> void:
	for child in get_children():
		remove_child(child)
		child.queue_free()
	name="DarknetContractPanel"
	ru=language=="ru"
	add_theme_constant_override("separation",9)
	var m:=metrics(row,progress,day)
	var pace:=str(m["pace"])
	var labels: Dictionary={"WAITING":_tr("НАЧАЛО РАБОТЫ","GETTING STARTED"),"BEHIND":_tr("ОТСТАВАНИЕ ОТ ГРАФИКА","BEHIND SCHEDULE"),"ON_TRACK":_tr("ПО ГРАФИКУ","ON TRACK"),"MIN_MAPS":_tr("НУЖНЫ ЕЩЁ МАТЧИ","MORE MAPS REQUIRED"),"READY":_tr("ЦЕЛЬ ВЫПОЛНЕНА","TARGET REACHED"),"EXPIRED":_tr("СРОК ИСТЁК","DEADLINE EXPIRED"),"BANNED":_tr("БЛОКИРОВКА","SUSPENDED"),"INELIGIBLE":_tr("НЕДОСТУПЕН","INELIGIBLE"),"SERVICE_REMOVED":_tr("УСЛУГА ОТКЛЮЧЕНА","SERVICE REMOVED"),"MISSING":_tr("АККАУНТ НЕДОСТУПЕН","ACCOUNT UNAVAILABLE")}
	var ink:=GREEN if pace in ["ON_TRACK","READY"] else (AMBER if pace in ["WAITING","BEHIND","MIN_MAPS"] else RED)
	var header:=_flow(self)
	_label(header,_tr("КОНТРОЛЬ ДОГОВОРА","CONTRACT CONTROL"),12,MUTED).size_flags_horizontal=Control.SIZE_EXPAND_FILL
	var state_label:=_label(header,str(labels.get(pace,pace)),12,ink)
	state_label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	state_label.name="DarknetPace"
	if str(progress.get("status",""))=="MISSING":
		_label(self,_tr("Данные временного аккаунта недоступны. Прогресс и выплаты не рассчитаны.","Loan account data is unavailable. Progress and payout cannot be calculated."),13,RED)
		return
	var cards:=_flow(self)
	_cell(cards,_tr("ТЕКУЩИЙ ELO","CURRENT ELO"),str(int(progress.get("elo",row.get("start",0)))))
	_cell(cards,_tr("ЦЕЛЬ ELO","TARGET ELO"),str(int(row.get("target",0))),GREEN)
	_cell(cards,_tr("ОСТАЛОСЬ ДНЕЙ","DAYS LEFT"),str(m["remaining"]),AMBER if int(m["remaining"])<=3 else TEXT)
	_cell(cards,_tr("МАТЧИ ПО ДОГОВОРУ","CONTRACT MAPS"),str(m["maps"]))
	_meter(self,_tr("Засчитанный прирост ELO","Match-earned Elo"),int(m["earned"]),int(m["goal"]),GREEN,"DarknetEloProgress")
	_meter(self,_tr("Использовано времени (дни)","Time used (days)"),int(m["elapsed"]),int(m["duration"]),AMBER,"DarknetTimeProgress")
	_meter(self,_tr("Минимум матчей для завершения","Minimum maps to finish"),mini(3,int(m["maps"])),3,GREEN,"DarknetMapProgress")
	if str(progress.get("status",""))=="ACTIVE":
		_label(self,_tr("Ориентир к этому дню: +%d ELO. Линейная оценка, не гарантия результата.","Pace reference: +%d Elo by today. A linear reference, not a result guarantee.")%int(m["expected"]),11,MUTED)
		if customer and int(m["shift_minutes"])>0:
			_label(self,_tr("Сегодня запланировано работы: %d мин. (не фактически сыгранное время)","Today's scheduled work: %d min (not actual playtime)")%int(m["shift_minutes"]),12,MUTED)
	var finance:=_flow(self)
	_cell(finance,_tr("РЕЗЕРВ","ESCROW"),"$%d"%int(row.get("escrow",0)))
	if customer:
		_cell(finance,_tr("ВОЗВРАТ ПРИ ЗАКРЫТИИ","REFUND IF CLOSED"),"$%d"%int(progress.get("refund",0)),GREEN)
	else:
		_cell(finance,_tr("ВЫПЛАТА ПРИ ЗАКРЫТИИ","PAYOUT IF CLOSED"),"$%d"%int(progress.get("payable",0)),GREEN)
	_label(self,_tr("Риски по договору","Contract risks"),15,TEXT)
	var risk_tint:=RED if pace in ["BANNED","EXPIRED","MISSING","INELIGIBLE","SERVICE_REMOVED"] else AMBER
	if pace=="BEHIND":
		_label(self,_tr("Отставание: +%d ELO не хватает до ориентира на сегодня.","Behind pace: %d Elo below today's reference.")%maxi(0,int(m["expected"])-int(m["earned"])),13,risk_tint)
	if int(m["remaining"])<=3 and pace!="READY":
		_label(self,_tr("До дедлайна осталось не более трёх дней.","Three days or less until the deadline."),13,risk_tint)
	_label(self,_tr("Оценка темпа не является вероятностью блокировки. Санкции и закрытие определяются действующими правилами игры.","Pace is not a suspension probability. Sanctions and settlement follow the existing game rules."),12,MUTED)
	render_timeline(self,row)
	_label(self,_tr("Последние засчитанные матчи","Latest credited maps"),14,TEXT)
	var recent: Array=row.get("recent_results",[])
	if recent.is_empty():
		_label(self,_tr("Нет записей с момента обновления. Старые результаты не подменяются.","No entries since the update. Older results are not fabricated."),12,MUTED)
	else:
		if not EloChart.samples(recent).is_empty():
			var chart:=EloChart.new()
			add_child(chart)
			chart.setup(recent,int(row.get("target",0)))
			_label(self,_tr("ELO по засчитанным матчам · пунктир — цель · числа снизу — игровые дни","Elo from credited maps · dashed line = target · bottom labels = game days"),11,MUTED)
		var chips:=_flow(self)
		for entry in recent.slice(0,6):
			var delta:=int(entry.get("delta",0))
			_cell(chips,_tr("ДЕНЬ %d","DAY %d")%int(entry.get("day",0)),("+%d"%delta) if delta>0 else str(delta),GREEN if delta>0 else (RED if delta<0 else MUTED))


func render_timeline(parent: Control,row: Dictionary) -> void:
	var events := Room.timeline(row)
	_label(parent,_tr("ЖУРНАЛ ДОГОВОРА","CONTRACT LOG"),15,TEXT)
	if events.is_empty():
		_label(parent,_tr("Нет сохранённых событий.","No recorded events."),12,MUTED)
		return
	var labels := {"POSTED":_tr("Заявка размещена","Order posted"),"ACCEPTED":_tr("Договор принят","Contract accepted"),"EXTENSION_REQUEST":_tr("Запрошено продление","Extension requested"),"EXTENSION_ACCEPTED":_tr("Продление согласовано","Extension approved"),"EXTENSION_DECLINED":_tr("Продление отклонено","Extension declined"),"READY":_tr("Цель достигнута","Target reached"),"CLOSED":_tr("Договор закрыт","Contract closed")}
	for event in events:
		var code := str(event["code"])
		var tint := GREEN if code in ["ACCEPTED","READY","EXTENSION_ACCEPTED"] else AMBER if code in ["EXTENSION_REQUEST","EXTENSION_DECLINED"] else MUTED
		var caption := str(labels.get(code,code))
		if code=="MAP":
			var detail: Dictionary=event["detail"]
			var delta := int(detail["delta"])
			caption=_tr("Матч · %+d ELO · итог %d","Map · %+d Elo · now %d")%[delta,int(detail["elo"])]
			tint=GREEN if delta>0 else RED if delta<0 else MUTED
		var line := HBoxContainer.new()
		parent.add_child(line)
		_label(line,"●",14,tint)
		_label(line,_tr("День %d","Day %d")%int(event["day"]),12,MUTED)
		_label(line,caption,13,TEXT).size_flags_horizontal=Control.SIZE_EXPAND_FILL
	_label(parent,_tr("Только сохранённые события. Дедлайн — план, а не событие.","Recorded events only. The deadline is a plan, not an event."),11,MUTED)
