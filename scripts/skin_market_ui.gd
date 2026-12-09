extends VBoxContainer
const SharedUI = preload("res://scripts/interface_ui.gd")
const Market = preload("res://scripts/skin_market.gd")
const Catalog = preload("res://scripts/skin_catalog.gd")
const Peer = preload("res://scripts/skin_peer_market.gd")
var ui
var person: Dictionary
var root: VBoxContainer
var list: VBoxContainer
var summary: Label
var message: Label
var query: LineEdit
var market_view := "inventory"
var pending := ""
var confirm: ConfirmationDialog
var page_index := 0
const PAGE_SIZE := 18
var page_label: Label
var prev_button: Button
var next_button: Button
var finance_label: Label
var pending_peer: Dictionary = {}
var inbox_button: Button
var sort_picker: OptionButton
var selected_id := ""
var inspector: VBoxContainer
var embedded := false
var category_picker: OptionButton
var affordable_picker: CheckButton
var view_buttons: Dictionary = {}
var last_day := -1
var page_grid: GridContainer
const KINDS := ["","rifle","awp","pistol","smg","heavy","knife","gloves"]

static func open_profile(host,p: Dictionary) -> void:
	if host.match_busy or host.activity_busy or host.room_open or host.planner_running: return
	if host.get_node_or_null("SkinCollection") != null: return
	var window := Window.new()
	window.name = "SkinCollection"
	window.title = "SKIN / MARKET · Инвентарь" if host.ui_language=="ru" else "SKIN / MARKET · Inventory"
	window.transient = true
	window.exclusive = true
	window.min_size = Vector2i(640,420)
	window.close_requested.connect(window.queue_free)
	host.add_child(window)
	var content = load("res://scripts/skin_market_ui.gd").new()
	window.add_child(content)
	content.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	content.offset_left = 18
	content.offset_top = 18
	content.offset_right = -18
	content.offset_bottom = -18
	content.theme = SharedUI.make_theme()
	content.setup(host,p,false)
	window.popup_centered(Vector2i(1120,700))

static func open_site(host: Control) -> void:
	var content = load("res://scripts/skin_market_ui.gd").new()
	content.name = "SkinMarketPage"
	host.page_container.add_child(content)
	content.setup(host,{"id":"you","name":str(host.career.get("player_name","ROOKIE"))},true)

func loc(ru: String,en: String) -> String:
	return ru if ui.ui_language=="ru" else en

func owns() -> bool:
	return str(person.get("id",""))=="you" and str(ui.career.get("faceit_accounts",{}).get("active","main"))=="main"

