extends RefCounted

const Cups = preload("res://scripts/tournaments.gd")
const Market = preload("res://scripts/club_market.gd")
const Pro = preload("res://scripts/pro_career.gd")
const Contract = preload("res://scripts/career_contract_data.gd")
const World = preload("res://scripts/faceit_world.gd")
const Attributes = preload("res://scripts/player_attributes.gd")
const Art = preload("res://scripts/visual_assets.gd")
const TeamBackdrops = preload("res://scripts/team_backdrops.gd")
const D = preload("res://scripts/cyber_design.gd")
const UI = preload("res://scripts/interface_ui.gd")
const Studio = preload("res://scripts/studio_art.gd")
const Life = preload("res://scripts/team_life.gd")
const Calendar = preload("res://scripts/career_calendar.gd")
const Roles = preload("res://scripts/role_choice.gd")
const AMBER := Color("#ffc36b")
const ICE := Color("#9ad5ee")
const INK := Color("#edf4fb")
const NIGHT := Color("#111e2b")
static var _display_font: SystemFont

# Compact, self-contained club surfaces; existing shared page theme remains
# unchanged. No animation or image requests are necessary to display them.
class AccentArt extends Control:
	var tint: Color=Color("#d7b87a")
	func _ready() -> void:
		mouse_filter=Control.MOUSE_FILTER_IGNORE
		resized.connect(queue_redraw)
	func _draw() -> void:
		var w:=size.x
		var h:=size.y
		if w<=0.0 or h<=0.0: return
		for i in range(3):
			var x:=w*(0.78+float(i)*0.07)
			var color:=tint
			color.a=0.045+float(i)*0.012
			draw_colored_polygon(PackedVector2Array([Vector2(x,0),Vector2(x+w*0.055,0),Vector2(x-h*0.42+w*0.055,h),Vector2(x-h*0.42,h)]),color)
		draw_line(Vector2(8,h-1),Vector2(minf(w-8,90),h-1),Color(tint,0.65),2.0,true)

static func card(parent: Control,tint: Color,fill: Color=NIGHT,padding: int=8) -> VBoxContainer:
	var panel:=PanelContainer.new()
	panel.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	panel.clip_contents=true
	var skin:=UI.surface(fill,tint.darkened(0.48),8)
	skin.border_width_left=2
	skin.content_margin_left=padding
	skin.content_margin_right=padding
	skin.content_margin_top=padding
	skin.content_margin_bottom=padding
	panel.add_theme_stylebox_override("panel",skin)
	parent.add_child(panel)
	var art:=AccentArt.new()
	art.tint=tint
	panel.add_child(art)
	var body:=VBoxContainer.new()
	body.add_theme_constant_override("separation",5)
	panel.add_child(body)
	return body

static func caption(parent: Control,value: String,px: int=13,tint: Color=INK,strong: bool=false,wrap: bool=false) -> Label:
	var item:=Label.new()
	item.text=value
	item.add_theme_font_size_override("font_size",px)
	item.add_theme_color_override("font_color",tint)
	item.mouse_filter=Control.MOUSE_FILTER_IGNORE
	if strong:
		if _display_font==null:
			_display_font=SystemFont.new()
			_display_font.font_names=PackedStringArray(["Segoe UI","Noto Sans","DejaVu Sans"])
			_display_font.font_weight=700
		item.add_theme_font_override("font",_display_font)
	if wrap: item.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	else:
		item.clip_text=true
		item.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
		item.tooltip_text=value
		item.mouse_filter=Control.MOUSE_FILTER_PASS
	parent.add_child(item)
	return item

static func stat(parent: Control,title: String,value: String,tint: Color,compact: bool=false) -> void:
	var box:=card(parent,tint,Color("#172737").lerp(tint,0.065),5)
	box.add_theme_constant_override("separation",1)
	var label:=caption(box,title,10 if compact else 11,D.MUTED)
	label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	var number:=caption(box,value,19 if compact else 23,tint,true)
	number.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	number.custom_minimum_size.x=44

static func set_tab(ui,index: int) -> void:
	ui.set_meta("ClubHubView",index)
	ui._show_page("CLUBS")
	if is_instance_valid(ui.page_scroll): ui.page_scroll.set_deferred("scroll_vertical",0)

