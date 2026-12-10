extends VBoxContainer

const UISizes = preload("res://scripts/interface_ui.gd")

const SharedUI = preload("res://scripts/interface_ui.gd")
const Data = preload("res://scripts/darknet_preview.gd")
const Trade = preload("res://scripts/darknet_trade.gd")
const Service = preload("res://scripts/darknet_service.gd")
const Accounts = preload("res://scripts/faceit_accounts.gd")
const Market = preload("res://scripts/faceit_account_market.gd")
const Badge = preload("res://scripts/faceit_level_badge.gd")
const BG := Color("#0d0b0e")
const PANEL := Color("#171317")
const RAISED := Color("#21181c")
const EDGE := Color("#42252e")
const RED := Color("#f04651")
const TEXT := Color("#f3eaed")
const MUTED := Color("#b6a5ad")
const GREEN := Color("#78c591")
const PAGE_SIZE := 10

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

static func platform_theme() -> Theme:
	var t := SharedUI.make_theme().duplicate(true) as Theme
	SharedUI.apply_control_skin(t,BG,PANEL,EDGE,RED,TEXT,MUTED)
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
	_render()

func _remember() -> void:
	host.set_meta("darknet_view",{"section":section,"selected":selected,"page":page,"min_elo":min_elo,"max_elo":max_elo,"max_price":max_price,"needle":needle,"ascending":ascending})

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
	panel.add_theme_stylebox_override("panel",host._make_style(tint,EDGE,5))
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
	btn.add_theme_color_override("font_color",TEXT)
	btn.add_theme_color_override("font_hover_color",TEXT)
	btn.add_theme_stylebox_override("normal",host._make_style(Color("#73242d") if active else RAISED,RED if active else EDGE,4))
	btn.add_theme_stylebox_override("hover",host._make_style(Color("#49232c"),RED,4))
	btn.add_theme_stylebox_override("pressed",host._make_style(Color("#84242d"),RED,4))
	btn.add_theme_stylebox_override("disabled",host._make_style(PANEL,EDGE,4))
	btn.add_theme_color_override("font_disabled_color",MUTED)
	if cb.is_valid(): btn.pressed.connect(cb)
	else: btn.disabled=true
	parent.add_child(btn)
	return btn

func _nav(parent: Control) -> void:
	var names := {"market":trn("Рынок аккаунтов","Account market"),"sell":trn("Продать аккаунт","Sell account"),"boost":trn("Буст / дебуст","Boost / deboost"),"boosters":trn("Бустеры","Boosters"),"deals":trn("Мои сделки","My deals"),"messages":trn("Сообщения","Messages"),"risks":trn("Риски","Risks")}
	for key in Data.SECTIONS:
		var btn := _button(parent,str(names[key]),_view.bind(key),section==key)
		btn.name="DarknetNav_"+key
		btn.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		btn.alignment=HORIZONTAL_ALIGNMENT_LEFT

func _view(key: String) -> void:
	if not key in Data.SECTIONS: return
	section=key
	notice=""
	form_account=""
	_remember()
	_render()

