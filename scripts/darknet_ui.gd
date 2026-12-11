extends VBoxContainer

const UISizes = preload("res://scripts/interface_ui.gd")
const Studio = preload("res://scripts/studio_art.gd")

const SharedUI = preload("res://scripts/interface_ui.gd")
const Data = preload("res://scripts/darknet_preview.gd")
const Trade = preload("res://scripts/darknet_trade.gd")
const Service = preload("res://scripts/darknet_service.gd")
const Accounts = preload("res://scripts/faceit_accounts.gd")
const Market = preload("res://scripts/faceit_account_market.gd")
const Badge = preload("res://scripts/faceit_level_badge.gd")
const ContractView = preload("res://scripts/darknet_contract_panel.gd")
const Room = preload("res://scripts/darknet_contract_room.gd")
const FinanceChart = preload("res://scripts/darknet_finance_chart.gd")
const MarketStatus = preload("res://scripts/darknet_market_status.gd")
const Dates = preload("res://scripts/career_dates.gd")
const BG := Color("#0c1018")
const PANEL := Color("#151b26")
const RAISED := Color("#202735")
const EDGE := Color("#394352")
const RED := Color("#f35c66")
const MARKET_ACCENT := Color("#e88bb2")
const TEXT := Color("#eef0f5")
const MUTED := Color("#a6adbb")
const GREEN := Color("#83d3a3")
const PAGE_SIZE := 8
const AMBER := Color("#eab875")
const JOB_PAGE_SIZE := 6

var host: Control
var c: Dictionary
var section := "market"
var selected := ""
var page := 0
var min_elo := 400
var max_elo := 10000
var max_price := 10000000
var needle := ""
var ascending := false
var notice := ""
var form_account := ""
var root_body: VBoxContainer
var boost_mode := "customer"
var job_page := 0
var job_sort := 0
var job_eligible := false
var manual_order := true
var market_sort := 0
var finance_year := ""
var finance_month := 0
var live_form_refresh := Callable()

static func platform_theme() -> Theme:
	var t := SharedUI.make_theme().duplicate(true) as Theme
	SharedUI.apply_control_skin(t,BG,PANEL,EDGE,RED,TEXT,MUTED)
	for state in ["normal","hover","pressed","disabled"]:
		t.set_stylebox(state,"OptionButton",SharedUI.surface(RAISED,RED if state=="hover" else EDGE,6))
	return t

static func open_site(ui: Control) -> void:
	var site = load("res://scripts/darknet_ui.gd").new()
	site.name = "DarknetPage"
	ui.page_container.add_child(site)
	site.setup(ui)

func trn(ru: String,en: String) -> String:
	return ru if host.ui_language=="ru" else en

func setup(ui: Control) -> void:
	host=ui
	c=host.career
	theme=platform_theme()
	size_flags_horizontal=Control.SIZE_EXPAND_FILL
	add_theme_constant_override("separation",10)
	var memory: Dictionary=host.get_meta("darknet_view",{})
	section=str(memory.get("section","market"))
	if not section in Data.SECTIONS: section="market"
	selected=str(memory.get("selected",""))
	page=maxi(0,int(memory.get("page",0)))
	min_elo=int(memory.get("min_elo",400))
	max_elo=int(memory.get("max_elo",10000))
	max_price=int(memory.get("max_price",10000000))
	needle=str(memory.get("needle",""))
	ascending=bool(memory.get("ascending",false))
	market_sort=clampi(int(memory.get("market_sort",1 if ascending else 0)),0,3)
	finance_year=str(memory.get("finance_year",""))
	finance_month=clampi(int(memory.get("finance_month",0)),0,12)
	boost_mode=str(memory.get("boost_mode","customer"))
	if not boost_mode in ["customer","work"]: boost_mode="customer"
	job_page=maxi(0,int(memory.get("job_page",0)))
	job_sort=clampi(int(memory.get("job_sort",0)),0,2)
	job_eligible=bool(memory.get("job_eligible",false))
	manual_order=bool(memory.get("manual_order",true))
	_render()

func _remember() -> void:
	host.set_meta("darknet_view",{"section":section,"selected":selected,"page":page,"min_elo":min_elo,"max_elo":max_elo,"max_price":max_price,"needle":needle,"ascending":ascending,"market_sort":market_sort,"boost_mode":boost_mode,"job_page":job_page,"job_sort":job_sort,"job_eligible":job_eligible,"manual_order":manual_order,"finance_year":finance_year,"finance_month":finance_month})

func _clear(node: Node) -> void:
	for child in node.get_children():
		node.remove_child(child)
		child.queue_free()

func _label(parent: Control, value: String, size: int = 13, color: Color = TEXT) -> Label:
	var l := Label.new()
	l.text=value
	l.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_size_override("font_size",size)
	l.add_theme_color_override("font_color",color)
	parent.add_child(l)
	return l

func _box(parent: Control, tint: Color = PANEL, min_width: float = 0.0) -> VBoxContainer:
	var panel := PanelContainer.new()
	panel.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	panel.custom_minimum_size.x=min_width
	panel.add_theme_stylebox_override("panel",host._make_style(tint,EDGE,9))
	parent.add_child(panel)
	var margin := MarginContainer.new()
	for edge in ["left","right","top","bottom"]: margin.add_theme_constant_override("margin_"+edge,12)
	panel.add_child(margin)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation",8)
	margin.add_child(v)
	return v

func _flow(parent: Control) -> HFlowContainer:
	var row := HFlowContainer.new()
	row.add_theme_constant_override("h_separation",8)
	row.add_theme_constant_override("v_separation",8)
	parent.add_child(row)
	return row

func _button(parent: Control, value: String, cb: Callable, active: bool = false) -> Button:
	var btn := Button.new()
	btn.text=value
	btn.custom_minimum_size.y = UISizes.BUTTON_HEIGHT
	btn.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
	btn.add_theme_constant_override("h_separation",10)
	btn.add_theme_color_override("font_color",TEXT)
	btn.add_theme_color_override("font_hover_color",TEXT)
	var normal: StyleBoxFlat = host._make_style(Color("#67313a") if active else RAISED,RED if active else EDGE,7)
	if active: normal.border_width_bottom=2
	btn.add_theme_stylebox_override("normal",normal)
	btn.add_theme_stylebox_override("hover",host._make_style(Color("#38303c"),RED,7))
	var pressed: StyleBoxFlat = host._make_style(Color("#783842"),RED,7)
	btn.add_theme_stylebox_override("pressed",pressed)
	btn.add_theme_stylebox_override("hover_pressed",pressed)
	for state in ["font_pressed_color","font_hover_pressed_color","font_focus_color"]:
		btn.add_theme_color_override(state,TEXT)
	btn.tooltip_text=value
	btn.add_theme_stylebox_override("disabled",host._make_style(PANEL,EDGE,7))
	btn.add_theme_color_override("font_disabled_color",MUTED)
	if cb.is_valid(): btn.pressed.connect(cb)
	else: btn.disabled=true
	parent.add_child(btn)
	return btn

func _stat(parent: Control, heading: String, value: String, ink: Color = TEXT) -> Label:
	var cell:=_box(parent,BG,118)
	cell.add_theme_constant_override("separation",3)
	_label(cell,heading,12,MUTED)
	return _label(cell,value,22,ink)

func _section(parent: Control, title: String, description: String) -> void:
	var prompt := HBoxContainer.new()
	prompt.add_theme_constant_override("separation",10)
	parent.add_child(prompt)
	_label(prompt,">_",30,MARKET_ACCENT)
	var name_label := _label(prompt,title,32,TEXT)
	name_label.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	name_label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	_label(parent,description,13,MUTED)
	var rule := HSeparator.new()
	parent.add_child(rule)

func _progress(parent: Control,done: int,total: int,caption: String) -> void:
	_label(parent,caption,13,MUTED)
	var bar:=ProgressBar.new()
	bar.name="DarknetProgress"
	bar.max_value=maxi(1,total)
	bar.value=clampi(done,0,maxi(1,total))
	bar.show_percentage=false
	bar.custom_minimum_size.y=8
	bar.add_theme_stylebox_override("background",host._make_style(BG,EDGE,4))
	bar.add_theme_stylebox_override("fill",host._make_style(GREEN,GREEN,4))
	parent.add_child(bar)

func _nav(parent: Control) -> void:
	var names := {"market":trn("Аккаунты","Accounts"),"sell":trn("Продажа","Sell"),"boost":trn("Буст","Boost"),"boosters":trn("Исполнители","Executors"),"deals":trn("Мои сделки","My deals"),"messages":trn("Сообщения","Messages"),"risks":trn("Правила","Rules")}
	for key in Data.SECTIONS:
		var title:=str(names[key])
		if key=="messages":
			var attention:=_business_attention()
			if attention>0: title+="  ·  "+str(attention)
		var btn := _button(parent,title,_view.bind(key),section==key)
		btn.name="DarknetNav_"+key
		btn.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		btn.custom_minimum_size.y=38
		var skin: StyleBoxFlat=host._make_style(Color("#2a2030") if section==key else Color.TRANSPARENT,MARKET_ACCENT if section==key else EDGE,3)
		skin.set_border_width_all(0)
		skin.border_width_bottom=3 if section==key else 1
		btn.add_theme_stylebox_override("normal",skin)
		btn.add_theme_color_override("font_color",MARKET_ACCENT if section==key else MUTED)

func _view(key: String) -> void:
	if not key in Data.SECTIONS: return
	section=key
	notice=""
	var ancestor: Node=get_parent()
	while ancestor!=null and not ancestor is ScrollContainer: ancestor=ancestor.get_parent()
	if ancestor is ScrollContainer: ancestor.set_deferred("scroll_vertical",0)
	form_account=""
	_remember()
	_render()

func refresh_from_clock() -> void:
	# Keep unfinished prices/orders intact. Their actions already revalidate
	# against the authoritative current balance and account state.
	var funds: Dictionary=Market.funds(c,"you")
	var balance := find_child("DarknetLiveBalance",true,false) as Label
	var available := find_child("DarknetLiveAvailable",true,false) as Label
	var day := find_child("DarknetLiveDay",true,false) as Label
	if is_instance_valid(balance): balance.text="$%d"%int(funds["balance"])
	if is_instance_valid(available): available.text="$%d"%int(funds["available"])
	if is_instance_valid(day): day.text=str(int(c.get("day",1)))
	if section=="sell": return
	if section=="boost" and boost_mode=="customer" and is_instance_valid(find_child("DarknetOrderTarget",true,false)):
		if live_form_refresh.is_valid(): live_form_refresh.call()
		return
	_render()

