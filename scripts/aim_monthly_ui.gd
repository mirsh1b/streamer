extends RefCounted
const Monthly = preload("res://scripts/aim_monthly.gd")
const Dates = preload("res://scripts/career_dates.gd")
const Assets = preload("res://scripts/visual_assets.gd")
const ORANGE := Color("#ff942b")
const GOLD := Color("#f9cd76")
const SILVER := Color("#b8cce8")
const BRONZE := Color("#dc9c74")
const WHITE := Color("#edf1f8")
const MUTED := Color("#9ba6b7")
const VIOLET := Color("#aa98eb")
const EDGE := Color("#343d4e")
const DARK := Color("#151b26")
const GREEN := Color("#79d7a2")

static func loc(ui,en: String,ru: String) -> String:
	return ru if ui.ui_language=="ru" else en

static func _ink(rank: int) -> Color:
	return [GOLD,SILVER,BRONZE][rank-1] if rank in [1,2,3] else (ORANGE if rank in [4,5] else MUTED)

static func _navigate(ui,key: String,value: int) -> void:
	ui.set_meta(key,value)
	ui._show_page("AIM")

static func _art(parent: Control, height: int, tight: bool = false) -> void:
	var texture: Texture2D = load("res://assets/aim/monthly_trophy.svg")
	if tight:
		var crop := AtlasTexture.new()
		crop.atlas = texture
		crop.region = Rect2(226,12,268,252)
		texture = crop
	var art := Assets.view(texture,Vector2(0,height))
	art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	art.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(art)

static func build(ui,page: Control) -> void:
	var skin: Script = load("res://scripts/aim_hub_ui.gd")
	var s := Monthly.state(ui.career)
	var active: Dictionary = s["active"]
	var sections: Array = [loc(ui,"CURRENT MONTH","ТЕКУЩИЙ МЕСЯЦ"),loc(ui,"PRIZES & RULES","ПРИЗЫ И ПРАВИЛА"),loc(ui,"ARCHIVE & PROGRESS","АРХИВ И ПРОГРЕСС")]
	var selected := clampi(int(ui.get_meta("aim_monthly_view",0)),0,2)
	if selected==2:
		var title: HBoxContainer = skin.row(page,10)
		var emblem: TextureRect = Assets.view(load("res://assets/aim/monthly_medal_gold.svg"),Vector2(28,28))
		title.add_child(emblem)
		var name_label: Label = skin.fixed_label(loc(ui,"Archive & progress","Архив и прогресс"),24,WHITE)
		name_label.horizontal_alignment=HORIZONTAL_ALIGNMENT_LEFT
		name_label.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
		title.add_child(name_label)
		var subtitle: Label = skin.label(loc(ui,"Completed seasons · Final standings · Career milestones","Завершённые сезоны · Итоговые таблицы · Достижения карьеры"),13,MUTED,true)
		subtitle.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		subtitle.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
		title.add_child(subtitle)
	else:
		skin.heading(page,loc(ui,"MONTHLY LADDER","ЛАДДЕР МЕСЯЦА"),loc(ui,"Monthly ranked AIM duels · Top 5 receive in-game cash","Рейтинг AIM-дуэлей за месяц · Топ-5 получают призовые"),"CHART")
	var tabs: HBoxContainer = skin.row(page,7)
	for i in range(sections.size()):
		var button: Button = skin.action(tabs,str(sections[i]),_navigate.bind(ui,"aim_monthly_view",i),false,selected==i,35)
		button.name = "AimMonthlyView%d"%i
	match selected:
		1: _rules(ui,page,skin,active,s)
		2: _archive(ui,page,skin,s)
		_: _current(ui,page,skin,active,s)

static func _current(ui,page: Control,skin: Script,active: Dictionary,s: Dictionary) -> void:
	var ranks := Monthly.standings(active)
	var own := Monthly.own_rank(ranks)
	var days := maxi(0,int(active["end"])-int(ui.career.get("day",1))+1)
	var metrics: HBoxContainer = skin.row(page,7)
	skin.metric(metrics,loc(ui,"Current month","Текущий месяц"),Dates.month_title(int(active["start"]),ui.ui_language),ORANGE)
	skin.metric(metrics,loc(ui,"Ranked players","Участники"),str(ranks.size()))
	skin.metric(metrics,loc(ui,"Ranked duels","Дуэли"),str(int(active["matches"])))
	skin.metric(metrics,loc(ui,"Days remaining","Дней до конца"),str(days),ORANGE)
	if int(active["tracked_from"])>int(active["start"]):
		var note: Label = skin.label(loc(ui,"This save started monthly tracking on day %d. Earlier duels are not reconstructed.","В этом сохранении учёт начался с игрового дня %d. Более ранние дуэли не восстанавливаются.")%int(active["tracked_from"]),12,MUTED,true)
		page.add_child(note)
	var wide: bool = ui.get_viewport_rect().size.x>=1060.0
	var content: Control = skin.row(page,10) if wide else skin.column(page,8)
	var board: VBoxContainer = skin.panel(content,loc(ui,"MONTH STANDINGS","ТАБЛИЦА МЕСЯЦА"),EDGE,DARK,8)
	board.name = "AimMonthlyTable"
	board.get_parent().size_flags_stretch_ratio = 2.15
	_table(ui,board,skin,ranks,"aim_monthly_page",false,int(active["start"]))
	var side: VBoxContainer = skin.column(content,8)
	var prizes: VBoxContainer = skin.panel(side,loc(ui,"MONTHLY PRIZE POOL","ПРИЗОВОЙ ФОНД"),ORANGE,DARK,8)
	_prize_panel(ui,prizes,skin,days,int(active["end"])-int(active["start"])+1)
	var personal: VBoxContainer = skin.panel(side,loc(ui,"YOUR MONTH","ТВОЙ МЕСЯЦ"),EDGE,DARK,8)
	_personal(ui,personal,skin,ranks,own,int(s["earned"].get("you",0)))

