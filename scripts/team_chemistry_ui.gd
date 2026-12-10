extends RefCounted

const HUD=preload("res://scripts/faceit_profile_hud.gd")
const Finish=preload("res://scripts/faceit_profile_finish.gd")
const AgeUI = preload("res://scripts/player_age_ui.gd")
const Chemistry=preload("res://scripts/team_chemistry.gd")
const UI=preload("res://scripts/interface_ui.gd")
const World=preload("res://scripts/faceit_world.gd")
const Art=preload("res://scripts/visual_assets.gd")
const LevelBadge=preload("res://scripts/faceit_level_badge.gd")
const WHITE:=Color("#eaf1fa")
const MUTED:=Color("#a8b8cb")
const CYAN:=Color("#6bdce8")
const GREEN:=Color("#72e0ab")
const RED:=Color("#f18e97")
const LINE:=Color("#39434e")
const PANEL:=Color("#15191f")

static func loc(ui,ru: String,en: String) -> String:
	return ru if ui.ui_language=="ru" else en

static func tint(value: float) -> Color:
	return GREEN if value>50.05 else (RED if value<49.95 else CYAN)

static func label(parent: Control,content: String,size: int,color: Color=WHITE,wrap: bool=false) -> Label:
	var item:=Label.new()
	item.text=content
	item.add_theme_font_size_override("font_size",size)
	item.add_theme_color_override("font_color",color)
	if wrap: item.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	parent.add_child(item)
	return item

static func stack(parent: Control,gap: int=5) -> VBoxContainer:
	var body:=VBoxContainer.new()
	body.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation",gap)
	parent.add_child(body)
	return body

static func row(parent: Control,gap: int=8) -> HBoxContainer:
	var box:=HBoxContainer.new()
	box.add_theme_constant_override("separation",gap)
	parent.add_child(box)
	return box

static func panel(parent: Control,accent: Color=LINE,pad: int=9) -> VBoxContainer:
	var frame:=PanelContainer.new()
	frame.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	var style:=UI.surface(PANEL,accent,7)
	style.content_margin_left=pad
	style.content_margin_right=pad
	style.content_margin_top=pad
	style.content_margin_bottom=pad
	frame.add_theme_stylebox_override("panel",style)
	parent.add_child(frame)
	return stack(frame,5)

static func button(parent: Control,text: String,id: String,callback: Callable,selected: bool=false) -> Button:
	var b:=Button.new()
	b.name=id
	b.text=text
	b.custom_minimum_size.y=UI.BUTTON_HEIGHT
	b.add_theme_font_size_override("font_size",12)
	b.add_theme_stylebox_override("normal",UI.surface(Color("#203b45") if selected else Color("#192735"),CYAN if selected else LINE,5))
	b.add_theme_stylebox_override("hover",UI.surface(Color("#294755"),CYAN,5))
	b.add_theme_color_override("font_color",CYAN if selected else WHITE)
	b.pressed.connect(callback)
	parent.add_child(b)
	return b

# A visible identity is never resolved to a hidden smurf owner. Other human
# accounts are not exposed in an NPC's list.
static func entries(ui,p: Dictionary) -> Array:
	var c: Dictionary=ui.career
	var id:=Chemistry.identity(c,p)
	var me:=Chemistry.identity(c,{"id":"you"})
	var day:=int(c.get("day",1))
	var result: Array=[]
	if id!=me:
		var record:=Chemistry.row(c,id,me)
		result.append({"id":me,"name":str(c.get("player_name","You")),"record":record,"score":Chemistry.score(record,day),"mine":true,"elo":int(c.get("elo",650))})
	for partner in Chemistry.partners(c,id,day):
		var other:=str(partner["id"])
		if other==me or other=="you" or other.begins_with("you@"): continue
		var person:=World.profile(c,other)
		if person.is_empty(): continue
		result.append({"id":other,"name":str(person.get("name",other)),"record":partner["record"],"score":partner["score"],"mine":false,"elo":int(person.get("elo",650))})
	return result

