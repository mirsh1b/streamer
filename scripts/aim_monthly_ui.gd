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
	var sections: Array = [loc(ui,"CURRENT MONTH","ТЕКУЩИЙ МЕСЯЦ"),loc(ui,"PRIZES & RULES","ПРИЗЫ И ПРАВИЛА"),loc(ui,"RESULTS ARCHIVE","АРХИВ ИТОГОВ")]
	var selected := clampi(int(ui.get_meta("aim_monthly_view",0)),0,2)
	skin.heading(page,loc(ui,"MONTHLY LADDER","ЛАДДЕР МЕСЯЦА"),loc(ui,"A separate ranking for real ranked AIM duels · Top 5 receive in-game cash","Отдельный рейтинг за реальные рейтинговые AIM-дуэли · Топ-5 получают игровые деньги"))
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
		var title: Label = skin.label(loc(ui,"Place %d","%d место")%(i+1),14,WHITE)
		title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		r.add_child(title)
		var value: Label = skin.fixed_label("$%d"%Monthly.PRIZES[i],17,color,68)
		r.add_child(value)
	var picture: VBoxContainer = skin.column(body,0)
	picture.size_flags_stretch_ratio = 1.0
	_art(picture,172,true)
	skin.line(parent,loc(ui,"Season time left","Осталось дней"),"%d / %d"%[days,total],ORANGE)
	skin.meter(parent,float(days),float(total),6)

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
	skin.line(parent,loc(ui,"Projected / career prizes","Текущий приз / заработано"),"$%d  /  $%d"%[Monthly.prize(own),earned],GOLD)
	if own==0:
		parent.add_child(skin.label(loc(ui,"Play a ranked duel to enter the ladder.","Сыграй рейтинговую дуэль, чтобы получить место."),12,MUTED,true))

static func _width(ui,base: float,closed: bool) -> float:
	var factor := clampf(ui.get_viewport_rect().size.x/1080.0,1.0,1.85)
	return base*factor*(1.15 if closed else 1.0)

static func _cell(ui,skin: Script,parent: Control,value: String,width: float,color: Color,closed: bool,expand: bool=false) -> Label:
	var cell: Label = skin.cell(parent,value,_width(ui,width,closed),color,expand)
	if not expand: cell.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return cell

static func _table(ui,board: Control,skin: Script,ranks: Array,key: String,closed: bool,start: int) -> void:
	board.add_theme_constant_override("separation",4)
	var header: VBoxContainer = skin.panel(board,"",EDGE,Color("#101620"),4)
	var hr: HBoxContainer = skin.row(header,5)
	for spec in [["#",30],[loc(ui,"Player","Игрок"),80],["Elo",60],[loc(ui,"Duels","Матчи"),48],["W/L",56],["WR",55],[loc(ui,"Prize","Приз"),58]]:
		_cell(ui,skin,hr,str(spec[0]),float(spec[1]),MUTED,closed,str(spec[0])==loc(ui,"Player","Игрок"))
	var count := ranks.size()
	var height: int = ui.get_window().size.y
	var page_size := clampi(5+floori(float(height-720)/80.0),4,9)
	var pages := maxi(1,ceili(float(count)/float(page_size)))
	var current := clampi(int(ui.get_meta(key,0)),0,pages-1)
	ui.set_meta(key,current)
	var first := current*page_size
	var last := mini(count,(current+1)*page_size)
	for i in range(first,last):
		_table_row(ui,board,skin,ranks[i],i+1,closed,start)
	var own := Monthly.own_rank(ranks)
	if own==0 and not closed:
		_table_row(ui,board,skin,{"id":"you","name":str(ui.career.get("player_name","PLAYER")),"elo":0,"played":0,"wins":0,"losses":0},0,false,start)
	elif own>0 and (own<=first or own>last):
		_table_row(ui,board,skin,ranks[own-1],own,closed,start)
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
	board.add_child(skin.label(loc(ui,"Only ranked maps · Elo, win rate, then matches decide ties","Только рейтинг · При равенстве Elo — винрейт, затем число матчей"),12,MUTED,true))