func setup(host: Control,p: Dictionary,in_browser: bool = false) -> void:
	ui = host
	person = p
	embedded = in_browser
	root = self
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if not embedded: ui._pause_clock(false)
	var memory: Dictionary = ui.get_meta("skin_market_view_state",{}) if embedded else {}
	market_view = str(memory.get("view","market" if embedded else "inventory"))
	if not market_view in ["market","inventory","peer","offers"]: market_view="market"
	selected_id = str(memory.get("selected",""))
	page_index = maxi(0,int(memory.get("page",0)))
	root.add_theme_constant_override("separation",10)
	var header := Label.new()
	header.text = "SKIN / MARKET" if embedded else str(person.get("name",""))+" / "+loc("КОЛЛЕКЦИЯ","COLLECTION")
	header.add_theme_color_override("font_color",Color("#b9f447"))
	header.add_theme_font_size_override("font_size",24)
	root.add_child(header)
	if embedded:
		var tagline := Label.new()
		tagline.text=loc("Реальные скины CS2 · внутриигровая экономика · живые сделки NPC","Real CS2 skins · in-game economy · live NPC trades")
		tagline.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
		tagline.add_theme_color_override("font_color",Color("#a5b5c5"))
		root.add_child(tagline)
	var nav := HFlowContainer.new()
	nav.add_theme_constant_override("h_separation",8)
	root.add_child(nav)
	if owns() or embedded:
		var own_button := Button.new()
		own_button.text = loc("Инвентарь","Inventory")
		own_button.pressed.connect(func(): _view("inventory"))
		own_button.name="SkinMarketInventory"
		view_buttons["inventory"]=own_button
		nav.add_child(own_button)
		var market_button := Button.new()
		market_button.text = loc("Торговая площадка","Market")
		market_button.pressed.connect(func(): _view("market"))
		market_button.name="SkinMarketCatalog"
		view_buttons["market"]=market_button
		nav.add_child(market_button)
		if embedded: nav.move_child(market_button,0)
		var peer_button := Button.new()
		peer_button.text = loc("От игроков","Player listings")
		peer_button.pressed.connect(func(): _view("peer"))
		peer_button.name="SkinMarketPeer"
		view_buttons["peer"]=peer_button
		nav.add_child(peer_button)
		inbox_button = Button.new()
		inbox_button.pressed.connect(func(): _view("offers"))
		inbox_button.name="SkinMarketOffers"
		view_buttons["offers"]=inbox_button
		nav.add_child(inbox_button)
	elif str(person.get("id",""))!="you" and not bool(person.get("is_alias",false)) and str(ui.career.get("faceit_accounts",{}).get("active","main"))=="main":
		var own_button := Button.new()
		own_button.text=loc("Инвентарь","Inventory")
		own_button.pressed.connect(func(): _view("inventory"))
		nav.add_child(own_button)
		var peer_button := Button.new()
		peer_button.text=loc("Лоты игрока","Player listings")
		peer_button.pressed.connect(func(): _view("peer"))
		nav.add_child(peer_button)
	summary = Label.new()
	summary.add_theme_color_override("font_color",Color("#b9f447"))
	root.add_child(summary)
	summary.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	finance_label = Label.new()
	finance_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	root.add_child(finance_label)
	query = LineEdit.new()
	query.name="SkinMarketSearch"
	query.placeholder_text = loc("Поиск по названию","Search by name")
	query.text = str(memory.get("query",""))
	query.text_changed.connect(func(_value: String):
		page_index = 0
		refresh()
	)
	var filters := HFlowContainer.new()
	filters.add_theme_constant_override("h_separation",8)
	root.add_child(filters)
	query.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	query.custom_minimum_size.x = 220 if embedded else 160
	filters.add_child(query)
	sort_picker = OptionButton.new()
	for caption in [loc("По названию","Name"),loc("Дорогие сначала","Highest price"),loc("Дешёвые сначала","Lowest price")]: sort_picker.add_item(caption)
	sort_picker.item_selected.connect(func(_index: int):
		page_index=0
		refresh())
	sort_picker.name="SkinMarketSort"
	sort_picker.select(clampi(int(memory.get("sort",2 if embedded else 0)),0,2))
	filters.add_child(sort_picker)
	category_picker=OptionButton.new()
	category_picker.name="SkinMarketCategory"
	for caption in [loc("Все предметы","All items"),loc("Винтовки","Rifles"),"AWP",loc("Пистолеты","Pistols"),"SMG",loc("Тяжёлое","Heavy"),loc("Ножи","Knives"),loc("Перчатки","Gloves")]: category_picker.add_item(caption)
	category_picker.select(clampi(int(memory.get("category",0)),0,KINDS.size()-1))
	category_picker.item_selected.connect(func(_index: int):
		page_index=0
		refresh())
	filters.add_child(category_picker)
	affordable_picker=CheckButton.new()
	affordable_picker.name="SkinMarketAffordable"
	affordable_picker.text=loc("По карману","Affordable")
	affordable_picker.button_pressed=bool(memory.get("affordable",false))
	affordable_picker.toggled.connect(func(_pressed: bool):
		page_index=0
		refresh())
	filters.add_child(affordable_picker)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var body := HBoxContainer.new()
	body.add_theme_constant_override("separation",14)
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	if embedded: body.custom_minimum_size.y=clampf(ui.get_viewport_rect().size.y-330.0,320.0,610.0)
	root.add_child(body)
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_child(scroll)
	var inspection_panel := PanelContainer.new()
	inspection_panel.name="SkinMarketInspectorPanel"
	inspection_panel.add_theme_stylebox_override("panel",SharedUI.surface(Color("#131c28"),Color("#344356"),10))
	body.add_child(inspection_panel)
	inspector = VBoxContainer.new()
	inspector.custom_minimum_size.x = 270 if embedded else 260
	inspector.add_theme_constant_override("separation",12)
	inspection_panel.add_child(inspector)
	list = VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation",6)
	scroll.add_child(list)
	var paging := HBoxContainer.new()
	root.add_child(paging)
	prev_button = Button.new()
	prev_button.text = "‹"
	prev_button.pressed.connect(func():
		page_index = maxi(0,page_index-1)
		refresh()
	)
	paging.add_child(prev_button)
	page_label = Label.new()
	page_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	page_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	paging.add_child(page_label)
	next_button = Button.new()
	next_button.text = "›"
	next_button.pressed.connect(func():
		page_index += 1
		refresh()
	)
	paging.add_child(next_button)
	message = Label.new()
	message.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	root.add_child(message)
	confirm = ConfirmationDialog.new()
	confirm.title=loc("Подтверждение сделки","Confirm trade")
	confirm.ok_button_text=loc("Подтвердить","Confirm")
	confirm.cancel_button_text=loc("Отмена","Cancel")
	confirm.confirmed.connect(_trade)
	add_child(confirm)
	refresh()
	set_process(embedded)