func _render() -> void:
	live_form_refresh=Callable()
	_clear(self)
	var header:=_box(self,BG)
	var top:=_flow(header)
	var brand:=VBoxContainer.new()
	brand.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	brand.add_theme_constant_override("separation",2)
	if host.get_viewport_rect().size.x>=1200.0: Studio.art(top,"DARK",Vector2(74,40))
	top.add_child(brand)
	_label(brand,"DARKNET //",34,MARKET_ACCENT)
	_label(brand,"PRIVATE MARKET  /  FICTIONAL NETWORK",12,AMBER)
	_label(brand,trn("РЫНОК КИБЕРСПОРТА  ·  АНОНИМНАЯ ЗОНА","ESPORTS MARKET  ·  ANONYMOUS ZONE"),11,MUTED)
	var funds: Dictionary=Market.funds(c,"you")
	_stat(top,trn("Баланс","Balance"),"$%d"%int(funds["balance"]),GREEN).name="DarknetLiveBalance"
	_stat(top,trn("Доступно","Available"),"$%d"%int(funds["available"])).name="DarknetLiveAvailable"
	_stat(top,trn("Игровой день","Career day"),str(int(c.get("day",1)))).name="DarknetLiveDay"
	_nav(_flow(header))
	root_body=VBoxContainer.new()
	root_body.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	root_body.add_theme_constant_override("separation",6)
	add_child(root_body)
	if not notice.is_empty():
		var feedback:=_box(root_body,RAISED)
		_label(feedback,notice,14,TEXT)
	match section:
		"market": _market()
		"sell": _sell()
		"boost": _boost()
		"boosters": _boosters()
		"deals": _deals()
		"messages": _messages()
		"risks": _risks()
	_remember()
	SharedUI.stabilize_layout(self)

func _market() -> void:
	_section(root_body,trn("Рынок аккаунтов","Account market"),trn("Аккаунты FACEIT на продажу. Сравнивай рейтинг, историю и цену.","FACEIT accounts for sale. Compare rating, history and price."))
	var filters := _box(root_body)
	var row := _flow(filters)
	var search := LineEdit.new()
	search.name="DarknetSearch"
	search.placeholder_text=trn("Никнейм, лот или продавец","Nickname, lot or seller")
	search.text=needle
	search.custom_minimum_size.x=220
	search.clear_button_enabled=true
	search.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	row.add_child(search)
	var elo := SpinBox.new()
	elo.min_value=400
	elo.max_value=10000
	elo.step=50
	elo.value=min_elo
	elo.prefix="ELO ≥ "
	elo.custom_minimum_size.x=120
	row.add_child(elo)
	var ceiling := SpinBox.new()
	ceiling.min_value=400
	ceiling.max_value=10000
	ceiling.step=50
	ceiling.value=max_elo
	ceiling.prefix="ELO ≤ "
	ceiling.custom_minimum_size.x=128
	row.add_child(ceiling)
	var price := SpinBox.new()
	price.min_value=1
	price.max_value=10000000
	price.value=max_price
	price.prefix="$ ≤ "
	price.custom_minimum_size.x=140
	row.add_child(price)
	var sort := OptionButton.new()
	sort.add_item(trn("Дорогие первыми","Highest price first"))
	sort.add_item(trn("Дешёвые первыми","Lowest price first"))
	sort.add_item(trn("По ELO","Highest Elo"))
	sort.add_item(trn("Сначала новые","Newest first"))
	sort.select(market_sort)
	row.add_child(sort)
	var apply := _button(row,trn("Применить","Apply"),func():
		needle=search.text.strip_edges()
		min_elo=int(elo.value)
		max_elo=maxi(min_elo,int(ceiling.value))
		max_price=int(price.value)
		market_sort=sort.selected
		ascending=market_sort==1
		page=0
		_render(),true)
	apply.name="DarknetApplyFilters"
	_button(row,trn("Сбросить","Reset"),func():
		needle=""
		min_elo=400
		max_elo=10000
		max_price=10000000
		ascending=false
		market_sort=0
		page=0
		_render())
	search.text_submitted.connect(func(_value):apply.pressed.emit())
	var offers := Data.offers(c)
	var filtered := offers.filter(func(a):return int(a["elo"])>=min_elo and int(a["elo"])<=max_elo and int(a["price"])<=max_price and (needle.is_empty() or (str(a["lot"])+" "+str(a["seller"])+" "+str(a["name"])).to_lower().contains(needle.to_lower())))
	if market_sort==1: filtered.reverse()
	elif market_sort==2: filtered.sort_custom(func(a,b):return int(a["elo"])>int(b["elo"]) if a["elo"]!=b["elo"] else str(a["lot"])<str(b["lot"]))
	elif market_sort==3: filtered.sort_custom(func(a,b):return int(a.get("listed",0))>int(b.get("listed",0)) if a.get("listed",0)!=b.get("listed",0) else str(a["lot"])<str(b["lot"]))
	_label(root_body,trn("Найдено: %d / %d","Found: %d / %d")%[filtered.size(),offers.size()],12,MUTED)
	if filtered.is_empty():
		var empty_row:=_flow(root_body)
		var empty_panel:=_box(empty_row,PANEL,310)
		_label(empty_panel,trn("Предложения","Listings"),20,TEXT)
		var glyph:=_label(empty_panel,"◇",34,MARKET_ACCENT)
		glyph.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
		var empty_title:=_label(empty_panel,trn("Нет подходящих предложений","No matching listings"),18,TEXT)
		empty_title.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
		var empty_detail:=_label(empty_panel,trn("Новые предложения могут появляться каждую игровую неделю. Измени фильтры или вернись позже.","New listings may appear each game week. Change filters or return later."),14,MUTED)
		empty_detail.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
		var shortcuts:=VBoxContainer.new()
		shortcuts.custom_minimum_size.x=210
		shortcuts.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		empty_row.add_child(shortcuts)
		var deals_card:=_box(shortcuts)
		_label(deals_card,trn("Мои сделки","My deals"),18,TEXT)
		_label(deals_card,trn("Текущие и завершённые сделки.","Current and completed deals."),13,MUTED)
		_button(deals_card,trn("Открыть сделки →","Open deals →"),_view.bind("deals"))
		var rules_card:=_box(shortcuts)
		_label(rules_card,trn("Правила площадки","Market rules"),18,TEXT)
		_button(rules_card,trn("Открыть правила →","Open rules →"),_view.bind("risks"))
		return
	# Browser chrome consumes part of the window: budget against the real workspace.
	var page_size := clampi(floori((host.page_scroll.size.y-400.0)/70.0),3,PAGE_SIZE)
	page=clampi(page,0,maxi(0,ceili(float(filtered.size())/page_size)-1))
	var visible_rows := filtered.slice(page*page_size,(page+1)*page_size)
	var current: Dictionary=visible_rows[0]
	for a in visible_rows:
		if a["lot"]==selected: current=a; break
	selected=str(current["lot"])
	var content: Container = HBoxContainer.new() if host.get_viewport_rect().size.x>=1100 else VBoxContainer.new()
	content.add_theme_constant_override("separation",10)
	root_body.add_child(content)
	var list := _box(content)
	var pagination := _flow(list)
	_label(pagination,trn("Лоты · %d из %d","Listings · %d of %d")%[page+1,ceili(float(filtered.size())/page_size)],14,TEXT).size_flags_horizontal=Control.SIZE_EXPAND_FILL
	var prev := _button(pagination,"‹",_change_page.bind(-1))
	prev.custom_minimum_size.x=38
	prev.disabled=page==0
	var next := _button(pagination,"›",_change_page.bind(1))
	next.custom_minimum_size.x=38
	next.disabled=(page+1)*page_size>=filtered.size()
	for a in visible_rows:
		var id := str(a["lot"])
		var metric := Data.metrics(a["history"])
		var state_text:=trn("Твой лот","Your listing") if a["own"] else (trn("В продаже","For sale") if a["available"] else trn("Занят","Busy"))
		var button := _button(list,"%s    $%d\n%d ELO · K/D %s · %s"%[str(a["name"]),int(a["price"]),int(a["elo"]),str(metric["kd"]),state_text],_select_lot.bind(id),id==selected)
		button.name="DarknetLot_"+id
		button.icon=Badge.texture(int(a["elo"]))
		button.expand_icon=true
		button.add_theme_constant_override("icon_max_width",42)
		button.alignment=HORIZONTAL_ALIGNMENT_LEFT
		button.custom_minimum_size.y=54
		button.clip_text=true
		button.tooltip_text=str(a["seller"])+" · "+id
	_detail(content,current)

func _select_lot(id: String) -> void:
	selected=id
	_render()

func _change_page(delta: int) -> void:
	page=maxi(0,page+delta)
	selected=""
	_render()

func _detail(parent: Control,a: Dictionary) -> void:
	var box := _box(parent,RAISED,290)
	_label(box,str(a["name"]),22)
	_label(box,"FACEIT // #%s"%str(a["lot"]),13,MUTED)
	_label(box,trn("Твоё объявление","Your listing") if a["own"] else (trn("В продаже","For sale") if a["available"] else trn("Владелец занят","Seller busy")),12,GREEN if a["available"] else MUTED)
	var head := _flow(box)
	head.add_child(Badge.make(int(a["elo"]),host.ui_language=="ru",Badge.MARKET_SIZE))
	_label(head,"%d ELO"%int(a["elo"]),28,RED)
	var price_bar:=_flow(box)
	_stat(price_bar,trn("Цена","Price"),"$%d"%int(a["price"]),GREEN)
	_stat(price_bar,trn("Уровень FACEIT","FACEIT level"),str(Badge.level(int(a["elo"]))))
	if a["own"]:
		_button(box,trn("Изменить объявление","Manage listing"),_view.bind("sell"),true)
	else:
		var allowed:=Trade.can_purchase(c,"you",Trade.resolve_lot(c,str(a["lot"])),int(c.get("day",1)),int(a["price"]))
		var buy:=_button(box,trn("Купить аккаунт","Buy account"),_confirm_buy.bind(str(a["lot"]),int(a["price"]),str(a["name"])),true)
		buy.name="DarknetBuy"
		buy.disabled=not allowed
		if not allowed: _label(box,trn("Недостаточно денег, нет свободного слота или владелец занят.","Insufficient funds, no free slot or seller is busy."),12,MUTED)
	var stats := Data.metrics(a["history"])
	var metrics := _flow(box)
	for item in [["K/D",stats["kd"]],["ADR",stats["adr"]],["WR",stats["wr"]]]:
		var card := _box(metrics,BG,68)
		_label(card,str(item[0]),11,MUTED)
		_label(card,str(item[1]),18)
	_label(box,trn("Статистика последних %d матчей","Last %d matches")%a["history"].size(),11,MUTED)
	_label(box,trn("Матчей всего: %d","Total matches: %d")%int(a["matches"]))
	var wins:=int(a.get("wins",0))
	var losses:=int(a.get("losses",0))
	_label(box,trn("Победы / поражения: %d / %d","Wins / losses: %d / %d")%[wins,losses],13,MUTED)
	if wins+losses<int(a["matches"]): _label(box,trn("Неизвестных результатов: %d","Unknown results: %d")%(int(a["matches"])-wins-losses),12,MUTED)
	_label(box,trn("Возраст аккаунта: %d дн.","Account age: %d days")%maxi(0,int(c.get("day",1))-int(a["created"])),12,MUTED)
	_label(box,trn("Продавец: %s","Seller: %s")%str(a["seller"]),13,MUTED)
	_label(box,trn("Комиссия удерживается у продавца. Покупка не повышает навыки персонажа.","The fee is withheld from the seller. Buying does not improve character skill."),12,MUTED)
	_label(box,trn("Последние матчи","Recent matches"),16)
	var history: Array=a["history"]
	if history.is_empty(): _label(box,trn("Нет доступной истории","No available history"),12,MUTED)
	for row in history.slice(maxi(0,history.size()-5)):
		var won: bool=bool(row.get("won",false))
		var outcome := (trn("Победа","Win") if won else trn("Поражение","Loss")) if row.has("won") else "—"
		_label(box,"%s  %s  %s"%[str(row.get("map","—")),str(row.get("score","—")),outcome],12,(GREEN if won else RED) if row.has("won") else MUTED)