static func _ignore_mouse(node: Control) -> void:
	node.mouse_filter=Control.MOUSE_FILTER_IGNORE
	for child in node.get_children():
		if child is Control: _ignore_mouse(child)

static func select(ui,profile: String,target: String) -> void:
	if ui.active_page!="PROFILE" or ui.profile_tab!="CHEMISTRY": return
	ui.set_meta("chemistry_selection",{"profile":profile,"partner":target})
	ui.call("_set_profile_tab","CHEMISTRY")

static func stat(parent: Control,title: String,value: String) -> void:
	var box:=panel(parent,LINE,5)
	label(box,title,10,MUTED)
	label(box,value,17)

static func effect(parent: Control,title: String,value: String,description: String,color: Color,id: String) -> void:
	var line:=row(parent,8)
	var text:=stack(line,1)
	label(text,title,13)
	label(text,description,11,MUTED,true)
	var number:=label(line,value,19,color)
	number.name=id
	number.vertical_alignment=VERTICAL_ALIGNMENT_CENTER

static func build(ui,parent: Control,p: Dictionary) -> void:
	var c: Dictionary=ui.career
	var id:=Chemistry.identity(c,p)
	var candidates:=entries(ui,p)
	var choice: Dictionary={}
	var selected:=0
	var memory: Variant=ui.get_meta("chemistry_selection",{})
	if memory is Dictionary and str(memory.get("profile",""))==id:
		for i in range(candidates.size()):
			if candidates[i]["id"]==memory.get("partner",""):
				selected=i
				break
	if not candidates.is_empty(): choice=candidates[selected]
	var record: Array=choice.get("record",[])
	var score:=float(choice.get("score",50.0))
	var color:=tint(score)
	var factor:=Chemistry.factor(score)
	var relative:=(factor-1.0)*100.0
	# Ten unordered pairs make up a five-player team's mean.
	var cohesion:=(score-Chemistry.NEUTRAL)/10.0*0.0025*100.0
	var hero:=panel(parent,color,8)
	var top:=row(hero,12)
	var portraits:=row(top,4)
	portraits.size_flags_vertical=Control.SIZE_SHRINK_CENTER
	portraits.add_child(Art.view(Art.account_avatar(c,str(p["id"])),Vector2(44,44)))
	if not choice.is_empty():
		portraits.add_child(Art.view(Art.account_avatar(c,"you" if choice.get("mine",false) else str(choice["id"])),Vector2(44,44)))
	var info:=stack(top,2)
	label(info,loc(ui,"СЫГРАННОСТЬ  /  5×5","TEAM CHEMISTRY  /  5v5"),11,HUD.ORANGE)
	var pair_text:=str(p.get("name","You"))
	if not choice.is_empty(): pair_text+="  ×  "+(loc(ui,"Ты","You") if choice.get("mine",false) else str(choice["name"]))
	label(info,pair_text,20,WHITE,true)
	var state:=loc(ui,"Нет совместных карт","No shared maps") if record.is_empty() else (loc(ui,"БАФФ · Хорошая сыгранность","BUFF · Positive chemistry") if relative>0.025 else (loc(ui,"ДЕБАФФ · Слабая сыгранность","DEBUFF · Negative chemistry") if relative< -0.025 else loc(ui,"Нейтральная","Neutral")))
	label(info,state+" · "+loc(ui,"50 — нейтрально","50 is neutral"),12,color)
	if not choice.is_empty():
		var link: Button=ui._profile_button("you" if choice.get("mine",false) else str(choice["id"]),loc(ui,"Профиль партнёра ↗","Partner profile ↗"),22,0)
		link.name="ChemistrySelectedProfile"
		link.size_flags_horizontal=Control.SIZE_SHRINK_BEGIN
		link.size_flags_vertical=Control.SIZE_SHRINK_CENTER
		top.add_child(link)
	var scorebox:=VBoxContainer.new()
	scorebox.add_theme_constant_override("separation",2)
	scorebox.size_flags_vertical=Control.SIZE_SHRINK_CENTER
	top.add_child(scorebox)
	var value:=label(scorebox,"%.1f / 100"%score,26,color)
	value.name="ChemistryScore"
	var gauge:=ProgressBar.new()
	gauge.custom_minimum_size=Vector2(145,6)
	gauge.min_value=0
	gauge.max_value=100
	gauge.value=score
	gauge.show_percentage=false
	gauge.add_theme_stylebox_override("background",UI.surface(Color("#0c141e"),LINE,3))
	gauge.add_theme_stylebox_override("fill",UI.surface(color,color,3))
	scorebox.add_child(gauge)

	# The compact screen retains its existing navigation; desktop adds a real top-pair strip.
	if ui.get_viewport_rect().size.y>=850 and ui.get_viewport_rect().size.x>=1400:
		var leaders: Array=candidates.filter(func(x): return not x["record"].is_empty())
		leaders.sort_custom(func(a,b): return float(a["score"])>float(b["score"]))
		if not leaders.is_empty():
			var showcase:=panel(parent)
			label(showcase,loc(ui,"ЛУЧШИЕ ЗАПИСАННЫЕ СВЯЗКИ","TOP RECORDED DUOS"),12,HUD.ORANGE)
			showcase.name="ChemistryTopDuos"
			var cards:=HFlowContainer.new()
			cards.add_theme_constant_override("h_separation",7)
			cards.add_theme_constant_override("v_separation",7)
			showcase.add_child(cards)
			for item in leaders.slice(0,3):
				var duo:=panel(cards,tint(float(item["score"])),4)
				duo.add_theme_constant_override("separation",3)
				var link: Button=ui._profile_button("you" if item.get("mine",false) else str(item["id"]),str(item["name"]),26,0)
				(duo.get_parent() as Control).custom_minimum_size.x=160
				duo.add_child(link)
				var rec: Array=item["record"]
				var score_line:=row(duo,6)
				label(score_line,"%.1f / 100"%float(item["score"]),18,tint(float(item["score"]))).size_flags_horizontal=Control.SIZE_EXPAND_FILL
				label(score_line,loc(ui,"%d карт · %.0f%% побед","%d maps · %.0f%% wins")%[int(rec[0]),100.0*float(rec[1])/maxi(1,int(rec[0]))],11,MUTED).vertical_alignment=VERTICAL_ALIGNMENT_CENTER
				Finish.percent_meter(duo,float(item["score"]),tint(float(item["score"])))
	var columns:=row(parent,9)
	var left:=panel(columns)
	(left.get_parent() as Control).size_flags_stretch_ratio=1.35
	label(left,loc(ui,"ВЛИЯНИЕ НА МАТЧ","MATCH EFFECTS"),14,CYAN)
	effect(left,loc(ui,"Размены","Trades"),"%+.1f%%"%relative,loc(ui,"Вес пары при размене; шанс зависит от всех живых союзников.","Pair weight for trades; chance also depends on living teammates."),color,"ChemistryTradeEffect")
	effect(left,loc(ui,"Помощь гранатами","Utility support"),"%+.1f%%"%relative,loc(ui,"Относительная поправка к шансу помощи этого партнёра.","Relative modifier to this partner's utility-assist chance."),color,"ChemistryUtilityEffect")
	effect(left,loc(ui,"Координация команды","Team coordination"),"%+.2f п.п."%cohesion if ui.ui_language=="ru" else "%+.2f pp"%cohesion,loc(ui,"Вклад одной пары в начальную координацию 5×5 до ограничений.","One pair's initial 5v5 cohesion contribution before caps."),color,"ChemistryTeamEffect")
	effect(left,loc(ui,"Выбор ассистента","Assist selection"),"%+.1f%%"%relative,loc(ui,"Вес партнёра при выборе обычного ассистента, не итоговая вероятность.","Partner weight when choosing a regular assist, not the final probability."),color,"ChemistryAssistEffect")
	label(left,loc(ui,"Не повышает напрямую AIM, урон или ELO.","Does not directly increase aim, damage or Elo."),11,MUTED,true)

	var right:=panel(columns)
	label(right,loc(ui,"СОВМЕСТНЫЕ РЕЗУЛЬТАТЫ","SHARED RESULTS"),14,CYAN)
	var metrics:=row(right,5)
	var maps:=int(record[0]) if not record.is_empty() else 0
	stat(metrics,loc(ui,"Карты","Maps"),str(maps))
	stat(metrics,loc(ui,"Размены","Trades"),str(int(record[2])) if maps>0 else "0")
	stat(metrics,loc(ui,"Ассисты","Assists"),str(int(record[3])) if maps>0 else "0")
	var summary:=loc(ui,"Нет записанных совместных матчей.","No shared matches recorded.")
	if maps>0:
		summary=loc(ui,"Победы %.0f%% · последняя карта: %d д. назад","Wins %.0f%% · last map %d days ago")%[100.0*float(record[1])/maps,maxi(0,int(c.get("day",1))-int(record[5]))]
	label(right,summary,11,MUTED,true)
	label(right,loc(ui,"ИГРОВЫЕ ПАРТНЁРЫ","TEAMMATES"),12,CYAN)
	if candidates.is_empty():
		label(right,loc(ui,"Сыграй совместные матчи, чтобы появились игровые связи.","Play matches together to build teammate chemistry."),13,MUTED,true)
	else:
		var limit:=3
		var page:=floori(float(selected)/limit)
		var first:=page*limit
		var last:=mini(first+limit,candidates.size())
		var nav:=row(right)
		var prev:=button(nav,"←","ChemistryPrev",select.bind(ui,id,str(candidates[maxi(0,first-limit)]["id"])))
		prev.disabled=page==0
		var position:=label(nav,"%d / %d"%[page+1,ceili(float(candidates.size())/limit)],11,MUTED)
		position.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		position.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
		position.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
		var next:=button(nav,"→","ChemistryNext",select.bind(ui,id,str(candidates[mini(last,candidates.size()-1)]["id"])))
		next.disabled=last>=candidates.size()
		for i in range(first,last):
			var item: Dictionary=candidates[i]
			var nickname: String=loc(ui,"С тобой","With you") if item.get("mine",false) else str(item["name"])
			var elo:=int(item.get("elo",650))
			var b:=button(right,"","ChemistryPartner_%d"%i,select.bind(ui,id,str(item["id"])),i==selected)
			b.custom_minimum_size.y=UI.PLAYER_CARD_HEIGHT
			b.size_flags_horizontal=Control.SIZE_EXPAND_FILL
			var content:=HBoxContainer.new()
			b.add_child(content)
			content.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			content.offset_left=8
			content.offset_right=-8
			content.offset_top=6
			content.offset_bottom=-6
			content.add_theme_constant_override("separation",8)
			var avatar:=Art.view(Art.account_avatar(c,"you" if item.get("mine",false) else str(item["id"])),Vector2(UI.LIST_AVATAR,UI.LIST_AVATAR))
			content.add_child(avatar)
			content.add_child(LevelBadge.make(elo,ui.ui_language=="ru"))
			var details:=stack(content,2)
			var nick:=label(details,nickname,14,CYAN if i==selected else WHITE)
			nick.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
			var person: Dictionary = c if item.get("mine",false) else World.profile(c,str(item["id"]))
			var sub := label(details,AgeUI.append_caption("%d ELO"%elo,person,int(c.get("day",1)),ui.ui_language),12,MUTED)
			sub.name="ChemistryPartnerAge"
			sub.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
			var chemistry:=label(content,"%.1f"%float(item["score"]),16,tint(float(item["score"])))
			chemistry.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
			_ignore_mouse(content)
			b.tooltip_text=AgeUI.append_caption("%s · LVL %d · %d ELO · %.1f"%[nickname,LevelBadge.level(elo),elo,float(item["score"])],person,int(c.get("day",1)),ui.ui_language)

	label(parent,loc(ui,"Химия зависит от эффективности разменов и помощи, а не только числа побед. Слабые пары реже собирают пати. После 30 дней без игры показатель возвращается к 50.","Chemistry depends on effective trades and support, not just wins. Weak pairs party less often. After 30 days apart it gradually returns to 50."),11,MUTED,true)