func _process(_delta: float) -> void:
	if not embedded or not is_instance_valid(ui) or not is_instance_valid(confirm): return
	if int(ui.career.get("day",1))!=last_day and not confirm.visible and not ui.match_busy and not ui.activity_busy and not ui.planner_running:
		refresh()

func _view(next: String) -> void:
	market_view=next
	selected_id=""
	page_index=0
	refresh()

static func filter_items(ids: Array, needle: String) -> Array:
	var normalized := needle.strip_edges().to_lower()
	if normalized.is_empty(): return ids.duplicate()
	return ids.filter(func(id): return str(Market.item(str(id)).get("name","")).to_lower().contains(normalized))

func refresh() -> void:
	last_day=int(ui.career.get("day",1))
	for mode in view_buttons:
		var button: Button = view_buttons[mode]
		button.add_theme_stylebox_override("normal",SharedUI.surface(Color("#22301d") if mode==market_view else Color("#131c28"),Color("#b9f447") if mode==market_view else Color("#344356"),6))
		button.add_theme_color_override("font_color",Color("#b9f447") if mode==market_view else Color("#edf3fa"))
	var ids := Market.inventory(ui.career,person)
	summary.text = loc("Предметов: %d · Стоимость: $%d · Уважение: +%.1f","Items: %d · Value: $%d · Respect: +%.1f") % [ids.size(),Market.value(ids,ui.career),Market.respect_value(Market.value(ids,ui.career))]
	if owns(): summary.text += loc(" · Баланс: $%d"," · Balance: $%d") % Market.wallet(ui.career)
	var f := Market.finance(ui.career,person)
	finance_label.text = ""
	if not f.is_empty() and f.has("finance_version"):
		var styles := {"SAVER":loc("Экономный","Saver"),"COLLECTOR":loc("Коллекционер","Collector"),"BALANCED":loc("Умеренный","Balanced"),"TRADER":loc("Трейдер","Trader"),"SPENDER":loc("Транжира","Spender"),"FAMILY":loc("Семьянин","Family-oriented"),"GRINDER":loc("Хардворкер","Hard worker")}
		var goals := {"PC":loc("Обновить ПК","PC upgrade"),"HOME":loc("Дом / быт","Home"),"TRAVEL":loc("Путешествие","Travel"),"RESERVE":loc("Накопления","Savings")}
		var wish := Market.item(str(f.get("wish","")))
		finance_label.text = loc("Свободные деньги: $%d · %s · Цель: %s\nМечтает о: %s · Доходы: $%d · Расходы: $%d","Cash: $%d · %s · Goal: %s\nWants: %s · Income: $%d · Expenses: $%d") % [int(f["balance"]),styles.get(f["style"],""),goals.get(f["life_goal"],""),wish.get("name","—"),int(f["salary"])+int(f["prizes"])+int(f["other_income"])+int(f["sold_skin"]),int(f["living"])+int(f["goals_spent"])+int(f["spent_skin"])]
		if f.has("collection_goal"):
			finance_label.text += loc("\nЦель: $%d · Желанный размер коллекции: %d","\nGoal: $%d · Preferred collection size: %d") % [int(f["goal_cost"]),int(f["collection_goal"])]
	elif owns() and market_view=="market":
		var market: Dictionary = ui.career.get("skin_market",{})
		finance_label.text = loc("Сделок за карьеру: %d · Оборот: $%d · Единый рынок NPC и игрока","Career trades: %d · Volume: $%d · Shared NPC/player market") % [int(market.get("transactions",0)),int(market.get("volume",0))]
	finance_label.visible = not finance_label.text.is_empty()
	for child in list.get_children():
		list.remove_child(child)
		child.queue_free()
	if is_instance_valid(inbox_button): inbox_button.text=loc("Предложения (%d)","Offers (%d)") % (0 if Peer.friend_offer(ui.career).is_empty() else 1)
	inspector.get_parent().visible = market_view in ["inventory","market"]
	sort_picker.visible = market_view in ["inventory","market"]
	category_picker.visible = market_view in ["inventory","market"]
	affordable_picker.visible = market_view=="market"
	if embedded and not owns():
		finance_label.text=loc("Просмотр каталога. Сделки доступны только с основного аккаунта.","Browse the catalogue. Trading requires the main account.")
		finance_label.visible=true
	if market_view in ["peer","offers"]:
		_refresh_peer()
		_remember()
		return
	var shown: Array = ids
	if market_view=="market":
		shown = []
		for row in Catalog.ITEMS: shown.append(str(row["id"]))
	var needle := query.text.to_lower()
	var filtered: Array = filter_items(shown,needle)
	var kind := str(KINDS[category_picker.selected])
	if not kind.is_empty(): filtered=filtered.filter(func(key): return str(Market.item(str(key)).get("kind",""))==kind)
	if market_view=="market" and affordable_picker.button_pressed:
		var balance := Market.wallet(ui.career)
		filtered=filtered.filter(func(key): return Market.price(ui.career,str(key))<=balance and Market.stock(ui.career,str(key))>0 and not ids.has(key))
	var quotes := {}
	for key in filtered: quotes[key] = Market.price(ui.career,str(key))
	var mode := sort_picker.selected
	filtered.sort_custom(func(a,b):
		if mode==0: return str(Market.item(str(a)).get("name",""))<str(Market.item(str(b)).get("name",""))
		if quotes[a]==quotes[b]: return str(a)<str(b)
		return quotes[a]>quotes[b] if mode==1 else quotes[a]<quotes[b])
	_page(filtered.size())
	var visible_ids := filtered.slice(page_index*PAGE_SIZE,(page_index+1)*PAGE_SIZE)
	if not selected_id in visible_ids: selected_id = str(visible_ids[0]) if not visible_ids.is_empty() else ""
	var grid := GridContainer.new()
	grid.name="SkinMarketGrid"
	var width: float = ui.get_viewport_rect().size.x
	grid.columns = (4 if width>=1300.0 else (3 if width>=1000.0 else 2)) if embedded else (4 if width>=1200.0 else 2)
	page_grid=grid
	grid.add_theme_constant_override("h_separation",8)
	grid.add_theme_constant_override("v_separation",8)
	list.add_child(grid)
	for raw in visible_ids:
		var id := str(raw)
		var row := Market.item(id)
		var tile := Button.new()
		tile.custom_minimum_size = Vector2(125,132)
		tile.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tile.name="SkinTile_"+id
		tile.text = str(row.get("name",id))+"\n$%d"%int(quotes[id])
		if market_view=="market": tile.text+=" · "+(loc("Нет в наличии","Sold out") if Market.stock(ui.career,id)<=0 else loc("В наличии: %d","Stock: %d")%Market.stock(ui.career,id))
		tile.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		tile.icon = _skin_texture(id)
		tile.expand_icon = true
		tile.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		tile.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
		tile.add_theme_constant_override("icon_max_width",120)
		var style := StyleBoxFlat.new()
		style.bg_color = Color("#181620")
		style.border_color = Color(str(row.get("color","#777777")))
		style.set_border_width_all(2 if id==selected_id else 1)
		style.set_corner_radius_all(7)
		tile.add_theme_stylebox_override("normal",style)
		tile.tooltip_text = str(row.get("wear",""))
		tile.pressed.connect(_select_item.bind(id,ids))
		grid.add_child(tile)
	_show_item(ids)
	if filtered.is_empty(): _empty_peer(loc("Нет предметов","No items"))
	_remember()