func _confirm_buy(lot: String,price: int,nickname: String) -> void:
	var dialog:=ConfirmationDialog.new()
	dialog.title=trn("Подтверждение покупки","Confirm purchase")
	dialog.dialog_text=trn("Купить %s за $%d? Аккаунт займёт свободный слот. Навыки не изменятся.","Buy %s for $%d? It will occupy a free slot. Skills do not change.")%[nickname,price]
	add_child(dialog)
	dialog.confirmed.connect(func():dialog.queue_free();_trade("buy",lot,price))
	dialog.canceled.connect(dialog.queue_free)
	dialog.popup_centered()

func _trade(kind: String,uid: String,price: int,confirmed: bool=false) -> void:
	if host.match_busy or host.activity_busy or host.planner_running or host.room_open: return
	var old_slot:=Accounts.active_id(c)
	var old_uid:=Trade.slot_uid(c,"you",old_slot)
	var saver:=host.get_node_or_null("/root/SaveManager")
	var ok:=saver!=null and Trade.action(c,kind,uid,price,Callable(saver,"stage_career"),confirmed)
	notice=trn("Операция выполнена.","Operation completed.") if ok else trn("Операция отклонена: проверь деньги, слот, статус объявления и сохранение.","Operation rejected: check funds, slot, listing status and save.")
	if ok:
		if old_slot!=Accounts.active_id(c) or old_uid!=Trade.slot_uid(c,"you",Accounts.active_id(c)):
			if host.has_method("_reset_faceit_account_view"): host._reset_faceit_account_view(not Accounts.signed_in(c))
		if host.has_method("_refresh_topbar"): host._refresh_topbar()
	_render()

func _own_picker(parent: Control, owned: Array) -> Dictionary:
	if owned.is_empty(): return {}
	var picker := OptionButton.new()
	picker.name="DarknetOwnAccount"
	picker.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	var selected_index := 0
	for i in range(owned.size()):
		var a: Dictionary=owned[i]
		picker.add_item("%s · %d ELO"%[str(a["name"]),int(a["elo"])])
		if str(a["id"])==form_account: selected_index=i
	picker.select(selected_index)
	parent.add_child(picker)
	picker.item_selected.connect(func(i):form_account=str(owned[i]["id"]);_render())
	form_account=str(owned[selected_index]["id"])
	return owned[selected_index]

func _save(kind: String,id: String,amount: int,remove: bool = false) -> void:
	if host.match_busy or host.activity_busy or host.planner_running or host.room_open: return
	var saver := host.get_node_or_null("/root/SaveManager")
	var ok := saver!=null and Data.change_draft(c,kind,id,amount,Callable(saver,"stage_career"),remove)
	notice=trn("Черновик обновлён. Деньги и аккаунты не изменены.","Draft updated. Money and accounts are unchanged.") if ok else trn("Не удалось сохранить черновик.","Could not save draft.")
	_render()

func _sell() -> void:
	_section(root_body,trn("Продажа аккаунта","Sell account"),trn("Управляй объявлением и заранее проверяй чистую выплату.","Manage your listing and check the exact net payout."))
	var box := _box(root_body)
	_label(box,trn("1. Выбери свой аккаунт","1. Select your account"),16)
	var owned := Data.own_accounts(c)
	var a := _own_picker(box,owned)
	if a.is_empty():
		_label(box,trn("Нет аккаунтов для продажи.","No owned accounts."),14,MUTED)
		return
	var profile:=_flow(box)
	profile.add_child(Badge.make(int(a["elo"]),host.ui_language=="ru",48))
	_stat(profile,"ELO",str(a["elo"]))
	_stat(profile,trn("Матчи","Matches"),str(a["matches"]))
	_stat(profile,trn("Оценка рынка","Market estimate"),"$%d"%int(a["quote"]),GREEN)
	_label(box,trn("2. Цена объявления","2. Listing price"),16)
	_label(box,trn("Если продать последний аккаунт, для FACEIT понадобится другой аккаунт. Новая регистрация стоит $100.","After selling the last account, FACEIT requires another account. New registration costs $100.") if owned.size()==1 else trn("Навыки, деньги и карьера останутся у персонажа.","Skills, money and career stay with the character."),13,MUTED)
	var uid:=Trade.slot_uid(c,"you",str(a["id"]))
	var existing: Dictionary=Trade.state(c)["listings"].get(uid,{})
	var draft: Dictionary=Data.drafts(c).get("sale",{}).get(str(a["id"]),{})
	var price := SpinBox.new()
	price.name="DarknetSalePrice"
	price.min_value=1
	price.max_value=10000000
	price.prefix="$ "
	price.value=maxi(1,int(existing.get("price",draft.get("amount",a["quote"]))))
	box.add_child(price)
	var amounts:=_flow(box)
	var net:=_stat(amounts,trn("Ты получишь","Net payout"),"",GREEN)
	var fee:=_stat(amounts,trn("Комиссия","Fee"),"",MUTED)
	var refresh:=func(v):
		net.text="$%d"%(int(v)-Trade.fee(int(v)))
		fee.text="$%d"%Trade.fee(int(v))
	price.value_changed.connect(refresh)
	refresh.call(price.value)
	var check:=CheckBox.new()
	check.text=trn("Подтверждаю риск потери доступа к FACEIT","Confirm loss-of-access risk")
	check.visible=owned.size()==1
	box.add_child(check)
	var btn := _button(box,trn("Выставить на продажу","Publish listing") if existing.is_empty() else trn("Изменить цену","Change price"),func():_trade("publish",uid,int(price.value),check.button_pressed),true)
	btn.name="DarknetSaveSale"
	btn.disabled=int(a["quote"])<=0 or not Service.state(c)["active"].is_empty() or (owned.size()==1 and not check.button_pressed)
	check.toggled.connect(func(v):btn.disabled=int(a["quote"])<=0 or not Service.state(c)["active"].is_empty() or not v)
	if not existing.is_empty():
		_button(box,trn("Снять объявление","Cancel listing"),_trade.bind("cancel",uid,0))
	_label(box,trn("Объявление действует 28 игровых дней. До покупки аккаунт остаётся у тебя.","Listing expires after 28 game days. You retain the account until purchase."),12,MUTED)

func _service_action(kind: String, token: String = "") -> void:
	if host.match_busy or host.activity_busy or host.planner_running or host.room_open: return
	var old_slot:=Accounts.active_id(c)
	var old_uid:=Trade.slot_uid(c,"you",old_slot)
	var saver := host.get_node_or_null("/root/SaveManager")
	var ok := saver!=null and Service.action(c,kind,token,Callable(saver,"stage_career"))
	notice=trn("Договор оформлен.","Contract recorded.") if ok else trn("Операция недоступна: проверь срок, цель, слот и статус аккаунта.","Unavailable: check deadline, target, slot and account status.")
	if kind in ["bid","bid_flexible"]: notice=trn("Заказ получен.","Contract awarded.") if ok else trn("Заявка не прошла: конкуренция, тариф или ограничения аккаунта.","Bid unsuccessful: competition, rate or account restrictions.")
	if kind=="invite_duo":
		notice=trn("Напарник согласился. Пригласи его в FACEIT перед матчем.","Partner accepted. Invite them in FACEIT before a match.") if ok else trn("Исполнитель не согласился или сейчас недоступен.","Executor declined or is unavailable.")
	if ok:
		if old_slot!=Accounts.active_id(c) or old_uid!=Trade.slot_uid(c,"you",Accounts.active_id(c)):
			if host.has_method("_reset_faceit_account_view"): host._reset_faceit_account_view(not Accounts.signed_in(c))
		if host.has_method("_refresh_topbar"): host._refresh_topbar()
	_render()

func _customer_action(kind: String,uid: String="",target: int=0,budget_percent: int=100,manual: bool=true,expected: Dictionary={}) -> void:
	if host.match_busy or host.activity_busy or host.planner_running or host.room_open: return
	var old_slot:=Accounts.active_id(c)
	var old_uid:=Trade.slot_uid(c,"you",old_slot)
	var saver:=host.get_node_or_null("/root/SaveManager")
	var ok:=saver!=null and Service.customer_action(c,kind,uid,target,Callable(saver,"stage_career"),budget_percent,manual,expected)
	notice=trn("Заказ обновлён.","Order updated.") if ok else trn("Не удалось оформить заказ: проверь баланс, аккаунт и занятость.","Order failed: check balance, account and availability.")
	if kind=="choose" and not ok: notice=trn("Условия или доступность исполнителя изменились. Проверь обновлённые предложения.","Terms or availability changed. Review the refreshed bids.")
	if ok:
		if old_slot!=Accounts.active_id(c) or old_uid!=Trade.slot_uid(c,"you",Accounts.active_id(c)):
			if host.has_method("_reset_faceit_account_view"): host._reset_faceit_account_view(not Accounts.signed_in(c))
		if host.has_method("_refresh_topbar"): host._refresh_topbar()
	_render()

