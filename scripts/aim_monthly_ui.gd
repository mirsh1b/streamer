extends RefCounted
const Monthly = preload("res://scripts/aim_monthly.gd")
const Dates = preload("res://scripts/career_dates.gd")
const Assets = preload("res://scripts/visual_assets.gd")
const Workspace = preload("res://scripts/interface_ui.gd")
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
const SORT_IDS := ["elo","played","wins","losses","winrate","prize","rank"]
const SORT_LABELS := ["Elo","Матчи","Победы","Поражения","Винрейт","Приз","Место"]

static func loc(_ui,_en: String,ru: String) -> String:
	return ru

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
	var sections: Array = ["ТЕКУЩИЙ МЕСЯЦ","ПРИЗЫ И ПРАВИЛА","ПРОШЛЫЕ МЕСЯЦЫ"]
	var selected := clampi(int(ui.get_meta("aim_monthly_view",0)),0,2)
	if selected==2:
		var title: HBoxContainer = skin.row(page,10)
		var emblem: TextureRect = Assets.view(load("res://assets/aim/monthly_medal_gold.svg"),Vector2(28,28))
		title.add_child(emblem)
		var name_label: Label = skin.fixed_label("Прошлые месяцы",24,WHITE)
		name_label.horizontal_alignment=HORIZONTAL_ALIGNMENT_LEFT
		name_label.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
		title.add_child(name_label)
		var subtitle: Label = skin.label("Все завершённые сезоны · Итоговые таблицы · Достижения карьеры",13,MUTED,true)
		subtitle.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		subtitle.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
		title.add_child(subtitle)
	else:
		skin.heading(page,"ЛАДДЕР МЕСЯЦА","Рейтинг AIM-дуэлей за месяц · Топ-5 получают призовые","CHART")
	var tabs_shell: VBoxContainer=skin.panel(page,"",EDGE,Color("#121925"),5)
	tabs_shell.add_theme_constant_override("separation",0)
	var tabs: HBoxContainer = skin.row(tabs_shell,6)
	for i in range(sections.size()):
		var button: Button = skin.action(tabs,str(sections[i]),_navigate.bind(ui,"aim_monthly_view",i),selected==i,selected==i,38)
		button.name = "AimMonthlyView%d"%i
		button.add_theme_font_size_override("font_size",12)
		button.tooltip_text=["Открыть текущий рейтинг","Посмотреть призовой фонд и правила","Открыть архив завершённых месяцев"][i]
	match selected:
		1: _rules(ui,page,skin,active,s)
		2: _archive(ui,page,skin,s)
		_: _current(ui,page,skin,active,s)

static func _current(ui,page: Control,skin: Script,active: Dictionary,s: Dictionary) -> void:
	var ranks := Monthly.standings(active)
	var own := Monthly.own_rank(ranks)
	var days := maxi(0,int(active["end"])-int(ui.career.get("day",1))+1)
	var metrics: HBoxContainer = skin.row(page,7)
	skin.metric(metrics,"Текущий месяц",Dates.month_title(int(active["start"]),ui.ui_language),ORANGE)
	skin.metric(metrics,"Участники",str(ranks.size()))
	skin.metric(metrics,"Дуэли",str(int(active["matches"])))
	skin.metric(metrics,"Дней до конца",str(days),ORANGE)
	var archive_banner: VBoxContainer = skin.panel(page,"",VIOLET.darkened(0.50),Color("#1b2231"),6)
	archive_banner.name="AimMonthlyArchiveShortcut"
	var archive_banner_skin: StyleBoxFlat=skin.surface(Color("#20283a"),Color("#62578d"),7)
	archive_banner_skin.border_width_left=3
	archive_banner_skin.shadow_color=Color(VIOLET,0.10)
	archive_banner_skin.shadow_size=3
	(archive_banner.get_parent() as PanelContainer).add_theme_stylebox_override("panel",archive_banner_skin)
	var archive_access: HBoxContainer = skin.row(archive_banner,9)
	var archive_icon: TextureRect=Assets.view(load("res://assets/aim/monthly_medal_gold.svg"),Vector2(34,34))
	archive_access.add_child(archive_icon)
	var archive_copy: VBoxContainer=skin.column(archive_access,1)
	archive_copy.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	archive_copy.add_child(skin.strong_label("ИСТОРИЯ ЛАДДЕРА",14,WHITE))
	archive_copy.add_child(skin.label("Завершённые месяцы · победители · твои результаты",11,MUTED,true))
	var archive_button: Button = skin.action(archive_access,"ОТКРЫТЬ АРХИВ  →",_navigate.bind(ui,"aim_monthly_view",2),false,true,32)
	archive_button.name="AimMonthlyOpenArchive"
	archive_button.custom_minimum_size.x=174
	archive_button.size_flags_horizontal=Control.SIZE_SHRINK_END
	if int(active["tracked_from"])>int(active["start"]):
		var note: Label = skin.label("В этом сохранении учёт начался с игрового дня %d. Более ранние дуэли не восстанавливаются."%int(active["tracked_from"]),12,MUTED,true)
		page.add_child(note)
	var wide: bool = ui.get_viewport_rect().size.x>=1060.0
	var content: Control = skin.row(page,10) if wide else skin.column(page,8)
	var board: VBoxContainer = skin.panel(content,"ТАБЛИЦА МЕСЯЦА",EDGE,DARK,8)
	board.name = "AimMonthlyTable"
	board.get_parent().size_flags_stretch_ratio = 2.15
	_table(ui,board,skin,ranks,"aim_monthly_page",false,int(active["start"]))
	var side: VBoxContainer = skin.column(content,8)
	var prizes: VBoxContainer = skin.panel(side,"ПРИЗОВОЙ ФОНД",ORANGE,DARK,8)
	_prize_panel(ui,prizes,skin,days,int(active["end"])-int(active["start"])+1)
	var personal: VBoxContainer = skin.panel(side,"ТВОЙ МЕСЯЦ",EDGE,DARK,8)
	_personal(ui,personal,skin,ranks,own,int(s["earned"].get("you",0)))