func _remember() -> void:
	if embedded: ui.set_meta("skin_market_view_state",{"view":market_view,"selected":selected_id,"page":page_index,"query":query.text,"sort":sort_picker.selected,"category":category_picker.selected,"affordable":affordable_picker.button_pressed})

func _select_item(id: String,ids: Array) -> void:
	selected_id=id
	# Selecting a skin only updates two small UI regions, not the whole catalogue.
	if is_instance_valid(page_grid):
		for tile in page_grid.get_children():
			if tile is Button:
				var style := tile.get_theme_stylebox("normal") as StyleBoxFlat
				if style!=null: style.set_border_width_all(2 if tile.name=="SkinTile_"+id else 1)
	_show_item(ids)
	_remember()

func _skin_texture(id: String) -> Texture2D:
	for extension in ["png","jpg","webp"]:
		var path: String = "res://assets/skins/"+id+"."+str(extension)
		if ResourceLoader.exists(path): return load(path) as Texture2D
	return null

func _show_item(ids: Array) -> void:
	for child in inspector.get_children():
		inspector.remove_child(child)
		child.queue_free()
	if selected_id.is_empty(): return
	var id := selected_id
	var row := Market.item(id)
	var heading := Label.new()
	heading.text = str(row.get("name",id))
	heading.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	heading.add_theme_font_size_override("font_size",20)
	heading.add_theme_color_override("font_color",Color(str(row.get("color","#ffffff"))))
	inspector.add_child(heading)
	var image := TextureRect.new()
	image.texture = _skin_texture(id)
	image.custom_minimum_size = Vector2(250,160)
	image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	inspector.add_child(image)
	var price := Market.price(ui.career,id)
	var meta := Label.new()
	meta.text = "%s\n%s\n"%[row.get("rarity",""),row.get("wear","")]+loc("Рыночная стоимость: $%d","Market value: $%d")%price
	meta.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	inspector.add_child(meta)
	if market_view=="market":
		var stock_label := Label.new()
		stock_label.text=loc("В наличии: %d","Available: %d") % Market.stock(ui.career,id)
		inspector.add_child(stock_label)
	if owns():
		var action := Button.new()
		action.text = loc("Купить","Buy") if market_view=="market" else loc("Продать на рынке · $%d","Sell to market · $%d")%Market.sell_price(id,ui.career)
		action.disabled = market_view=="market" and (ids.has(id) or Market.wallet(ui.career)<price or Market.stock(ui.career,id)<=0)
		action.pressed.connect(_confirm.bind(id))
		inspector.add_child(action)
		if market_view=="inventory":
			var note := Label.new()
			note.text = loc("Мгновенная продажа · комиссия 5%","Instant sale · 5% fee")
			inspector.add_child(note)