func _confirm_contract_close(customer: bool) -> void:
	var row: Dictionary=Service.customer_order(c) if customer else Service.state(c)["active"]
	if row.is_empty(): return
	var pending:=customer and str(row.get("executor","")).is_empty()
	var detail: Dictionary={"refund":row.get("escrow",0)} if pending else (Service.customer_progress(c,row) if customer else Service.progress(c))
	var dialog:=ConfirmationDialog.new()
	dialog.title=trn("Закрытие договора","Close contract")
	dialog.ok_button_text=trn("Подтвердить","Confirm")
	dialog.cancel_button_text=trn("Продолжить договор","Keep contract")
	var amount:=int(detail.get("refund",0)) if customer else int(detail.get("payable",0))
	dialog.dialog_text=(trn("Ожидаемый возврат: $%d.","Estimated refund: $%d.") if customer else trn("Ожидаемая выплата: $%d.","Estimated payout: $%d."))%amount
	dialog.dialog_text+="\n"+trn("Заказ будет закрыт. Уже сыгранные матчи и ELO сохранятся.","The contract will close. Played matches and Elo will be preserved.")
	add_child(dialog)
	dialog.confirmed.connect(func():
		if customer: _customer_action("cancel")
		else: _service_action("cancel")
	)
	dialog.canceled.connect(dialog.queue_free)
	dialog.confirmed.connect(dialog.queue_free)
	dialog.popup_centered(Vector2i(440,180))

func _contract_dashboard(parent: Control,row: Dictionary,p: Dictionary,customer: bool) -> void:
	var view:=ContractView.new()
	parent.add_child(view)
	view.setup(row,p,int(c.get("day",1)),customer,host.ui_language)
	var date:=Dates.date(int(row.get("deadline",c.get("day",1))))
	_label(parent,trn("Дедлайн: %02d.%02d.%04d","Deadline: %02d.%02d.%04d")%[int(date["day"]),int(date["month"]),int(date["year"])],12,MUTED)
	_button(parent,trn("Открыть закрытый канал договора  ›","Open private contract channel  ›"),_view.bind("messages"))

func _customer_order() -> void:
	var box:=_box(root_body)
	_label(box,trn("Твой заказ","Your order"),21)
	var row:=Service.customer_order(c)
	if not row.is_empty():
		var executor:=str(row.get("executor",""))
		_label(box,trn("Ожидает исполнителя","Waiting for executor") if executor.is_empty() else trn("Выполняется","In progress"),16,RED)
		var order_stats:=_flow(box)
		_stat(order_stats,trn("Стартовый ELO","Starting Elo"),str(row["start"]))
		_stat(order_stats,trn("Цель","Target"),str(row["target"]))
		_stat(order_stats,trn("Резерв","Escrow"),"$%d"%int(row["escrow"]),AMBER)
		if executor.is_empty():
			_label(box,trn("Поиск до дня %d · работа %d дн. с назначения","Search until day %d · work %d days from assignment")%[int(row.get("search_deadline",row["deadline"])),Service.Policy.work_term(row)],13)
		else:
			_label(box,trn("Срок: день %d · Матчей: %d","Due day %d · Maps: %d")%[int(row["deadline"]),int(row.get("completed_maps",0))],13)
		if not executor.is_empty():
			_label(box,trn("Исполнитель: %s","Executor: %s")%Data.alias(executor),16)
			_contract_dashboard(box,row,Service.customer_progress(c,row),true)
			if row.has("completion_forecast"):
				_label(box,trn("Оценка на момент назначения (не текущая):","Estimate at assignment (not current):"),11,MUTED)
				_forecast_line(box,row)
			if bool(row.get("flexible",false)): _label(box,trn("Согласованы скидка и увеличенный срок.","Discount and longer term agreed."),13,GREEN)
			if row.has("advertised_elo"): _label(box,trn("Заявленный ELO: %d · тариф %d%%","Claimed Elo: %d · rate %d%%")%[row["advertised_elo"],row["tariff_percent"]],13,MUTED)
			var helper:=str(row.get("helper",""))
			if not helper.is_empty(): _label(box,trn("Совместный буст · напарник %s","Duo boost · partner %s")%Data.alias(helper),13,MUTED)
			_label(box,trn("Аккаунт временно недоступен. Вернётся с результатами сыгранных матчей.","Account is on loan and returns with actual match results."),12,MUTED)
			var request: Dictionary=row.get("extension_request",{})
			if request.get("status","")=="PENDING" and Service.extension_available(c,row,executor,int(c.get("day",1))):
				_label(box,trn("Исполнитель просит ещё %d дней. Цена и цель не меняются.","Executor requests %d more days. Price and target stay unchanged.")%int(request["days"]),14,AMBER)
				_button(box,trn("Согласовать новый срок","Approve deadline"),_customer_action.bind("extend","",0))
				_button(box,trn("Отклонить","Decline"),_customer_action.bind("decline_extension","",0))
		else:
			if bool(row.get("manual_choice",false)):
				_label(box,trn("Отклики исполнителей","Executor bids"),18)
				var bids:=Service.customer_bids(c)
				if bids.is_empty(): _label(box,trn("Сейчас нет доступных откликов. Проверь позже.","No available bids now. Check later."),13,MUTED)
				var groups: Dictionary={}
				for bid in bids:
					var id:=str(bid["id"])
					if not groups.has(id): groups[id]=[]
					groups[id].append(bid)
				if not groups.is_empty(): _label(box,trn("%d исполнителей · %d предложений","%d executors · %d offers")%[groups.size(),bids.size()],12,MUTED)
				for id in groups:
					var variants: Array=groups[id]
					var bid: Dictionary=variants[0]
					var item:=_box(box,RAISED)
					_label(item,Data.alias(str(id)),18)
					var badges:=_flow(item)
					_stat(badges,trn("Заявленный ELO","Claimed Elo"),str(int(bid["claimed"])))
					_stat(badges,trn("Репутация","Reputation"),"%d/100"%int(bid["rating"]),GREEN)
					var done:=int(bid.get("verified_done",0))
					var failed:=int(bid.get("verified_failed",0))
					_stat(badges,trn("Выполнено / сорвано","Completed / failed"),"%d / %d"%[done,failed])
					if done+failed>0:
						_label(item,trn("Успешность по закрытым договорам: %d%%","Closed-contract completion: %d%%")%roundi(100.0*done/(done+failed)),12,MUTED)
					else:
						_label(item,trn("Нет подтверждённой истории. Заявленный ELO не проверен.","No verified history. Claimed Elo is unverified."),12,AMBER)
					if int(bid["previous_successes"])+int(bid["previous_failures"])>0: _label(item,trn("Ваши прошлые заказы: %d успешно / %d сорвано","Your past orders: %d completed / %d failed")%[int(bid["previous_successes"]),int(bid["previous_failures"])],12,MUTED)
					match str(bid.get("relationship","UNKNOWN")):
						"CIRCLE": _label(item,trn("Ваш проверенный круг","Your trusted circle"),13,GREEN)
						"KNOWN": _label(item,trn("Знакомый исполнитель","Known executor"),13,GREEN)
						"REFERRED": _label(item,trn("Личная рекомендация проверенного исполнителя","Personal recommendation from a trusted executor"),13,GREEN)
						"DISTRUST": _label(item,trn("Есть негативный личный опыт","Negative personal experience"),13,AMBER)
					for offer in variants:
						var quote_box:=_box(item,BG)
						var title:=trn("Встречное предложение · +%d дн.","Counter-offer · +%d days")%int(offer["extra_days"]) if bool(offer["flexible"]) else trn("Стандартные условия","Standard terms")
						_label(quote_box,title,13,GREEN if bool(offer["flexible"]) else TEXT)
						var details:=_flow(quote_box)
						_stat(details,trn("Цена","Price"),"$%d"%int(offer["quote"]),GREEN)
						_stat(details,trn("Вернётся из резерва","Escrow returned"),"$%d"%maxi(0,int(row["escrow"])-int(offer["quote"])))
						_stat(details,trn("Срок работы","Work term"),trn("%d дн.","%d days")%maxi(0,int(offer["due"])-int(c.get("day",1))))
						_label(quote_box,trn("Ориентир %d матчей · прогноз по графику %d","Estimated %d maps · projected schedule %d")%[int(offer["estimated_maps"]),int(offer["scheduled_maps"])],12,MUTED)
						_forecast_line(quote_box,offer)
						_button(quote_box,trn("Принять условия","Accept terms"),_customer_action.bind("choose",str(id),int(bool(offer["flexible"])),100,true,{"quote":int(offer["quote"]),"due":int(offer["due"])}))
			if not bool(row.get("manual_choice",false)):
				_label(box,trn("Автоподбор: заказ будет назначен при наличии подходящего исполнителя.","Automatic selection: the order will be assigned when a suitable executor is available."),13,GREEN)
				_button(box,trn("Выбирать самостоятельно","Choose manually"),_customer_action.bind("manual"))
			else:
				_button(box,trn("Включить автоматический поиск","Enable automatic matching"),_customer_action.bind("auto"))
			_label(box,trn("Резерв хранится до назначения. При изменении ELO цена пересчитывается в рамках бюджета; иначе заявка закрывается.","Escrow stays reserved until assignment. Elo changes trigger repricing within budget or closure."),12,MUTED)
		_button(box,trn("Отменить заказ","Cancel order"),_confirm_contract_close.bind(true))
		return
	if not Service.state(c)["active"].is_empty():
		_label(box,trn("Сначала заверши текущую работу на чужом аккаунте.","Finish the current job first."),13,MUTED)
		return
	_label(box,trn("1. Выбери аккаунт","1. Choose account"),14,MUTED)
	var a:=_own_picker(box,Data.own_accounts(c))
	if a.is_empty():
		_label(box,trn("Нет аккаунтов для заказа.","No owned accounts."),13,MUTED)
		return
	var start:=int(a["elo"])
	if start>=5000:
		_label(box,trn("Нет доступной цели.","No available target."),13,MUTED)
		return
	_label(box,trn("2. Укажи желаемый ELO","2. Set target Elo"),14,MUTED)
	var target:=SpinBox.new()
	target.name="DarknetOrderTarget"
	target.min_value=start+1
	target.max_value=mini(5000,start+1000)
	target.value=mini(5000,start+100)
	target.suffix=" ELO"
	box.add_child(target)
	var presets:=_flow(box)
	for gap in [50,100,200,500,1000]:
		var preset:=_button(presets,"+%d ELO"%gap,func():target.value=mini(5000,start+gap))
		preset.name="DarknetTargetPreset_"+str(gap)
		preset.disabled=start+gap>5000
	_label(box,trn("3. Выбери предельный бюджет","3. Choose maximum budget"),14,MUTED)
	var budget:=OptionButton.new()
	budget.name="DarknetOrderBudget"
	budget.add_item(trn("Эконом · до 80% тарифа","Economy · up to 80%"),80)
	budget.add_item(trn("Стандарт · до 100% тарифа","Standard · up to 100%"),100)
	budget.add_item(trn("Расширенный · до 130% тарифа","Extended · up to 130%"),130)
	budget.select(1)
	box.add_child(budget)
	var manual:=CheckBox.new()
	manual.name="DarknetManualChoice"
	manual.text=trn("Выбрать исполнителя вручную","Choose executor manually")
	manual.button_pressed=manual_order
	box.add_child(manual)
	manual.toggled.connect(func(value):manual_order=value;_remember())
	_label(box,trn("Сними галочку для автоматического назначения по тем же критериям цены и репутации.","Uncheck for automatic assignment using the same price and reputation criteria."),12,MUTED)
	var order_summary:=_flow(box)
	var cost:=_stat(order_summary,trn("Резерв","Escrow"),"$%d"%Service.price(start,int(target.value)),AMBER)
	var remaining:=_stat(order_summary,trn("Доступно после резерва","Available after escrow"),"",GREEN)
	var period:=_label(box,"",13,MUTED)
	var uid:=Trade.slot_uid(c,"you",str(a["id"]))
	var btn:=_button(box,trn("Разместить заказ","Place order"),func():_customer_action("post",uid,int(target.value),budget.get_selected_id(),manual.button_pressed),true)
	btn.name="DarknetPlaceOrder"
	var refresh_price:=func():
		var gap:=int(target.value)-start
		var amount:=Service.Policy.quote(Service.price(start,int(target.value)),budget.get_selected_id())
		cost.text="$%d"%amount
		var left:=int(Market.funds(c,"you")["available"])-amount
		remaining.text="$%d"%left
		remaining.add_theme_color_override("font_color",GREEN if left>=0 else RED)
		btn.disabled=left<0 or amount<=0 or bool(a.get("locked",false)) or Trade.state(c)["listings"].has(uid) or not Trade.eligible(c,"you",int(c.get("day",1))) or Trade.busy(c,"you")
		btn.text=trn("Недостаточно средств","Insufficient funds") if left<0 else trn("Разместить заказ · $%d","Place order · $%d")%amount
		period.text=trn("Поиск до %d дн. · работа %d дн. с назначения","Search up to %d days · work %d days from assignment")%[Service.Policy.search_days(gap),Service.Policy.standard_days(gap)]
	live_form_refresh=refresh_price
	refresh_price.call()
	target.value_changed.connect(func(_v):refresh_price.call())
	budget.item_selected.connect(func(_i):refresh_price.call())
	_label(box,trn("Выбранный бюджет — максимум. Неиспользованная сумма возвращается при назначении. ELO исполнителя заявлен им самим; успех не гарантирован.","Selected budget is a maximum. Unused funds are returned on assignment. Executor Elo is self-reported; success is not guaranteed."),12,MUTED)