static func _table_row(ui,board: Control,skin: Script,data: Dictionary,rank: int,closed: bool,start: int) -> void:
	var own := str(data["id"])=="you"
	var color := _ink(rank)
	var frame: VBoxContainer = skin.panel(board,"",ORANGE if own else (color.darkened(0.55) if rank in [1,2,3,4,5] else EDGE),Color("#33271d") if own else DARK.lerp(color,0.10 if rank in [1,2,3,4,5] else 0.02),3)
	var r: HBoxContainer = skin.row(frame,5)
	_cell(ui,skin,r,str(rank) if rank>0 else "—",30,ORANGE if own else color,closed)
	var person: HBoxContainer = skin.row(r,4)
	person.custom_minimum_size.x = _width(ui,80,closed)
	skin.avatar(person,ui,str(data["id"]),24)
	var link: Button = skin.profile_link(ui,person,str(data["id"]),str(data["name"]),14,ORANGE if own else WHITE)
	link.tooltip_text += " · %s"%loc(ui,"Monthly ranking","Рейтинг месяца")
	var elo_label := _cell(ui,skin,r,str(int(data["elo"])),60,ORANGE if own else color if rank in [1,2,3,4,5] else WHITE,closed)
	elo_label.add_theme_font_size_override("font_size",15)
	_cell(ui,skin,r,str(int(data["played"])),48,WHITE,closed)
	_cell(ui,skin,r,"%d / %d"%[int(data["wins"]),int(data["losses"])],56,WHITE,closed)
	_cell(ui,skin,r,skin.winrate(int(data["wins"]),int(data["played"])),55,WHITE,closed)
	var prize := Monthly.prize(rank)
	var waiting: bool = closed and Monthly.state(ui.career)["pending"].has("%d:%s"%[start,str(data["id"])])
	var prize_label: Label = _cell(ui,skin,r,("$%d"%prize) if prize>0 else "—",58,MUTED if waiting or prize==0 else color,closed)
	if waiting: prize_label.tooltip_text = loc(ui,"Payment pending","Выплата ожидается")

static func _rules(ui,page: Control,skin: Script,active: Dictionary,s: Dictionary) -> void:
	var wide: bool = ui.get_viewport_rect().size.x>=1060.0
	var content: Control = skin.row(page,10) if wide else skin.column(page,8)
	var rules: VBoxContainer = skin.panel(content,loc(ui,"SEASON FORMAT","ПРАВИЛА СЕЗОНА"),EDGE,DARK,12)
	var specs := [
		[loc(ui,"01 / Real competition","01 / Реальные дуэли"),loc(ui,"Every completed ranked map counts. Cups, cash and friendly duels do not count.","Засчитываются все завершённые рейтинговые карты. Кубки, денежные и товарищеские дуэли не входят.")],
		[loc(ui,"02 / Separate Elo","02 / Отдельный Elo"),loc(ui,"All players start the month at 0. The same match result updates both participants using monthly Elo (K=32).","Все начинают месяц с 0. Результат одной дуэли меняет Elo обоих участников по формуле месяца (K=32).")],
		[loc(ui,"03 / Ranking order","03 / Порядок мест"),loc(ui,"Elo first, then exact win rate, then games played. The final tie is resolved by a stable player ID.","Сначала Elo, затем точный винрейт и количество дуэлей. Полное равенство разрешается по стабильному ID игрока.")],
		[loc(ui,"04 / Automatic rewards","04 / Автоматические выплаты"),loc(ui,"At the first midnight of a new month, the top five are paid to their actual wallets. No need to claim the reward.","В первую полночь нового месяца топ-5 получают деньги на свои реальные игровые балансы. Забрать вручную не нужно.")],
		[loc(ui,"05 / New month","05 / Новый месяц"),loc(ui,"Only monthly standings reset. Lifetime AIM Elo and match history are unchanged. The last 12 completed months remain in the archive.","Сбрасывается только месячная таблица. Общий AIM Elo и история сохраняются. В архиве остаются последние 12 завершённых месяцев.")]]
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
	var note: VBoxContainer = skin.panel(right,loc(ui,"SEASON PROGRESS","ТВОЙ ПРОГРЕСС"),EDGE,DARK,8)
	var ranks := Monthly.standings(active)
	_personal(ui,note,skin,ranks,Monthly.own_rank(ranks),int(s["earned"].get("you",0)))
	var open: Button = skin.action(right,loc(ui,"OPEN MONTHLY LADDER →","К ЛАДДЕРУ МЕСЯЦА →"),_navigate.bind(ui,"aim_monthly_view",0),true,false,42)
	open.name = "AimMonthlyOpenCurrent"