func _confirm(id: String) -> void:
	if not owns() or not _peer_allowed(): return
	ui._pause_clock(false)
	pending_peer={}
	pending = id
	var row := Market.item(id)
	confirm.dialog_text = (loc("Купить %s за $%d?","Buy %s for $%d?") % [row["name"],Market.price(ui.career,id)]) if market_view=="market" else (loc("Продать %s за $%d? Комиссия 5%.","Sell %s for $%d? 5% fee.") % [row["name"],Market.sell_price(id,ui.career)])
	confirm.popup_centered()

func _trade() -> void:
	if not pending_peer.is_empty():
		_settle_peer()
		return
	if not owns() or pending.is_empty() or ui.match_busy or ui.activity_busy or ui.room_open or ui.planner_running: return
	var market := Market.state(ui.career)
	var previous := {}
	for key in ["own","stock","flow","recent"]:
		previous[key] = market[key].duplicate(true)
	for key in ["treasury","volume","transactions"]:
		previous[key] = market[key]
	var cash := Market.wallet(ui.career)
	var ok := Market.buy(ui.career,pending) if market_view=="market" else Market.sell(ui.career,pending)
	pending = ""
	if ok and not ui.get_node("/root/SaveManager").save_career(ui.career):
		for key in previous: market[key] = previous[key]
		ui.career["pro_career"]["balance"] = cash
		ok = false
	message.text = loc("Операция сохранена.","Transaction saved.") if ok else loc("Операция не выполнена или сохранение недоступно.","Transaction or save failed.")
	if ok and is_instance_valid(ui.browser_shell): ui.browser_shell.refresh_status()
	refresh()

