extends RefCounted

# HLTV-inspired editorial directory. All positions, teams and news are read
# from the existing career; the UI neither advances time nor creates results.
const UI = preload("res://scripts/interface_ui.gd")
const D = preload("res://scripts/cyber_design.gd")
const Art = preload("res://scripts/visual_assets.gd")
const Pro = preload("res://scripts/pro_career.gd")
const Contract = preload("res://scripts/career_contract_data.gd")
const INK := Color("#e6edf5")
const MUTED := Color("#a1afbf")
const BLUE := Color("#91b9e8")
const LINE := Color("#394957")
const DARK := Color("#202b35")
const ROW := Color("#2a3743")
const HEADER := Color("#34485b")
const PER_PAGE := 6

static func block(parent: Control, fill: Color, padding: int=8) -> VBoxContainer:
	var panel := PanelContainer.new()
	panel.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	var skin := UI.surface(fill,LINE,2)
	skin.set_border_width_all(1)
	skin.set_content_margin_all(padding)
	skin.shadow_size=0
	panel.add_theme_stylebox_override("panel",skin)
	parent.add_child(panel)
	var body := VBoxContainer.new()
	body.add_theme_constant_override("separation",6)
	panel.add_child(body)
	return body

static func text(ui,parent: Control,value: String,px: int=13,tint: Color=INK,strong: bool=false,expand: bool=false) -> Label:
	var item: Label=ui._label(value,px,tint,strong)
	item.text=value
	item.mouse_filter=Control.MOUSE_FILTER_IGNORE
	if expand: item.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	parent.add_child(item)
	return item

static func heading(ui,parent: Control,value: String,detail: String="") -> VBoxContainer:
	var bar := block(parent,HEADER,8)
	var row := HBoxContainer.new()
	bar.add_child(row)
	text(ui,row,value,16,INK,true,true)
	if not detail.is_empty(): text(ui,row,detail,12,MUTED)
	return bar

static func link(ui,parent: Control,value: String,callback: Callable,expand: bool=false) -> Button:
	var item: Button=ui._button("",callback,false)
	item.text=value
	item.tooltip_text=value
	item.custom_minimum_size.y=34
	item.alignment=HORIZONTAL_ALIGNMENT_LEFT
	item.clip_text=true
	item.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
	if expand: item.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	for state in ["normal","hover","pressed","hover_pressed"]:
		var fill := DARK if state=="normal" else HEADER
		var skin := UI.surface(fill,LINE if state=="normal" else BLUE,2)
		skin.set_content_margin_all(5)
		item.add_theme_stylebox_override(state,skin)
	item.add_theme_color_override("font_color",INK)
	item.add_theme_color_override("font_hover_color",BLUE)
	parent.add_child(item)
	return item

static func rank_index(rankings: Array) -> Dictionary:
	var result := {}
	for entry in rankings: result[str(entry["tag"])]=entry
	return result

static func _club_row(ui,parent: Control,team: Dictionary,rank: Dictionary,contract: Dictionary,alternate: bool) -> void:
	var tag := str(team.get("tag",""))
	if tag.is_empty(): return
	var body := block(parent,ROW if alternate else DARK,9)
	body.name="HLTVSceneTeam_"+tag
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation",10)
	body.add_child(head)
	var position := text(ui,head,"#%d"%int(rank["rank"]) if rank.has("rank") else "—",22,BLUE,true)
	position.custom_minimum_size.x=58
	position.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	var title := link(ui,head,str(team.get("name",tag)),Callable(ui,"_open_club_page").bind(tag),true)
	title.name="HLTVSceneClub_"+tag
	title.icon=Art.logo(tag)
	title.expand_icon=true
	title.add_theme_constant_override("icon_max_width",38)
	title.add_theme_font_size_override("font_size",19)
	title.custom_minimum_size.y=46
	var details := VBoxContainer.new()
	details.add_theme_constant_override("separation",1)
	head.add_child(details)
	text(ui,details,"%d очков"%int(rank["points"]) if rank.has("points") else "Нет очков",15,INK,true)
	text(ui,details,"Рейтинг состава · %d"%int(team.get("rating",rank.get("rating",0))),11,MUTED)
	var tier := str(team.get("tier",rank.get("tier","")))
	if not tier.is_empty(): text(ui,details,tier,11,BLUE,true)
	if tag==str(contract.get("tag","")): text(ui,body,"ВАША КОМАНДА",11,D.GREEN,true)
	var roster := HFlowContainer.new()
	roster.add_theme_constant_override("h_separation",5)
	roster.add_theme_constant_override("v_separation",4)
	body.add_child(roster)
	var own: bool=tag==str(contract.get("tag","")) and int(Contract.state(ui.career)["bench_since"])==0
	var lineup: Array=Pro.lineup(ui.career,team,own)
	for member in lineup:
		var id := str(member.get("id",""))
		var nick := str(member.get("name",id))
		var player: Button=ui._profile_button(id,nick,36,90)
		player.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		player.custom_minimum_size.y=38
		player.add_theme_font_size_override("font_size",13)
		roster.add_child(player)
	if lineup.is_empty(): text(ui,roster,"Состав пока не опубликован",12,MUTED)