func _render() -> void:
	_clear(self)
	if section=="boosters":
		var compact := _box(self,Color("#241015"))
		var top := _flow(compact)
		_label(top,"DARKNET //",26,RED).size_flags_horizontal=Control.SIZE_EXPAND_FILL
		_label(top,trn("День %d · Баланс $%d","Day %d · Balance $%d")%[int(c.get("day",1)),int(Market.funds(c,"you")["balance"])],16,TEXT).autowrap_mode=TextServer.AUTOWRAP_OFF
		_label(compact,trn("Теневой рынок · риск блокировки FACEIT · комиссия 5%","Shadow market · FACEIT suspension risk · 5% fee"),12,MUTED)
	else:
		var header := _box(self,Color("#241015"))
		var bar := _flow(header)
		var brand := VBoxContainer.new()
		brand.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		bar.add_child(brand)
		_label(brand,"DARKNET //",30,RED)
		_label(brand,trn("ТЕНЕВОЙ РЫНОК КИБЕРСПОРТА","SHADOW ESPORTS MARKET"),12,MUTED)
		var balance := _box(bar, BG,170)
		_label(balance,trn("ИГРОВОЙ БАЛАНС","GAME BALANCE"),11,MUTED)
		_label(balance,"$ %d"%int(Market.funds(c,"you")["balance"]),23,TEXT)
		_label(header,trn("ЛОКАЛЬНАЯ ИГРОВАЯ СЕТЬ  •  День %d","LOCAL GAME NETWORK  •  Day %d")%int(c.get("day",1)),11,MUTED)
		var warning := _box(self,Color("#271116"))
		_label(warning,trn("!  РИСК ПОТЕРИ КАРЬЕРЫ","!  CAREER AT RISK"),15,RED)
		_label(warning,trn("Внутриигровая площадка · комиссия 5%. Покупка меняет владельца аккаунта. Буст и дебуст: временный аккаунт, выплата за цель.","In-game market · 5% fee. Buying transfers account ownership. Boost and deboost: temporary account, payment on target."),12,TEXT)
	var wide := size.x>=1000.0 or (size.x<=1.0 and host.get_viewport_rect().size.x>=1200.0)
	var layout: Container = HBoxContainer.new() if wide else VBoxContainer.new()
	layout.add_theme_constant_override("separation",12)
	add_child(layout)
	if wide:
		var side := _box(layout,BG,188)
		var sidebar_panel := side.get_parent().get_parent() as Control
		sidebar_panel.size_flags_horizontal=Control.SIZE_SHRINK_BEGIN
		_label(side,"// "+trn("МЕНЮ","MENU"),12,MUTED)
		_nav(side)
	else:
		_nav(_flow(layout))
	root_body=VBoxContainer.new()
	root_body.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	root_body.add_theme_constant_override("separation",10)
	layout.add_child(root_body)
	if not notice.is_empty(): _label(root_body,notice,13,RED)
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
	_label(root_body,trn("Рынок аккаунтов","Account market"),26)
	_label(root_body,trn("Реальные объявления персонажей · комиссия 5%","Real character listings · 5% fee"),12,MUTED)
	var filters := _box(root_body)
	var row := _flow(filters)
	var search := LineEdit.new()
	search.name="DarknetSearch"
	search.placeholder_text=trn("Никнейм, лот или продавец","Nickname, lot or seller")
	search.text=needle
	search.custom_minimum_size.x=190
	search.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	row.add_child(search)
	var elo := SpinBox.new()
	elo.min_value=400
	elo.max_value=10000
	elo.step=50
	elo.value=min_elo
	elo.prefix="ELO ≥ "
	row.add_child(elo)
	var ceiling := SpinBox.new()
	ceiling.min_value=400
	ceiling.max_value=10000
	ceiling.step=50
	ceiling.value=max_elo
	ceiling.prefix="ELO ≤ "
	row.add_child(ceiling)
	var price := SpinBox.new()
	price.min_value=1
	price.max_value=10000000
	price.value=max_price
	price.prefix="$ ≤ "
	row.add_child(price)
	var sort := OptionButton.new()
	sort.add_item(trn("Дорогие первыми","Highest price first"))
	sort.add_item(trn("Дешёвые первыми","Lowest price first"))
	sort.select(1 if ascending else 0)
	row.add_child(sort)
	var apply := _button(row,trn("Применить","Apply"),func():
		needle=search.text.strip_edges()
		min_elo=int(elo.value)
		max_elo=maxi(min_elo,int(ceiling.value))
		max_price=int(price.value)
		ascending=sort.selected==1
		page=0
		_render(),true)
	apply.name="DarknetApplyFilters"
	_button(row,trn("Сбросить","Reset"),func():
		needle=""
		min_elo=400
		max_elo=10000
		max_price=10000000
		ascending=false
		page=0
		_render())
	search.text_submitted.connect(func(_value):apply.pressed.emit())
	var offers := Data.offers(c)
	var filtered := offers.filter(func(a):return int(a["elo"])>=min_elo and int(a["elo"])<=max_elo and int(a["price"])<=max_price and (needle.is_empty() or (str(a["lot"])+" "+str(a["seller"])+" "+str(a["name"])).to_lower().contains(needle.to_lower())))
	if ascending: filtered.reverse()
	_label(root_body,trn("Найдено: %d / %d","Found: %d / %d")%[filtered.size(),offers.size()],12,MUTED)
	if filtered.is_empty():
		_empty(trn("Нет предложений","No offers"),trn("Новые намерения NPC формируются по игровой неделе. Измени фильтры или вернись позже.","New NPC intentions are evaluated each game week. Change filters or return later."))
		return
	page=clampi(page,0,maxi(0,ceili(float(filtered.size())/PAGE_SIZE)-1))
	var visible_rows := filtered.slice(page*PAGE_SIZE,(page+1)*PAGE_SIZE)
	var current: Dictionary=visible_rows[0]
	for a in visible_rows:
		if a["lot"]==selected: current=a; break
	selected=str(current["lot"])
	var content: Container = HBoxContainer.new() if host.get_viewport_rect().size.x>=1350 else VBoxContainer.new()
	content.add_theme_constant_override("separation",10)
	root_body.add_child(content)
	var list := _box(content)
	for a in visible_rows:
		var id := str(a["lot"])
		var metric := Data.metrics(a["history"])
		var button := _button(list,"%s  ·  %d ELO  ·  $%d\nK/D %s  ·  %s"%[str(a["name"]),int(a["elo"]),int(a["price"]),str(metric["kd"]),str(a["seller"])],_select_lot.bind(id),id==selected)
		button.alignment=HORIZONTAL_ALIGNMENT_LEFT
		button.custom_minimum_size.y=55
	var pagination := _flow(list)
	var prev := _button(pagination,"‹",_change_page.bind(-1))
	prev.disabled=page==0
	_label(pagination,"%d / %d"%[page+1,ceili(float(filtered.size())/PAGE_SIZE)],12,MUTED)
	var next := _button(pagination,"›",_change_page.bind(1))
	next.disabled=(page+1)*PAGE_SIZE>=filtered.size()
	_detail(content,current)