func _boost() -> void:
	_section(root_body,trn("Буст","Boost"),trn("Оформляй заказ или конкурируй за работу исполнителем.","Post an order or compete for work as an executor."))
	var dashboard:=MarketStatus.new()
	root_body.add_child(dashboard)
	dashboard.setup(Service.state(c),int(c.get("day",1)),host.ui_language)
	var tabs:=_flow(root_body)
	var buy:=_button(tabs,trn("Заказать буст","Order boost"),_set_boost_mode.bind("customer"),boost_mode=="customer")
	buy.name="DarknetBoostCustomer"
	buy.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	var work:=_button(tabs,trn("Работа бустером","Work as booster"),_set_boost_mode.bind("work"),boost_mode=="work")
	work.name="DarknetBoostWork"
	work.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	if boost_mode=="customer": _customer_order()
	else: _work()

func _set_boost_mode(mode: String) -> void:
	boost_mode=mode
	job_page=0
	_render()

func _open_boost_mode(mode: String) -> void:
	boost_mode=mode
	_view("boost")

func _job_page(delta: int) -> void:
	job_page=maxi(0,job_page+delta)
	_render()

func _work() -> void:
	var box := _box(root_body)
	var s := Service.state(c)
	var stats:=_flow(box)
	_stat(stats,trn("Заработано","Earned"),"$%d"%int(s["earned"]),GREEN)
	_stat(stats,trn("Выполнено","Completed"),str(s["completed"]))
	_stat(stats,trn("Сорвано","Failed"),str(s["cancelled"]),AMBER)
	_stat(stats,trn("Репутация","Reputation"),"%d/100"%Service.rating(s,"you"))
	var clients:=Service.Business.client_summary(s,"you")
	var relationships:=_flow(box)
	_stat(relationships,trn("Довольные клиенты","Satisfied clients"),str(clients["satisfied"]),GREEN)
	_stat(relationships,trn("Повторные клиенты","Repeat clients"),str(Service.repeat_clients(s,"you")))
	var trust:=Service.Work.relationship_summary(s,"you")
	_stat(relationships,trn("Доверенный круг","Trusted circle"),str(trust["circle"]),GREEN)
	_stat(relationships,trn("Недоверие клиентов","Client distrust"),str(trust["distrust"]),AMBER)
	_label(box,trn("Личные связи влияют на выбор исполнителя. Закрытые предложения открываются всем после истечения приоритета.","Personal relationships affect executor selection. Private offers open to everyone after priority expires."),12,MUTED)
	var month:=Service.Business.totals(s,"you",Service.Business.month_key(int(c.get("day",1))))
	_stat(relationships,trn("Выплаты за месяц","Monthly payouts"),"$%d"%int(month["earned"]),GREEN)
	_button(box,trn("Финансы и архив","Finances and archive"),_view.bind("deals"))
	var tracked:=int(s.get("work_maps",0))
	if tracked>0: _label(box,trn("Учтено матчей: %d · Раундов: %d (с этого обновления)","Tracked maps: %d · Rounds: %d (since this update)")%[tracked,int(s.get("work_rounds",0))],13,MUTED)
	_label(box,trn("Резерв заказчика · минимум 3 матча · риск блокировки. Оплата за реальный прогресс; при бане — возврат.","Customer escrow · minimum 3 maps · suspension risk. Payment for actual progress; ban means refund."),13,MUTED)
	_label(box,trn("Исполнители планируют несколько матчей в свободные часы; при отставании увеличивают рабочую смену. Сон, работа и лимиты FACEIT сохраняются.","Workers plan multiple maps in their free hours and extend work shifts when behind schedule. Sleep, work and FACEIT limits remain."),12,MUTED)
	_button(box,trn("Условия и риски","Terms and risks"),_view.bind("risks"))
	if not s["npc_helpers"].is_empty(): _label(box,trn("Совместных договоров NPC: %d","NPC duo contracts: %d")%s["npc_helpers"].size(),13,MUTED)
	var active: Dictionary=s["active"]
	if not active.is_empty():
		var p := Service.progress(c)
		_label(box,"%s · %d → %d ELO · %s"%[trn("Буст","Boost"),active["start"],active["target"],Data.alias(str(active["client"]))],20)
		_contract_dashboard(box,active,p,false)
		var full_net:=int(active["escrow"])-Trade.fee(int(active["escrow"]))
		if not str(active.get("helper","")).is_empty(): full_net-=floori(float(full_net)/2.0)
		_label(box,trn("К получению сейчас $%d · при выполнении $%d","Payable now $%d · on completion $%d")%[int(p.get("payable",0)),full_net],18,GREEN)
		if not str(active.get("helper","")).is_empty():
			_label(box,trn("Совместный договор: %s · доля напарника 50%%","Duo contract: %s · partner share 50%%")%Data.alias(str(active["helper"])),13,MUTED)
		elif active["kind"]=="BOOST" and int(active.get("completed_maps",0))==0:
			_label(box,trn("Для совместного исполнения пригласи напарника обычным способом в FACEIT и вернись сюда до первого матча. После повторного входа пригласи того же участника.","Invite a teammate normally in FACEIT, return here before your first match and invite the same teammate again after login."),12,MUTED)
			for helper in host.party_ids:
				_button(box,trn("Предложить совместную работу: %s","Offer a duo job: %s")%Data.alias(Accounts.owner_id(str(helper))),_service_action.bind("duo",str(helper)))
			var candidates:=Service.helper_candidates(c)
			for helper in candidates:
				if helper in host.party_ids: continue
				_button(box,trn("Предложить договор: %s","Offer contract: %s")%Data.alias(Accounts.owner_id(str(helper))),_service_action.bind("invite_duo",str(helper)))
			if candidates.is_empty() and host.party_ids.is_empty():
				_label(box,trn("Сейчас нет подходящих исполнителей. Проверь позже: занятость, рейтинг и согласие имеют значение.","No suitable workers now. Check later: availability, rating and consent matter."),12,MUTED)
		var status := str(p.get("status",""))
		_label(box,str({"ACTIVE":trn("В работе","In progress"),"READY":trn("Цель выполнена","Target reached"),"EXPIRED":trn("Срок истёк","Expired"),"BANNED":trn("Блокировка","Suspended"),"INELIGIBLE":trn("Контракт TIER 1","TIER 1 contract"),"SERVICE_REMOVED":trn("Услуга отключена · полный возврат","Service removed · full refund")}.get(status,status)),14,RED if status!="READY" else GREEN)
		var request: Dictionary=active.get("extension_request",{})
		if request.is_empty() and Service.extension_available(c,active,"you",int(c.get("day",1))):
			_button(box,trn("Запросить ещё %d дней","Request %d more days")%Service.Business.extension_days(active),_service_action.bind("extend",""))
		elif not request.is_empty():
			_label(box,trn("Продление: ","Extension: ")+str({"ACCEPTED":trn("согласовано","accepted"),"DECLINED":trn("отклонено","declined"),"PENDING":trn("ожидает ответа","pending")}.get(request.get("status",""),"")),13,AMBER)
		var claim := _button(box,trn("Вернуть аккаунт и получить оплату","Return account and collect"),_service_action.bind("claim",""),true)
		claim.name="DarknetClaimService"
		claim.disabled=status!="READY"
		if claim.disabled: claim.tooltip_text=claim.text+"\n"+trn("Выплата доступна после выполнения условий договора.","Payment is available after the contract requirements are met.")
		_button(box,trn("Отменить и вернуть аккаунт","Cancel and return account"),_confirm_contract_close.bind(false))
		return
	var rows: Array=Service.offers(c) if bool(s.get("posted_initialized",false)) else []
	var hero_elo:=int(Accounts.primary(c,"elo",650))
	if job_eligible: rows=rows.filter(func(row):return hero_elo>=int(row["target"])+100)
	if job_sort==1: rows.sort_custom(func(a,b):return int(a["price"])>int(b["price"]) if int(a["price"])!=int(b["price"]) else str(a["id"])<str(b["id"]))
	elif job_sort==2: rows.sort_custom(func(a,b):return int(a.get("search_deadline",a.get("deadline",0)))<int(b.get("search_deadline",b.get("deadline",0))) if int(a.get("search_deadline",a.get("deadline",0)))!=int(b.get("search_deadline",b.get("deadline",0))) else str(a["id"])<str(b["id"]))
	_label(box,trn("Биржа заказов","Job board"),20)
	var filters:=_flow(box)
	var sort:=OptionButton.new()
	sort.name="DarknetJobSort"
	for title in [trn("По близости ELO","Closest Elo"),trn("По бюджету","Highest budget"),trn("Скоро истекают","Expiring first")]: sort.add_item(title)
	sort.select(job_sort)
	filters.add_child(sort)
	sort.item_selected.connect(func(i):job_sort=i;job_page=0;_render())
	var eligible:=CheckBox.new()
	eligible.name="DarknetJobEligible"
	eligible.text=trn("Подходящие по ELO","Eligible by Elo")
	eligible.button_pressed=job_eligible
	filters.add_child(eligible)
	eligible.toggled.connect(func(value):job_eligible=value;job_page=0;_render())
	var controls:=_flow(box)
	var pages:=maxi(1,ceili(float(rows.size())/JOB_PAGE_SIZE))
	job_page=clampi(job_page,0,pages-1)
	_label(controls,trn("Найдено: %d · %d/%d","Found: %d · %d/%d")%[rows.size(),job_page+1,pages],13,MUTED).size_flags_horizontal=Control.SIZE_EXPAND_FILL
	var prev:=_button(controls,"‹",_job_page.bind(-1))
	prev.disabled=job_page==0
	var next:=_button(controls,"›",_job_page.bind(1))
	next.disabled=job_page+1>=pages
	var can_accept: bool = Service.player_tier(c)!="T1" and Accounts.state(c)["own"].size()>0 and Accounts.state(c)["own"].size()<Accounts.LIMIT and Service.customer_order(c).is_empty()
	if Service.player_tier(c)=="T1": _label(box,trn("Игроки TIER 1 не выполняют заказы DARKNET.","TIER 1 players cannot take DARKNET jobs."),13,RED)
	if not can_accept: _label(box,trn("Нужен собственный аккаунт и один свободный слот.","An owned account and one free slot are required."),13,RED)
	if rows.is_empty(): _label(box,trn("Нет подходящих заказов. Загляни позже.","No eligible jobs. Check back later."),13,MUTED)
	var curve:=Service.player_capacity(c,int(c.get("day",1))) if not rows.is_empty() else []
	for row in rows.slice(job_page*JOB_PAGE_SIZE,(job_page+1)*JOB_PAGE_SIZE):
		var card:=_box(box,RAISED)
		var line:=_flow(card)
		var kind_label:=trn("БУСТ","BOOST")
		_label(line,kind_label,12,GREEN)
		_label(line,Data.alias(str(row["client"])),13,MUTED).size_flags_horizontal=Control.SIZE_EXPAND_FILL
		var overview:=_flow(card)
		overview.add_child(Badge.make(int(row["start"]),host.ui_language=="ru",38))
		_label(overview,"%d → %d ELO"%[row["start"],row["target"]],21)
		_stat(overview,trn("Резерв заказчика","Customer reserve"),"$%d"%int(row["price"]),GREEN)
		_stat(overview,trn("Срок работы","Work term"),trn("%d дн.","%d days")%Service.Policy.work_term(row))
		_label(card,trn("Поиск исполнителя ещё %d дн.","Executor search: %d days left")%maxi(0,int(row.get("search_deadline",row.get("deadline",0)))-int(c.get("day",1))),12,MUTED)
		var priority:=Service.Business.priority_workers(row,int(c.get("day",1)))
		var priority_ok:=priority.is_empty() or priority.has("you")
		if priority.has("you"): _label(card,trn("Личный заказ · приоритет доверенного круга до завтра","Personal order · trusted circle priority until tomorrow"),13,GREEN)
		elif not priority.is_empty(): _label(card,trn("Закрытый круг · публичный доступ с завтра","Private circle · public access tomorrow"),12,AMBER)
		var rating_ok:=hero_elo>=int(row["target"])+100
		if not rating_ok: _label(card,trn("Необходим ELO от %d","Requires Elo %d or higher")%(int(row["target"])+100),12,AMBER)
		var regular:=Service.player_offer(c,row,false,curve)
		var flexible:=Service.player_offer(c,row,true,curve)
		if not regular.is_empty():
			_label(card,trn("Прогноз: %d матчей по плану / %d ориентир · до дня %d","Forecast: %d planned / %d estimated maps · due day %d")%[int(regular["scheduled_maps"]),int(regular["estimated_maps"]),int(regular["due"])],12,MUTED)
			_forecast_line(card,regular)
		var actions:=_flow(card)
		var net:=maxi(0,int(regular.get("quote",0))-Trade.fee(int(regular.get("quote",0))))
		var btn:=_button(actions,trn("Заявка · чистыми $%d","Bid · net $%d")%net,_service_action.bind("bid",str(row["id"])),true)
		btn.name="DarknetAcceptService_"+str(row["id"])
		btn.disabled=not can_accept or not priority_ok or not rating_ok or regular.is_empty() or int(regular.get("quote",0))>int(row["price"])
		if not flexible.is_empty():
			var alt:=_button(actions,trn("Встречная $%d · до дня %d","Counter $%d · due day %d")%[int(flexible["quote"]),int(flexible["due"])],_service_action.bind("bid_flexible",str(row["id"])))
			alt.disabled=not can_accept or not priority_ok or not rating_ok or int(flexible["quote"])>int(row["price"])