static func _prize_panel(ui,parent: Control,skin: Script,days: int,total: int) -> void:
	parent.add_theme_constant_override("separation",5)
	var summary: HBoxContainer = skin.row(parent,8)
	var fund: Label = skin.fixed_label("$%d"%Monthly.FUND,34,GOLD,112)
	summary.add_child(fund)
	var caption: Label = skin.label(loc(ui,"TOTAL FUND  /  5 WINNING PLACES","ОБЩИЙ ФОНД  /  5 ПРИЗОВЫХ МЕСТ"),12,MUTED,true)
	caption.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	caption.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	summary.add_child(caption)
	var body: HBoxContainer = skin.row(parent,8)
	var places: VBoxContainer = skin.column(body,4)
	places.size_flags_stretch_ratio = 1.65
	for i in range(Monthly.PRIZES.size()):
		var color := _ink(i+1)
		var frame: VBoxContainer = skin.panel(places,"",color.darkened(0.55),DARK.lerp(color,0.07),3)
		var r: HBoxContainer = skin.row(frame,5)
		var rank: Label = skin.fixed_label("%02d"%(i+1),14,color,30)
		r.add_child(rank)
		skin.rank_style(rank,i+1,color)
		var title: Label = skin.label(loc(ui,"Place %d","%d место")%(i+1),14,WHITE)
		title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		r.add_child(title)
		var value: Label = skin.fixed_label("$%d"%Monthly.PRIZES[i],17,color,68)
		r.add_child(value)
		value.mouse_filter=Control.MOUSE_FILTER_STOP
		value.tooltip_text=loc(ui,"%.1f%% of prize pool","%.1f%% призового фонда")%(100.0*float(Monthly.PRIZES[i])/float(maxi(1,Monthly.FUND)))
	var picture: VBoxContainer = skin.column(body,0)
	picture.size_flags_stretch_ratio = 1.0
	_art(picture,172,true)
	skin.line(parent,loc(ui,"Days left","Осталось дней"),"%d / %d"%[days,total],ORANGE)
	var time_bar: ProgressBar = skin.meter(parent,float(days),float(total),6)
	time_bar.add_theme_stylebox_override("fill",skin.surface(GOLD,GOLD,0))
	time_bar.mouse_filter=Control.MOUSE_FILTER_STOP
	time_bar.tooltip_text=loc(ui,"%d calendar days elapsed","Прошло календарных дней: %d")%maxi(0,total-days)

static func _personal(ui,parent: Control,skin: Script,ranks: Array,own: int,earned: int) -> void:
	var data: Dictionary = ranks[own-1] if own>0 else {"elo":0,"played":0,"wins":0}
	parent.add_theme_constant_override("separation",4)
	var stats: HBoxContainer = skin.row(parent,6)
	for spec in [[loc(ui,"Rank","Место"),"#%d"%own if own>0 else "—",ORANGE],[loc(ui,"Month Elo","Elo месяца"),str(int(data["elo"])),WHITE],[loc(ui,"Duels","Дуэли"),str(int(data["played"])),WHITE]]:
		var tile: VBoxContainer = skin.panel(stats,"",EDGE,Color("#202737"),3)
		tile.add_theme_constant_override("separation",1)
		var caption: Label = skin.label(str(spec[0]),12,MUTED,true)
		caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		tile.add_child(caption)
		var value: Label = skin.strong_label(str(spec[1]),22,spec[2])
		value.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		tile.add_child(value)
	if int(data["played"])>0:
		skin.line(parent,loc(ui,"Win rate · W / L","Винрейт · В / П"),"%s · %d / %d"%[skin.winrate(int(data["wins"]),int(data["played"])),int(data["wins"]),int(data["played"])-int(data["wins"])])
	skin.result_ribbon(parent,int(data["wins"]),maxi(0,int(data["played"])-int(data["wins"])),4)
	skin.line(parent,loc(ui,"Projected / career prizes","Текущий приз / заработано"),"$%d  /  $%d"%[Monthly.prize(own),earned],GOLD)
	if own==0:
		parent.add_child(skin.label(loc(ui,"Play a ranked duel to enter the ladder.","Сыграй рейтинговую дуэль, чтобы получить место."),12,MUTED,true))

static func _width(ui,base: float,closed: bool) -> float:
	var factor := clampf(ui.get_viewport_rect().size.x/1080.0,1.0,1.85)
	return base*(clampf(ui.get_viewport_rect().size.x/1280.0,1.0,1.40) if closed else factor)

static func _cell(ui,skin: Script,parent: Control,value: String,width: float,color: Color,closed: bool,expand: bool=false) -> Label:
	var cell: Label = skin.cell(parent,value,_width(ui,width,closed),color,expand)
	if not expand: cell.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return cell