func _select_lot(id: String) -> void:
	selected=id
	_render()

func _change_page(delta: int) -> void:
	page=maxi(0,page+delta)
	selected=""
	_render()

func _detail(parent: Control,a: Dictionary) -> void:
	var box := _box(parent,Color("#211317"),300)
	_label(box,str(a["name"]),22)
	_label(box,"FACEIT // #%s"%str(a["lot"]),13,MUTED)
	_label(box,trn("Твоё объявление","Your listing") if a["own"] else (trn("В продаже","For sale") if a["available"] else trn("Владелец занят","Seller busy")),12,GREEN if a["available"] else MUTED)
	var head := _flow(box)
	head.add_child(Badge.make(int(a["elo"]),host.ui_language=="ru",Badge.MARKET_SIZE))
	_label(head,"%d ELO"%int(a["elo"]),28,RED)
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
	_label(box,trn("Цена объявления","Listing price"),12,MUTED)
	_label(box,"$ %d"%int(a["price"]),28,RED)
	if a["own"]:
		_button(box,trn("Изменить объявление","Manage listing"),_view.bind("sell"),true)
	else:
		var allowed:=Trade.can_purchase(c,"you",Trade.resolve_lot(c,str(a["lot"])),int(c.get("day",1)),int(a["price"]))
		var buy:=_button(box,trn("Купить аккаунт","Buy account"),_confirm_buy.bind(str(a["lot"]),int(a["price"]),str(a["name"])),true)
		buy.name="DarknetBuy"
		buy.disabled=not allowed
		if not allowed: _label(box,trn("Недостаточно денег, нет свободного слота или владелец занят.","Insufficient funds, no free slot or seller is busy."),12,MUTED)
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
	var saver:=host.get_node_or_null("/root/SaveManager")
	var ok:=saver!=null and Trade.action(c,kind,uid,price,Callable(saver,"stage_career"),confirmed)
	notice=trn("Операция выполнена.","Operation completed.") if ok else trn("Операция отклонена: проверь деньги, слот, статус объявления и сохранение.","Operation rejected: check funds, slot, listing status and save.")
	if ok and host.has_method("_refresh_topbar"): host._refresh_topbar()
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
	_label(root_body,trn("Продать аккаунт","Sell account"),26)
	var box := _box(root_body)
	_label(box,trn("1. Выбери свой аккаунт","1. Select your account"),16)
	var owned := Data.own_accounts(c)
	var a := _own_picker(box,owned)
	if a.is_empty():
		_label(box,trn("Нет аккаунтов для продажи.","No owned accounts."),14,MUTED)
		return
	_label(box,trn("2. Расчёт стоимости","2. Estimate"),16)
	_label(box,"$ %d"%int(a["quote"]),28,RED)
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
	var net:=_label(box,trn("К получению: $%d (комиссия 5%%)","You receive: $%d (5%% fee)")%(int(price.value)-Trade.fee(int(price.value))),16,RED)
	price.value_changed.connect(func(v):net.text=trn("К получению: $%d (комиссия 5%%)","You receive: $%d (5%% fee)")%(int(v)-Trade.fee(int(v))))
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
	var saver := host.get_node_or_null("/root/SaveManager")
	var ok := saver!=null and Service.action(c,kind,token,Callable(saver,"stage_career"))
	notice=trn("Договор оформлен.","Contract recorded.") if ok else trn("Операция недоступна: проверь срок, цель, слот и статус аккаунта.","Unavailable: check deadline, target, slot and account status.")
	if kind in ["bid","bid_flexible"]: notice=trn("Заказ получен.","Contract awarded.") if ok else trn("Заявка не прошла: конкуренция, тариф или ограничения аккаунта.","Bid unsuccessful: competition, rate or account restrictions.")
	if kind=="invite_duo":
		notice=trn("Напарник согласился. Пригласи его в FACEIT перед матчем.","Partner accepted. Invite them in FACEIT before a match.") if ok else trn("Исполнитель не согласился или сейчас недоступен.","Executor declined or is unavailable.")
	if ok and host.has_method("_refresh_topbar"): host._refresh_topbar()
	_render()