static func _prize_panel(ui,parent: Control,skin: Script,days: int,total: int) -> void:
	parent.add_theme_constant_override("separation",5)
	var summary: HBoxContainer = skin.row(parent,8)
	var fund: Label = skin.fixed_label("$%d"%Monthly.FUND,34,GOLD,112)
	summary.add_child(fund)
	var caption: Label = skin.label("ОБЩИЙ ФОНД  /  5 ПРИЗОВЫХ МЕСТ",12,MUTED,true)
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
		var title: Label = skin.label("%d место"%(i+1),14,WHITE)
		title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		r.add_child(title)
		var value: Label = skin.fixed_label("$%d"%Monthly.PRIZES[i],17,color,68)
		r.add_child(value)
		value.mouse_filter=Control.MOUSE_FILTER_STOP
		value.tooltip_text="%.1f%% призового фонда"%(100.0*float(Monthly.PRIZES[i])/float(maxi(1,Monthly.FUND)))
	var picture: VBoxContainer = skin.column(body,0)
	picture.size_flags_stretch_ratio = 1.0
	_art(picture,172,true)
	skin.line(parent,"Осталось дней","%d / %d"%[days,total],ORANGE)
	var time_bar: ProgressBar = skin.meter(parent,float(days),float(total),6)
	time_bar.add_theme_stylebox_override("fill",skin.surface(GOLD,GOLD,0))
	time_bar.mouse_filter=Control.MOUSE_FILTER_STOP
	time_bar.tooltip_text="Прошло календарных дней: %d"%maxi(0,total-days)

static func _personal(ui,parent: Control,skin: Script,ranks: Array,own: int,earned: int) -> void:
	var data: Dictionary = ranks[own-1] if own>0 else {"elo":0,"played":0,"wins":0}
	parent.add_theme_constant_override("separation",4)
	var stats: HBoxContainer = skin.row(parent,6)
	for spec in [["Место","#%d"%own if own>0 else "—",ORANGE],["Elo месяца",str(int(data["elo"])),WHITE],["Дуэли",str(int(data["played"])),WHITE]]:
		var tile: VBoxContainer = skin.panel(stats,"",EDGE,Color("#202737"),3)
		tile.add_theme_constant_override("separation",1)
		var caption: Label = skin.label(str(spec[0]),12,MUTED,true)
		caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		tile.add_child(caption)
		var value: Label = skin.strong_label(str(spec[1]),22,spec[2])
		value.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		tile.add_child(value)
	if int(data["played"])>0:
		skin.line(parent,"Винрейт · В / П","%s · %d / %d"%[skin.winrate(int(data["wins"]),int(data["played"])),int(data["wins"]),int(data["played"])-int(data["wins"])])
	skin.result_ribbon(parent,int(data["wins"]),maxi(0,int(data["played"])-int(data["wins"])),4)
	skin.line(parent,"Текущий приз / заработано","$%d  /  $%d"%[Monthly.prize(own),earned],GOLD)
	if own==0:
		parent.add_child(skin.label("Сыграй рейтинговую дуэль, чтобы получить место.",12,MUTED,true))

static func _width(ui,base: float,closed: bool) -> float:
	var width := Workspace.workspace_size(ui).x
	var factor := clampf(width/1080.0,1.0,1.85)
	return base*(clampf(width/1280.0,1.0,1.40) if closed else factor)

# Count logical row space after the shell, header, own-player row and pager.
# Monitor pixels are not Godot control units at the native 100% baseline.
static func visible_rows(ui,closed: bool) -> int:
	var height := Workspace.workspace_size(ui).y
	return clampi(floori((height-500.0)/56.0),4,6 if closed else 9)

static func _cell(ui,skin: Script,parent: Control,value: String,width: float,color: Color,closed: bool,expand: bool=false) -> Label:
	var cell: Label = skin.cell(parent,value,_width(ui,width,closed),color,expand)
	if not expand: cell.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return cell

static func _sort_metric(data: Dictionary,key: String) -> float:
	match key:
		"played": return float(int(data.get("played",0)))
		"wins": return float(int(data.get("wins",0)))
		"losses": return float(int(data.get("losses",0)))
		"winrate": return float(int(data.get("wins",0)))/float(maxi(1,int(data.get("played",0))))
		"prize": return float(int(data.get("_monthly_prize",0)))
		"rank": return float(int(data.get("_monthly_rank",0)))
		_: return float(int(data.get("elo",0)))