func _page(count: int) -> void:
	var pages := maxi(1,ceili(float(count)/PAGE_SIZE))
	page_index=clampi(page_index,0,pages-1)
	page_label.text="%d / %d · %d" % [page_index+1,pages,count]
	prev_button.disabled=page_index==0
	next_button.disabled=page_index+1>=pages

func _empty_peer(text: String) -> void:
	var label := Label.new()
	label.text=text
	label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	list.add_child(label)

func _peer_allowed() -> bool:
	return str(ui.career.get("faceit_accounts",{}).get("active","main"))=="main" and not ui.match_busy and not ui.activity_busy and not ui.room_open and not ui.planner_running

func _refresh_peer() -> void:
	if not _peer_allowed():
		_page(0)
		_empty_peer(loc("Торговля доступна на основном аккаунте.","Trading is available on your main account."))
		return
	if market_view=="offers":
		var offer := Peer.friend_offer(ui.career)
		_page(0 if offer.is_empty() else 1)
		if offer.is_empty():
			_empty_peer(loc("Нет новых предложений. Друзья присылают их редко.","No new offers. Friends send them occasionally."))
			return
		var text := _offer_text(offer)
		_empty_peer(text)
		var actions := HBoxContainer.new()
		list.add_child(actions)
		var accept := Button.new()
		accept.text=loc("Принять","Accept")
		accept.disabled= str(offer["kind"]) in ["SELL","SWAP"] and int(offer["amount"])>Market.wallet(ui.career)
		accept.pressed.connect(func(): _confirm_peer({"action":"friend","owner":offer["owner"],"offer":offer},text))
		actions.add_child(accept)
		var decline := Button.new()
		decline.text=loc("Отклонить","Decline")
		decline.pressed.connect(_decline)
		actions.add_child(decline)
		return
	var rows := Peer.listings(ui.career,"" if str(person.get("id",""))=="you" else str(person.get("id","")))
	var needle := query.text.strip_edges().to_lower()
	if not needle.is_empty():
		rows=rows.filter(func(q): return (str(q["name"])+" "+str(Market.item(str(q["id"])).get("name",""))).to_lower().contains(needle))
	rows.sort_custom(func(a,b): return int(a["ask"])<int(b["ask"]) if int(a["ask"])!=int(b["ask"]) else str(a["owner"])<str(b["owner"]))
	_page(rows.size())
	if rows.is_empty():
		_empty_peer(loc("Нет активных объявлений. Проверяй в другие игровые дни.","No active listings. Check again on another game day."))
		return
	for raw in rows.slice(page_index*PAGE_SIZE,(page_index+1)*PAGE_SIZE):
		var q: Dictionary = raw
		var owner := str(q["owner"])
		var key := str(q["id"])
		var row := Market.item(key)
		var line := HBoxContainer.new()
		list.add_child(line)
		var preview := TextureRect.new()
		preview.custom_minimum_size=Vector2(96,60)
		preview.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
		preview.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		for extension in ["png","jpg","webp"]:
			var path: String = "res://assets/skins/"+key+"."+str(extension)
			if ResourceLoader.exists(path):
				preview.texture=load(path) as Texture2D
				break
		if preview.texture!=null: line.add_child(preview)
		else: preview.free()
		var detail := VBoxContainer.new()
		detail.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		line.add_child(detail)
		var name := Label.new()
		name.text=str(row.get("name",key))
		name.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
		name.add_theme_color_override("font_color",Color(str(row.get("color","#ffffff"))))
		detail.add_child(name)
		detail.add_child(ui._nickname_button(owner,str(q["name"]),14))
		var info := Label.new()
		info.text=loc("Запрос $%d · Рынок $%d · ещё %d дн.","Ask $%d · Market $%d · %d days left") % [q["ask"],Market.price(ui.career,key),maxi(0,int(q["expires"])-int(ui.career.get("day",1)))]
		info.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
		detail.add_child(info)
		if Peer.friend(ui.career,owner):
			var friend_label := Label.new()
			friend_label.text=loc("Друг · готов к скидке","Friend · open to a discount")
			friend_label.add_theme_color_override("font_color",Color("#b9f447"))
			detail.add_child(friend_label)
		var actions := VBoxContainer.new()
		line.add_child(actions)
		var amount := SpinBox.new()
		amount.min_value=1
		amount.max_value=int(q["ask"])
		amount.step=1
		amount.value=int(q["ask"])
		amount.custom_minimum_size.x=125
		actions.add_child(amount)
		var buy := Button.new()
		buy.text=loc("Купить / торг","Buy / negotiate")
		buy.disabled=key in ui.career.get("skin_market",{}).get("own",[])
		buy.pressed.connect(_negotiate.bind(owner,key,amount))
		actions.add_child(buy)
		var swap := Peer.swap_quote(ui.career,owner,key)
		if not swap.is_empty():
			var swap_button := Button.new()
			swap_button.text=loc("Обмен с доплатой","Trade with cash")
			swap_button.pressed.connect(func(): _confirm_peer({"action":"swap","owner":owner,"id":key,"want":swap["want"],"net":swap["net"]},_swap_text(key,str(swap["want"]),int(swap["net"]))))
			actions.add_child(swap_button)
		list.add_child(HSeparator.new())