func _customer_action(kind: String,uid: String="",target: int=0,budget_percent: int=100) -> void:
	if host.match_busy or host.activity_busy or host.planner_running or host.room_open: return
	var saver:=host.get_node_or_null("/root/SaveManager")
	var ok:=saver!=null and Service.customer_action(c,kind,uid,target,Callable(saver,"stage_career"),budget_percent,true)
	notice=trn("Заказ обновлён.","Order updated.") if ok else trn("Не удалось оформить заказ: проверь баланс, аккаунт и занятость.","Order failed: check balance, account and availability.")
	if ok and host.has_method("_refresh_topbar"): host._refresh_topbar()
	_render()

func _customer_order() -> void:
	var box:=_box(root_body)
	_label(box,trn("Заказать буст","Order boost"),21)
	var row:=Service.customer_order(c)
	if not row.is_empty():
		var executor:=str(row.get("executor",""))
		_label(box,trn("Ожидает исполнителя","Waiting for executor") if executor.is_empty() else trn("Выполняется","In progress"),16,RED)
		_label(box,"%d → %d ELO · $%d"%[int(row["start"]),int(row["target"]),int(row["escrow"])],20)
		if executor.is_empty():
			_label(box,trn("Поиск до дня %d · работа %d дн. с назначения","Search until day %d · work %d days from assignment")%[int(row.get("search_deadline",row["deadline"])),Service.Policy.work_term(row)],13)
		else:
			_label(box,trn("Срок: день %d · Матчей: %d","Due day %d · Maps: %d")%[int(row["deadline"]),int(row.get("completed_maps",0))],13)
		if not executor.is_empty():
			var a:=Trade.find(c,executor,str(row["uid"]))
			_label(box,trn("Сейчас %d ELO · Исполнитель: %s","Current Elo %d · Executor: %s")%[int(a.get("data",{}).get("elo",row["start"])),Data.alias(executor)],15)
			if bool(row.get("flexible",false)): _label(box,trn("Согласованы скидка и увеличенный срок.","Discount and longer term agreed."),13,GREEN)
			if row.has("advertised_elo"): _label(box,trn("Заявленный ELO: %d · тариф %d%%","Claimed Elo: %d · rate %d%%")%[row["advertised_elo"],row["tariff_percent"]],13,MUTED)
			var helper:=str(row.get("helper",""))
			if not helper.is_empty(): _label(box,trn("Совместный буст · напарник %s","Duo boost · partner %s")%Data.alias(helper),13,MUTED)
			_label(box,trn("Аккаунт временно недоступен. Вернётся с результатами сыгранных матчей.","Account is on loan and returns with actual match results."),12,MUTED)
			if Service.extension_available(c,row,executor,int(c.get("day",1))):
				_button(box,trn("Согласовать продление на 7 дней","Approve seven-day extension"),_customer_action.bind("extend","",0))
		else:
			if bool(row.get("manual_choice",false)):
				_label(box,trn("Отклики исполнителей","Executor bids"),18)
				var bids:=Service.customer_bids(c)
				if bids.is_empty(): _label(box,trn("Сейчас нет доступных откликов. Проверь позже.","No available bids now. Check later."),13,MUTED)
				for bid in bids:
					var item:=_box(box,RAISED)
					_label(item,"%s · %d ELO · $%d"%[Data.alias(str(bid["id"])),int(bid["claimed"]),int(bid["quote"])],16)
					_label(item,trn("Репутация %d/100 · заявленный ELO · срок до дня %d","Reputation %d/100 · claimed Elo · due day %d")%[int(bid["rating"]),int(bid["due"])],12,MUTED)
					_label(item,trn("Оценка: %d матчей · прогноз до %d (не гарантия)","Estimate: %d maps · projected %d (not guaranteed)")%[int(bid["estimated_maps"]),int(bid["scheduled_maps"])],12,MUTED)
					if bool(bid["flexible"]): _label(item,trn("Встречное предложение · скидка за срок +%d дн.","Counter-offer · discount for +%d days")%int(bid["extra_days"]),12,GREEN)
					if int(bid["previous_successes"])+int(bid["previous_failures"])>0: _label(item,trn("Ваши прошлые заказы: %d успешно / %d сорвано","Your past orders: %d completed / %d failed")%[int(bid["previous_successes"]),int(bid["previous_failures"])],12,MUTED)
					_button(item,trn("Принять условия","Accept terms"),_customer_action.bind("choose",str(bid["id"]),int(bool(bid["flexible"]))))
			_label(box,trn("Деньги зарезервированы. Если ELO изменится до принятия, заказ будет отменён.","Funds reserved. Changing Elo before assignment cancels the order."),12,MUTED)
		_button(box,trn("Отменить заказ","Cancel order"),_customer_action.bind("cancel","",0))
		return
	if not Service.state(c)["active"].is_empty():
		_label(box,trn("Сначала заверши текущую работу на чужом аккаунте.","Finish the current job first."),13,MUTED)
		return
	var a:=_own_picker(box,Data.own_accounts(c))
	if a.is_empty():
		_label(box,trn("Нет аккаунтов для заказа.","No owned accounts."),13,MUTED)
		return
	var start:=int(a["elo"])
	if start>=5000:
		_label(box,trn("Нет доступной цели.","No available target."),13,MUTED)
		return
	var target:=SpinBox.new()
	target.name="DarknetOrderTarget"
	target.min_value=start+1
	target.max_value=mini(5000,start+1000)
	target.value=mini(5000,start+100)
	target.suffix=" ELO"
	box.add_child(target)
	var budget:=OptionButton.new()
	budget.name="DarknetOrderBudget"
	budget.add_item(trn("Эконом · до 80% тарифа","Economy · up to 80%"),80)
	budget.add_item(trn("Стандарт · до 100% тарифа","Standard · up to 100%"),100)
	budget.add_item(trn("Расширенный · до 130% тарифа","Extended · up to 130%"),130)
	budget.select(1)
	box.add_child(budget)
	var cost:=_label(box,trn("Резерв $%d","Reserve $%d")%Service.price(start,int(target.value)),22,RED)
	var period:=_label(box,"",13,MUTED)
	var refresh_price:=func():
		var gap:=int(target.value)-start
		cost.text=trn("Резерв $%d","Reserve $%d")%Service.Policy.quote(Service.price(start,int(target.value)),budget.get_selected_id())
		period.text=trn("Поиск до %d дн. · работа %d дн. с назначения","Search up to %d days · work %d days from assignment")%[Service.Policy.search_days(gap),Service.Policy.standard_days(gap)]
	refresh_price.call()
	target.value_changed.connect(func(_v):refresh_price.call())
	budget.item_selected.connect(func(_i):refresh_price.call())
	var uid:=Trade.slot_uid(c,"you",str(a["id"]))
	var btn:=_button(box,trn("Разместить заказ","Place order"),func():_customer_action("post",uid,int(target.value),budget.get_selected_id()),true)
	btn.name="DarknetPlaceOrder"
	btn.disabled=bool(a.get("locked",false)) or Trade.state(c)["listings"].has(uid)
	_label(box,trn("Выбранный бюджет — максимум. Неиспользованная сумма возвращается при назначении. ELO исполнителя заявлен им самим; успех не гарантирован.","Selected budget is a maximum. Unused funds are returned on assignment. Executor Elo is self-reported; success is not guaranteed."),12,MUTED)