# Attach immutable official rank/prize before applying a display-only sort.
static func _sorted_rows(source: Array,key: String,descending: bool,closed: bool,archive: Dictionary) -> Array:
	var result: Array=[]
	for i in range(source.size()):
		var entry: Dictionary=source[i].duplicate(true)
		entry["_monthly_rank"]=i+1
		entry["_monthly_prize"]=Monthly.archived_prize(archive,i+1) if closed else Monthly.prize(i+1)
		result.append(entry)
	result.sort_custom(func(a: Dictionary,b: Dictionary) -> bool:
		if key=="winrate":
			var left:=int(a.get("wins",0))*maxi(1,int(b.get("played",0)))
			var right:=int(b.get("wins",0))*maxi(1,int(a.get("played",0)))
			if left!=right: return left>right if descending else left<right
		else:
			var av:=_sort_metric(a,key)
			var bv:=_sort_metric(b,key)
			if not is_equal_approx(av,bv): return av>bv if descending else av<bv
		var ar:=int(a.get("_monthly_rank",0))
		var br:=int(b.get("_monthly_rank",0))
		if ar!=br: return ar<br
		return str(a.get("id",""))<str(b.get("id","")))
	return result

static func _display_index(rows: Array,id: String) -> int:
	for i in range(rows.size()):
		if str(rows[i].get("id",""))==id: return i
	return -1