static func _table(ui,board: Control,skin: Script,ranks: Array,key: String,closed: bool,start: int,archive: Dictionary = {}) -> void:
	board.add_theme_constant_override("separation",4)
	var header: VBoxContainer = skin.panel(board,"",EDGE,Color("#101620"),2 if closed else 3)
	var hr: HBoxContainer = skin.row(header,5)
	for spec in [["#",30],[loc(ui,"Player","Игрок"),80],["Elo",60],[loc(ui,"Duels","Матчи"),48],["W/L",56],["WR",55],[loc(ui,"Prize","Приз"),58]]:
		_cell(ui,skin,hr,str(spec[0]),float(spec[1]),MUTED,closed,str(spec[0])==loc(ui,"Player","Игрок"))
	var count := ranks.size()
	var height: int = ui.get_window().size.y
	var page_size := clampi(4+floori(float(height-720)/130.0),4,6) if closed else clampi(5+floori(float(height-720)/80.0),4,9)
	var pages := maxi(1,ceili(float(count)/float(page_size)))
	var current := clampi(int(ui.get_meta(key,0)),0,pages-1)
	ui.set_meta(key,current)
	var first := current*page_size
	var last := mini(count,(current+1)*page_size)
	for i in range(first,last):
		_table_row(ui,board,skin,ranks[i],i+1,closed,start,archive)
	var own := Monthly.own_rank(ranks)
	if own==0 and not closed:
		_table_row(ui,board,skin,{"id":"you","name":str(ui.career.get("player_name","PLAYER")),"elo":0,"played":0,"wins":0,"losses":0},0,false,start)
	elif own>0 and (own<=first or own>last):
		_table_row(ui,board,skin,ranks[own-1],own,closed,start,archive)
	if count==0:
		board.add_child(skin.label(loc(ui,"No ranked duels recorded this month.","За этот месяц пока нет рейтинговых дуэлей."),14,MUTED,true))
	var pager: HBoxContainer = skin.row(board,5)
	var prev: Button = skin.action(pager,"‹",_navigate.bind(ui,key,current-1),false,false,32)
	prev.name = "AimMonthlyPrevious"
	prev.disabled = current==0
	pager.add_child(skin.fixed_label("%d / %d"%[current+1,pages],13,MUTED,62))
	var next: Button = skin.action(pager,"›",_navigate.bind(ui,key,current+1),false,false,32)
	next.name = "AimMonthlyNext"
	next.disabled = current>=pages-1
	if own>0:
		var mine: Button = skin.action(pager,loc(ui,"My rank","Моё место"),_navigate.bind(ui,key,floori(float(own-1)/page_size)),false,false,32)
		mine.name = "AimMonthlyMyRank"
		mine.disabled = own>first and own<=last
	if not closed and own>5 and ranks.size()>=5:
		skin.line(board,loc(ui,"Elo to match #5","Elo до 5-го места"),str(maxi(0,int(ranks[4]["elo"])-int(ranks[own-1]["elo"]))),ORANGE)
	board.add_child(skin.label(loc(ui,"Archived standings · Read only","Архивная таблица · Только просмотр") if closed else loc(ui,"Ranked duels only · Elo, win rate, then matches break ties","Только рейтинговые дуэли · При равенстве Elo — процент побед, затем число дуэлей"),12,MUTED,true))

static func _table_row(ui,board: Control,skin: Script,data: Dictionary,rank: int,closed: bool,start: int,archive: Dictionary = {}) -> void:
	var own := str(data["id"])=="you"
	var color := _ink(rank)
	var frame: VBoxContainer = skin.panel(board,"",ORANGE if own else (color.darkened(0.55) if rank in [1,2,3,4,5] else EDGE),Color("#33271d") if own else DARK.lerp(color,0.10 if rank in [1,2,3,4,5] else 0.02),2 if closed else 3)
	var r: HBoxContainer = skin.row(frame,5)
	var rank_label := _cell(ui,skin,r,str(rank) if rank>0 else "—",30,ORANGE if own else color,closed)
	skin.rank_style(rank_label,rank,ORANGE if own else color,own)
	var person: HBoxContainer = skin.row(r,4)
	person.custom_minimum_size.x = _width(ui,80,closed)
	skin.avatar(person,ui,str(data["id"]),28 if closed else 24)
	var link: Button = skin.profile_link(ui,person,str(data["id"]),str(data["name"]),14,ORANGE if own else WHITE)
	link.tooltip_text += " · %s"%loc(ui,"Monthly ranking","Рейтинг месяца")
	var elo_label := _cell(ui,skin,r,str(int(data["elo"])),60,ORANGE if own else color if rank in [1,2,3,4,5] else WHITE,closed)
	elo_label.add_theme_font_size_override("font_size",15)
	_cell(ui,skin,r,str(int(data["played"])),48,WHITE,closed)
	_cell(ui,skin,r,"%d / %d"%[int(data["wins"]),int(data["losses"])],56,WHITE,closed)
	_cell(ui,skin,r,skin.winrate(int(data["wins"]),int(data["played"])),55,WHITE,closed)
	var prize := Monthly.archived_prize(archive,rank) if closed and not archive.is_empty() else Monthly.prize(rank)
	var waiting: bool = closed and Monthly.state(ui.career)["pending"].has("%d:%s"%[start,str(data["id"])])
	var prize_label: Label = _cell(ui,skin,r,("$%d"%prize) if prize>0 else "—",58,MUTED if waiting or prize==0 else color,closed)
	if waiting: prize_label.tooltip_text = loc(ui,"Payment pending","Выплата ожидается")

static func _rules(ui,page: Control,skin: Script,active: Dictionary,s: Dictionary) -> void:
	var wide: bool = ui.get_viewport_rect().size.x>=1060.0
	var content: Control = skin.row(page,10) if wide else skin.column(page,8)
	var rules: VBoxContainer = skin.panel(content,loc(ui,"MONTHLY RULES","ПРАВИЛА МЕСЯЦА"),EDGE,DARK,12)
	var specs := [
		[loc(ui,"01 / Real competition","01 / Реальные дуэли"),loc(ui,"Every completed ranked map counts. Cups, cash and friendly duels do not count.","Засчитываются все завершённые рейтинговые карты. Кубки, денежные и товарищеские дуэли не входят.")],
		[loc(ui,"02 / Separate Elo","02 / Отдельный Elo"),loc(ui,"All players start the month at 0. The same match result updates both participants using monthly Elo (K=32).","Все начинают месяц с 0. Результат одной дуэли меняет Elo обоих участников по формуле месяца (K=32).")],
		[loc(ui,"03 / Ranking order","03 / Порядок мест"),loc(ui,"Elo first, then exact win rate, then games played. The final tie is resolved by a stable player ID.","Сначала Elo, затем точный винрейт и количество дуэлей. Полное равенство разрешается по стабильному ID игрока.")],
		[loc(ui,"04 / Automatic rewards","04 / Автоматические выплаты"),loc(ui,"At midnight on the first day of a new month, prizes are credited automatically to the top five players.","В полночь первого числа нового месяца призовые автоматически поступают на баланс пяти лидеров.")],
		[loc(ui,"05 / New month","05 / Новый месяц"),loc(ui,"Only monthly standings reset. Lifetime AIM Elo and match history are unchanged. All recorded completed months remain in the archive.","Сбрасывается только месячная таблица. Общий AIM Elo и история сохраняются. В архиве сохраняются все записанные завершённые месяцы.")]]
	for spec in specs:
		var box: VBoxContainer = skin.panel(rules,"",EDGE,Color("#202737"),7)
		box.add_child(skin.strong_label(str(spec[0]),15,ORANGE))
		box.add_child(skin.label(str(spec[1]),13,MUTED,true))
	if ui.get_window().size.y>=850:
		var honor: HBoxContainer = skin.row(rules,6)
		for i in range(3):
			var center := CenterContainer.new()
			center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			honor.add_child(center)
			var trophy: Texture2D = load("res://assets/aim/monthly_medal_%s.svg"%["gold","silver","bronze"][i])
			center.add_child(Assets.view(trophy,Vector2(88,88)))
	var right: VBoxContainer = skin.column(content,8)
	var prize: VBoxContainer = skin.panel(right,loc(ui,"REWARDS","НАГРАДЫ"),ORANGE,DARK,8)
	_prize_panel(ui,prize,skin,maxi(0,int(active["end"])-int(ui.career.get("day",1))+1),int(active["end"])-int(active["start"])+1)
	var note: VBoxContainer = skin.panel(right,loc(ui,"MONTHLY PROGRESS","ТВОЙ ПРОГРЕСС"),EDGE,DARK,8)
	var ranks := Monthly.standings(active)
	_personal(ui,note,skin,ranks,Monthly.own_rank(ranks),int(s["earned"].get("you",0)))
	var open: Button = skin.action(right,loc(ui,"OPEN MONTHLY LADDER →","К ЛАДДЕРУ МЕСЯЦА →"),_navigate.bind(ui,"aim_monthly_view",0),true,false,42)
	open.name = "AimMonthlyOpenCurrent"