static func _render(ui,list: VBoxContainer,teams: Array,ranks: Dictionary,state: Dictionary,counter: Label,previous: Button,next: Button) -> void:
	for child in list.get_children():
		list.remove_child(child)
		child.queue_free()
	var query := str(state.get("query","")).strip_edges().to_lower()
	var tier := str(state.get("tier",""))
	var filtered: Array=[]
	for team in teams:
		var tag := str(team.get("tag",""))
		var rank: Dictionary=ranks.get(tag,{})
		if not tier.is_empty() and str(rank.get("tier",team.get("tier","")))!=tier: continue
		if not query.is_empty() and not (str(team.get("name","")).to_lower().contains(query) or tag.to_lower().contains(query)): continue
		filtered.append(team)
	var pages := maxi(1,ceili(float(filtered.size())/float(PER_PAGE)))
	var page := clampi(int(state.get("page",0)),0,pages-1)
	state["page"]=page
	counter.text="%d / %d  ·  %d команд"%[page+1,pages,filtered.size()]
	previous.disabled=page==0
	next.disabled=page>=pages-1
	var contract: Dictionary=Contract.state(ui.career)["contract"]
	var offset := page*PER_PAGE
	for i in range(offset,mini(offset+PER_PAGE,filtered.size())):
		var team: Dictionary=filtered[i]
		var rank: Dictionary=ranks.get(str(team.get("tag","")),{})
		_club_row(ui,list,team,rank,contract,i%2==1)
	if filtered.is_empty():
		var empty := block(list,DARK)
		text(ui,empty,"Команды не найдены" if not query.is_empty() else "Нет команд в этой категории",14,MUTED)

static func _query_changed(query: String,ui,list: VBoxContainer,teams: Array,ranks: Dictionary,state: Dictionary,counter: Label,previous: Button,next: Button) -> void:
	state["query"]=query
	state["page"]=0
	_render(ui,list,teams,ranks,state,counter,previous,next)

static func _tier_changed(index: int,ui,list: VBoxContainer,teams: Array,ranks: Dictionary,state: Dictionary,counter: Label,previous: Button,next: Button) -> void:
	var filters := ["","T1","T2","T3"]
	state["tier"]=filters[clampi(index,0,filters.size()-1)]
	state["page"]=0
	_render(ui,list,teams,ranks,state,counter,previous,next)

static func _turn(delta: int,ui,list: VBoxContainer,teams: Array,ranks: Dictionary,state: Dictionary,counter: Label,previous: Button,next: Button) -> void:
	state["page"]=int(state["page"])+delta
	_render(ui,list,teams,ranks,state,counter,previous,next)