static func roster_tile(ui,parent: Control,p: Dictionary,tag: String,compact: bool) -> void:
	var role_key:=str(p.get("role",p.get("preferred_role","")))
	var role: String=ui._t(role_key)
	var role_tint:=Roles.ink(role_key)
	var tile:=TeamBackdrops.surface(parent,tag,6)
	tile.name="ClubStarterCard"
	tile.add_theme_constant_override("separation",4)
	tile.custom_minimum_size.x=108
	tile.get_parent().size_flags_horizontal=Control.SIZE_EXPAND_FILL
	var row:=D.row(tile,true,4)
	var info:=D.column(row)
	info.add_theme_constant_override("separation",3)
	var role_label:=caption(info,role.to_upper(),11 if compact else 12,role_tint,true)
	role_label.tooltip_text=role
	var nick: Button=ui._nickname_button(str(p["id"]),str(p["name"]),16 if compact else 20,INK)
	nick.name="ClubStarterNickname"
	nick.custom_minimum_size.y=22
	info.add_child(nick)
	if bool(p.get("medical_standin",false)):
		caption(info,loc(ui,"ЗАМЕНА","STAND-IN"),10,AMBER,true)
	var extent:=46.0 if compact else 84.0
	var portrait:=Art.view(Art.account_avatar(ui.career,str(p["id"])),Vector2(extent,extent))
	portrait.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	row.add_child(portrait)
	var stats:=D.row(tile,true,4)
	stat(stats,"ELO",str(int(p.get("elo",0))),ICE,true)
	stat(stats,"OVR","%.1f"%Attributes.overall(Attributes.ensure(p.duplicate(true))),AMBER,true)

static func overview_life(ui,parent: Control,tag: String,signed: bool,compact: bool) -> void:
	var wide:=D.width(ui)>=790.0
	var split:=D.row(parent,wide,8)
	var schedule:=card(split,D.GREEN,Color("#13232e"),8)
	schedule.name="TeamLifePanel"
	schedule.get_parent().size_flags_stretch_ratio=1.5
	var title:=D.row(schedule,true,6)
	var heading:=caption(title,loc(ui,"ЖИЗНЬ КОМАНДЫ / РАСПИСАНИЕ","TEAM LIFE / SCHEDULE"),14 if compact else 16,INK,true)
	heading.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	var more: Button=ui._button(loc(ui,"Подробнее →","Details →"),set_tab.bind(ui,5),false)
	more.custom_minimum_size=Vector2(90,26)
	more.name="ClubScheduleDetails"
	D.action(more,false,D.GREEN)
	title.add_child(more)
	var week:=D.row(schedule,false,5)
	var appointments:=Life.day_sessions(ui.career,tag,int(ui.career["day"]))
	if appointments.is_empty(): caption(week,loc(ui,"Сегодня нет командных занятий","No team sessions today"),12,D.MUTED,false,true)
	for slot in appointments:
		var tint:=ICE if slot["kind"]=="SCRIM" else D.GREEN
		var entry:=card(week,tint,Color("#101e2b"),5)
		var heading_text:=Life.focus_label(slot,ui.ui_language=="ru")
		var at:=int(slot.get("start",Life.TIME))
		var duration:=int(slot.get("duration",90))
		caption(entry,heading_text,12,tint,true,true)
		var timing:=Calendar.clock_text(at)+" — "+Calendar.clock_text(at+duration)
		if slot["kind"]=="SCRIM": timing+=" "+loc(ui,"(план)","(est.)")
		if bool(slot.get("done",false)): timing+=" · "+loc(ui,"старт обработан","start processed")
		caption(entry,timing,13,INK,true,true)
	var stats:=Life.summary(ui.career,tag)
	var counters:=D.row(schedule,true,5)
	stat(counters,loc(ui,"Тренировки","Practice"),str(stats.get("training",0)),D.GREEN,true)
	stat(counters,loc(ui,"Пракки","Scrims"),str(stats.get("scrims",0)),ICE,true)
	stat(counters,loc(ui,"Пропуски","Missed"),str(stats.get("missed",0)),AMBER,true)
	caption(schedule,loc(ui,"План меняется с календарём. Прак может затянуться; официальные матчи в приоритете.","Schedule follows the calendar. Scrims may run long; official matches take priority."),11,D.MUTED,false,true)
	var status:=card(split,ICE,Color("#142331"),8)
	status.name="ClubOverviewEvents"
	caption(status,loc(ui,"ТЕКУЩАЯ СИТУАЦИЯ","CLUB STATUS"),14 if compact else 16,INK,true)
	var appointment:=Life.appointment(ui.career,tag,int(ui.career["day"]))
	if not appointment.is_empty():
		var training:=str(appointment.get("kind",""))=="TRAIN"
		caption(status,loc(ui,"Сегодня · ","Today · ")+Calendar.clock_text(int(appointment.get("start",Life.TIME)))+" · "+Life.focus_label(appointment,ui.ui_language=="ru"),13,D.GREEN,true,true)
		if signed: caption(status,loc(ui,"Оставь %d энергии","Reserve %d energy")%(Calendar.TRAIN_ENERGY if training else Calendar.MATCH_ENERGY),11,AMBER)
		for t in appointment.get("teams",[]):
			if str(t.get("key",""))!=tag:
				caption(status,loc(ui,"Соперник: ","Opponent: ")+str(t.get("key","")),12,ICE,false,true)
				break
	events(ui,status,tag,false,true)
	var history: Button=ui._button(loc(ui,"История турниров →","Tournament history →"),set_tab.bind(ui,3),false)
	history.name="ClubOverviewHistory"
	history.custom_minimum_size=Vector2(0,27)
	D.action(history,false,ICE)
	status.add_child(history)