func _boost() -> void:
	_label(root_body,trn("Буст и дебуст · работа","Boost and deboost · jobs"),26)
	_customer_order()
	var box := _box(root_body)
	var s := Service.state(c)
	_label(box,trn("Заработано: $%d · Выполнено: %d · Отменено: %d","Earned: $%d · Completed: %d · Cancelled: %d")%[s["earned"],s["completed"],s["cancelled"]],16,GREEN)
	var tracked:=int(s.get("work_maps",0))
	if tracked>0: _label(box,trn("Учтено матчей: %d · Раундов: %d (с этого обновления)","Tracked maps: %d · Rounds: %d (since this update)")%[tracked,int(s.get("work_rounds",0))],13,MUTED)
	_label(box,trn("Заказчик резервирует деньги. Нужен свободный слот. Играй обычные матчи на временном аккаунте, затем верни его. Минимум 3 матча, срок зависит от цели (14–70 дней), комиссия 5%. Риск блокировки FACEIT. При дебусте персонаж играет слабее, но исход не гарантирован. При отмене оплачивается только достигнутый объём, остаток возвращается NPC. При блокировке — полный возврат.","Customer escrows funds. A free slot is required. Play ordinary matches on the temporary account, then return it. Minimum 3 maps, 14–70 days depending on target, 5% fee. FACEIT suspension risk. Deboost reduces in-game effort but does not guarantee a loss. Cancellation pays only completed progress; suspension refunds the customer."),13,MUTED)
	_label(box,trn("Исполнители планируют несколько матчей в свободные часы; при отставании увеличивают рабочую смену. Сон, работа и лимиты FACEIT сохраняются.","Workers plan multiple maps in their free hours and extend work shifts when behind schedule. Sleep, work and FACEIT limits remain."),12,MUTED)
	_label(box,trn("NPC: %d в работе · %d в дуо · %d выполнено · %d сорвано","NPC: %d active · %d duo · %d completed · %d failed")%[s["npc_active"].size(),s["npc_helpers"].size(),s["npc_completed"],s["npc_failed"]],14,MUTED)
	var active: Dictionary=s["active"]
	if not active.is_empty():
		var p := Service.progress(c)
		_label(box,"%s · %d → %d ELO · %s"%[active["kind"],active["start"],active["target"],Data.alias(str(active["client"]))],20)
		_label(box,trn("Сейчас %d ELO · Матчи %d / 3 · До дня %d","Now %d ELO · Maps %d / 3 · Due day %d")%[p.get("elo",0),p.get("maps",0),active["deadline"]],15)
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
		_label(box,str({"ACTIVE":trn("В работе","In progress"),"READY":trn("Цель выполнена","Target reached"),"EXPIRED":trn("Срок истёк","Expired"),"BANNED":trn("Блокировка","Suspended"),"INELIGIBLE":trn("Контракт TIER 1","TIER 1 contract")}.get(status,status)),14,RED if status!="READY" else GREEN)
		if Service.extension_available(c,active,"you",int(c.get("day",1))):
			_button(box,trn("Запросить продление на 7 дней","Request seven-day extension"),_service_action.bind("extend",""))
		var claim := _button(box,trn("Вернуть аккаунт и получить оплату","Return account and collect"),_service_action.bind("claim",""),true)
		claim.name="DarknetClaimService"
		claim.disabled=status!="READY"
		_button(box,trn("Отменить и вернуть аккаунт","Cancel and return account"),_service_action.bind("cancel",""))
		return
	var rows: Array=Service.offers(c) if bool(s.get("posted_initialized",false)) else []
	_label(box,trn("Доступные заказы: %d","Available jobs: %d")%rows.size(),17)
	var can_accept: bool = Service.player_tier(c)!="T1" and Accounts.state(c)["own"].size()>0 and Accounts.state(c)["own"].size()<Accounts.LIMIT and Service.customer_order(c).is_empty()
	if Service.player_tier(c)=="T1": _label(box,trn("Игроки TIER 1 не выполняют заказы DARKNET.","TIER 1 players cannot take DARKNET jobs."),13,RED)
	if not can_accept: _label(box,trn("Нужен собственный аккаунт и один свободный слот.","An owned account and one free slot are required."),13,RED)
	if rows.is_empty(): _label(box,trn("Нет подходящих заказов. Загляни позже.","No eligible jobs. Check back later."),13,MUTED)
	var curve:=Service.player_capacity(c,int(c.get("day",1))) if not rows.is_empty() else []
	for row in rows:
		var card:=_box(box,RAISED)
		var line := _flow(card)
		_label(line,"%s · %d → %d ELO · $%d · %d d"%[trn("Буст","Boost") if row["kind"]=="BOOST" else trn("Дебуст","Deboost"),row["start"],row["target"],int(row["price"])-Trade.fee(int(row["price"])),Service.Policy.work_term(row)],14)
		var regular:=Service.player_offer(c,row,false,curve)
		var flexible:=Service.player_offer(c,row,true,curve)
		if not regular.is_empty():
			_label(card,trn("Прогноз по плану: %d матчей · ориентир %d · не гарантия результата","Projected plan: %d maps · estimate %d · no guaranteed result")%[int(regular["scheduled_maps"]),int(regular["estimated_maps"])],12,MUTED)
		var btn := _button(line,trn("Заявка $%d","Bid $%d")%int(regular.get("quote",0)),_service_action.bind("bid",str(row["id"])))
		btn.name="DarknetAcceptService_"+str(row["id"])
		btn.disabled=not can_accept or regular.is_empty() or int(regular.get("quote",0))>int(row["price"])
		if not flexible.is_empty():
			var alt:=_button(line,trn("Встречная $%d · до дня %d","Counter $%d · due day %d")%[int(flexible["quote"]),int(flexible["due"])],_service_action.bind("bid_flexible",str(row["id"])))
			alt.disabled=not can_accept or int(flexible["quote"])>int(row["price"])