static func directory(ui,parent: Control,source: Array,ranks: Dictionary,filter_tier: bool=false,scope: String="ranking") -> void:
	var teams: Array=source.duplicate()
	teams.sort_custom(func(a: Dictionary,b: Dictionary) -> bool:
		var ra: int=int(ranks.get(str(a.get("tag","")),{}).get("rank",99999))
		var rb: int=int(ranks.get(str(b.get("tag","")),{}).get("rank",99999))
		if ra!=rb: return ra<rb
		return str(a.get("tag",""))<str(b.get("tag","")))
	var controls := block(parent,DARK)
	var filters := HBoxContainer.new()
	filters.add_theme_constant_override("separation",6)
	controls.add_child(filters)
	var search := LineEdit.new()
	search.name="HLTVSceneSearch"
	search.placeholder_text="Поиск команды или тега"
	search.clear_button_enabled=true
	search.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	search.custom_minimum_size.y=36
	filters.add_child(search)
	var tier_picker := OptionButton.new()
	if filter_tier:
		tier_picker.add_item("Все тиры")
		for tier in ["Tier 1","Tier 2","Tier 3"]: tier_picker.add_item(tier)
		filters.add_child(tier_picker)
	else:
		tier_picker.free()
	var list := VBoxContainer.new()
	list.name="HLTVSceneDirectory"
	list.add_theme_constant_override("separation",4)
	parent.add_child(list)
	var pager := HBoxContainer.new()
	pager.add_theme_constant_override("separation",8)
	parent.add_child(pager)
	var previous := Button.new()
	previous.text="‹ Назад"
	previous.custom_minimum_size=Vector2(100,34)
	previous.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
	pager.add_child(previous)
	var counter := text(ui,pager,"",12,MUTED,true,true)
	counter.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	counter.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	var next := Button.new()
	next.text="Далее ›"
	next.custom_minimum_size=Vector2(100,34)
	next.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
	pager.add_child(next)
	var state_key := "hltv_directory_"+scope
	var state: Dictionary=ui.get_meta(state_key,{"page":0,"query":"","tier":""})
	ui.set_meta(state_key,state)
	search.text=str(state.get("query",""))
	if filter_tier:
		var selected := ["","T1","T2","T3"].find(str(state.get("tier","")))
		tier_picker.select(maxi(0,selected))
	search.text_changed.connect(_query_changed.bind(ui,list,teams,ranks,state,counter,previous,next))
	if filter_tier:
		tier_picker.item_selected.connect(_tier_changed.bind(ui,list,teams,ranks,state,counter,previous,next))
	previous.pressed.connect(_turn.bind(-1,ui,list,teams,ranks,state,counter,previous,next))
	next.pressed.connect(_turn.bind(1,ui,list,teams,ranks,state,counter,previous,next))
	_render(ui,list,teams,ranks,state,counter,previous,next)

static func sidebar(ui,parent: Control,rankings: Array,life: Dictionary) -> void:
	heading(ui,parent,"МИРОВОЙ РЕЙТИНГ")
	var box := block(parent,DARK)
	for club in rankings.slice(0,5):
		var b := link(ui,box,"#%d  %s  ·  %d"%[int(club["rank"]),str(club["name"]),int(club["points"])],Callable(ui,"_open_club_page").bind(str(club["tag"])),true)
		b.icon=Art.logo(str(club["tag"]))
		b.expand_icon=true
		b.add_theme_constant_override("icon_max_width",24)
	link(ui,box,"Весь рейтинг →",Callable(ui,"_open_career_page").bind("CLUBS"),true)
	heading(ui,parent,"ПОСЛЕДНИЕ НОВОСТИ")
	var news := block(parent,DARK)
	for event in life.get("events",[]).slice(0,5):
		text(ui,news,"День %d"%int(event.get("day",0)),11,BLUE,true)
		var title := text(ui,news,UI.event_text(str(event.get("text","")),ui.ui_language),13,INK)
		title.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
		news.add_child(HSeparator.new())
	if life.get("events",[]).is_empty(): text(ui,news,"Событий пока нет",12,MUTED)
	link(ui,news,"Все новости →",Callable(ui,"_select_page_section").bind("NEWS"),true)
	heading(ui,parent,"РАЗДЕЛЫ")
	var nav := block(parent,DARK)
	link(ui,nav,"Статистика и результаты",Callable(ui,"_show_page").bind("PRO_STATS"),true)
	link(ui,nav,"Турниры и расписание",Callable(ui,"_show_page").bind("TOURNAMENTS"),true)

static func tier_page(ui,parent: Control,tier_data: Dictionary,elo: int,rankings: Array,ranks: Dictionary,life: Dictionary) -> void:
	var teams: Array=tier_data["teams"]
	var threshold := int(tier_data["threshold"])
	var tier := str(tier_data["tier"])
	heading(ui,parent,"%s / %s"%[tier,str(tier_data["subtitle"])],"%d команд"%teams.size())
	var info := block(parent,DARK,7)
	var status := text(ui,info,"Допуск: %d ELO · %s"%[threshold,"доступен" if elo>=threshold else "пока недоступен для игрока"],13,D.GREEN if elo>=threshold else MUTED)
	status.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	var wide := D.width(ui)>=1080.0
	var layout := D.row(parent,wide,10)
	var content := D.column(layout,3.0)
	directory(ui,content,teams,ranks,false,tier)
	if wide:
		var rail := D.column(layout,1.0)
		rail.custom_minimum_size.x=250
		sidebar(ui,rail,rankings,life)
	else:
		sidebar(ui,layout,rankings,life)

static func ranking_page(ui,parent: Control,rankings: Array) -> void:
	heading(ui,parent,"Рейтинг команд Counter-Strike","%d клубов"%rankings.size())
	var note := text(ui,parent,"Позиции по официальным результатам игрового мира; рейтинг состава показан отдельно.",13,MUTED)
	note.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	directory(ui,parent,rankings,rank_index(rankings),true)