func _boosters() -> void:
	var directory = load("res://scripts/darknet_executor_directory.gd").new()
	directory.name = "DarknetExecutorDirectory"
	root_body.add_child(directory)
	directory.setup(self)

func _forecast_line(parent: Control,offer: Dictionary) -> void:
	var estimate: Dictionary=offer.get("completion_forecast",{})
	if int(estimate.get("percent",-1))<0: return
	var percent:=int(estimate["percent"])
	_label(parent,trn("Оценка цели к сроку: ~%d%% · выборка %d матчей","Estimated target by deadline: ~%d%% · sample %d maps")%[percent,int(estimate["sample"])],13,AMBER if percent<50 else GREEN)
	if bool(estimate.get("similar_rating",false)): _label(parent,trn("Опыт на близком ELO","Experience at similar Elo"),11,MUTED)
	elif int(estimate["sample"])<12: _label(parent,trn("Мало подтверждённых матчей — высокая неопределённость","Few verified maps — high uncertainty"),11,AMBER)
	_label(parent,trn("Модельная оценка, не гарантия. Учитывает график и доступные реальные результаты.","Model estimate, not a guarantee. Uses schedule and available actual results."),11,MUTED)

func _business_finances(parent: Control,totals: Dictionary) -> void:
	var key:=Service.Business.month_key(int(c.get("day",1)))
	var current_year:=key.substr(0,4)
	var years: Array=[current_year]
	for month in Service.Business.months(totals,"you"):
		var value:=str(month).substr(0,4)
		if not value in years: years.append(value)
	years.sort()
	years.reverse()
	if not finance_year in years: finance_year=current_year
	var year:=finance_year
	var card:=_box(parent,RAISED)
	_label(card,trn("Финансы бустера","Booster finances"),22)
	var select:=OptionButton.new()
	select.name="DarknetFinanceYear"
	for value in years: select.add_item(str(value))
	select.select(years.find(year))
	card.add_child(select)
	select.item_selected.connect(func(i):finance_year=str(years[i]);_render())
	var month_select:=OptionButton.new()
	month_select.name="DarknetFinanceMonth"
	month_select.add_item(trn("Текущий месяц","Current month"))
	for month in range(1,13): month_select.add_item("%s-%02d"%[year,month])
	month_select.select(finance_month)
	card.add_child(month_select)
	month_select.item_selected.connect(func(i):finance_month=i;_render())
	var month_key:=key if finance_month==0 else "%s-%02d"%[year,finance_month]
	for period in [month_key,year]:
		var data:=Service.Business.totals(totals,"you",period)
		_label(card,(trn("Текущий месяц · ","Current month · ") if period==month_key and finance_month==0 else (trn("Месяц · ","Month · ") if period==month_key else trn("Год · ","Year · ")))+period,14,MUTED)
		var metrics:=_flow(card)
		_stat(metrics,trn("Чистые выплаты","Net payouts"),"$%d"%int(data["earned"]),GREEN)
		_stat(metrics,trn("Расходы на буст","Boost spending"),"$%d"%int(data["spent"]),AMBER)
		_stat(metrics,trn("Выполнено / сорвано","Completed / failed"),"%d / %d"%[data["completed"],data["failed"]])
		_stat(metrics,trn("Матчи","Maps"),str(data["maps"]))
		var closed:=int(data["completed"])+int(data["failed"])
		_stat(metrics,trn("Успешность","Completion"),"%d%%"%roundi(100.0*int(data["completed"])/closed) if closed>0 else "—")
		var net:=int(data["earned"])-int(data["spent"])
		_stat(metrics,trn("Итог по бусту","Boost net cash"),("$%d"%net) if net>=0 else ("−$%d"%absi(net)),GREEN if net>=0 else AMBER)
	var months:=Service.Business.year_months(totals,"you",year)
	_label(card,trn("Доходы и расходы · 12 месяцев","Income and expenses · 12 months"),16)
	var legend:=_flow(card)
	_label(legend,trn("● Выплаты","● Payouts"),12,GREEN)
	_label(legend,trn("● Расходы","● Spending"),12,AMBER)
	var chart:=FinanceChart.new()
	card.add_child(chart)
	chart.setup(months,int(key.substr(5,2)) if year==current_year else 12,host.ui_language)
	for data in months:
		var month:=str(data["month"])
		if month>key: continue
		_label(card,"%s  ·  +$%d  /  −$%d  ·  %d / %d"%[month,data["earned"],data["spent"],data["completed"],data["failed"]],13,MUTED)
	_label(card,trn("Учитываются закрытые договоры. Старые данные — только сохранившаяся история; активный резерв не считается доходом.","Closed contracts only. Older data covers retained history; active escrow is not income."),11,MUTED)