func _swap_text(id: String,want: String,net: int) -> String:
	var adjustment := loc("Ты доплачиваешь $%d","You pay $%d") % net if net>0 else (loc("Тебе доплатят $%d","You receive $%d") % -net if net<0 else loc("Без доплаты","No cash adjustment"))
	return loc("Получишь %s\nОтдашь %s\n%s","Receive %s\nGive %s\n%s") % [Market.item(id).get("name",id),Market.item(want).get("name",want),adjustment]

func _offer_text(q: Dictionary) -> String:
	var item_name := str(Market.item(str(q["id"])).get("name",q["id"]))
	var text := str(q["name"])+" · "+loc("Предложение друга","Friend offer")+"\n"
	match str(q["kind"]):
		"SELL": text+=loc("Продаст тебе %s за $%d","Sell you %s for $%d") % [item_name,q["amount"]]
		"BUY": text+=loc("Купит у тебя %s за $%d","Buy your %s for $%d") % [item_name,q["amount"]]
		"SWAP": text+=_swap_text(str(q["id"]),str(q["want"]),int(q["amount"]))
	return text+"\n"+loc("Действует до дня %d","Expires on day %d") % int(q["expires"])

func _negotiate(owner: String,key: String,amount: SpinBox) -> void:
	if not _peer_allowed(): return
	var q := Peer.listing(ui.career,owner)
	if q.is_empty() or str(q["id"])!=key:
		message.text=loc("Лот уже недоступен.","Listing no longer available.")
		refresh()
		return
	var offered := roundi(amount.value)
	if offered<int(q["minimum"]):
		message.text=loc("NPC отказался. Встречная цена: $%d. Нажми ещё раз, чтобы подтвердить.","NPC refused. Counteroffer: $%d. Click again to confirm.") % int(q["minimum"])
		amount.value=int(q["minimum"])
		return
	if offered>Market.wallet(ui.career):
		message.text=loc("Недостаточно денег.","Insufficient cash.")
		return
	_confirm_peer({"action":"buy","owner":owner,"id":key,"amount":offered},loc("Купить %s у %s за $%d?","Buy %s from %s for $%d?") % [Market.item(key).get("name",key),q["name"],offered])