static func loc(ui, ru: String, en: String) -> String:
	return ru if ui.ui_language=="ru" else en

static func line(ui, parent: Control, value: String, tint: Color=D.MUTED, size: int=13) -> void:
	var l: Label = ui._label(value,size,tint,false)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	parent.add_child(l)

static func choose(ui, tag: String) -> void:
	ui._open_club_page(tag)

static func build(ui) -> void:
	var c: Dictionary = ui.career
	var rankings := Cups.rankings(c)
	var compact: bool = ui.get_viewport_rect().size.y<820.0
	if not compact:
		ui._add_page_header("PRO SCENE / CLUB DIRECTORY",loc(ui,"Профессиональные команды","Professional teams"),loc(ui,"Составы, контракты, история и расписание клубов.","Rosters, contracts, history and club schedules."))
	if rankings.is_empty():
		line(ui,ui.page_container,loc(ui,"Нет доступных команд","No clubs available"))
		return
	var selected: Dictionary = rankings[0]
	var wanted := str(ui.get_meta("club_focus_tag",""))
	var tags: Array[String] = []
	var toolbar: BoxContainer=D.row(ui.page_container,true,5)
	var picker := OptionButton.new()
	picker.name = "ClubHubPicker"
	picker.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for club in rankings:
		tags.append(str(club["tag"]))
		picker.add_item("#%d · %s · %s"%[club["rank"],club["name"],club["tier"]])
		if str(club["tag"])==wanted: selected=club
	var tag := str(selected["tag"])
	ui.set_meta("club_focus_tag",tag)
	picker.select(tags.find(tag))
	picker.item_selected.connect(func(i: int): choose(ui,tags[i]))
	toolbar.add_child(picker)
	var i := tags.find(tag)
	toolbar.add_child(ui._button("‹",Callable(ui,"_open_club_page").bind(tags[posmod(i-1,tags.size())]),false))
	toolbar.add_child(ui._button("›",Callable(ui,"_open_club_page").bind(tags[posmod(i+1,tags.size())]),false))
	toolbar.add_child(ui._button(loc(ui,"Турниры","Tournaments"),Callable(ui,"_show_page").bind("TOURNAMENTS"),false))
	var team := Pro.team(tag,c)
	var finance := Market.club(c,tag)
	var contract := Contract.state(c)
	var signed := str(contract["contract"].get("tag",""))==tag
	var active := clampi(int(ui.get_meta("ClubHubView",0)),0,5)
	var starters: Array = Pro.lineup(c,team,signed and int(contract["bench_since"])==0) if active in [0,1] and not team.is_empty() else []
	var accent := D.GOLD if selected["tier"]=="T1" else (D.VIOLET if selected["tier"]=="T2" else D.CYAN)
	var brand_accent := TeamBackdrops.accent(tag)
	var hero:=TeamBackdrops.banner(ui.page_container,tag,10 if compact else 16)
	hero.name="ClubHubHero"
	var wide:=D.width(ui)>=900.0
	var banner:=D.row(hero,wide,12)
	var identity:=D.row(banner,true,9)
	identity.size_flags_stretch_ratio=1.0
	var logo_size:=58.0 if compact else 86.0
	identity.add_child(Art.view(Art.logo(tag),Vector2(logo_size,logo_size)))
	var title:=D.column(identity)
	title.add_theme_constant_override("separation",2)
	caption(title,"%s  /  %s"%[tag,selected["tier"]],12,brand_accent,true)
	caption(title,str(selected["name"]),28 if compact else 38,INK,true,true)
	caption(title,loc(ui,"Рейтинг команды %d","Team rating %d")%selected["rating"],13,D.MUTED)
	if signed: caption(title,loc(ui,"ВАШ КЛУБ","YOUR CLUB"),11,D.GREEN,true)
	var numbers:=D.column(banner,1.8)
	numbers.add_theme_constant_override("separation",4)
	var rank:=D.row(numbers,true,8)
	var rank_caption:=caption(rank,loc(ui,"МИРОВОЙ РЕЙТИНГ КЛУБА","CLUB WORLD RANK"),11,D.MUTED,true)
	rank_caption.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	caption(rank,"#%d"%int(selected["rank"]),24 if compact else 31,AMBER,true)
	var metrics:=GridContainer.new()
	metrics.columns=4 if D.width(ui)>=650.0 else 2
	metrics.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	metrics.add_theme_constant_override("h_separation",5)
	metrics.add_theme_constant_override("v_separation",4)
	numbers.add_child(metrics)
	stat(metrics,loc(ui,"ОЧКИ","POINTS"),str(selected["points"]),ICE,compact)
	stat(metrics,loc(ui,"ТРОФЕИ","TITLES"),str(selected["titles"]),AMBER,compact)
	stat(metrics,loc(ui,"ПОБЕДЫ / СЕРИИ","WINS / SERIES"),"%d / %d"%[selected["wins"],selected["series"]],INK,compact)
	stat(metrics,loc(ui,"ПРИЗОВЫЕ","PRIZES"),"$%d"%int(selected["prize"]),D.GREEN,compact)
	# Only render the selected tab. Navigation expands across the available
	# width on desktop and wraps on narrow layouts without hiding content.
	var tab_nav: Control=null
	if D.width(ui)>=720.0:
		tab_nav=D.row(ui.page_container,true,4)
	else:
		var flow:=HFlowContainer.new()
		flow.add_theme_constant_override("h_separation",4)
		flow.add_theme_constant_override("v_separation",4)
		ui.page_container.add_child(flow)
		tab_nav=flow
	var labels:=["Обзор","Состав","Финансы","История","Все команды","Расписание"] if ui.ui_language=="ru" else ["Overview","Roster","Finance","History","All clubs","Schedule"]
	var icons:=["OVERVIEW","ROSTER","CAREER","AWARDS","LADDER","CALENDAR"]
	for n in range(labels.size()):
		var button: Button=ui._button(labels[n],set_tab.bind(ui,n),active==n)
		button.name="ClubHubTab%d"%n
		button.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		button.custom_minimum_size=Vector2(80,34 if compact else 42)
		button.icon=Art.nav_icon(icons[n],active==n)
		button.expand_icon=true
		button.add_theme_constant_override("icon_max_width",17)
		button.add_theme_font_size_override("font_size",12 if compact else 14)
		D.action(button,active==n,brand_accent)
		var tab_skin:=UI.surface(Color("#202b39") if active==n else Color.TRANSPARENT,brand_accent if active==n else Color("#344253"),3)
		tab_skin.set_border_width_all(0)
		tab_skin.border_width_bottom=3 if active==n else 1
		button.add_theme_stylebox_override("normal",tab_skin)
		tab_nav.add_child(button)
	match active:
		0:
			var roster:=TeamBackdrops.banner(ui.page_container,tag,8,false)
			var heading:=D.row(roster,D.width(ui)>=740.0,6)
			var roster_title:=caption(heading,loc(ui,"СТАРТОВАЯ ПЯТЁРКА","STARTING FIVE"),20 if compact else 26,INK,true)
			roster_title.size_flags_horizontal=Control.SIZE_EXPAND_FILL
			caption(heading,loc(ui,"Контракты: %d  ·  Касса: $%d","Contracts: %d  ·  Cash: $%d")%[finance.get("roster",[]).size()+int(signed),int(finance.get("cash",0))],12,AMBER,true)
			if starters.is_empty():
				caption(roster,loc(ui,"Состав недоступен","Lineup unavailable"),14,D.MUTED,false,true)
			else:
				var grid:=GridContainer.new()
				grid.columns=5 if D.width(ui)>= (790.0 if compact else 1040.0) else (3 if D.width(ui)>=620.0 else 2)
				grid.add_theme_constant_override("h_separation",6)
				grid.add_theme_constant_override("v_separation",5)
				grid.size_flags_horizontal=Control.SIZE_EXPAND_FILL
				roster.add_child(grid)
				for p in starters: roster_tile(ui,grid,p,tag,compact or D.width(ui)<1040.0)
			overview_life(ui,ui.page_container,tag,signed,compact)
		1:
			var card := D.accent_card(ui,ui.page_container,loc(ui,"Контракты и состав","Contracts and roster"),"",accent)
			var rows := UI.bounded_list(card,225 if compact else 360,"ClubRosterRows")
			var ids := {}
			for p in starters: ids[str(p["id"])]=true
			if signed:
				member(ui,rows,World.profile(c,"you"),contract["contract"],ids.has("you"))
			for deal in finance.get("roster",[]):
				var p := World.profile(c,str(deal["id"]))
				if not p.is_empty(): member(ui,rows,p,deal,ids.has(str(deal["id"])))
			for p in starters:
				if bool(p.get("medical_standin",false)):
					rows.add_child(ui._profile_button(str(p["id"]),str(p["name"])+" · "+loc(ui,"Замена","Stand-in"),30,0))
		2:
			var card := D.accent_card(ui,ui.page_container,loc(ui,"Экономика клуба","Club economy"),"",D.GREEN)
			var finance_rows := UI.bounded_list(card,150 if compact else 220,"ClubFinanceRows")
			for pair in [[loc(ui,"Касса","Cash"),"cash"],[loc(ui,"Спонсоры","Sponsors"),"sponsor"],[loc(ui,"Призовые","Prizes"),"prizes"],[loc(ui,"Зарплаты","Wages"),"wages"],[loc(ui,"Расходы","Operations"),"operations"],[loc(ui,"Продажи","Transfer income"),"transfer_in"],[loc(ui,"Покупки","Transfer spending"),"transfer_out"]]:
				line(ui,finance_rows,"%s  ·  $%d"%[pair[0],int(finance.get(pair[1],0))],D.WHITE,14)
			line(ui,card,loc(ui,"Зарплаты в день: $%d","Daily payroll: $%d")%Market.wage_bill(c,tag),D.GOLD)
			var feed := D.accent_card(ui,ui.page_container,loc(ui,"Последние трансферы","Recent transfers"),"",D.VIOLET)
			var transfer_rows := UI.bounded_list(feed,105 if compact else 220,"ClubTransferRows")
			var count := 0
			for e in Market.state(c)["news"]:
				if tag not in [str(e.get("from","")),str(e.get("to",""))]: continue
				var p := World.profile(c,str(e.get("id","")))
				var transfer := HBoxContainer.new()
				transfer_rows.add_child(transfer)
				transfer.add_child(ui._nickname_button(str(e.get("id","")),str(p.get("name",e.get("id",""))),14,D.WHITE))
				line(ui,transfer,"%s → %s · $%d"%[e.get("from",""),e.get("to",""),e.get("fee",0)],D.WHITE)
				count+=1
			if count==0: line(ui,transfer_rows,loc(ui,"Трансферов пока нет","No transfers yet"))
		3:
			var card := D.accent_card(ui,ui.page_container,loc(ui,"Турнирная история","Tournament history"),"",D.GOLD)
			events(ui,UI.bounded_list(card,230 if compact else 380,"ClubHistoryRows"),tag,true)
		4:
			var card := D.accent_card(ui,ui.page_container,loc(ui,"Рейтинг клубов","Club rankings"),"",D.CYAN)
			var page_size := 4 if compact else 8
			var pages := maxi(1,ceili(float(rankings.size())/page_size))
			var current := clampi(int(ui.get_meta("club_ranking_page",0)),0,pages-1)
			for club in rankings.slice(current*page_size,(current+1)*page_size):
				var brand := TeamBackdrops.surface(card,str(club["tag"]),4)
				var row := D.row(brand,true,8)
				row.add_child(Art.view(Art.logo(str(club["tag"])),Vector2(34,34)))
				var b: Button = ui._button("#%d  %s · %s"%[club["rank"],club["name"],club["tier"]],Callable(ui,"_open_club_page").bind(str(club["tag"])),false)
				b.size_flags_horizontal=Control.SIZE_EXPAND_FILL
				TeamBackdrops.button(b,str(club["tag"]))
				row.add_child(b)
				line(ui,row,str(club["points"]),D.CYAN)
			var nav := D.row(card,true)
			var prev: Button = ui._button("‹",func(): ui.set_meta("club_ranking_page",current-1); ui._show_page("CLUBS"),false)
			prev.disabled=current==0
			nav.add_child(prev)
			line(ui,nav,"%d / %d"%[current+1,pages])
			var next: Button = ui._button("›",func(): ui.set_meta("club_ranking_page",current+1); ui._show_page("CLUBS"),false)
			next.disabled=current>=pages-1
			nav.add_child(next)
		5:
			load("res://scripts/amateur_hub_ui.gd").build_team_life(ui,ui.page_container,tag,signed)