func _deals() -> void:
	_section(root_body,trn("Мои сделки","My deals"),trn("История денег, заказов и объявлений в одном месте.","Money, orders and listings in one place."))
	var finances:=_box(root_body)
	var wallet:=Service.Wallet.wallet(c,"you")
	var totals:=Service.state(c)
	_business_finances(root_body,totals)
	var finance_stats:=_flow(finances)
	_stat(finance_stats,trn("Заработано","Earned"),"$%d"%int(wallet.get("darknet_service_earned",totals["earned"])),GREEN)
	_stat(finance_stats,trn("Списано за заказы","Customer debits"),"$%d"%int(wallet.get("darknet_service_spent",0)),AMBER)
	_stat(finance_stats,trn("Перепродажа","Resale profit"),"$%d"%int(Trade.state(c)["resale_profit"].get("you",0)))
	_label(finances,trn("Списания включают текущий резерв; возвраты уже вычтены.","Debits include active escrow; refunds are already deducted."),12,MUTED)
	for h in totals["history"].slice(0,12):
		_label(finances,trn("День %d · %d → %d ELO · +$%d · Комиссия $%d","Day %d · %d → %d Elo · +$%d · Fee $%d")%[int(h["closed"]),int(h["start"]),int(h.get("final_elo",h["start"])),int(h["paid"]),int(h["fee"])],13,GREEN)
	var customer:=_box(root_body)
	_label(customer,trn("Мои заказы на буст","My boost orders"),18)
	var found_order:=false
	for row in Service.state(c)["npc_history"]:
		if row["client"]!="you": continue
		found_order=true
		var status: String=str({"COMPLETED":"Выполнен","UNASSIGNED":"Не принят","CANCELLED":"Отменён","EXPIRED":"Срок истёк","BANNED":"Блокировка","INELIGIBLE":"Исполнитель недоступен"}.get(row["status"],row["status"]))
		var card:=_box(customer,BG)
		var executor:=str(row.get("executor",""))
		_label(card,Data.alias(executor) if not executor.is_empty() else trn("Без исполнителя","Unassigned"),16,TEXT)
		_label(card,"%d → %d ELO · %s"%[int(row["start"]),int(row.get("final_elo",row["start"])),status if host.ui_language=="ru" else str(row["status"])],16,GREEN if row["status"]=="COMPLETED" else AMBER)
		var stats:=_flow(card)
		_stat(stats,trn("Матчей","Maps"),str(int(row.get("maps",0))))
		_stat(stats,trn("Списано за работу","Paid for work"),"$%d"%int(row.get("paid",0)))
		_stat(stats,trn("Возврат","Refund"),"$%d"%int(row.get("refund",0)),GREEN)
		_label(card,trn("Закрыт: день %d","Closed: day %d")%int(row.get("closed",0)),12,MUTED)
		if Room.participant(row,executor,"you"): _contract_room(card,row,executor,false)
	if not found_order: _label(customer,trn("Нет закрытых заказов","No closed orders"),12,MUTED)
	var market:=Trade.state(c)
	var active:=_box(root_body)
	_label(active,trn("Мои объявления","My listings"),18)
	var found:=false
	for uid in market["listings"]:
		var lot: Dictionary=market["listings"][uid]
		if lot["seller"]!="you": continue
		found=true
		var account:=Trade.find(c,"you",str(uid))
		var row:=_flow(active)
		_label(row,"%s · $%d"%[str(account.get("name","—")),int(lot["price"])])
		_button(row,trn("Снять","Cancel"),_trade.bind("cancel",str(uid),0))
	if not found: _label(active,trn("Нет активных объявлений","No active listings"),12,MUTED)
	var history:=_box(root_body)
	_label(history,trn("История сделок","Trade history"),18)
	_label(history,trn("Прибыль перепродажи: $%d","Realized resale profit: $%d")%int(market["resale_profit"].get("you",0)),14,GREEN)
	var ids: Array=market["history"].keys()
	ids.sort_custom(func(a,b):return int(a)>int(b))
	var count:=0
	for id in ids:
		var deal: Dictionary=market["history"][id]
		var sold: bool=deal["seller"]=="you"
		if not sold and deal["buyer"]!="you": continue
		_label(history,"%s · %s · %d ELO · %s$%d"%[trn("Продажа","Sale") if sold else trn("Покупка","Purchase"),str(deal["name"]),int(deal["elo"]),"+" if sold else "-",int(deal["price"])-int(deal["fee"]) if sold else int(deal["price"])],13,GREEN if sold else RED)
		count+=1
		if count>=50: break
	if count==0: _label(history,trn("Пока нет завершённых сделок","No completed trades yet"),12,MUTED)
	_label(root_body,trn("Старые черновики и заказы буста","Legacy drafts and boost orders"),14,MUTED)
	var data := Data.drafts(c)
	for kind in ["sale","boost"]:
		var card := _box(root_body)
		_label(card,trn("Продажа","Sale") if kind=="sale" else trn("Буст","Boost"),17)
		var rows: Dictionary=data.get(kind,{})
		if rows.is_empty(): _label(card,trn("Нет черновиков","No drafts"),12,MUTED)
		for id in rows:
			var row: Dictionary=rows[id]
			var line := _flow(card)
			_label(line,"%s · %d ELO · %s"%[str(id),int(row["elo"]),("$%d"%int(row["amount"]) if kind=="sale" else "%d ELO"%int(row["amount"]))],13)
			_button(line,trn("Удалить","Delete"),_save.bind(kind,str(id),0,true))

# Contract inbox is derived from actual state, not generated dialogue.
func _failure_text(row: Dictionary) -> String:
	var reasons: Dictionary={"NO_MATCHES":trn("Нет сыгранных матчей","No maps played"),"MINIMUM_MAPS":trn("Меньше трёх матчей","Fewer than three maps"),"NO_NET_ELO":trn("Нет чистого прироста к цели","No net progress"),"TARGET_NOT_REACHED":trn("Цель не достигнута в срок","Target not reached in time"),"SEARCH_EXPIRED":trn("Истёк срок поиска исполнителя","Search deadline expired"),"ACCOUNT_CHANGED":trn("ELO изменился до назначения","Elo changed before assignment"),"ACCOUNT_UNAVAILABLE":trn("Аккаунт недоступен","Account unavailable"),"CUSTOMER_UNAVAILABLE":trn("Заказчик недоступен","Customer unavailable"),"CUSTOMER_CANCELLED":trn("Заказчик снял заявку","Customer withdrew order"),"SERVICE_REMOVED":trn("Услуга отключена · полный возврат","Service removed · full refund")}
	return str(reasons.get(str(row.get("failure_reason","")),""))

func _business_attention() -> int:
	var s:=Service.state(c)
	var count:=0
	for row in s["posted"].values():
		if Service.Business.priority_workers(row,int(c.get("day",1))).has("you"): count+=1
	var order:=Service.customer_order(c)
	count+=int(order.get("extension_request",{}).get("status","")=="PENDING")
	var active: Dictionary=s["active"]
	if not active.is_empty():
		count+=int(Service.progress(c).get("status","")=="READY")
		count+=Room.unread(active,"you","you")
	if not str(order.get("executor","")).is_empty(): count+=Room.unread(order,str(order["executor"]),"you")
	for item in Room.history(c,"you"):
		count+=Room.unread(item["row"],str(item["executor"]),"you")
	return count

func _messages() -> void:
	_section(root_body,trn("Закрытые каналы","Private channels"),trn("Личные сообщения участников, журнал договоров и расчёты. Не связаны с LINK или FACEIT.","Participant messages, contract logs and settlements. Separate from LINK and FACEIT."))
	var s:=Service.state(c)
	var current:=Service.customer_order(c)
	var own: Dictionary=s["active"]
	var priority_offers:=0
	for job in Service.offers(c):
		if not Service.Business.priority_workers(job,int(c.get("day",1))).has("you"): continue
		priority_offers+=1
		var offer:=_box(root_body,RAISED)
		_label(offer,trn("ПОВТОРНЫЙ ЗАКАЗ","RETURNING CUSTOMER"),12,GREEN)
		_label(offer,"%s  ·  %d → %d ELO"%[Data.alias(str(job["client"])),int(job["start"]),int(job["target"])],19)
		_label(offer,trn("Приоритет до завтра · резерв $%d","Priority until tomorrow · escrow $%d")%int(job["price"]),13,MUTED)
		_button(offer,trn("К предложениям","View jobs"),_open_boost_mode.bind("work"),true)
	for row in [current,own]:
		if row.is_empty(): continue
		var box:=_box(root_body,RAISED)
		var other:=str(row.get("client","")) if row==own else str(row.get("executor",""))
		_label(box,Data.alias(other) if not other.is_empty() else trn("Площадка DARKNET","DARKNET marketplace"),18)
		_label(box,trn("Заказ %d → %d ELO · срок до дня %d","Order %d → %d Elo · due day %d")%[int(row["start"]),int(row["target"]),int(row["deadline"])],15)
		if row==current and other.is_empty():
			_label(box,trn("Заказ размещён. Доступные предложения находятся в разделе буста.","Order posted. Available bids are in the boost section."),13,MUTED)
		else:
			_label(box,trn("Заказ принят · сыграно матчей: %d","Order accepted · maps played: %d")%int(row.get("completed_maps",0)),13,MUTED)
		var request: Dictionary=row.get("extension_request",{})
		if request.get("status","")=="PENDING": _label(box,trn("Запрос продления: +%d дн. · ожидает ответа","Extension request: +%d days · awaiting reply")%int(request.get("days",0)),13,AMBER)
		elif request.get("status","")=="DECLINED": _label(box,trn("Продление отклонено","Extension declined"),13,AMBER)
		elif bool(row.get("extended",false)): _label(box,trn("Продление согласовано в день %d","Extension agreed on day %d")%int(row.get("extension_day",0)),13,GREEN)
		_button(box,trn("Открыть заказ","Open order"),_open_boost_mode.bind("work" if row==own else "customer"),true)
		if not other.is_empty(): _contract_room(box,row,"you" if row==own else other,true)
	var closed: Array=s["history"].duplicate()
	for row in s["npc_history"]:
		if str(row.get("client",""))=="you": closed.append(row)
	closed.sort_custom(func(a,b):return int(a.get("closed",0))>int(b.get("closed",0)))
	var pages:=maxi(1,ceili(float(closed.size())/12.0))
	var archive_page:=clampi(int(host.get_meta("darknet_archive_page",0)),0,pages-1)
	var archive_nav:=_flow(root_body)
	_label(archive_nav,trn("Архив каналов · %d / %d","Channel archive · %d / %d")%[archive_page+1,pages],15,MUTED)
	for offset in [-1,1]:
		var button:=_button(archive_nav,"‹" if offset<0 else "›",_archive_page.bind(archive_page+offset))
		button.disabled=archive_page+offset<0 or archive_page+offset>=pages
	for row in closed.slice(archive_page*12,(archive_page+1)*12):
		var box:=_box(root_body)
		var status:=str(row.get("status",""))
		var statuses: Dictionary={"COMPLETED":trn("Выполнен","Completed"),"EXPIRED":trn("Срок истёк","Expired"),"BANNED":trn("Блокировка","Suspended"),"CANCELLED":trn("Отменён","Cancelled"),"UNASSIGNED":trn("Не принят","Unassigned"),"INELIGIBLE":trn("Недоступен","Ineligible"),"SERVICE_REMOVED":trn("Услуга отключена","Service removed")}
		_label(box,trn("День %d · %s","Day %d · %s")%[int(row.get("closed",0)),str(statuses.get(status,status))],17,GREEN if status=="COMPLETED" else AMBER)
		_label(box,trn("Матчей: %d · выплата $%d · возврат $%d","Maps: %d · payment $%d · refund $%d")%[int(row.get("maps",0)),int(row.get("paid",0)),int(row.get("refund",0))],13,MUTED)
		var why:=_failure_text(row)
		if not why.is_empty(): _label(box,why,12,RED)
		var executor:=str(row.get("executor","you" if row.get("client")!="you" else ""))
		if Room.participant(row,executor,"you"): _contract_room(box,row,executor,false)
	if priority_offers==0 and current.is_empty() and own.is_empty() and closed.is_empty(): _empty(trn("Пока тихо","All quiet"),trn("Здесь появятся реальные события твоих заказов.","Actual order events will appear here."))