static func _table(ui,board: Control,skin: Script,ranks: Array,key: String,closed: bool,start: int,archive: Dictionary = {}) -> void:
	board.add_theme_constant_override("separation",4)
	var header: VBoxContainer = skin.panel(board,"",EDGE,Color("#101620"),4 if closed else 5)
	var sort_key:=str(ui.get_meta("aim_monthly_sort","elo"))
	if not SORT_IDS.has(sort_key): sort_key="elo"
	var descending:=bool(ui.get_meta("aim_monthly_sort_desc",true))
	var display_rows:=_sorted_rows(ranks,sort_key,descending,closed,archive)
	var own := Monthly.own_rank(ranks)
	var own_display_index:=_display_index(display_rows,"you")
	var toolbar: VBoxContainer=skin.panel(header,"",VIOLET.darkened(0.55),Color("#1b2432"),5)
	toolbar.name="AimMonthlySortToolbar"
	var toolbar_skin: StyleBoxFlat=skin.surface(Color("#1b2432"),Color("#4b5270"),6)
	toolbar_skin.border_width_left=2
	(toolbar.get_parent() as PanelContainer).add_theme_stylebox_override("panel",toolbar_skin)
	var controls: HBoxContainer = skin.row(toolbar,6)
	var sort_caption: Label=skin.fixed_label("СОРТ:",11,ORANGE,46)
	sort_caption.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	controls.add_child(sort_caption)
	var sort_picker := OptionButton.new()
	sort_picker.name="AimMonthlySort"
	sort_picker.tooltip_text="Выбери показатель для сортировки таблицы"
	for sort_label in SORT_LABELS: sort_picker.add_item(sort_label)
	sort_picker.select(SORT_IDS.find(sort_key))
	sort_picker.custom_minimum_size=Vector2(146,32)
	sort_picker.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	sort_picker.add_theme_stylebox_override("normal",skin.surface(Color("#202b3d"),Color("#52617a"),5))
	sort_picker.add_theme_stylebox_override("hover",skin.surface(Color("#2b3549"),ORANGE,5))
	sort_picker.add_theme_stylebox_override("pressed",skin.surface(Color("#34291f"),ORANGE,5))
	sort_picker.add_theme_color_override("font_color",WHITE)
	sort_picker.add_theme_color_override("font_hover_color",WHITE)
	sort_picker.add_theme_color_override("font_pressed_color",WHITE)
	sort_picker.add_theme_font_size_override("font_size",13)
	sort_picker.item_selected.connect(func(index: int):
		ui.set_meta("aim_monthly_sort",SORT_IDS[index])
		ui.set_meta("aim_monthly_sort_desc",SORT_IDS[index]!="rank")
		ui.set_meta(key,0)
		ui._show_page("AIM"))
	controls.add_child(sort_picker)
	var direction: Button=skin.action(controls,"↓" if descending else "↑",func():
		ui.set_meta("aim_monthly_sort_desc",not bool(ui.get_meta("aim_monthly_sort_desc",true)))
		ui.set_meta(key,0)
		ui._show_page("AIM"),false,true,32)
	direction.name="AimMonthlySortDirection"
	direction.custom_minimum_size.x=40
	direction.size_flags_horizontal=Control.SIZE_SHRINK_BEGIN
	direction.tooltip_text="По убыванию" if descending else "По возрастанию"
	if ui.get_viewport_rect().size.x>=760.0:
		var count_badge: Label=skin.fixed_label("%d ИГРОКОВ"%ranks.size(),10,VIOLET,88)
		var count_skin: StyleBoxFlat=skin.surface(Color("#25263a"),Color("#61578a"),5)
		count_skin.content_margin_left=6
		count_skin.content_margin_right=6
		count_badge.add_theme_stylebox_override("normal",count_skin)
		controls.add_child(count_badge)
	var column_shell: VBoxContainer=skin.panel(header,"",Color("#35435a"),Color("#18212f"),4)
	column_shell.name="AimMonthlyColumnHeader"
	var hr: HBoxContainer = skin.row(column_shell,5)
	hr.custom_minimum_size.y=25
	for spec in [["#",30],["Игрок",80],["Elo",60],["Матчи",48],["W/L",56],["WR",55],["Приз",58]]:
		var heading_cell: Label=_cell(ui,skin,hr,str(spec[0]),float(spec[1]),Color("#b7c2d3"),closed,str(spec[0])=="Игрок")
		heading_cell.add_theme_font_size_override("font_size",10)
		if str(spec[0])=="WR": heading_cell.tooltip_text="Win Rate · процент побед"
		elif str(spec[0])=="W/L": heading_cell.tooltip_text="Победы / поражения"
	var count := display_rows.size()
	var page_size := visible_rows(ui,closed)
	var pages := maxi(1,ceili(float(count)/float(page_size)))
	var current := clampi(int(ui.get_meta(key,0)),0,pages-1)
	ui.set_meta(key,current)
	var first := current*page_size
	var last := mini(count,(current+1)*page_size)
	for i in range(first,last):
		var data: Dictionary=display_rows[i]
		var official_rank:=int(data.get("_monthly_rank",i+1))
		_table_row(ui,board,skin,data,official_rank,closed,start,archive)
	if own==0 and not closed:
		_table_row(ui,board,skin,{"id":"you","name":str(ui.career.get("player_name","PLAYER")),"elo":0,"played":0,"wins":0,"losses":0},0,false,start)
	elif own>0 and own_display_index>=0 and (own_display_index<first or own_display_index>=last):
		_table_row(ui,board,skin,display_rows[own_display_index],own,closed,start,archive)
	if count==0:
		board.add_child(skin.label("За этот месяц пока нет рейтинговых дуэлей.",14,MUTED,true))
	var pager: HBoxContainer = skin.row(board,5)
	var prev: Button = skin.action(pager,"‹",_navigate.bind(ui,key,current-1),false,false,32)
	prev.name = "AimMonthlyPrevious"
	prev.tooltip_text="Предыдущая страница"
	prev.disabled = current==0
	var page_badge: Label=skin.fixed_label("%d / %d"%[current+1,pages],12,WHITE,66)
	var page_skin: StyleBoxFlat=skin.surface(Color("#202a3a"),Color("#3b4a61"),5)
	page_skin.content_margin_left=7
	page_skin.content_margin_right=7
	page_badge.add_theme_stylebox_override("normal",page_skin)
	pager.add_child(page_badge)
	var next: Button = skin.action(pager,"›",_navigate.bind(ui,key,current+1),false,false,32)
	next.name = "AimMonthlyNext"
	next.tooltip_text="Следующая страница"
	next.disabled = current>=pages-1
	if own>0 and own_display_index>=0:
		var mine_page:=floori(float(own_display_index)/page_size)
		var mine: Button = skin.action(pager,"МОЁ МЕСТО  →",_navigate.bind(ui,key,mine_page),false,true,32)
		mine.name = "AimMonthlyMyRank"
		mine.disabled = own_display_index>=first and own_display_index<last
	if not closed and own>5 and ranks.size()>=5:
		skin.line(board,"Elo до 5-го места",str(maxi(0,int(ranks[4]["elo"])-int(ranks[own-1]["elo"]))),ORANGE)
	board.add_child(skin.label("Архивная таблица · Только просмотр. Сортировка не меняет официальный ранг и призы." if closed else "Официальные места: Elo → винрейт → число дуэлей → ID. Сортировка меняет только порядок строк.",12,MUTED,true))