static func member(ui,parent: Control,p: Dictionary,deal: Dictionary,starter: bool) -> void:
	if p.is_empty(): return
	var row := D.row(parent,D.width(ui)>=660,8)
	row.add_child(ui._profile_button(str(p["id"]),str(p["name"]),34,130))
	var details := D.column(row)
	line(ui,details,"%s · %s"%[loc(ui,"Основа","Starter") if starter else loc(ui,"Резерв","Reserve"),ui._t(str(deal.get("role",p.get("preferred_role",""))))],D.CYAN if starter else D.VIOLET)
	line(ui,details,"%d ELO · %.1f OVR · $%d / %s · %s %d"%[int(p.get("elo",0)),Attributes.overall(Attributes.ensure(p.duplicate(true))),int(deal.get("daily",0))*7,loc(ui,"нед.","week"),loc(ui,"до дня","until day"),int(deal.get("end",0))],D.WHITE)

static func events(ui,parent: Control,tag: String,archive: bool,preview: bool=false) -> void:
	var state := Cups.state(ui.career)
	var count := 0
	var today := int(ui.career.get("day",1))
	for offset in range(15):
		var day := today+offset
		if day<=int(state["last_day"]): continue
		var fixture := Cups.Activity.regular_fixture(ui.career,day,tag)
		if fixture.is_empty(): continue
		var weekdays := ["Пн","Вт","Ср","Чт","Пт","Сб","Вс"] if ui.ui_language=="ru" else ["Mon","Tue","Wed","Thu","Fri","Sat","Sun"]
		line(ui,parent,loc(ui,"Ближайший тур: %s · день %d · 18:00 · %s","Next round: %s · day %d · 18:00 · %s")%[weekdays[Cups.Activity.weekday(day)],day,str(fixture["opponent"])],D.CYAN)
		count+=1
		if preview: return
		break
	for e in state["events"]:
		if tag not in e.get("teams",[]): continue
		count+=1
		line(ui,parent,"%s #%d · %s %d"%[e["name"],e["edition"],loc(ui,"День","Day"),e["start"]],D.WHITE)
		if preview: return
		for m in e.get("matches",[]):
			if tag in [str(m.get("a","")),str(m.get("b",""))]:
				line(ui,parent,"%s %d:%d %s"%[m["a"],m["a_maps"],m["b_maps"],m["b"]],D.GREEN if (str(m["a"])==tag and int(m["a_maps"])>int(m["b_maps"])) or (str(m["b"])==tag and int(m["b_maps"])>int(m["a_maps"])) else D.RED)
	if archive:
		for e in state["archive"]:
			if str(e.get("champion",""))!=tag: continue
			count+=1
			line(ui,parent,loc(ui,"Чемпион · %s #%d","Champion · %s #%d")%[e["name"],e["edition"]],D.GOLD)
	if count==0: line(ui,parent,loc(ui,"Пока нет турнирных записей","No tournament records yet"))