func _risks() -> void:
	_section(root_body,trn("Правила и риски","Rules and risks"),trn("Теневая карьера не гарантирует прибыль или безопасность аккаунта.","A shadow career guarantees neither profit nor account safety."))
	for rule in [
		[trn("01 / Блокировка аккаунта","01 / Account suspension"),trn("Санкции влияют на доступ к FACEIT и карьеру. При блокировке по заказу средства возвращаются заказчику.","Sanctions affect FACEIT access and career. An order ban refunds the customer."),RED],
		[trn("02 / Резерв и выплата","02 / Escrow and payout"),trn("Комиссия 5% с округлением вниз до целого доллара. Выплата зависит от достигнутого ELO; минимум 3 матча.","5% fee rounded down to whole dollars. Payment depends on achieved Elo; minimum 3 maps."),AMBER],
		[trn("03 / Владение аккаунтом","03 / Account ownership"),trn("Покупка не меняет навыки. Продажа последнего аккаунта лишает доступа к FACEIT; новая регистрация стоит $100.","Buying does not change skill. Selling the last account removes FACEIT access; registration costs $100."),TEXT],
		[trn("04 / Репутация и конкуренция","04 / Reputation and competition"),trn("Заявленный ELO исполнителя может быть неверным. Проверяй историю и реальные результаты. Цена не гарантирует успех.","Claimed executor Elo may be inaccurate. Check actual order history. Price does not guarantee success."),TEXT]]:
		var panel:=_box(root_body)
		_label(panel,str(rule[0]),18,rule[2])
		_label(panel,str(rule[1]),14,MUTED)

func _empty(title: String, body: String) -> void:
	var box := _box(root_body)
	_label(box,title,20)
	_label(box,body,14,MUTED)


func _contract_room(parent: Control,row: Dictionary,executor: String,writable: bool) -> void:
	if not Room.participant(row,executor,"you"): return
	var token:=Room.key(row,executor)
	var peer:=executor if row.get("client")=="you" else str(row.get("client",""))
	var entries:=Room.messages(row,executor,"you",host.ui_language)
	var panel:=_box(parent,BG)
	_label(panel,"// "+trn("ЗАКРЫТЫЙ КАНАЛ","PRIVATE CHANNEL")+"  ·  "+Data.alias(peer),12,AMBER)
	var route_key:=token if not token.is_empty() else "legacy:"+JSON.stringify([row.get("id",""),row.get("client",""),executor,row.get("closed",0)]).sha256_text()
	var opened: Dictionary=host.get_meta("darknet_room_open",{})
	var expanded:=bool(opened.get(route_key,false))
	var unread:=Room.unread(row,executor,"you")
	var count_label:=str(entries.size())+(trn(" · новых %d"," · %d new")%unread if unread>0 else "")
	var channel_button:=_button(panel,(trn("Свернуть","Collapse") if expanded else trn("Открыть переписку","Open conversation"))+"  ·  "+count_label,func():
		opened[route_key]=not expanded
		host.set_meta("darknet_room_open",opened)
		_render.call_deferred(),expanded)
	if not expanded: return
	var observer=load("res://scripts/chat_read_visibility.gd").attach(host,panel,func(indices: Array) -> Dictionary:
		if not Room.current_record(c,row,executor,"you"): return {}
		var changed:=Room.mark_read(row,executor,"you",indices,int(load("res://scripts/chat_read_visibility.gd").stamp(c)))
		var remaining:=Room.unread(row,executor,"you")
		channel_button.text=trn("Свернуть","Collapse")+"  ·  "+str(entries.size())+(trn(" · новых %d"," · %d new")%remaining if remaining>0 else "")
		var nav:=find_child("DarknetNav_messages",true,false) as Button
		if nav!=null:
			var attention:=_business_attention()
			nav.text=trn("Сообщения","Messages")+("  ·  "+str(attention) if attention>0 else "")
		return {"changed":changed,"confirmed":load("res://scripts/chat_read_visibility.gd").confirmed(Room.messages(row,executor,"you",host.ui_language),indices,"index",func(entry): return bool(entry["read"]))})
	var timeline:=ContractView.new()
	timeline.ru=host.ui_language=="ru"
	panel.add_child(timeline)
	timeline.render_timeline(timeline,row)
	var shown: Dictionary=host.get_meta("darknet_room_history",{})
	var count:=mini(entries.size(),maxi(20,int(shown.get(route_key,20))))
	var hidden_unread:=0
	for old in entries.slice(0,entries.size()-count):
		if not bool(old["mine"]) and not bool(old["read"]): hidden_unread+=1
	if hidden_unread>0:
		_button(panel,trn("Загрузить непрочитанные из архива · %d","Load older unread messages · %d")%hidden_unread,func():
			shown[route_key]=entries.size()
			host.set_meta("darknet_room_history",shown)
			_render.call_deferred(),true)
	if count<entries.size():
		_button(panel,trn("Показать ещё сообщения","Show older messages"),func():
			shown[route_key]=count+20
			host.set_meta("darknet_room_history",shown)
			_render.call_deferred())
	for entry in entries.slice(entries.size()-count):
		var bubble:=_box(panel,RAISED if bool(entry["mine"]) else PANEL)
		var author:=trn("Ты","You") if bool(entry["mine"]) else Data.alias(peer)
		_label(bubble,"%s  ·  %s %d  ·  %02d:%02d"%[author,trn("День","Day"),int(entry["day"]),floori(float(entry["minute"])/60.0),int(entry["minute"])%60],12,GREEN if bool(entry["mine"]) else AMBER)
		if entry.has("quoted_text"):
			var quote:=_box(bubble,BG)
			_label(quote,trn("↳ Ответ на сообщение","↳ Reply to message"),11,AMBER)
			_label(quote,str(entry["quoted_text"]),12,MUTED)
		_label(bubble,str(entry["text"]),14,TEXT)
		if bool(entry["mine"]): _label(bubble,str(load("res://scripts/chat_read_visibility.gd").delivery(host.ui_language=="ru",bool(entry["read"]),entry.get("read_minute"))),11,MUTED)
		elif not bool(entry["read"]): observer.watch(bubble,int(entry["index"]),bubble)
	if not entries.is_empty():
		var jump:=_button(panel,trn("К первому непрочитанному","Jump to first unread"),func():
			var ancestor: Node=panel.get_parent()
			while ancestor!=null and not ancestor is ScrollContainer: ancestor=ancestor.get_parent()
			if ancestor is ScrollContainer:
				observer.navigation_scroll=ancestor
				observer.jump_unread())
		panel.move_child(jump,timeline.get_index()+1)
		jump.disabled=unread==0
	if entries.is_empty(): _label(panel,trn("Переписка пока пуста.","No private messages yet."),13,MUTED)
	if not writable or token.is_empty():
		_label(panel,trn("Архив: отправка недоступна.","Archive: sending unavailable."),12,MUTED)
		return
	if entries.size()>=Room.LIMIT:
		_label(panel,trn("Лимит канала достигнут. Старые сообщения сохранены.","Channel limit reached. Older messages are retained."),12,AMBER)
		return
	var drafts: Dictionary=host.get_meta("darknet_room_drafts",{})
	var input:=LineEdit.new()
	input.name="DarknetPrivateMessage"
	input.placeholder_text=trn("Сообщение участнику договора…","Message the other participant…")
	input.max_length=300
	input.text=str(drafts.get(token,""))
	input.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	panel.add_child(input)
	input.text_changed.connect(func(value: String):
		drafts[token]=value
		host.set_meta("darknet_room_drafts",drafts))
	_button(panel,trn("Отправить","Send"),_send_contract_message.bind(token,input),true)
	input.text_submitted.connect(func(_value: String): _send_contract_message(token,input))
	_label(panel,trn("Только участники договора. Ответ зависит от игрового времени и занятости. Переписка не изменяет условия заказа.","Contract participants only. Replies depend on game time and availability. Chat does not change order terms."),11,MUTED)

func _send_contract_message(token: String,input: LineEdit) -> void:
	if not is_instance_valid(input) or not input.editable or host.match_busy or host.activity_busy or host.planner_running or host.room_open: return
	var saver:=host.get_node_or_null("/root/SaveManager")
	if saver==null: return
	var entry:=Room.active(c,token,"you")
	if entry.is_empty(): return
	var row: Dictionary=entry["row"]
	var existed:=row.has(Room.CHAT)
	var old: Variant=row.get(Room.CHAT,[])
	if old is Array: old=old.duplicate(true)
	if not Room.send(c,token,"you",input.text):
		input.tooltip_text=trn("Сообщение не отправлено: пустой текст, повтор или лимит канала.","Not sent: empty text, duplicate or channel limit.")
		return
	if not saver.stage_career(c):
		if existed: row[Room.CHAT]=old
		else: row.erase(Room.CHAT)
		notice=trn("Не удалось сохранить сообщение.","Message could not be saved.")
	else:
		var drafts: Dictionary=host.get_meta("darknet_room_drafts",{})
		drafts.erase(token)
		host.set_meta("darknet_room_drafts",drafts)
		input.editable=false
		notice=trn("Сообщение записано в канал договора.","Message recorded in the contract channel.")
	_render.call_deferred()


func _archive_page(index: int) -> void:
	host.set_meta("darknet_archive_page",maxi(0,index))
	_render.call_deferred()