func _confirm_peer(data: Dictionary,text: String) -> void:
	if not _peer_allowed(): return
	ui._pause_clock(false)
	pending=""
	pending_peer=data
	confirm.dialog_text=text
	confirm.popup_centered()

func _settle_peer() -> void:
	if not _peer_allowed():
		pending_peer={}
		return
	var data := pending_peer
	pending_peer={}
	var owner := str(data.get("owner",""))
	var market := Market.state(ui.career)
	if not market["npc"].has(owner): return
	# Roll back only touched entries, not the complete world or all NPCs.
	var old_npc: Dictionary = market["npc"][owner].duplicate(true)
	var old_listing: Dictionary = market["listings"].get(owner,{}).duplicate(true)
	var before := {}
	for key in ["own","recent","friend_offer"]: before[key]=market[key].duplicate(true)
	for key in ["transactions","volume","direct_count","direct_volume"]: before[key]=market[key]
	var cash := Market.wallet(ui.career)
	var ok := false
	match str(data.get("action","")):
		"buy": ok=Peer.buy_listing(ui.career,owner,str(data["id"]),int(data["amount"]))
		"swap": ok=Peer.accept_swap(ui.career,owner,str(data["id"]),str(data["want"]),int(data["net"]))
		"friend": ok=Peer.accept_friend(ui.career,data["offer"])
	if ok and not ui.get_node("/root/SaveManager").save_career(ui.career):
		for key in before: market[key]=before[key]
		market["npc"][owner]=old_npc
		if old_listing.is_empty(): market["listings"].erase(owner)
		else: market["listings"][owner]=old_listing
		ui.career["pro_career"]["balance"]=cash
		ok=false
	message.text=loc("Сделка сохранена.","Trade saved.") if ok else loc("Сделка недоступна или сохранение не удалось.","Trade unavailable or save failed.")
	if ok and is_instance_valid(ui.browser_shell): ui.browser_shell.refresh_status()
	if ok and market_view=="offers": page_index=0
	refresh()

func _decline() -> void:
	var market := Market.state(ui.career)
	var old: Dictionary = market["friend_offer"].duplicate(true)
	if Peer.decline_friend(ui.career):
		if not ui.get_node("/root/SaveManager").save_career(ui.career):
			market["friend_offer"]=old
			message.text=loc("Не удалось сохранить.","Could not save.")
		refresh()