static func _table_row(ui,board: Control,skin: Script,data: Dictionary,rank: int,closed: bool,start: int,archive: Dictionary = {}) -> void:
	var own := str(data["id"])=="you"
	var color := _ink(rank)
	var podium := rank in [1,2,3]
	var row_fill := Color("#33271d") if own else (Color("#282a32").lerp(color,0.15 if rank==1 else 0.09) if podium else (Color("#1c2634") if rank%2==0 else Color("#18212d")))
	var row_edge := ORANGE if own else (color.darkened(0.48) if rank in [1,2,3,4,5] else EDGE)
	var frame: VBoxContainer = skin.panel(board,"",row_edge,row_fill,4)
	frame.custom_minimum_size.y=45 if closed else 42
	var row_panel:=frame.get_parent() as PanelContainer
	var row_style: StyleBoxFlat=skin.surface(row_fill,row_edge,5)
	row_style.set_corner_radius_all(7)
	row_style.border_width_left=3 if own else (2 if podium else 1)
	row_style.shadow_color=Color(ORANGE,0.16) if own else Color(color,0.13 if rank==1 else (0.06 if podium else 0.0))
	row_style.shadow_size=6 if own else (4 if rank==1 else (2 if podium else 0))
	row_panel.add_theme_stylebox_override("panel",row_style)
	var r: HBoxContainer = skin.row(frame,6)
	r.custom_minimum_size.y=33
	var rank_label := _cell(ui,skin,r,str(rank) if rank>0 else "—",30,ORANGE if own else color,closed)
	skin.rank_style(rank_label,rank,ORANGE if own else color,own)
	var person: HBoxContainer = skin.row(r,5)
	person.custom_minimum_size.x = _width(ui,80,closed)
	skin.avatar(person,ui,str(data["id"]),30 if closed else 26)
	var link: Button = skin.profile_link(ui,person,str(data["id"]),str(data["name"]),14 if closed else 15,ORANGE if own else WHITE)
	link.tooltip_text += " · Рейтинг месяца"
	link.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	var elo_label := _cell(ui,skin,r,str(int(data["elo"])),60,ORANGE if own else color if rank in [1,2,3,4,5] else WHITE,closed)
	elo_label.add_theme_font_size_override("font_size",16 if rank in [1,2,3] else 15)
	var played_label: Label=_cell(ui,skin,r,str(int(data["played"])),48,MUTED if int(data["played"])<5 else WHITE,closed)
	played_label.add_theme_font_size_override("font_size",13)
	var wl_label: Label=_cell(ui,skin,r,"%d / %d"%[int(data["wins"]),int(data["losses"])],56,WHITE,closed)
	wl_label.add_theme_font_size_override("font_size",12)
	var wins:=int(data["wins"])
	var losses:=int(data["losses"])
	var winrate_color:=GREEN if wins>losses else (Color("#e08c98") if losses>wins else WHITE)
	var winrate_label: Label=_cell(ui,skin,r,skin.winrate(wins,int(data["played"])),55,winrate_color,closed)
	winrate_label.add_theme_font_size_override("font_size",12)
	var winrate_skin: StyleBoxFlat=skin.surface(Color("#19342c") if wins>losses else (Color("#35242b") if losses>wins else Color("#252d3b")),GREEN.darkened(0.55) if wins>losses else (Color("#80505b") if losses>wins else EDGE),4)
	winrate_skin.content_margin_left=4
	winrate_skin.content_margin_right=4
	winrate_label.add_theme_stylebox_override("normal",winrate_skin)
	var prize := Monthly.archived_prize(archive,rank) if closed and not archive.is_empty() else Monthly.prize(rank)
	var waiting: bool = closed and Monthly.state(ui.career)["pending"].has("%d:%s"%[start,str(data["id"])])
	var prize_tint:=GOLD if rank==1 else color
	var prize_label: Label = _cell(ui,skin,r,("$%d"%prize) if prize>0 else "—",58,MUTED if waiting or prize==0 else prize_tint,closed)
	prize_label.add_theme_font_size_override("font_size",13)
	if prize>0 and not waiting:
		var prize_skin: StyleBoxFlat=skin.surface(Color("#30291f"),prize_tint.darkened(0.50),4)
		prize_skin.content_margin_left=5
		prize_skin.content_margin_right=5
		prize_label.add_theme_stylebox_override("normal",prize_skin)
	elif waiting:
		prize_label.tooltip_text="Выплата ожидается"
		var waiting_skin: StyleBoxFlat=skin.surface(Color("#242a34"),EDGE,4)
		prize_label.add_theme_stylebox_override("normal",waiting_skin)