static func _archive(ui,page: Control,skin: Script,s: Dictionary) -> void:
	var archives: Array = s["archives"]
	if archives.is_empty():
		var empty: VBoxContainer = skin.panel(page,loc(ui,"NO COMPLETED SEASONS","СЕЗОНЫ ЕЩЁ НЕ ЗАВЕРШЕНЫ"),EDGE,DARK,12)
		_art(empty,152)
		empty.add_child(skin.label(loc(ui,"The podium and final standings appear here after the first calendar month closes.","Подиум и итоговая таблица появятся здесь после завершения первого календарного месяца."),15,MUTED,true))
		return
	var index := clampi(int(ui.get_meta("aim_monthly_archive",0)),0,archives.size()-1)
	var selected: Dictionary = archives[index]
	var controls: HBoxContainer = skin.row(page,8)
	var picker := OptionButton.new()
	picker.name = "AimMonthlyArchiveSelect"
	picker.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for month in archives:
		picker.add_item(Dates.month_title(int(month["start"]),ui.ui_language))
	picker.select(index)
	picker.item_selected.connect(func(i: int): ui.set_meta("aim_monthly_archive_page",0); _navigate(ui,"aim_monthly_archive",i))
	controls.add_child(picker)
	var toggle: Button = skin.action(controls,loc(ui,"PODIUM / FINAL TABLE","ПОДИУМ / ИТОГОВАЯ ТАБЛИЦА"),_navigate.bind(ui,"aim_monthly_archive_table",1-int(ui.get_meta("aim_monthly_archive_table",0))),false,false,35)
	toggle.name = "AimMonthlyArchiveToggle"
	var ranks: Array = selected["rows"]
	var own := Monthly.own_rank(ranks)
	if int(ui.get_meta("aim_monthly_archive_table",0))==1:
		var board: VBoxContainer = skin.panel(page,loc(ui,"FINAL STANDINGS","ИТОГОВАЯ ТАБЛИЦА"),EDGE,DARK,8)
		_table(ui,board,skin,ranks,"aim_monthly_archive_page",true,int(selected["start"]))
		return
	var content: Control = skin.row(page,10) if ui.get_viewport_rect().size.x>=1060.0 else skin.column(page,8)
	var podium: VBoxContainer = skin.panel(content,loc(ui,"SEASON COMPLETE","СЕЗОН ЗАВЕРШЁН")+"  /  "+Dates.month_title(int(selected["start"]),ui.ui_language),ORANGE,DARK,12)
	podium.get_parent().size_flags_stretch_ratio = 1.8
	var art_height := 84 if ui.get_window().size.y<820 else 120
	_art(podium,art_height)
	if ranks.is_empty():
		podium.add_child(skin.label(loc(ui,"No ranked participants. No prizes paid.","Нет участников рейтинга. Призы не выплачивались."),15,MUTED,true))
	else:
		var stage: HBoxContainer = skin.row(podium,7)
		for rank in [2,1,3]:
			if rank>ranks.size(): continue
			var p: Dictionary = ranks[rank-1]
			var color := _ink(rank)
			var card: VBoxContainer = skin.panel(stage,"",color,DARK.lerp(color,0.12),8)
			var avatar_center := CenterContainer.new()
			card.add_child(avatar_center)
			var avatar_row: HBoxContainer = skin.row(avatar_center,6)
			skin.avatar(avatar_row,ui,str(p["id"]),64 if rank==1 else 52)
			var medal_texture: Texture2D = load("res://assets/aim/monthly_medal_%s.svg"%["gold","silver","bronze"][rank-1])
			avatar_row.add_child(Assets.view(medal_texture,Vector2(64,64) if rank==1 else Vector2(52,52)))
			var link: Button = skin.profile_link(ui,card,str(p["id"]),str(p["name"]),16,color)
			link.alignment = HORIZONTAL_ALIGNMENT_CENTER
			var medal: Label = skin.strong_label("#%d  ·  $%d"%[rank,Monthly.prize(rank)],24,color)
			medal.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			card.add_child(medal)
			var rating: Label = skin.label("%d Elo  /  %d %s"%[int(p["elo"]),int(p["played"]),loc(ui,"duels","дуэлей")],12,MUTED)
			rating.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			card.add_child(rating)
			var waiting: bool = s["pending"].has("%d:%s"%[int(selected["start"]),str(p["id"])])
			var status: Label = skin.label(loc(ui,"PAYMENT PENDING","ОЖИДАЕТ ВЫПЛАТЫ") if waiting else loc(ui,"PAID","ВЫПЛАЧЕНО"),11,MUTED if waiting else GREEN)
			status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			card.add_child(status)
		for i in range(3,mini(5,ranks.size())):
			var r: HBoxContainer = skin.row(podium,8)
			r.add_child(skin.fixed_label("#%d"%(i+1),16,ORANGE,36))
			skin.avatar(r,ui,str(ranks[i]["id"]),28)
			skin.profile_link(ui,r,str(ranks[i]["id"]),str(ranks[i]["name"]),14)
			r.add_child(skin.fixed_label("$%d"%Monthly.prize(i+1),19,GOLD,80))
	var side: VBoxContainer = skin.panel(content,loc(ui,"YOUR SEASON RESULT","ТВОЙ ИТОГ"),EDGE,DARK,10)
	var data: Dictionary = ranks[own-1] if own>0 else {"elo":0,"played":0}
	skin.metric(side,loc(ui,"Final place","Итоговое место"),"#%d"%own if own>0 else "—",ORANGE)
	skin.line(side,"Elo",str(int(data["elo"])))
	skin.line(side,loc(ui,"Duels","Дуэли"),str(int(data["played"])))
	var pending: bool = s["pending"].has("%d:you"%int(selected["start"]))
	skin.line(side,loc(ui,"Prize pending","Ожидает выплаты") if pending else loc(ui,"Prize received","Получено"),"$%d"%Monthly.prize(own),GOLD)
	skin.line(side,loc(ui,"Total season fund","Фонд сезона"),"$%d"%int(selected["fund"]))
	side.add_child(skin.label(loc(ui,"The next month has its own ranking from zero.","Следующий месяц уже ведёт отдельный рейтинг с нуля."),13,MUTED,true))
	var current: Button = skin.action(side,loc(ui,"CURRENT MONTH →","ТЕКУЩИЙ МЕСЯЦ →"),_navigate.bind(ui,"aim_monthly_view",0),true,false,42)
	current.name = "AimMonthlyBackCurrent"