func _boosters() -> void:
	var directory = load("res://scripts/darknet_executor_directory.gd").new()
	directory.name = "DarknetExecutorDirectory"
	root_body.add_child(directory)
	directory.setup(self)

func _deals() -> void:
	_label(root_body,trn("Мои сделки и черновики","My deals and drafts"),26)
	var finances:=_box(root_body)
	_label(finances,trn("Финансы DARKNET","DARKNET finances"),18)
	var wallet:=Service.Wallet.wallet(c,"you")
	var totals:=Service.state(c)
	_label(finances,trn("Заработок исполнителя: $%d · Списано за заказы: $%d","Executor earnings: $%d · Customer net debit: $%d")%[int(wallet.get("darknet_service_earned",totals["earned"])),int(wallet.get("darknet_service_spent",0))],14)
	_label(finances,trn("Списания включают текущий резерв. Возвраты уже вычтены.","Debits include active escrow; refunds are already deducted."),12,MUTED)
	var orders: Array=totals["history"]
	for h in orders.slice(0,12):
		_label(finances,trn("День %d · %d → %d ELO · +$%d · Комиссия $%d","Day %d · %d → %d Elo · +$%d · Fee $%d")%[int(h["closed"]),int(h["start"]),int(h.get("final_elo",h["start"])),int(h["paid"]),int(h["fee"])],13,GREEN)
	var customer:=_box(root_body)
	_label(customer,trn("Мои заказы на буст","My boost orders"),18)
	var found_order:=false
	for row in Service.state(c)["npc_history"]:
		if row["client"]!="you": continue
		found_order=true
		var status: String=str({"COMPLETED":"Выполнен","UNASSIGNED":"Не принят","CANCELLED":"Отменён","EXPIRED":"Срок истёк","BANNED":"Блокировка","INELIGIBLE":"Исполнитель недоступен"}.get(row["status"],row["status"]))
		_label(customer,"%d → %d ELO · %s · %s $%d"%[int(row["start"]),int(row.get("final_elo",row["start"])),status if host.ui_language=="ru" else str(row["status"]),trn("Возврат","Refund"),int(row.get("refund",0))],13)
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
	var reasons: Dictionary={"NO_MATCHES":trn("Нет сыгранных матчей","No maps played"),"MINIMUM_MAPS":trn("Меньше трёх матчей","Fewer than three maps"),"NO_NET_ELO":trn("Нет чистого прироста к цели","No net progress"),"TARGET_NOT_REACHED":trn("Цель не достигнута в срок","Target not reached in time"),"SEARCH_EXPIRED":trn("Истёк срок поиска исполнителя","Search deadline expired"),"ACCOUNT_CHANGED":trn("ELO изменился до назначения","Elo changed before assignment"),"ACCOUNT_UNAVAILABLE":trn("Аккаунт недоступен","Account unavailable"),"CUSTOMER_UNAVAILABLE":trn("Заказчик недоступен","Customer unavailable"),"CUSTOMER_CANCELLED":trn("Заказчик снял заявку","Customer withdrew order")}
	return str(reasons.get(str(row.get("failure_reason","")),""))