static func _rules(ui,page: Control,skin: Script,active: Dictionary,s: Dictionary) -> void:
	var wide: bool = ui.get_viewport_rect().size.x>=1060.0
	var content: Control = skin.row(page,10) if wide else skin.column(page,8)
	var rules: VBoxContainer = skin.panel(content,"ПРАВИЛА МЕСЯЦА",EDGE,DARK,12)
	var specs := [
		["01 / Реальные дуэли","Засчитываются все завершённые рейтинговые карты. Кубки, денежные и товарищеские дуэли не входят."],
		["02 / Отдельный Elo","Все начинают месяц с 0. Результат одной дуэли меняет Elo обоих участников по формуле месяца (K=32)."],
		["03 / Порядок мест","Сначала Elo, затем точный винрейт и количество дуэлей. Полное равенство разрешается по стабильному ID игрока."],
		["04 / Автоматические выплаты","В полночь первого числа нового месяца призовые автоматически поступают на баланс пяти лидеров."],
		["05 / Новый месяц","Сбрасывается только месячная таблица. Общий AIM Elo и история сохраняются. В архиве сохраняются все записанные завершённые месяцы."]]
	for spec in specs:
		var box: VBoxContainer = skin.panel(rules,"",EDGE,Color("#202737"),7)
		box.add_child(skin.strong_label(str(spec[0]),15,ORANGE))
		box.add_child(skin.label(str(spec[1]),13,MUTED,true))
	if Workspace.workspace_size(ui).y>=850.0:
		var honor: HBoxContainer = skin.row(rules,6)
		for i in range(3):
			var center := CenterContainer.new()
			center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			honor.add_child(center)
			var trophy: Texture2D = load("res://assets/aim/monthly_medal_%s.svg"%["gold","silver","bronze"][i])
			center.add_child(Assets.view(trophy,Vector2(88,88)))
	var right: VBoxContainer = skin.column(content,8)
	var prize: VBoxContainer = skin.panel(right,"НАГРАДЫ",ORANGE,DARK,8)
	_prize_panel(ui,prize,skin,maxi(0,int(active["end"])-int(ui.career.get("day",1))+1),int(active["end"])-int(active["start"])+1)
	var note: VBoxContainer = skin.panel(right,"ТВОЙ ПРОГРЕСС",EDGE,DARK,8)
	var ranks := Monthly.standings(active)
	_personal(ui,note,skin,ranks,Monthly.own_rank(ranks),int(s["earned"].get("you",0)))
	var open: Button = skin.action(right,"К ЛАДДЕРУ МЕСЯЦА →",_navigate.bind(ui,"aim_monthly_view",0),true,false,42)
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
		var empty: VBoxContainer = skin.panel(page,"НЕТ ЗАВЕРШЁННЫХ МЕСЯЦЕВ",EDGE,DARK,12)
		_art(empty,152)
		empty.add_child(skin.label("Здесь будут все завершённые месяцы и твой прогресс. Прошлые результаты не выдумываются.",15,MUTED,true))
		return
	var index := 0
	var wanted := int(ui.get_meta("aim_monthly_archive_start",0))
	for i in range(archives.size()):
		if int(archives[i]["start"])==wanted: index=i; break
	var selected: Dictionary = archives[index]
	var start := int(selected["start"])
	var stats := Monthly.progress(s)
	var timeline: VBoxContainer = skin.panel(page,"",VIOLET.darkened(0.45),Color("#141b28"),9)
	var timeline_heading: HBoxContainer=skin.row(timeline,6)
	var timeline_mark: ColorRect=ColorRect.new()
	timeline_mark.color=ORANGE
	timeline_mark.custom_minimum_size=Vector2(3,22)
	timeline_mark.mouse_filter=Control.MOUSE_FILTER_IGNORE
	timeline_heading.add_child(timeline_mark)
	var timeline_titles: VBoxContainer=skin.column(timeline_heading,0)
	timeline_titles.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	timeline_titles.add_child(skin.strong_label("АРХИВ СЕЗОНОВ",14,WHITE))
	timeline_titles.add_child(skin.label("Выбери месяц, чтобы открыть его результаты",11,MUTED))
	timeline_heading.add_child(skin.label("%d СОХРАНЕНО"%archives.size(),10,GOLD))
	var strip: Control = skin.column(timeline,7) if ui.get_viewport_rect().size.x<1060.0 else skin.row(timeline,7)
	var navigation: VBoxContainer = skin.column(strip,4)
	navigation.custom_minimum_size.x=246
	navigation.size_flags_stretch_ratio=1.0
	var navigation_heading: HBoxContainer=skin.row(navigation,4)
	navigation_heading.add_child(skin.strong_label("ВЫБОР МЕСЯЦА",12,ORANGE))
	var saved_badge: Label=skin.fixed_label("%d СОХРАНЕНО"%archives.size(),10,VIOLET,92)
	var saved_skin: StyleBoxFlat=skin.surface(Color("#25263a"),Color("#61578a"),5)
	saved_skin.content_margin_left=5
	saved_skin.content_margin_right=5
	saved_badge.add_theme_stylebox_override("normal",saved_skin)
	navigation_heading.add_child(saved_badge)
	var controls: HBoxContainer = skin.row(navigation,4)
	var older: Button = skin.action(controls,"‹",_select_month.bind(ui,int(archives[mini(index+1,archives.size()-1)]["start"])),false,false,34)
	older.name="AimArchiveOlder"
	older.size_flags_horizontal=Control.SIZE_SHRINK_BEGIN
	older.custom_minimum_size.x=38
	older.disabled=index>=archives.size()-1
	older.tooltip_text="Предыдущий месяц"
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
	newer.tooltip_text="Следующий месяц"
	navigation.add_child(skin.label("Выбери любой сохранённый месяц или листай стрелками.",11,MUTED,true))
	var view_row: HBoxContainer = skin.row(navigation,4)
	view_row.add_child(skin.fixed_label("%d / %d мес."%[archives.size()-index,archives.size()],12,MUTED,98))
	var table_view := int(ui.get_meta("aim_monthly_archive_table",1))==1
	var toggle: Button = skin.action(view_row,"ПОДИУМ" if table_view else "ТАБЛИЦА",_navigate.bind(ui,"aim_monthly_archive_table",int(not table_view)),false,false,29)
	toggle.name = "AimMonthlyArchiveToggle"
	toggle.tooltip_text="Открыть подиум и призовые" if table_view else "Открыть итоговую таблицу"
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
		var card_skin: StyleBoxFlat = skin.surface(Color("#3a2b20") if i==index else Color("#202737"),GOLD.darkened(0.12) if i==index else EDGE,7)
		card_skin.set_border_width_all(1)
		card_skin.border_width_top=2 if i==index else 1
		card_skin.border_width_bottom=3 if i==index else 1
		card_skin.shadow_color=Color(GOLD,0.20) if i==index else Color(VIOLET,0.045)
		card_skin.shadow_size=7 if i==index else 2
		card.get_parent().add_theme_stylebox_override("panel",card_skin)
		pick.name = "AimArchiveMonth%d"%i
		var card_info: HBoxContainer = skin.row(card,7)
		card_info.custom_minimum_size.y=40
		if not rows.is_empty(): skin.avatar(card_info,ui,str(rows[0]["id"]),34)
		var names: VBoxContainer = skin.column(card_info,0)
		names.add_child(skin.label("ЧЕМПИОН МЕСЯЦА",9,MUTED))
		var champion_name: Label=skin.strong_label(champion,14,GOLD)
		champion_name.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		names.add_child(champion_name)
		var place: VBoxContainer = skin.column(card_info,0)
		place.add_child(skin.label("ТВОЁ МЕСТО",10,MUTED))
		var pos: Label = skin.strong_label("#%d"%int(own["rank"]) if int(own["rank"])>0 else "—",17,ORANGE)
		place.add_child(pos)
		var card_details: HBoxContainer=skin.row(card,4)
		var card_players: Label=skin.label("%d ИГРОКОВ"%rows.size(),10,MUTED)
		card_players.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		card_details.add_child(card_players)
		card_details.add_child(skin.fixed_label("%d ДУЭЛЕЙ"%int(month["matches"]),10,MUTED,76))
		card_details.add_child(skin.fixed_label("$%d"%int(month["fund"]),12,GOLD,52))
		card.tooltip_text="Победитель / твоё место"+" · %d / $%d"%[rows.size(),int(month["fund"])]
		pick.tooltip_text=Dates.month_title(int(month["start"]),ui.ui_language)+"\n"+"%d игроков · %d дуэлей · фонд $%d"%[rows.size(),int(month["matches"]),int(month["fund"])]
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
		winner.add_child(skin.label("ЧЕМПИОН",11,GOLD))
		skin.profile_link(ui,winner,str(ranks[0]["id"]),str(ranks[0]["name"]),15,GOLD)
	var totals: VBoxContainer = skin.column(info,1)
	totals.size_flags_stretch_ratio=1.6
	totals.add_child(skin.strong_label("%d игроков  ·  %d дуэлей"%[ranks.size(),int(selected["matches"])],13,WHITE,true))
	var closed_text := "Месяц завершён"
	if selected.has("closed_day"):
		var closed := Dates.date(int(selected["closed_day"]))
		closed_text += "  ·  %02d.%02d.%04d"%[int(closed["day"]),int(closed["month"]),int(closed["year"])]
	totals.add_child(skin.label(closed_text,11,GREEN))
	var fund: VBoxContainer = skin.column(info,0)
	fund.size_flags_stretch_ratio=0.7
	fund.add_child(skin.label("ПРИЗОВОЙ ФОНД",10,MUTED))
	fund.add_child(skin.strong_label("$%d"%int(selected["fund"]),21,GOLD))
	if table_view:
		var board: VBoxContainer = skin.panel(left,"ИТОГОВАЯ ТАБЛИЦА"+" / "+Dates.month_title(start,ui.ui_language),EDGE,DARK,7)
		board.name="AimMonthlyArchiveTable"
		_table(ui,board,skin,ranks,"aim_monthly_archive_page",true,start,selected)
	else:
		_podium(ui,left,skin,s,selected,ranks)
	var side: VBoxContainer = skin.column(content,5)
	if not table_view:
		summary.get_parent().reparent(side,false)
	var trends: VBoxContainer = skin.panel(side,"ПРОГРЕСС КАРЬЕРЫ",EDGE,DARK,5)
	trends.add_theme_constant_override("separation",4)
	var metrics: HBoxContainer = skin.row(trends,5)
	_archive_metric(skin,metrics,"Лучшее место","#%d"%int(stats["best_rank"]) if int(stats["best_rank"])>0 else "—",ORANGE)
	_archive_metric(skin,metrics,"В топ-5",str(int(stats["top_five"])))
	_archive_metric(skin,metrics,"Лучший Elo",str(int(stats["best_elo"])),VIOLET)
	_archive_metric(skin,metrics,"Призовые","$%d"%int(stats["earned"]),GOLD)
	var months: Array = stats["months"]
	var chronological_index := months.size()-1-index
	var begin := maxi(0,mini(chronological_index-2,months.size()-5))
	var points := months.slice(begin,begin+5)
	var graphs: Control = skin.row(trends,6) if ui.get_viewport_rect().size.x>=1150 else skin.column(trends,5)
	var rank_box: VBoxContainer = skin.panel(graphs,"",EDGE,Color("#101620"),4)
	rank_box.add_theme_constant_override("separation",2)
	rank_box.add_child(skin.label("Место · меньше — лучше",12,MUTED,true))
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
		var b: Button = skin.action(modes,["Elo","Дуэли"][i],_navigate.bind(ui,"aim_archive_chart",i),false,i==chart_mode,24)
		b.name="AimArchiveChartMode%d"%i
	var value_chart := HistoryChart.new()
	value_chart.locale=ui.ui_language
	value_chart.chart_height=96 if table_view else 84
	value_chart.select_month=func(month_start: int): _select_month(ui,month_start)
	value_chart.name="AimArchiveValueChart"
	value_chart.entries=points; value_chart.highlight=start
	value_chart.metric_key="elo" if chart_mode==0 else "played"
	value_box.add_child(value_chart)
	var personal: VBoxContainer = skin.panel(side,"ТВОЙ ИТОГ МЕСЯЦА"+" / "+Dates.month_title(start,ui.ui_language),ORANGE,DARK,6)
	personal.add_theme_constant_override("separation",3)
	var own := Monthly.personal_month(selected)
	var rank := int(own["rank"])
	var previous := Monthly.personal_month(archives[index+1]) if index+1<archives.size() else {}
	var own_metrics: HBoxContainer = skin.row(personal,5)
	_archive_metric(skin,own_metrics,"Место","#%d"%rank if rank>0 else "—",ORANGE)
	_archive_metric(skin,own_metrics,"Elo",str(int(own["elo"])) if rank>0 else "—",VIOLET)
	_archive_metric(skin,own_metrics,"Дуэли",str(int(own["played"])))
	var outcome: HBoxContainer = own_metrics if ui.get_viewport_rect().size.x>=1450.0 else skin.row(personal,5)
	_archive_metric(skin,outcome,"В / П","%d / %d"%[int(own["wins"]),int(own["losses"])],WHITE)
	_archive_metric(skin,outcome,"Винрейт",skin.winrate(int(own["wins"]),int(own["played"])) if int(own["played"])>0 else "—",GREEN if int(own["wins"])>int(own["losses"]) else WHITE)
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
		personal.add_child(skin.label("В этом месяце не было рейтинговых дуэлей.",12,MUTED,true))
	var pending: bool = s["pending"].has("%d:you"%start)
	var lower: HBoxContainer = skin.row(personal,5)
	_archive_inline_metric(skin,lower,"Ожидает выплаты" if pending else "Получено","$%d"%int(own["prize"]),GOLD)
	var delta_text := "—"
	var delta_color := MUTED
	if rank>0 and int(previous.get("rank",0))>0 and int(previous.get("start",0))>0 and Dates.month_bounds(int(previous["start"])).y+1==start:
		var delta := int(previous["rank"])-rank
		delta_text = ("▲  +%d"%delta) if delta>0 else ("▼  %d"%delta if delta<0 else "0")
		delta_color = GREEN if delta>0 else (Color("#ff777d") if delta<0 else MUTED)
	_archive_inline_metric(skin,lower,"Изменение места",delta_text,delta_color)
	personal.tooltip_text="Рейтинговые дуэли / победы за карьеру: %d / %d"%[int(stats["played"]),int(stats["wins"])]
	personal.tooltip_text+="\n"+"Архив доступен только для просмотра. Месяцы без сохранённых данных и удалённые записи не восстанавливаются."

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
	var podium: VBoxContainer = skin.panel(parent,"МЕСЯЦ ЗАВЕРШЁН"+"  /  "+Dates.month_title(int(selected["start"]),ui.ui_language),ORANGE,DARK,8)
	podium.name = "AimMonthlyArchivePodium"
	podium.add_theme_constant_override("separation",5)
	var outer := podium.get_parent() as PanelContainer
	var backdrop: TextureRect = Assets.view(load("res://assets/aim/archive_stage.svg"),Vector2.ZERO)
	backdrop.stretch_mode=TextureRect.STRETCH_SCALE
	outer.add_child(backdrop)
	outer.move_child(backdrop,0)
	if ranks.is_empty():
		_art(podium,110)
		podium.add_child(skin.label("Нет участников рейтинга. Призы не выплачивались.",15,MUTED,true))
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
		var award_title: Label = skin.label("ЧЕМПИОН МЕСЯЦА" if rank==1 else "СЕРЕБРО" if rank==2 else "БРОНЗА",11,color)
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
		var rating: Label = skin.label("%d Elo  ·  %d %s"%[int(p["elo"]),int(p["played"]),"дуэлей"],13,WHITE)
		rating.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
		card.add_child(rating)
		var waiting: bool = s["pending"].has("%d:%s"%[int(selected["start"]),str(p["id"])])
		var status: Label = skin.label("ОЖИДАЕТ ВЫПЛАТЫ" if waiting else "ВЫПЛАЧЕНО",11,MUTED if waiting else GREEN)
		status.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
		card.add_child(status)
	for i in range(3,mini(5,ranks.size())):
		var finalist: VBoxContainer = skin.panel(podium,"",EDGE,Color("#202737"),3)
		var line_row: HBoxContainer = skin.row(finalist,6)
		line_row.add_child(skin.fixed_label("#%d"%(i+1),16,ORANGE,32))
		skin.avatar(line_row,ui,str(ranks[i]["id"]),26)
		skin.profile_link(ui,line_row,str(ranks[i]["id"]),str(ranks[i]["name"]),14)
		line_row.add_child(skin.fixed_label("%d Elo · %d %s"%[int(ranks[i]["elo"]),int(ranks[i]["played"]),"дуэлей"],12,MUTED,105))
		var waiting: bool = s["pending"].has("%d:%s"%[int(selected["start"]),str(ranks[i]["id"])])
		line_row.add_child(skin.fixed_label("ОЖИДАЕТ" if waiting else "ВЫПЛАЧЕНО",10,MUTED if waiting else GREEN,80))
		line_row.add_child(skin.fixed_label("$%d"%Monthly.archived_prize(selected,i+1),17,GOLD,60))