# Chart draws only completed, recorded seasons. Inactive months are gaps,
# not zero ranks; rank 1 is at the top of a linear rank axis.
class HistoryChart extends Control:
	var entries: Array = []
	var metric_key := "rank"
	var highlight := 0
	var locale := "en"
	var chart_height := 96
	var select_month: Callable
	func _ready() -> void:
		custom_minimum_size = Vector2(0,chart_height)
		mouse_filter = Control.MOUSE_FILTER_STOP
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		tooltip_text = " " # Enable Godot's dynamic tooltip callback.
		resized.connect(queue_redraw)
	func _plot() -> Rect2:
		return Rect2(40,18,maxf(1,size.x-48),maxf(1,size.y-40))
	func _entry_at(at: Vector2) -> Dictionary:
		var area := _plot()
		if entries.is_empty() or at.x<area.position.x or at.x>area.end.x: return {}
		var i := clampi(floori((at.x-area.position.x)/area.size.x*entries.size()),0,entries.size()-1)
		return entries[i]
	func _get_tooltip(at: Vector2) -> String:
		var e := _entry_at(at)
		if e.is_empty(): return ""
		var title := Dates.month_title(int(e["start"]),locale)
		if int(e["rank"])==0: return title+"\n"+("Без рейтинга" if locale=="ru" else "Unranked")
		return "%s\n#%d  ·  %d Elo  ·  %d %s\n%d W / %d L"%[title,int(e["rank"]),int(e["elo"]),int(e["played"]),"дуэлей" if locale=="ru" else "duels",int(e["wins"]),int(e["losses"])]
	func _gui_input(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT:
			var e := _entry_at(event.position)
			if not e.is_empty() and select_month.is_valid():
				select_month.call_deferred(int(e["start"]))
				accept_event()
	func _draw() -> void:
		var font := ThemeDB.fallback_font
		var area := _plot()
		draw_rect(area,Color("#0d1320"))
		var rank_mode := metric_key=="rank"
		var tint := ORANGE if rank_mode else VIOLET
		var ceiling := 1
		for e in entries: ceiling = maxi(ceiling,int(e.get(metric_key,0)))
		if not rank_mode: ceiling = maxi(5,ceili(float(ceiling)/5.0)*5)
		var step := area.size.x/float(maxi(1,entries.size()))
		for i in range(3):
			var y := area.position.y+area.size.y*float(i)/2.0
			draw_line(Vector2(area.position.x,y),Vector2(area.end.x,y),EDGE,1.0,true)
			var tick := roundi(lerpf(1.0,float(ceiling),float(i)/2.0)) if rank_mode else roundi(float(ceiling)*(1.0-float(i)/2.0))
			if rank_mode and ceiling<=2 and i==1: continue
			if rank_mode and ceiling==1 and i>0: continue
			draw_string(font,Vector2(2,y+4),("#" if rank_mode else "")+str(tick),HORIZONTAL_ALIGNMENT_LEFT,-1,11,MUTED)
		var previous := Vector2.ZERO
		var linked := false
		var previous_start := 0
		for i in range(entries.size()):
			var e: Dictionary = entries[i]
			var x := area.position.x+step*(float(i)+0.5)
			var date := Dates.date(int(e["start"]))
			var caption := "%02d/%02d"%[int(date["month"]),int(date["year"])%100]
			var active := int(e["start"])==highlight
			if active:
				draw_rect(Rect2(x-step/2.0+2,area.position.y-5,step-4,area.size.y+9),Color(tint,0.09))
				draw_line(Vector2(x,area.position.y),Vector2(x,area.end.y),Color(tint,0.35),1.0,true)
			var caption_width := font.get_string_size(caption,HORIZONTAL_ALIGNMENT_LEFT,-1,11).x
			draw_string(font,Vector2(x-caption_width/2.0,size.y-4),caption,HORIZONTAL_ALIGNMENT_LEFT,-1,11,WHITE if active else MUTED)
			if int(e["rank"])==0 and metric_key!="played":
				linked=false
				draw_string(font,Vector2(x-5,area.end.y-4),"—",HORIZONTAL_ALIGNMENT_LEFT,-1,12,MUTED)
				continue
			var value := int(e[metric_key])
			var fraction := float(value-1)/float(maxi(1,ceiling-1)) if rank_mode else 1.0-float(value)/float(ceiling)
			var point := Vector2(x,area.position.y+area.size.y*fraction)
			if linked and rank_mode and Dates.month_bounds(previous_start).y+1==int(e["start"]):
				draw_colored_polygon(PackedVector2Array([previous,point,Vector2(point.x,area.end.y),Vector2(previous.x,area.end.y)]),Color(tint,0.10))
				draw_line(previous,point,tint,2.4,true)
			if not rank_mode and value>0:
				var w := clampf(step*0.52,6.0,28.0)
				var h := area.end.y-point.y
				draw_rect(Rect2(x-w/2.0,point.y,w,h),Color(tint,0.38))
				draw_rect(Rect2(x-w/2.0,point.y,w,minf(3.0,h)),tint)
			if rank_mode or value>0:
				draw_circle(point,5.0,Color(tint,0.24))
				draw_circle(point,3.0,tint)
			else: draw_line(point-Vector2(4,0),point+Vector2(4,0),Color(tint,0.65),1.5,true)
			if active: draw_arc(point,7,0,TAU,24,WHITE,1.5,true)
			var number := ("#" if rank_mode else "")+str(value)
			var number_width := font.get_string_size(number,HORIZONTAL_ALIGNMENT_LEFT,-1,11).x
			var offset := 14.0 if point.y<30 else -8.0
			draw_string(font,Vector2(clampf(x-number_width/2.0,32,size.x-number_width-1),point.y+offset),number,HORIZONTAL_ALIGNMENT_LEFT,-1,11,WHITE)
			previous=point
			previous_start=int(e["start"])
			linked=true

static func _archive_metric(skin: Script,parent: Control,title: String,value: String,tint: Color = WHITE) -> void:
	var tile: VBoxContainer = skin.panel(parent,"",EDGE.lerp(tint,0.22),Color("#202737").lerp(tint,0.045),3)
	tile.add_theme_constant_override("separation",1)
	var caption: Label = skin.label(title,12,MUTED,true)
	caption.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	tile.add_child(caption)
	var number: Label = skin.strong_label(value,21,tint)
	number.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	tile.add_child(number)

static func _archive_inline_metric(skin: Script,parent: Control,title: String,value: String,tint: Color) -> void:
	var tile: VBoxContainer = skin.panel(parent,"",EDGE.lerp(tint,0.22),Color("#202737").lerp(tint,0.045),4)
	var line_row: HBoxContainer = skin.row(tile,4)
	var caption: Label = skin.label(title,12,MUTED,true)
	caption.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	caption.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	line_row.add_child(caption)
	line_row.add_child(skin.fixed_label(value,18,tint))

static func _select_month(ui,start: int) -> void:
	ui.set_meta("aim_monthly_archive_start",start)
	ui.set_meta("aim_monthly_archive_page",0)
	ui._show_page("AIM")

static func _archive(ui,page: Control,skin: Script,s: Dictionary) -> void:
	var archives: Array = s["archives"]
	if archives.is_empty():
		var empty: VBoxContainer = skin.panel(page,loc(ui,"NO COMPLETED MONTHS","НЕТ ЗАВЕРШЁННЫХ МЕСЯЦЕВ"),EDGE,DARK,12)
		_art(empty,152)
		empty.add_child(skin.label(loc(ui,"All completed months and your progress will appear here. No historical results are invented.","Здесь будут все завершённые месяцы и твой прогресс. Прошлые результаты не выдумываются."),15,MUTED,true))
		return
	var index := 0
	var wanted := int(ui.get_meta("aim_monthly_archive_start",0))
	for i in range(archives.size()):
		if int(archives[i]["start"])==wanted: index=i; break
	var selected: Dictionary = archives[index]
	var start := int(selected["start"])
	var stats := Monthly.progress(s)
	var timeline: VBoxContainer = skin.panel(page,"",EDGE,DARK,4)
	var strip: HBoxContainer = skin.row(timeline,6)
	var navigation: VBoxContainer = skin.column(strip,4)
	navigation.custom_minimum_size.x=246
	navigation.size_flags_stretch_ratio=1.0
	var controls: HBoxContainer = skin.row(navigation,4)
	var older: Button = skin.action(controls,"‹",_select_month.bind(ui,int(archives[mini(index+1,archives.size()-1)]["start"])),false,false,34)
	older.name="AimArchiveOlder"
	older.size_flags_horizontal=Control.SIZE_SHRINK_BEGIN
	older.custom_minimum_size.x=38
	older.disabled=index>=archives.size()-1
	older.tooltip_text=loc(ui,"Previous month","Предыдущий месяц")
	var picker := OptionButton.new()
	picker.name = "AimMonthlyArchiveSelect"
	picker.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for month in archives:
		picker.add_item(Dates.month_title(int(month["start"]),ui.ui_language))
	picker.select(index)
	picker.item_selected.connect(func(i: int): _select_month(ui,int(archives[i]["start"])))
	controls.add_child(picker)
	var newer: Button = skin.action(controls,"›",_select_month.bind(ui,int(archives[maxi(index-1,0)]["start"])),false,false,34)
	newer.name="AimArchiveNewer"
	newer.size_flags_horizontal=Control.SIZE_SHRINK_BEGIN
	newer.custom_minimum_size.x=38
	newer.disabled=index==0
	newer.tooltip_text=loc(ui,"Next month","Следующий месяц")
	var view_row: HBoxContainer = skin.row(navigation,4)
	view_row.add_child(skin.fixed_label(loc(ui,"%d / %d months","%d / %d мес.")%[archives.size()-index,archives.size()],12,MUTED,98))
	var table_view := int(ui.get_meta("aim_monthly_archive_table",1))==1
	var toggle: Button = skin.action(view_row,loc(ui,"PODIUM","ПОДИУМ") if table_view else loc(ui,"FINAL TABLE","ТАБЛИЦА"),_navigate.bind(ui,"aim_monthly_archive_table",int(not table_view)),false,false,29)
	toggle.name = "AimMonthlyArchiveToggle"
	toggle.tooltip_text=loc(ui,"Show podium and prizes","Открыть подиум и призовые") if table_view else loc(ui,"Show final standings","Открыть итоговую таблицу")
	toggle.custom_minimum_size.x=120
	var count := 4 if ui.get_viewport_rect().size.x>=1500 else 3
	var first := clampi(index-1,0,maxi(0,archives.size()-count))
	for i in range(first,mini(archives.size(),first+count)):
		var month: Dictionary = archives[i]
		var own := Monthly.personal_month(month)
		var rows: Array = month["rows"]
		var champion := str(rows[0]["name"]) if not rows.is_empty() else "—"
		var card: VBoxContainer = skin.panel(strip,"",ORANGE if i==index else EDGE,Color("#33271d") if i==index else Color("#202737"),4)
		card.add_theme_constant_override("separation",2)
		var pick: Button = skin.action(card,("◆  " if i==index else "")+Dates.month_title(int(month["start"]),ui.ui_language),_select_month.bind(ui,int(month["start"])),false,i==index,29)
		var card_skin: StyleBoxFlat = skin.surface(Color("#372b21") if i==index else Color("#202737"),GOLD if i==index else EDGE,4)
		card_skin.border_width_bottom=2 if i==index else 1
		card_skin.border_width_top=2 if i==index else 1
		card_skin.shadow_color=Color(GOLD,0.13) if i==index else Color.TRANSPARENT
		card_skin.shadow_size=4 if i==index else 0
		card.get_parent().add_theme_stylebox_override("panel",card_skin)
		pick.name = "AimArchiveMonth%d"%i
		var card_info: HBoxContainer = skin.row(card,5)
		if not rows.is_empty(): skin.avatar(card_info,ui,str(rows[0]["id"]),32)
		var names: VBoxContainer = skin.column(card_info,0)
		names.add_child(skin.label(loc(ui,"CHAMPION","ЧЕМПИОН"),10,MUTED))
		names.add_child(skin.label(champion,14,GOLD))
		var place: VBoxContainer = skin.column(card_info,0)
		place.add_child(skin.label(loc(ui,"YOUR RANK","ТВОЁ МЕСТО"),10,MUTED))
		var pos: Label = skin.strong_label("#%d"%int(own["rank"]) if int(own["rank"])>0 else "—",17,ORANGE)
		place.add_child(pos)
		card.tooltip_text=loc(ui,"Winner / your place","Победитель / твоё место")+" · %d / $%d"%[rows.size(),int(month["fund"])]
		pick.tooltip_text=Dates.month_title(int(month["start"]),ui.ui_language)+"\n"+loc(ui,"%d players · %d duels · $%d fund","%d игроков · %d дуэлей · фонд $%d")%[rows.size(),int(month["matches"]),int(month["fund"])]
	var content: Control = skin.row(page,9) if ui.get_viewport_rect().size.x>=1060 else skin.column(page,8)
	var left: VBoxContainer = skin.column(content,7)
	left.size_flags_stretch_ratio=1.5
	var ranks: Array = selected["rows"]
	var summary: VBoxContainer = skin.panel(left,"",EDGE,Color("#202737"),5)
	summary.name="AimArchiveSeasonSummary"
	summary.get_parent().visible=true
	var summary_skin: StyleBoxFlat = skin.surface(Color("#25242b"),GOLD.darkened(0.52),5)
	summary_skin.border_width_left=3
	summary.get_parent().add_theme_stylebox_override("panel",summary_skin)
	var info: HBoxContainer = skin.row(summary,7)
	var icon: TextureRect = Assets.view(load("res://assets/aim/monthly_medal_gold.svg"),Vector2(42,42))
	info.add_child(icon)
	if not ranks.is_empty():
		skin.avatar(info,ui,str(ranks[0]["id"]),32)
		var winner: VBoxContainer = skin.column(info,0)
		winner.size_flags_stretch_ratio=0.85
		winner.add_child(skin.label(loc(ui,"CHAMPION","ЧЕМПИОН"),11,GOLD))
		skin.profile_link(ui,winner,str(ranks[0]["id"]),str(ranks[0]["name"]),15,GOLD)
	var totals: VBoxContainer = skin.column(info,1)
	totals.size_flags_stretch_ratio=1.6
	totals.add_child(skin.strong_label(loc(ui,"%d players  ·  %d duels","%d игроков  ·  %d дуэлей")%[ranks.size(),int(selected["matches"])],13,WHITE,true))
	var closed_text := loc(ui,"Month completed","Месяц завершён")
	if selected.has("closed_day"):
		var closed := Dates.date(int(selected["closed_day"]))
		closed_text += "  ·  %02d.%02d.%04d"%[int(closed["day"]),int(closed["month"]),int(closed["year"])]
	totals.add_child(skin.label(closed_text,11,GREEN))
	var fund: VBoxContainer = skin.column(info,0)
	fund.size_flags_stretch_ratio=0.7
	fund.add_child(skin.label(loc(ui,"PRIZE POOL","ПРИЗОВОЙ ФОНД"),10,MUTED))
	fund.add_child(skin.strong_label("$%d"%int(selected["fund"]),21,GOLD))
	if table_view:
		var board: VBoxContainer = skin.panel(left,loc(ui,"FINAL STANDINGS","ИТОГОВАЯ ТАБЛИЦА")+" / "+Dates.month_title(start,ui.ui_language),EDGE,DARK,7)
		board.name="AimMonthlyArchiveTable"
		_table(ui,board,skin,ranks,"aim_monthly_archive_page",true,start,selected)
	else:
		_podium(ui,left,skin,s,selected,ranks)
	var side: VBoxContainer = skin.column(content,5)
	if not table_view:
		summary.get_parent().reparent(side,false)
	var trends: VBoxContainer = skin.panel(side,loc(ui,"CAREER PROGRESS","ПРОГРЕСС КАРЬЕРЫ"),EDGE,DARK,5)
	trends.add_theme_constant_override("separation",4)
	var metrics: HBoxContainer = skin.row(trends,5)
	_archive_metric(skin,metrics,loc(ui,"Best rank","Лучшее место"),"#%d"%int(stats["best_rank"]) if int(stats["best_rank"])>0 else "—",ORANGE)
	_archive_metric(skin,metrics,loc(ui,"Top 5 finishes","В топ-5"),str(int(stats["top_five"])))
	_archive_metric(skin,metrics,loc(ui,"Best Elo","Лучший Elo"),str(int(stats["best_elo"])),VIOLET)
	_archive_metric(skin,metrics,loc(ui,"Prize earnings","Призовые"),"$%d"%int(stats["earned"]),GOLD)
	var months: Array = stats["months"]
	var chronological_index := months.size()-1-index
	var begin := maxi(0,mini(chronological_index-2,months.size()-5))
	var points := months.slice(begin,begin+5)
	var graphs: Control = skin.row(trends,6) if ui.get_viewport_rect().size.x>=1150 else skin.column(trends,5)
	var rank_box: VBoxContainer = skin.panel(graphs,"",EDGE,Color("#101620"),4)
	rank_box.add_theme_constant_override("separation",2)
	rank_box.add_child(skin.label(loc(ui,"Rank · lower is better","Место · меньше — лучше"),12,MUTED,true))
	var rank_chart := HistoryChart.new()
	rank_chart.locale=ui.ui_language
	rank_chart.chart_height=96 if table_view else 84
	rank_chart.select_month=func(month_start: int): _select_month(ui,month_start)
	rank_chart.name="AimArchiveRankChart"
	rank_chart.entries=points; rank_chart.highlight=start
	rank_box.add_child(rank_chart)
	var value_box: VBoxContainer = skin.panel(graphs,"",EDGE,Color("#101620"),4)
	value_box.add_theme_constant_override("separation",2)
	var modes: HBoxContainer = skin.row(value_box,4)
	var chart_mode := clampi(int(ui.get_meta("aim_archive_chart",0)),0,1)
	for i in range(2):
		var b: Button = skin.action(modes,["Elo",loc(ui,"Duels","Дуэли")][i],_navigate.bind(ui,"aim_archive_chart",i),false,i==chart_mode,24)
		b.name="AimArchiveChartMode%d"%i
	var value_chart := HistoryChart.new()
	value_chart.locale=ui.ui_language
	value_chart.chart_height=96 if table_view else 84
	value_chart.select_month=func(month_start: int): _select_month(ui,month_start)
	value_chart.name="AimArchiveValueChart"
	value_chart.entries=points; value_chart.highlight=start
	value_chart.metric_key="elo" if chart_mode==0 else "played"
	value_box.add_child(value_chart)
	var personal: VBoxContainer = skin.panel(side,loc(ui,"YOUR MONTH RESULT","ТВОЙ ИТОГ МЕСЯЦА")+" / "+Dates.month_title(start,ui.ui_language),ORANGE,DARK,6)
	personal.add_theme_constant_override("separation",3)
	var own := Monthly.personal_month(selected)
	var rank := int(own["rank"])
	var previous := Monthly.personal_month(archives[index+1]) if index+1<archives.size() else {}
	var own_metrics: HBoxContainer = skin.row(personal,5)
	_archive_metric(skin,own_metrics,loc(ui,"Place","Место"),"#%d"%rank if rank>0 else "—",ORANGE)
	_archive_metric(skin,own_metrics,"Elo",str(int(own["elo"])) if rank>0 else "—",VIOLET)
	_archive_metric(skin,own_metrics,loc(ui,"Duels","Дуэли"),str(int(own["played"])))
	var outcome: HBoxContainer = own_metrics if ui.get_viewport_rect().size.x>=1450.0 else skin.row(personal,5)
	_archive_metric(skin,outcome,loc(ui,"W / L","В / П"),"%d / %d"%[int(own["wins"]),int(own["losses"])],WHITE)
	_archive_metric(skin,outcome,loc(ui,"Win rate","Винрейт"),skin.winrate(int(own["wins"]),int(own["played"])) if int(own["played"])>0 else "—",GREEN if int(own["wins"])>int(own["losses"]) else WHITE)
	if int(own["played"])>0:
		var split: HBoxContainer = skin.row(personal,2)
		for i in range(2):
			var amount := int(own["wins"] if i==0 else own["losses"])
			if amount==0: continue
			var segment := ColorRect.new()
			segment.color = GREEN if i==0 else Color("#d16d78")
			segment.custom_minimum_size.y=5
			segment.size_flags_horizontal=Control.SIZE_EXPAND_FILL
			segment.size_flags_stretch_ratio=float(amount)
			segment.mouse_filter=Control.MOUSE_FILTER_IGNORE
			split.add_child(segment)
	else:
		personal.add_child(skin.label(loc(ui,"No ranked duels this month.","В этом месяце не было рейтинговых дуэлей."),12,MUTED,true))
	var pending: bool = s["pending"].has("%d:you"%start)
	var lower: HBoxContainer = skin.row(personal,5)
	_archive_inline_metric(skin,lower,loc(ui,"Prize pending","Ожидает выплаты") if pending else loc(ui,"Prize received","Получено"),"$%d"%int(own["prize"]),GOLD)
	var delta_text := "—"
	var delta_color := MUTED
	if rank>0 and int(previous.get("rank",0))>0 and int(previous.get("start",0))>0 and Dates.month_bounds(int(previous["start"])).y+1==start:
		var delta := int(previous["rank"])-rank
		delta_text = ("▲  +%d"%delta) if delta>0 else ("▼  %d"%delta if delta<0 else "0")
		delta_color = GREEN if delta>0 else (Color("#ff777d") if delta<0 else MUTED)
	_archive_inline_metric(skin,lower,loc(ui,"Rank change","Изменение места"),delta_text,delta_color)
	personal.tooltip_text=loc(ui,"Career ranked duels / wins: %d / %d","Рейтинговые дуэли / победы за карьеру: %d / %d")%[int(stats["played"]),int(stats["wins"])]
	personal.tooltip_text+="\n"+loc(ui,"Archive is read-only. Unrecorded or deleted months cannot be recovered.","Архив доступен только для просмотра. Месяцы без сохранённых данных и удалённые записи не восстанавливаются.")

# Original vector artwork frames the actual account avatar; the name,
# rank and prize remain normal live UI controls rather than baked pixels.
class HonorPortrait extends Control:
	var portrait: Texture2D
	var ornament: Texture2D
	var rank := 1
	var tint := GOLD
	func _ready() -> void:
		custom_minimum_size=Vector2(0,148 if rank==1 else 128)
		mouse_filter=Control.MOUSE_FILTER_IGNORE
		resized.connect(queue_redraw)
	func _draw() -> void:
		var scale_value := minf(size.x/240.0,size.y/180.0)
		var origin := (size-Vector2(240,180)*scale_value)*0.5
		if portrait!=null:
			draw_texture_rect(portrait,Rect2(origin+Vector2(76,45)*scale_value,Vector2(88,88)*scale_value),false)
		if ornament!=null: draw_texture_rect(ornament,Rect2(origin,Vector2(240,180)*scale_value),false)
		var f := ThemeDB.fallback_font
		var fs := maxi(13,roundi(23*scale_value))
		var n := str(rank)
		var tw := f.get_string_size(n,HORIZONTAL_ALIGNMENT_LEFT,-1,fs).x
		draw_string(f,origin+Vector2(120*scale_value-tw/2.0,156*scale_value),n,HORIZONTAL_ALIGNMENT_LEFT,-1,fs,tint)

static func _podium(ui,parent: Control,skin: Script,s: Dictionary,selected: Dictionary,ranks: Array) -> void:
	var podium: VBoxContainer = skin.panel(parent,loc(ui,"MONTH COMPLETE","МЕСЯЦ ЗАВЕРШЁН")+"  /  "+Dates.month_title(int(selected["start"]),ui.ui_language),ORANGE,DARK,8)
	podium.name = "AimMonthlyArchivePodium"
	podium.add_theme_constant_override("separation",5)
	var outer := podium.get_parent() as PanelContainer
	var backdrop: TextureRect = Assets.view(load("res://assets/aim/archive_stage.svg"),Vector2.ZERO)
	backdrop.stretch_mode=TextureRect.STRETCH_SCALE
	outer.add_child(backdrop)
	outer.move_child(backdrop,0)
	if ranks.is_empty():
		_art(podium,110)
		podium.add_child(skin.label(loc(ui,"No ranked participants. No prizes paid.","Нет участников рейтинга. Призы не выплачивались."),15,MUTED,true))
		return
	var stage: HBoxContainer = skin.row(podium,6)
	stage.name="AimArchiveHonorsStage"
	for rank in [2,1,3]:
		if rank>ranks.size(): continue
		var p: Dictionary = ranks[rank-1]
		var color := _ink(rank)
		var card: VBoxContainer = skin.panel(stage,"",color,Color("#151b26"),5)
		card.add_theme_constant_override("separation",2)
		var base := card.get_parent() as PanelContainer
		base.size_flags_stretch_ratio=1.2 if rank==1 else 1.0
		base.size_flags_vertical=Control.SIZE_SHRINK_END
		var frame: StyleBoxFlat = skin.surface(Color("#1b202b").lerp(color,0.12 if rank==1 else 0.06),color.darkened(0.20),5)
		frame.bg_color.a=0.88
		frame.border_width_top=2
		frame.border_width_bottom=4 if rank==1 else 2
		frame.shadow_color=Color(color,0.25 if rank==1 else 0.10)
		frame.shadow_size=5 if rank==1 else 2
		base.add_theme_stylebox_override("panel",frame)
		var award_title: Label = skin.label(loc(ui,"MONTHLY CHAMPION","ЧЕМПИОН МЕСЯЦА") if rank==1 else loc(ui,"RUNNER-UP","СЕРЕБРО") if rank==2 else loc(ui,"THIRD PLACE","БРОНЗА"),11,color)
		award_title.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
		card.add_child(award_title)
		var portrait := HonorPortrait.new()
		portrait.name="AimArchiveHonor%d"%rank
		portrait.rank=rank
		portrait.tint=color
		portrait.portrait=Assets.account_avatar(ui.career,str(p["id"]))
		portrait.ornament=load("res://assets/aim/archive_frame_%s.svg"%["gold","silver","bronze"][rank-1])
		card.add_child(portrait)
		var link: Button = skin.profile_link(ui,card,str(p["id"]),str(p["name"]),18 if rank==1 else 16,color)
		link.alignment=HORIZONTAL_ALIGNMENT_CENTER
		var amount: Label = skin.strong_label("$%d"%Monthly.archived_prize(selected,rank),27 if rank==1 else 23,color)
		amount.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
		card.add_child(amount)
		var rating: Label = skin.label("%d Elo  ·  %d %s"%[int(p["elo"]),int(p["played"]),loc(ui,"duels","дуэлей")],13,WHITE)
		rating.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
		card.add_child(rating)
		var waiting: bool = s["pending"].has("%d:%s"%[int(selected["start"]),str(p["id"])])
		var status: Label = skin.label(loc(ui,"PAYMENT PENDING","ОЖИДАЕТ ВЫПЛАТЫ") if waiting else loc(ui,"PAID","ВЫПЛАЧЕНО"),11,MUTED if waiting else GREEN)
		status.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
		card.add_child(status)
	for i in range(3,mini(5,ranks.size())):
		var finalist: VBoxContainer = skin.panel(podium,"",EDGE,Color("#202737"),3)
		var line_row: HBoxContainer = skin.row(finalist,6)
		line_row.add_child(skin.fixed_label("#%d"%(i+1),16,ORANGE,32))
		skin.avatar(line_row,ui,str(ranks[i]["id"]),26)
		skin.profile_link(ui,line_row,str(ranks[i]["id"]),str(ranks[i]["name"]),14)
		line_row.add_child(skin.fixed_label("%d Elo · %d %s"%[int(ranks[i]["elo"]),int(ranks[i]["played"]),loc(ui,"duels","дуэлей")],12,MUTED,105))
		var waiting: bool = s["pending"].has("%d:%s"%[int(selected["start"]),str(ranks[i]["id"])])
		line_row.add_child(skin.fixed_label(loc(ui,"PENDING","ОЖИДАЕТ") if waiting else loc(ui,"PAID","ВЫПЛАЧЕНО"),10,MUTED if waiting else GREEN,80))
		line_row.add_child(skin.fixed_label("$%d"%Monthly.archived_prize(selected,i+1),17,GOLD,60))