func _messages() -> void:
	_label(root_body,trn("Сообщения по заказам","Order messages"),26)
	var s:=Service.state(c)
	var current:=Service.customer_order(c)
	var own: Dictionary=s["active"]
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
		if bool(row.get("extended",false)): _label(box,trn("Продление согласовано в день %d","Extension agreed on day %d")%int(row.get("extension_day",0)),13,GREEN)
		_button(box,trn("Открыть заказ","Open order"),_view.bind("boost"))
	var closed: Array=s["history"].duplicate()
	for row in s["npc_history"]:
		if str(row.get("client",""))=="you": closed.append(row)
	closed.sort_custom(func(a,b):return int(a.get("closed",0))>int(b.get("closed",0)))
	for row in closed.slice(0,15):
		var box:=_box(root_body)
		var status:=str(row.get("status",""))
		var statuses: Dictionary={"COMPLETED":trn("Выполнен","Completed"),"EXPIRED":trn("Срок истёк","Expired"),"BANNED":trn("Блокировка","Suspended"),"CANCELLED":trn("Отменён","Cancelled"),"UNASSIGNED":trn("Не принят","Unassigned"),"INELIGIBLE":trn("Недоступен","Ineligible")}
		_label(box,trn("День %d · %s","Day %d · %s")%[int(row.get("closed",0)),str(statuses.get(status,status))],16)
		_label(box,trn("Матчей: %d · выплата $%d · возврат $%d","Maps: %d · payment $%d · refund $%d")%[int(row.get("maps",0)),int(row.get("paid",0)),int(row.get("refund",0))],13,MUTED)
		var why:=_failure_text(row)
		if not why.is_empty(): _label(box,why,12,RED)
	if current.is_empty() and own.is_empty() and closed.is_empty(): _label(root_body,trn("Уведомлений пока нет.","No order messages yet."),14,MUTED)

func _risks() -> void:
	_label(root_body,trn("Риски и правила","Risks and rules"),26)
	var box := _box(root_body,Color("#281317"))
	_label(box,trn("!  Блокировка аккаунта","!  Account suspension"),18,RED)
	_label(box,trn("Нарушения могут привести к санкциям и последствиям для профессиональной карьеры. Не используй реальные данные или деньги.","Violations may lead to sanctions and career consequences. Do not enter real credentials or money."))
	_label(box,trn("!  Потеря последнего аккаунта","!  Losing the last account"),18,RED)
	_label(box,trn("Регистрация нового аккаунта стоит $100. Навыки не передаются при покупке аккаунта.","New registration costs $100. Skills do not transfer with an account."))
	_label(box,trn("!  Нет гарантии продажи","!  No guaranteed sale"),18,RED)
	_label(box,trn("Расчётная цена зависит от ELO и истории. NPC ограничены собственными бюджетами.","Estimated price depends on Elo and history. NPCs are limited by their own budgets."))

func _empty(title: String, body: String) -> void:
	var box := _box(root_body)
	_label(box,title,20)
	_label(box,body,14,MUTED)
