extends VBoxContainer
const SharedUI = preload("res://scripts/interface_ui.gd")
const Market = preload("res://scripts/skin_market.gd")
const Catalog = preload("res://scripts/skin_catalog.gd")
const Peer = preload("res://scripts/skin_peer_market.gd")
const History = preload("res://scripts/skin_market_history.gd")
const PriceChart = preload("res://scripts/skin_price_chart.gd")
const CasePanel = preload("res://scripts/skin_case_ui.gd")
const ACCENT := Color("#b9f447")
const INK := Color("#edf3fa")
const MUTED := Color("#a5b5c5")
const PANEL := Color("#191e28")
const EDGE := Color("#343d4c")
static var _market_theme: Theme
const RARITIES := ["","Ширпотреб","Промышленное","Промышленное качество","Армейское","Армейское качество","Запрещённое","Засекреченное","Тайное","Экстраординарное","Контрабанда"]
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
const PAGE_SIZE := 24
const TILE_WIDTH := 142
const TILE_GAP := 8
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
var last_clock_refresh_stamp := -1
var page_grid: GridContainer
var catalogue_scroll: ScrollContainer
var toolbar: HFlowContainer
var paging_bar: HBoxContainer
var section_title: Label
var section_detail: Label
var section_count: Label
var facet_panel: PanelContainer
var inspection_panel: PanelContainer
var inspector_footer: VBoxContainer
var rarity_picker: OptionButton
var price_min: SpinBox
var price_max: SpinBox
var stock_picker: CheckBox
var favorite_picker: CheckBox
var wallet_value: Label
var collection_value: Label
var activity_value: Label
var layout_width := 1280.0
var wide_layout := false
var compact_layout := false
var pending_amount := -1
var pending_mode := ""
var pending_uid := ""
const AccountCases = preload("res://scripts/skin_cases.gd")
var listing_dialog: ConfirmationDialog
var listing_price: SpinBox
var listing_demand: Label
var listing_id := ""
var texture_paths: Dictionary = {}
const KINDS := ["","rifle","awp","pistol","smg","heavy","knife","gloves"]

static func open_profile(host,p: Dictionary) -> void:
	if host.match_busy or host.activity_busy or host.room_open or host.planner_running: return
	if host.get_node_or_null("SkinCollection") != null or host.get_node_or_null("PlayerRoleChoice") != null: return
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
	return str(person.get("id",""))=="you" and not AccountCases.account_uid(ui.career).is_empty()

static func platform_theme() -> Theme:
	if _market_theme != null: return _market_theme
	var skin := SharedUI.make_theme().duplicate() as Theme
	SharedUI.apply_control_skin(skin,Color("#11151d"),PANEL,EDGE,ACCENT,INK,MUTED)
	for kind in ["Button","OptionButton"]:
		skin.set_stylebox("normal",kind,SharedUI.surface(PANEL,EDGE,6))
		skin.set_stylebox("hover",kind,SharedUI.surface(PANEL.lightened(0.10),ACCENT,6))
		var pressed := SharedUI.surface(Color("#303b29"),ACCENT,6)
		skin.set_stylebox("pressed",kind,pressed)
		skin.set_stylebox("hover_pressed",kind,pressed)
		skin.set_stylebox("disabled",kind,SharedUI.surface(Color("#151922"),EDGE,6))
		for state in ["font_color","font_hover_color","font_pressed_color","font_hover_pressed_color","font_focus_color"]:
			skin.set_color(state,kind,INK)
		skin.set_color("font_disabled_color",kind,MUTED)
	_market_theme=skin
	return _market_theme

func setup(host: Control,p: Dictionary,in_browser: bool = false) -> void:
	ui = host
	theme = platform_theme()
	person = p
	embedded = in_browser
	root = self
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if not embedded: ui._pause_clock(false)
	var memory: Dictionary = ui.get_meta("skin_market_view_state",{}) if embedded else {}
	market_view = str(memory.get("view","market" if embedded else "inventory"))
	if not market_view in ["market","inventory","peer","offers","history","my_listings","cases"]: market_view="market"
	layout_width = ui.get_viewport_rect().size.x
	if not embedded: layout_width = minf(layout_width,1080.0)
	wide_layout = embedded and layout_width>=1200.0
	compact_layout = layout_width<920.0
	selected_id = str(memory.get("selected",""))
	page_index = maxi(0,int(memory.get("page",0)))
	root.add_theme_constant_override("separation",7)
	var header_row := HFlowContainer.new()
	header_row.add_theme_constant_override("h_separation",10)
	header_row.add_theme_constant_override("v_separation",4)
	root.add_child(header_row)
	var brand := VBoxContainer.new()
	brand.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	brand.add_theme_constant_override("separation",1)
	header_row.add_child(brand)
	var header := Label.new()
	if embedded:
		brand.add_child(_label("SKIN / MARKET",13,ACCENT))
	header.text=loc("Торговая площадка","Skin marketplace") if embedded else str(person.get("name",""))+" / "+loc("КОЛЛЕКЦИЯ","COLLECTION")
	header.add_theme_color_override("font_color",INK)
	header.add_theme_font_size_override("font_size",34 if embedded else 22)
	brand.add_child(header)
	if embedded:
		var tagline := Label.new()
		tagline.text=loc("Реальные скины CS2 · живой игровой рынок","Real CS2 skins · live in-game market")
		tagline.add_theme_font_size_override("font_size",14)
		tagline.add_theme_color_override("font_color",MUTED)
		brand.add_child(tagline)
		wallet_value=_metric(header_row,loc("БАЛАНС","BALANCE"),ACCENT)
		collection_value=_metric(header_row,loc("КОЛЛЕКЦИЯ","COLLECTION"),INK)
		activity_value=_metric(header_row,loc("ЛОТЫ ИГРОКОВ","PLAYER LISTINGS"),INK)
	var nav := HFlowContainer.new()
	nav.add_theme_constant_override("h_separation",5)
	nav.add_theme_constant_override("v_separation",4)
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
		var my_lots := Button.new()
		my_lots.name="SkinMarketMyListings"
		my_lots.pressed.connect(func(): _view("my_listings"))
		view_buttons["my_listings"]=my_lots
		nav.add_child(my_lots)
		var cases_button := Button.new()
		cases_button.name="SkinMarketCases"
		cases_button.text=loc("Кейсы","Cases")
		cases_button.pressed.connect(func(): _view("cases"))
		view_buttons["cases"]=cases_button
		nav.add_child(cases_button)
		inbox_button = Button.new()
		inbox_button.pressed.connect(func(): _view("offers"))
		inbox_button.name="SkinMarketOffers"
		view_buttons["offers"]=inbox_button
		nav.add_child(inbox_button)
		var history_button := Button.new()
		history_button.text=loc("История","History")
		history_button.name="SkinMarketHistory"
		history_button.pressed.connect(func(): _view("history"))
		view_buttons["history"]=history_button
		nav.add_child(history_button)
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
	summary.add_theme_color_override("font_color",INK)
	summary.add_theme_font_size_override("font_size",13)
	root.add_child(summary)
	summary.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	finance_label = Label.new()
	finance_label.add_theme_font_size_override("font_size",12)
	finance_label.add_theme_color_override("font_color",MUTED)
	finance_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	root.add_child(finance_label)
	query = LineEdit.new()
	query.name="SkinMarketSearch"
	query.placeholder_text = loc("Поиск: оружие или название скина","Search: weapon or skin name")
	query.clear_button_enabled=true
	query.text = str(memory.get("query",""))
	query.text_changed.connect(func(_value: String):
		page_index = 0
		refresh()
	)
	var filters := HFlowContainer.new()
	toolbar=filters
	filters.add_theme_constant_override("h_separation",6)
	filters.add_theme_constant_override("v_separation",4)
	root.add_child(filters)
	query.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	query.custom_minimum_size.x = 220 if embedded else 160
	filters.add_child(query)
	sort_picker = OptionButton.new()
	for caption in [loc("Название A–Z","Name A–Z"),loc("Цена ↓","Price ↓"),loc("Цена ↑","Price ↑"),loc("Популярные","Popular")]: sort_picker.add_item(caption)
	sort_picker.tooltip_text=loc("Сортировка каталога","Catalogue sorting")
	sort_picker.item_selected.connect(func(_index: int):
		page_index=0
		refresh())
	sort_picker.name="SkinMarketSort"
	sort_picker.select(clampi(int(memory.get("sort",3 if embedded else 0)),0,3))
	filters.add_child(sort_picker)
	category_picker=OptionButton.new()
	category_picker.name="SkinMarketCategory"
	for caption in [loc("Все предметы","All items"),loc("Винтовки","Rifles"),"AWP",loc("Пистолеты","Pistols"),"SMG",loc("Тяжёлое","Heavy"),loc("Ножи","Knives"),loc("Перчатки","Gloves")]: category_picker.add_item(caption)
	category_picker.select(clampi(int(memory.get("category",0)),0,KINDS.size()-1))
	category_picker.item_selected.connect(func(_index: int):
		page_index=0
		refresh())

	affordable_picker=CheckButton.new()
	affordable_picker.name="SkinMarketAffordable"
	affordable_picker.text=loc("По карману","Affordable")
	affordable_picker.button_pressed=bool(memory.get("affordable",false))
	affordable_picker.toggled.connect(func(_pressed: bool):
		page_index=0
		refresh())

	var body := HBoxContainer.new()
	body.add_theme_constant_override("separation",8)
	body.size_flags_vertical=Control.SIZE_EXPAND_FILL
	if embedded: body.custom_minimum_size.y=clampf(ui.page_scroll.size.y-300.0,260.0,680.0)
	else: body.custom_minimum_size.y=240
	root.add_child(body)
	facet_panel=PanelContainer.new()
	facet_panel.name="SkinMarketFilters"
	facet_panel.add_theme_stylebox_override("panel",_surface(PANEL,EDGE,8,8))
	var facets: Container = VBoxContainer.new() if wide_layout else HFlowContainer.new()
	facet_panel.add_child(facets)
	if facets is VBoxContainer: facets.add_theme_constant_override("separation",5)
	else:
		facets.add_theme_constant_override("h_separation",6)
		facets.add_theme_constant_override("v_separation",4)
	if wide_layout:
		facet_panel.custom_minimum_size.x=166
		body.add_child(facet_panel)
	else:
		root.add_child(facet_panel)
		root.move_child(facet_panel,body.get_index())
	var facet_title := _label(loc("ФИЛЬТРЫ","FILTERS"),13,ACCENT)
	facets.add_child(facet_title)
	category_picker.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	facets.add_child(category_picker)
	rarity_picker=OptionButton.new()
	rarity_picker.name="SkinMarketRarity"
	for rarity in RARITIES: rarity_picker.add_item(loc("Любая редкость","Any rarity") if str(rarity).is_empty() else _rarity(str(rarity)))
	rarity_picker.select(clampi(int(memory.get("rarity",0)),0,RARITIES.size()-1))
	rarity_picker.item_selected.connect(func(_value: int): _filter_changed())
	facets.add_child(rarity_picker)
	var min_label := _label(loc("Цена от, $","Min price, $"),12,MUTED)
	facets.add_child(min_label)
	price_min=_price_input("SkinMarketMinPrice",int(memory.get("min_price",0)))
	facets.add_child(price_min)
	var max_label := _label(loc("Цена до, $","Max price, $"),12,MUTED)
	max_label.tooltip_text=loc("0 — без ограничения","0 — no limit")
	facets.add_child(max_label)
	price_max=_price_input("SkinMarketMaxPrice",int(memory.get("max_price",0)))
	facets.add_child(price_max)
	stock_picker=CheckBox.new()
	stock_picker.name="SkinMarketInStock"
	stock_picker.text=loc("В наличии","In stock")
	stock_picker.button_pressed=bool(memory.get("in_stock",false))
	stock_picker.toggled.connect(func(_value: bool): _filter_changed())
	facets.add_child(stock_picker)
	affordable_picker.text=loc("По карману","Affordable")
	facets.add_child(affordable_picker)
	favorite_picker=CheckBox.new()
	favorite_picker.name="SkinMarketFavorites"
	favorite_picker.text=loc("Избранное","Favorites")
	favorite_picker.button_pressed=bool(memory.get("favorites_only",false))
	favorite_picker.toggled.connect(func(_value: bool): _filter_changed())
	facets.add_child(favorite_picker)
	var reset := Button.new()
	reset.name="SkinMarketReset"
	reset.text=loc("Сбросить","Reset")
	reset.pressed.connect(_reset_filters)
	facets.add_child(reset)
	var center := VBoxContainer.new()
	center.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	center.size_flags_vertical=Control.SIZE_EXPAND_FILL
	body.add_child(center)
	center.add_theme_constant_override("separation",6)
	var section := _panel(center,Color("#151b24"),EDGE,7)
	var section_row := HBoxContainer.new()
	section.add_child(section_row)
	var section_copy := VBoxContainer.new()
	section_copy.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	section_copy.add_theme_constant_override("separation",2)
	section_row.add_child(section_copy)
	section_title=_label("",21,INK)
	section_copy.add_child(section_title)
	section_detail=_label("",14,MUTED)
	section_detail.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	section_copy.add_child(section_detail)
	section_count=_label("",13,ACCENT)
	section_count.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	section_row.add_child(section_count)
	var scroll := ScrollContainer.new()
	catalogue_scroll=scroll
	scroll.size_flags_vertical=Control.SIZE_EXPAND_FILL
	scroll.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	center.add_child(scroll)
	scroll.resized.connect(_fit_grid)
	inspection_panel=PanelContainer.new()
	inspection_panel.name="SkinMarketInspectorPanel"
	inspection_panel.add_theme_stylebox_override("panel",_surface(PANEL,EDGE,9,9))
	inspection_panel.custom_minimum_size.x=256 if not compact_layout else 0
	if compact_layout:
		inspection_panel.custom_minimum_size.y=350
		root.add_child(inspection_panel)
	else: body.add_child(inspection_panel)
	var inspect_scroll := ScrollContainer.new()
	inspect_scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	inspect_scroll.size_flags_vertical=Control.SIZE_EXPAND_FILL
	var inspect_stack := VBoxContainer.new()
	inspect_stack.size_flags_vertical=Control.SIZE_EXPAND_FILL
	inspection_panel.add_child(inspect_stack)
	inspect_stack.add_child(inspect_scroll)
	inspector=VBoxContainer.new()
	inspector.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	inspector.add_theme_constant_override("separation",5)
	inspect_scroll.add_child(inspector)
	inspector_footer=VBoxContainer.new()
	inspector_footer.add_theme_constant_override("separation",4)
	inspect_stack.add_child(inspector_footer)
	list=VBoxContainer.new()
	list.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation",6)
	scroll.add_child(list)
	var paging := HBoxContainer.new()
	paging_bar=paging
	center.add_child(paging)
	prev_button = Button.new()
	prev_button.text = "‹"
	prev_button.custom_minimum_size=Vector2(42,30)
	prev_button.tooltip_text=loc("Предыдущая страница","Previous page")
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
	next_button.custom_minimum_size=Vector2(42,30)
	next_button.tooltip_text=loc("Следующая страница","Next page")
	next_button.pressed.connect(func():
		page_index += 1
		refresh()
	)
	paging.add_child(next_button)
	message = Label.new()
	message.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	message.add_theme_font_size_override("font_size",13)
	message.add_theme_color_override("font_color",INK)
	root.add_child(message)
	confirm = ConfirmationDialog.new()
	confirm.title=loc("Подтверждение сделки","Confirm trade")
	confirm.ok_button_text=loc("Подтвердить","Confirm")
	confirm.cancel_button_text=loc("Отмена","Cancel")
	confirm.confirmed.connect(_trade)
	add_child(confirm)
	listing_dialog=ConfirmationDialog.new()
	listing_dialog.title=loc("Выставить предмет","List an item")
	listing_dialog.ok_button_text=loc("Выставить","List item")
	listing_dialog.cancel_button_text=loc("Отмена","Cancel")
	listing_dialog.confirmed.connect(_post_listing)
	add_child(listing_dialog)
	var listing_box := VBoxContainer.new()
	listing_dialog.add_child(listing_box)
	listing_box.add_child(_label(loc("Цена лота, $ · 14 игровых дней","Listing price, $ · 14 game days"),14,INK))
	listing_price=SpinBox.new()
	listing_price.name="SkinMarketListingPrice"
	listing_price.step=1
	listing_price.custom_minimum_size.x=290
	listing_box.add_child(listing_price)
	listing_demand=_label("",12,ACCENT)
	listing_demand.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	listing_box.add_child(listing_demand)
	listing_price.value_changed.connect(func(_value: float): _update_listing_demand())
	var listing_note := _label(loc("Предмет останется в инвентаре до покупки. Продажа не гарантирована.","Item stays in your inventory until bought. A sale is not guaranteed."),12,MUTED)
	listing_note.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	listing_box.add_child(listing_note)
	refresh()
	set_process(embedded)

func _process(_delta: float) -> void:
	if not embedded or not is_instance_valid(ui) or not is_instance_valid(confirm): return
	if int(ui.career.get("day",1))!=last_day and ui._live_page_safe():
		refresh_from_clock()

func refresh_from_clock() -> void:
	if not embedded or not is_instance_valid(confirm) or not is_instance_valid(listing_dialog): return
	if confirm.visible or listing_dialog.visible or ui.match_busy or ui.activity_busy or ui.planner_running: return
	if last_clock_refresh_stamp==ui._live_page_stamp(): return
	if market_view=="cases":
		var cases := list.get_node_or_null("SkinCasesPanel")
		if is_instance_valid(cases) and (bool(cases.get("busy")) or (is_instance_valid(cases.get("confirmation")) and cases.get("confirmation").visible)): return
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
	if embedded: last_clock_refresh_stamp=ui._live_page_stamp()
	for mode in view_buttons:
		var button: Button = view_buttons[mode]
		button.custom_minimum_size.y=36
		button.add_theme_font_size_override("font_size",14)
		_style_market_action(button,mode==market_view,6,6)
		if embedded:
			var active: bool=mode==market_view
			var tab_style:=_surface(Color("#222a33") if active else Color.TRANSPARENT,ACCENT if active else EDGE,3,7)
			tab_style.set_border_width_all(0)
			tab_style.border_width_bottom=3 if active else 1
			button.add_theme_stylebox_override("normal",tab_style)
			button.add_theme_color_override("font_color",ACCENT if active else MUTED)
	var ids := Market.inventory(ui.career,person)
	var collection_total := Market.value(ids,ui.career)
	_update_section()
	if embedded:
		wallet_value.text="$%d"%Market.wallet(ui.career) if owns() else "—"
		collection_value.text="$%d"%collection_total
		activity_value.text=str(ui.career.get("skin_market",{}).get("listings",{}).size())
	summary.text = loc("Предметов: %d · Стоимость: $%d · Уважение: +%.1f","Items: %d · Value: $%d · Respect: +%.1f") % [ids.size(),collection_total,Market.respect_value(collection_total)]
	if owns() and not embedded: summary.text += loc(" · Баланс: $%d"," · Balance: $%d") % Market.wallet(ui.career)
	summary.visible=not embedded or market_view=="inventory"
	var f := Market.finance(ui.career,person)
	finance_label.text = ""
	if not f.is_empty() and f.has("finance_version"):
		var styles := {"SAVER":loc("Экономный","Saver"),"COLLECTOR":loc("Коллекционер","Collector"),"BALANCED":loc("Умеренный","Balanced"),"TRADER":loc("Трейдер","Trader"),"SPENDER":loc("Транжира","Spender"),"FAMILY":loc("Семьянин","Family-oriented"),"GRINDER":loc("Хардворкер","Hard worker")}
		var goals := {"PC":loc("Обновить ПК","PC upgrade"),"HOME":loc("Дом / быт","Home"),"TRAVEL":loc("Путешествие","Travel"),"RESERVE":loc("Накопления","Savings")}
		var wish := Market.item(str(f.get("wish","")))
		finance_label.text = loc("Свободные деньги: $%d · %s · Цель: %s\nМечтает о: %s · Доходы: $%d · Расходы: $%d","Cash: $%d · %s · Goal: %s\nWants: %s · Income: $%d · Expenses: $%d") % [int(f["balance"]),styles.get(f["style"],""),goals.get(f["life_goal"],""),wish.get("name","—"),int(f["salary"])+int(f["prizes"])+int(f["other_income"])+int(f["sold_skin"]),int(f["living"])+int(f["goals_spent"])+int(f["spent_skin"])]
		if int(f.get("case_count",0))>0:
			finance_label.text+=loc("\nОткрыто кейсов: %d · Потрачено: $%d","\nCases opened: %d · Spent: $%d")%[int(f["case_count"]),int(f.get("case_spent",0))]
		if f.has("collection_goal"):
			finance_label.text += loc("\nЦель: $%d · Желанный размер коллекции: %d","\nGoal: $%d · Preferred collection size: %d") % [int(f["goal_cost"]),int(f["collection_goal"])]
	elif owns() and market_view=="market":
		var market: Dictionary = ui.career.get("skin_market",{})
		finance_label.text = loc("Сделок за карьеру: %d · Оборот: $%d · Единый рынок NPC и игрока","Career trades: %d · Volume: $%d · Shared NPC/player market") % [int(market.get("transactions",0)),int(market.get("volume",0))]
	finance_label.visible = not finance_label.text.is_empty()
	page_grid=null
	for child in list.get_children():
		list.remove_child(child)
		child.queue_free()
	if is_instance_valid(inbox_button): inbox_button.text=loc("Предложения (%d)","Offers (%d)") % (0 if Peer.friend_offer(ui.career).is_empty() else 1)
	if view_buttons.has("my_listings"): view_buttons["my_listings"].text=loc("Мои лоты (%d)","My listings (%d)")%Peer.player_listings(ui.career).size()
	catalogue_scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_SHOW_NEVER if market_view=="cases" else ScrollContainer.SCROLL_MODE_DISABLED
	var catalogue_view := market_view in ["inventory","market"]
	inspection_panel.visible=catalogue_view
	facet_panel.visible=catalogue_view
	sort_picker.visible=catalogue_view
	query.visible=market_view not in ["offers","history","my_listings","cases"]
	toolbar.visible=query.visible or sort_picker.visible
	stock_picker.visible=market_view=="market"
	affordable_picker.visible=market_view=="market"
	favorite_picker.visible=owns()
	if embedded and not owns():
		finance_label.text=loc("Кейсы и инвентарь текущего аккаунта. Торговля пока доступна с основного.","Cases and inventory of the current account. Trading still requires the main account.")
		finance_label.visible=true
	if market_view=="cases":
		_page(0)
		if _cases_allowed():
			var cases := CasePanel.new()
			list.add_child(cases)
			cases.setup(ui,self)
		else: _empty_peer(loc("Войди в Steam-аккаунт и заверши текущую активность.","Sign into an account and finish the current activity."))
		_remember()
		return
	if market_view=="my_listings":
		_refresh_my_listings()
		_remember()
		return
	if market_view=="history":
		_refresh_history()
		_remember()
		return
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
	var low := roundi(price_min.value)
	var high := roundi(price_max.value)
	var rarity := str(RARITIES[rarity_picker.selected])
	var favorites: Array = ui.career.get("skin_market",{}).get("favorites",[])
	var final_ids: Array = []
	for key in filtered:
		var price := Market.price(ui.career,str(key))
		if price<low or (high>0 and price>high): continue
		if not rarity.is_empty() and str(Market.item(str(key)).get("rarity",""))!=rarity: continue
		if owns() and favorite_picker.button_pressed and not key in favorites: continue
		if market_view=="market" and stock_picker.button_pressed and Market.stock(ui.career,str(key))<=0: continue
		quotes[key]=price
		final_ids.append(key)
	filtered=final_ids
	var mode := sort_picker.selected
	var popular := History.popularity(ui.career) if mode==3 else {}
	filtered.sort_custom(func(a,b):
		if mode==0: return str(Market.item(str(a)).get("name",""))<str(Market.item(str(b)).get("name",""))
		if mode==3 and int(popular.get(a,0))!=int(popular.get(b,0)): return int(popular.get(a,0))>int(popular.get(b,0))
		if quotes[a]==quotes[b]: return str(a)<str(b)
		return quotes[a]>quotes[b] if mode==1 else quotes[a]<quotes[b])
	_page(filtered.size())
	var visible_ids := filtered.slice(page_index*PAGE_SIZE,(page_index+1)*PAGE_SIZE)
	if not selected_id in visible_ids: selected_id = str(visible_ids[0]) if not visible_ids.is_empty() else ""
	var grid := GridContainer.new()
	grid.name="SkinMarketGrid"
	var available := layout_width-(184.0 if wide_layout else 0.0)-(276.0 if not compact_layout else 0.0)-64.0
	grid.columns=clampi(floori((available+TILE_GAP)/float(TILE_WIDTH+TILE_GAP)),1,7)
	page_grid=grid
	grid.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation",TILE_GAP)
	grid.add_theme_constant_override("v_separation",TILE_GAP)
	list.add_child(grid)
	for raw in visible_ids:
		var id := str(raw)
		grid.add_child(_tile(id,int(quotes[id]),ids))
	_fit_grid.call_deferred()
	_show_item(ids)
	if filtered.is_empty(): _empty_peer(loc("Ничего не найдено. Измени запрос или сбрось фильтры.","No matching items. Change the query or reset filters."))
	_remember()

func _fit_grid() -> void:
	if not is_instance_valid(page_grid) or not is_instance_valid(catalogue_scroll): return
	var available := catalogue_scroll.size.x
	if available<=0: return
	var scrollbar := catalogue_scroll.get_v_scroll_bar()
	# Reserve the scrollbar even when it is hidden: row count must not oscillate.
	available-=maxf(14.0,scrollbar.get_combined_minimum_size().x)+4.0
	page_grid.columns=clampi(floori((available+TILE_GAP)/float(TILE_WIDTH+TILE_GAP)),1,7)

func _update_section() -> void:
	var titles := {"market":loc("Каталог предметов","Item catalogue"),"inventory":loc("Коллекция","Collection"),"peer":loc("Лоты игроков","Player listings"),"offers":loc("Входящие предложения","Incoming offers"),"history":loc("История операций","Transaction history"),"my_listings":loc("Мои объявления","My listings"),"cases":loc("Кейсы и коллекции","Cases & collections")}
	var descriptions := {"market":loc("Рыночные цены · выбери предмет для подробностей","Market quotes · select an item for details"),"inventory":loc("Управляй коллекцией и выставляй предметы на продажу","Manage your collection and list items for sale"),"peer":loc("Сравни цены, договаривайся с продавцами","Compare prices and negotiate with sellers"),"offers":loc("Личные предложения от знакомых игроков","Personal offers from friends"),"history":loc("Последние операции с предметами и игровыми деньгами","Recent item and career-cash transactions"),"my_listings":loc("Активные лоты, срок действия и спрос","Active listings, expiry and demand"),"cases":loc("Игровые предметы · случайный результат","In-game items · random result")}
	section_title.text=str(titles.get(market_view,""))
	section_detail.text=str(descriptions.get(market_view,""))
	if market_view=="inventory" and str(person.get("id",""))!="you":
		section_detail.text=loc("Предметы и стоимость коллекции игрока","Player items and collection value")
	section_count.text=""

func _remember() -> void:
	if embedded: ui.set_meta("skin_market_view_state",{"view":market_view,"selected":selected_id,"page":page_index,"query":query.text,"sort":sort_picker.selected,"category":category_picker.selected,"affordable":affordable_picker.button_pressed,"rarity":rarity_picker.selected,"min_price":roundi(price_min.value),"max_price":roundi(price_max.value),"in_stock":stock_picker.button_pressed,"favorites_only":favorite_picker.button_pressed})

func _select_item(id: String,ids: Array) -> void:
	selected_id=id
	# Selecting a skin only updates two small UI regions, not the whole catalogue.
	if is_instance_valid(page_grid):
		for tile in page_grid.get_children():
			if tile is Button:
				var style := tile.get_theme_stylebox("normal") as StyleBoxFlat
				if style!=null:
					var active: bool = tile.name=="SkinTile_"+id
					style.set_border_width_all(2 if active else 1)
					style.border_width_top=3
					var tint := Color(str(Market.item(str(tile.name).trim_prefix("SkinTile_")).get("color","#777777")))
					style.border_color=ACCENT if active else tint.darkened(0.45)
	_show_item(ids)
	_remember()

func _skin_texture(id: String) -> Texture2D:
	if not texture_paths.has(id):
		texture_paths[id]=""
		for extension in ["png","jpg","webp"]:
			var path: String = "res://assets/skins/"+id+"."+str(extension)
			if ResourceLoader.exists(path):
				texture_paths[id]=path
				break
	var path := str(texture_paths[id])
	return load(path) as Texture2D if not path.is_empty() else null

func _show_item(ids: Array) -> void:
	for target in [inspector,inspector_footer]:
		for child in target.get_children():
			target.remove_child(child)
			child.queue_free()
	if selected_id.is_empty():
		inspector.add_child(_label(loc("Выбери предмет","Select an item"),16,MUTED))
		return
	var id := selected_id
	var row := Market.item(id)
	var heading := _label(str(row.get("name",id)),22,INK)
	heading.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	inspector.add_child(heading)
	var meta := _label(_rarity(str(row.get("rarity","")))+" · "+_wear(str(row.get("wear",""))),12,Color(str(row.get("color","#ffffff"))))
	meta.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	inspector.add_child(meta)
	var rarity_tint := Color(str(row.get("color","#ffffff")))
	var display := PanelContainer.new()
	display.name="SkinMarketInspectionStage"
	display.custom_minimum_size.y=106
	display.clip_contents=true
	var stage_skin := _surface(Color("#10151d").lerp(rarity_tint,0.12),rarity_tint.darkened(0.52),9,5)
	stage_skin.border_width_bottom=3
	display.add_theme_stylebox_override("panel",stage_skin)
	inspector.add_child(display)
	var image := TextureRect.new()
	image.texture=_skin_texture(id)
	image.custom_minimum_size=Vector2(0,96)
	image.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	image.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	image.mouse_filter=Control.MOUSE_FILTER_IGNORE
	display.add_child(image)
	var price := Market.price(ui.career,id)
	var price_row := HBoxContainer.new()
	inspector.add_child(price_row)
	var price_label := _label("$%d"%price,25,ACCENT)
	price_label.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	price_row.add_child(price_label)
	var stock_label := _label(loc("В наличии: %d","Stock: %d")%Market.stock(ui.career,id),12,MUTED)
	price_row.add_child(stock_label)
	stock_label.visible=market_view=="market"
	inspector.add_child(_label(loc("История цены · 30 дней","Price history · 30 days"),14,INK))
	var samples := History.quotes(ui.career,id)
	if samples.size()>=2:
		var first := int(samples[0][1])
		var last := int(samples[-1][1])
		var change := (float(last)-first)/maxf(1.0,float(first))*100.0
		inspector.add_child(_label(loc("$%d → $%d · %+.1f%%","$%d → $%d · %+.1f%%")%[first,last,change],12,ACCENT if change>=0 else Color("#f08484")))
		var chart := PriceChart.new()
		chart.name="SkinMarketPriceChart"
		chart.setup(samples)
		inspector.add_child(chart)
	else:
		var note := _label(loc("История начнёт отображаться после двух завершённых игровых дней.","History appears after two completed game days."),12,MUTED)
		note.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
		inspector.add_child(note)
	if owns():
		var action := Button.new()
		action.name="SkinMarketTradeAction"
		action.text=loc("Купить · $%d","Buy · $%d")%price if market_view=="market" else loc("Продать · $%d","Sell · $%d")%Market.sell_price(id,ui.career)
		action.custom_minimum_size.y=38
		_style_market_action(action,true,7,7)
		action.disabled=market_view=="market" and (ids.has(id) or Market.wallet(ui.career)<price or Market.stock(ui.career,id)<=0)
		action.pressed.connect(_confirm.bind(id))
		inspector_footer.add_child(action)
		if market_view=="inventory":
			inspector_footer.add_child(_label(loc("Мгновенная продажа · комиссия 5%","Instant sale · 5% fee"),12,MUTED))
			var lot := Peer.player_listing(ui.career,id)
			var listing_button := Button.new()
			listing_button.name="SkinMarketListAction"
			listing_button.text=loc("Выставить на продажу","List for sale") if lot.is_empty() else loc("Снять лот · $%d","Cancel listing · $%d")%int(lot["price"])
			listing_button.custom_minimum_size.y=34
			if lot.is_empty(): listing_button.pressed.connect(_open_listing.bind(id))
			else: listing_button.pressed.connect(_cancel_listing.bind(id))
			inspector_footer.add_child(listing_button)
		elif action.disabled:
			var reason := loc("Уже в коллекции","Already owned") if ids.has(id) else (loc("Нет в наличии","Sold out") if Market.stock(ui.career,id)<=0 else loc("Недостаточно денег","Insufficient funds"))
			SharedUI.set_button_hint(action,reason)
			inspector_footer.add_child(_label(reason,12,MUTED))
	if market_view=="market":
		inspector.add_child(HSeparator.new())
		inspector.add_child(_label(loc("Предложения от игроков","Player offers"),15,INK))
		var offers: Array = Peer.listings(ui.career).filter(func(q): return str(q["id"])==id)
		offers.sort_custom(func(a,b): return int(a["ask"])<int(b["ask"]))
		for q in offers.slice(0,3):
			var offer := HBoxContainer.new()
			inspector.add_child(offer)
			var seller := _label(str(q["name"])+" · $%d"%int(q["ask"]),12,INK)
			seller.size_flags_horizontal=Control.SIZE_EXPAND_FILL
			seller.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
			offer.add_child(seller)
			var bargain := Button.new()
			bargain.text=loc("Торг","Trade")
			bargain.disabled=not owns()
			bargain.pressed.connect(_browse_offers.bind(id))
			offer.add_child(bargain)
		if offers.is_empty(): inspector.add_child(_label(loc("Нет активных лотов","No active listings"),12,MUTED))

func _confirm(id: String) -> void:
	if not _cases_allowed(): return
	pending_uid=AccountCases.account_uid(ui.career)
	ui._pause_clock(false)
	pending_peer={}
	pending = id
	pending_mode=market_view
	pending_amount=Market.price(ui.career,id) if pending_mode=="market" else Market.sell_price(id,ui.career)
	var row := Market.item(id)
	confirm.dialog_text = (loc("Купить %s за $%d?","Buy %s for $%d?") % [row["name"],Market.price(ui.career,id)]) if market_view=="market" else (loc("Продать %s за $%d? Комиссия 5%.","Sell %s for $%d? 5% fee.") % [row["name"],Market.sell_price(id,ui.career)])
	confirm.popup_centered()

func _trade() -> void:
	if not pending_peer.is_empty():
		_settle_peer()
		return
	if pending_uid!=AccountCases.account_uid(ui.career):
		pending=""
		return
	if not owns() or pending.is_empty() or ui.match_busy or ui.activity_busy or ui.room_open or ui.planner_running: return
	if market_view!=pending_mode or pending_amount!=(Market.price(ui.career,pending) if pending_mode=="market" else Market.sell_price(pending,ui.career)):
		pending=""
		message.text=loc("Цена изменилась. Подтверди новую цену.","Price changed. Confirm the new quote.")
		refresh()
		return
	var market := Market.state(ui.career)
	AccountCases.account_inventory(ui.career)
	var previous := {"account_items":market.get("account_items",{}).duplicate(true)}
	for key in ["own","stock","flow","recent","player_history","player_listings"]:
		previous[key] = market[key].duplicate(true)
	for key in ["treasury","volume","transactions"]:
		previous[key] = market[key]
	var cash := Market.wallet(ui.career)
	var ok := Market.buy(ui.career,pending) if market_view=="market" else Market.sell(ui.career,pending)
	pending = ""
	if ok and not ui.get_node("/root/SaveManager").stage_career(ui.career):
		for key in previous: market[key] = previous[key]
		ui.career["pro_career"]["balance"] = cash
		ok = false
	message.text = loc("Операция выполнена.","Transaction completed.") if ok else loc("Операция не выполнена или сохранение недоступно.","Transaction or save failed.")
	if ok and is_instance_valid(ui.browser_shell): ui.browser_shell.refresh_status()
	refresh()

func _page(count: int) -> void:
	var pages := maxi(1,ceili(float(count)/PAGE_SIZE))
	page_index=clampi(page_index,0,pages-1)
	page_label.text=loc("%d–%d из %d  ·  %d / %d","%d–%d of %d  ·  %d / %d")%[page_index*PAGE_SIZE+1 if count>0 else 0,mini((page_index+1)*PAGE_SIZE,count),count,page_index+1,pages]
	section_count.text=loc("Всего: %d","Total: %d")%count if market_view!="cases" else ""
	paging_bar.visible=pages>1 or market_view in ["market","inventory"]
	prev_button.disabled=page_index==0
	next_button.disabled=page_index+1>=pages

func _panel(parent: Container,fill: Color=PANEL,border: Color=EDGE,padding: int=8) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	panel.add_theme_stylebox_override("panel",_surface(fill,border,8,padding))
	parent.add_child(panel)
	return panel

func _empty_peer(text: String) -> void:
	var panel := _panel(list,Color("#151b24"),EDGE,12)
	var note := _label(text,13,MUTED)
	note.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	panel.add_child(note)

func _cases_allowed() -> bool:
	return str(person.get("id",""))=="you" and not ui.match_busy and not ui.activity_busy and not ui.room_open and not ui.planner_running and not AccountCases.account_uid(ui.career).is_empty()

func _peer_allowed() -> bool:
	return AccountCases.account_uid(ui.career)=="faceit_you_main" and not ui.match_busy and not ui.activity_busy and not ui.room_open and not ui.planner_running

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
		var offer_panel := _panel(list,Color("#1c2727"),Color("#53694b"),12)
		var offer_body := VBoxContainer.new()
		offer_panel.add_child(offer_body)
		offer_body.add_child(_label(loc("ЛИЧНОЕ ПРЕДЛОЖЕНИЕ","PERSONAL OFFER"),12,ACCENT))
		var offer_text := _label(text,16,INK)
		offer_text.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
		offer_body.add_child(offer_text)
		var actions := HBoxContainer.new()
		offer_body.add_child(actions)
		var accept := Button.new()
		accept.text=loc("Принять","Accept")
		_style_market_action(accept,true,6,7)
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
		var tint := Color(str(row.get("color","#ffffff")))
		var panel := _panel(list,Color("#191f2a").lerp(tint,0.04),tint.darkened(0.6),7)
		var line := HBoxContainer.new()
		line.add_theme_constant_override("separation",10)
		panel.add_child(line)
		var preview := TextureRect.new()
		preview.custom_minimum_size=Vector2(78,48)
		preview.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
		preview.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		preview.texture=_skin_texture(key)
		line.add_child(preview)
		var detail := VBoxContainer.new()
		detail.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		line.add_child(detail)
		var name := Label.new()
		name.text=str(row.get("name",key))
		name.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
		name.add_theme_color_override("font_color",INK)
		name.add_theme_font_size_override("font_size",14)
		detail.add_child(name)
		detail.add_child(ui._nickname_button(owner,str(q["name"]),14))
		var quote := Market.price(ui.career,key)
		var asking := int(q["ask"])
		var difference := float(asking-quote)*100.0/maxf(1.0,float(quote))
		var info := Label.new()
		info.text=loc("Рынок $%d · %+.1f%% · ещё %d дн.","Market $%d · %+.1f%% · %d days left") % [quote,difference,maxi(0,int(q["expires"])-int(ui.career.get("day",1)))]
		if str(q.get("source",""))=="case": info.text+=loc(" · Выпало из кейса"," · Case drop")
		info.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
		info.add_theme_color_override("font_color",MUTED)
		info.add_theme_font_size_override("font_size",12)
		detail.add_child(info)
		if Peer.friend(ui.career,owner):
			var friend_label := Label.new()
			friend_label.text=loc("Друг · готов к скидке","Friend · open to a discount")
			friend_label.add_theme_color_override("font_color",Color("#b9f447"))
			detail.add_child(friend_label)
		var actions := VBoxContainer.new()
		actions.add_theme_constant_override("separation",3)
		line.add_child(actions)
		var asking_label := _label("$%d"%asking,19,ACCENT)
		asking_label.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
		actions.add_child(asking_label)
		var amount := SpinBox.new()
		amount.min_value=1
		amount.max_value=int(q["ask"])
		amount.step=1
		amount.value=int(q["ask"])
		amount.tooltip_text=loc("Твоя предлагаемая цена","Your offered price")
		amount.custom_minimum_size.x=116
		actions.add_child(amount)
		var buy := Button.new()
		buy.text=loc("Купить / торг","Buy / negotiate")
		_style_market_action(buy,true,6,5)
		buy.disabled=key in ui.career.get("skin_market",{}).get("own",[])
		buy.pressed.connect(_negotiate.bind(owner,key,amount))
		actions.add_child(buy)
		var swap := Peer.swap_quote(ui.career,owner,key)
		if not swap.is_empty():
			var swap_button := Button.new()
			swap_button.text=loc("Обмен с доплатой","Trade with cash")
			swap_button.pressed.connect(func(): _confirm_peer({"action":"swap","owner":owner,"id":key,"want":swap["want"],"net":swap["net"]},_swap_text(key,str(swap["want"]),int(swap["net"]))))
			actions.add_child(swap_button)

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
	for key in ["own","recent","friend_offer","player_history","player_listings"]: before[key]=market[key].duplicate(true)
	for key in ["transactions","volume","direct_count","direct_volume"]: before[key]=market[key]
	var cash := Market.wallet(ui.career)
	var ok := false
	match str(data.get("action","")):
		"buy": ok=Peer.buy_listing(ui.career,owner,str(data["id"]),int(data["amount"]))
		"swap": ok=Peer.accept_swap(ui.career,owner,str(data["id"]),str(data["want"]),int(data["net"]))
		"friend": ok=Peer.accept_friend(ui.career,data["offer"])
	if ok and not ui.get_node("/root/SaveManager").stage_career(ui.career):
		for key in before: market[key]=before[key]
		market["npc"][owner]=old_npc
		if old_listing.is_empty(): market["listings"].erase(owner)
		else: market["listings"][owner]=old_listing
		ui.career["pro_career"]["balance"]=cash
		ok=false
	message.text=loc("Сделка выполнена.","Trade completed.") if ok else loc("Сделка недоступна или сохранение не удалось.","Trade unavailable or save failed.")
	if ok and is_instance_valid(ui.browser_shell): ui.browser_shell.refresh_status()
	if ok and market_view=="offers": page_index=0
	refresh()

func _decline() -> void:
	var market := Market.state(ui.career)
	var old: Dictionary = market["friend_offer"].duplicate(true)
	if Peer.decline_friend(ui.career):
		if not ui.get_node("/root/SaveManager").stage_career(ui.career):
			market["friend_offer"]=old
			message.text=loc("Не удалось сохранить.","Could not save.")
		refresh()

func _style_market_action(button: Button, active: bool, radius: int, padding: int) -> void:
	var ink := Color("#10170a") if active else INK
	button.add_theme_stylebox_override("normal",_surface(ACCENT if active else PANEL,ACCENT if active else EDGE,radius,padding))
	button.add_theme_stylebox_override("hover",_surface(ACCENT.lightened(0.10) if active else PANEL.lightened(0.10),ACCENT,radius,padding))
	var pressed := _surface(ACCENT.darkened(0.16) if active else Color("#303b29"),ACCENT,radius,padding)
	button.add_theme_stylebox_override("pressed",pressed)
	button.add_theme_stylebox_override("hover_pressed",pressed)
	button.add_theme_stylebox_override("disabled",_surface(Color("#151922"),EDGE,radius,padding))
	for state in ["font_color","font_hover_color","font_pressed_color","font_hover_pressed_color","font_focus_color"]:
		button.add_theme_color_override(state,ink)
	button.add_theme_color_override("font_disabled_color",MUTED)
	button.tooltip_text=button.text

func _surface(fill: Color,border: Color,radius: int,padding: int) -> StyleBoxFlat:
	var style := SharedUI.surface(fill,border,radius)
	style.content_margin_left=padding
	style.content_margin_right=padding
	style.content_margin_top=padding
	style.content_margin_bottom=padding
	return style

func _label(value: String,font_size: int,color: Color) -> Label:
	var label := Label.new()
	label.text=value
	label.add_theme_font_size_override("font_size",font_size)
	label.add_theme_color_override("font_color",color)
	return label

func _metric(parent: Container,title: String,color: Color) -> Label:
	var panel := PanelContainer.new()
	var metric_style := _surface(Color("#171e28"),EDGE,8,9)
	metric_style.border_width_bottom=2
	panel.add_theme_stylebox_override("panel",metric_style)
	panel.custom_minimum_size.x=112
	parent.add_child(panel)
	var col := VBoxContainer.new()
	panel.add_child(col)
	col.add_child(_label(title,11,MUTED))
	var number := _label("—",25,color)
	col.add_child(number)
	return number

func _rarity(value: String) -> String:
	if ui.ui_language=="ru": return value
	var names := {"Ширпотреб":"Consumer","Промышленное":"Industrial","Промышленное качество":"Industrial","Армейское":"Mil-Spec","Армейское качество":"Mil-Spec","Запрещённое":"Restricted","Засекреченное":"Classified","Тайное":"Covert","Экстраординарное":"Extraordinary","Контрабанда":"Contraband"}
	return str(names.get(value,value))

func _wear(value: String) -> String:
	if ui.ui_language=="ru": return value
	return str({"После полевых":"Field-Tested","Немного поношен":"Minimal Wear","Прямо с завода":"Factory New"}.get(value,value))

func _price_input(node_name: String,amount: int) -> SpinBox:
	var field := SpinBox.new()
	field.name=node_name
	field.min_value=0
	field.max_value=1000000000
	field.step=1
	field.custom_minimum_size.x=110
	field.value=amount
	field.value_changed.connect(func(_value: float): _filter_changed())
	return field

func _filter_changed() -> void:
	page_index=0
	refresh()

func _reset_filters() -> void:
	query.text=""
	category_picker.select(0)
	rarity_picker.select(0)
	price_min.set_value_no_signal(0)
	price_max.set_value_no_signal(0)
	stock_picker.set_pressed_no_signal(false)
	affordable_picker.set_pressed_no_signal(false)
	favorite_picker.set_pressed_no_signal(false)
	_filter_changed()

func _tile(id: String,price: int,ids: Array) -> Button:
	var row := Market.item(id)
	var tile := Button.new()
	tile.name="SkinTile_"+id
	tile.custom_minimum_size=Vector2(TILE_WIDTH,150)
	tile.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	tile.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
	var selected := id==selected_id
	var rarity_color := Color(str(row.get("color","#777777")))
	var style := _surface(Color("#171e29").lerp(rarity_color,0.08),ACCENT if selected else EDGE,7,6)
	style.set_border_width_all(2 if selected else 1)
	style.border_width_top=3
	style.border_color=ACCENT if selected else rarity_color.darkened(0.45)
	tile.add_theme_stylebox_override("normal",style)
	var hover := _surface(Color("#232a36").lerp(rarity_color,0.12),ACCENT,8,8)
	hover.border_width_top=3
	tile.add_theme_stylebox_override("hover",hover)
	tile.tooltip_text=str(row.get("name",id))+" · "+_wear(str(row.get("wear","")))
	tile.pressed.connect(_select_item.bind(id,ids))
	var content := VBoxContainer.new()
	content.mouse_filter=Control.MOUSE_FILTER_IGNORE
	content.add_theme_constant_override("separation",2)
	tile.add_child(content)
	content.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	content.offset_left=7
	content.offset_right=-7
	content.offset_top=6
	content.offset_bottom=-6
	var picture := TextureRect.new()
	picture.mouse_filter=Control.MOUSE_FILTER_IGNORE
	picture.custom_minimum_size.y=66
	picture.size_flags_vertical=Control.SIZE_FILL
	picture.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	picture.texture=_skin_texture(id)
	content.add_child(picture)
	var heading := _label(str(row.get("name",id)),13,INK)
	heading.mouse_filter=Control.MOUSE_FILTER_IGNORE
	heading.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
	content.add_child(heading)
	var rarity := _label("■ "+_rarity(str(row.get("rarity",""))),11,rarity_color)
	rarity.mouse_filter=Control.MOUSE_FILTER_IGNORE
	rarity.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
	content.add_child(rarity)
	var wear := _label(_wear(str(row.get("wear",""))),10,MUTED)
	wear.mouse_filter=Control.MOUSE_FILTER_IGNORE
	wear.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
	content.add_child(wear)
	var footer := HBoxContainer.new()
	footer.mouse_filter=Control.MOUSE_FILTER_IGNORE
	content.add_child(footer)
	var cost := _label("$%d"%price,19,ACCENT)
	cost.mouse_filter=Control.MOUSE_FILTER_IGNORE
	cost.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	footer.add_child(cost)
	if market_view=="market":
		var stock := Market.stock(ui.career,id)
		var status := _label(loc("×%d","×%d")%stock if stock>0 else loc("Нет","Out"),11,MUTED)
		status.mouse_filter=Control.MOUSE_FILTER_IGNORE
		footer.add_child(status)
	if owns():
		var star := Button.new()
		star.name="SkinFavorite_"+id
		star.text="★" if History.favorite(ui.career,id) else "☆"
		star.tooltip_text=loc("Избранное","Favorite")
		star.add_theme_color_override("font_color",ACCENT if History.favorite(ui.career,id) else MUTED)
		star.add_theme_stylebox_override("normal",_surface(Color("#212632"),EDGE,5,2))
		tile.add_child(star)
		star.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
		star.offset_left=-26
		star.offset_right=-4
		star.offset_top=4
		star.offset_bottom=26
		star.pressed.connect(_toggle_favorite.bind(id))
	return tile

func _toggle_favorite(id: String) -> void:
	if not owns() or not _peer_allowed() or Market.item(id).is_empty(): return
	var market := Market.state(ui.career)
	var before: Array = market["favorites"].duplicate()
	if not History.toggle(market,id): return
	if not ui.get_node("/root/SaveManager").stage_career(ui.career):
		market["favorites"]=before
		message.text=loc("Не удалось сохранить избранное.","Could not save favorites.")
	refresh()

func _browse_offers(id: String) -> void:
	query.text=str(Market.item(id).get("name",id))
	_view("peer")

func _refresh_history() -> void:
	if not owns():
		_page(0)
		_empty_peer(loc("История доступна на основном аккаунте.","History requires the main account."))
		return
	var records: Array = ui.career.get("skin_market",{}).get("player_history",[])
	_page(records.size())
	section_detail.text=loc("Последние 60 личных сделок · только фактические операции","Last 60 personal trades · actual transactions only")
	if records.is_empty():
		_empty_peer(loc("Ты ещё не совершал сделок.","No transactions yet."))
		return
	for entry in records.slice(page_index*PAGE_SIZE,(page_index+1)*PAGE_SIZE):
		var id := str(entry.get("id",""))
		var swap := str(entry.get("swap",""))
		var received: bool = bool(entry.get("buy",false)) and str(entry.get("owner",""))=="you"
		var panel := PanelContainer.new()
		panel.add_theme_stylebox_override("panel",_surface(PANEL,EDGE,8,10))
		list.add_child(panel)
		var row := HBoxContainer.new()
		panel.add_child(row)
		var image := TextureRect.new()
		image.texture=_skin_texture(id)
		image.custom_minimum_size=Vector2(76,46)
		image.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
		image.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		row.add_child(image)
		var detail := VBoxContainer.new()
		detail.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		row.add_child(detail)
		var kind := loc("Кейс","Case") if entry.has("case") else (loc("Обмен","Swap") if not swap.is_empty() else (loc("Покупка","Buy") if received else loc("Продажа","Sell")))
		detail.add_child(_label(kind+" · "+loc("День %d","Day %d")%int(entry.get("day",0)),12,MUTED))
		var name := _label(str(Market.item(id).get("name",id)),14,INK)
		name.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
		detail.add_child(name)
		if not swap.is_empty():
			var other := _label(loc("Второй предмет: ","Other item: ")+str(Market.item(swap).get("name",swap)),12,MUTED)
			other.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
			detail.add_child(other)
		if entry.has("case") and int(entry.get("payout",0))>0:
			detail.add_child(_label(loc("Дубликат продан за $%d","Duplicate sold for $%d")%int(entry["payout"]),12,MUTED))
		var cash_amount := int(entry.get("amount",0))
		if entry.has("case"): cash_amount-=int(entry.get("payout",0))
		var cash_delta := -cash_amount if received else cash_amount
		var amount_text := loc("Оборот $%d","Volume $%d")%int(entry.get("amount",0)) if not swap.is_empty() else (("−$%d"%-cash_delta) if cash_delta<0 else ("+$%d"%cash_delta if cash_delta>0 else "$0"))
		var amount := _label(amount_text,16,INK if not swap.is_empty() or cash_delta==0 else (Color("#f08484") if cash_delta<0 else ACCENT))
		amount.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
		row.add_child(amount)

func _open_listing(id: String) -> void:
	if not owns() or not _peer_allowed() or not id in Market.inventory(ui.career,person): return
	if Peer.player_listings(ui.career).size()>=Peer.MAX_PLAYER_LISTINGS:
		message.text=loc("Достигнут лимит: 10 активных лотов.","Limit reached: 10 active listings.")
		return
	ui._pause_clock(false)
	listing_id=id
	var price := Market.price(ui.career,id)
	listing_price.min_value=maxi(1,ceili(float(price)*0.95))
	listing_price.max_value=floori(float(price)*1.5)
	listing_price.value=price
	listing_dialog.title=loc("Выставить: ","List: ")+str(Market.item(id).get("name",id))
	_update_listing_demand()
	listing_dialog.popup_centered()

func _update_listing_demand() -> void:
	if listing_id.is_empty() or not is_instance_valid(listing_demand): return
	var demand := Peer.demand(ui.career,listing_id,roundi(listing_price.value))
	listing_demand.text=loc("Ищут скин: %d · имеют деньги: %d\nОбычная цена: $%d","Looking for this skin: %d · can afford: %d\nMarket price: $%d")%[demand["wanted"],demand["affordable"],Market.price(ui.career,listing_id)]

func _post_listing() -> void:
	if not owns() or not _peer_allowed() or listing_id.is_empty(): return
	var id := listing_id
	listing_id=""
	var market := Market.state(ui.career)
	var old: Dictionary=market["player_listings"].duplicate(true)
	var ok := Peer.post_player_listing(ui.career,id,roundi(listing_price.value))
	if ok and not ui.get_node("/root/SaveManager").stage_career(ui.career):
		market["player_listings"]=old
		ok=false
	message.text=loc("Лот опубликован на 14 дней.","Listing posted for 14 days.") if ok else loc("Не удалось выставить предмет.","Could not post listing.")
	refresh()

func _cancel_listing(id: String) -> void:
	if not owns() or not _peer_allowed(): return
	var market := Market.state(ui.career)
	var old: Dictionary=market["player_listings"].duplicate(true)
	var ok := Peer.cancel_player_listing(ui.career,id)
	if ok and not ui.get_node("/root/SaveManager").stage_career(ui.career):
		market["player_listings"]=old
		ok=false
	message.text=loc("Лот снят. Предмет в инвентаре.","Listing cancelled. Item remains in inventory.") if ok else loc("Лот недоступен или сохранение не удалось.","Listing unavailable or save failed.")
	refresh()

func _refresh_my_listings() -> void:
	var rows := Peer.player_listings(ui.career) if owns() else []
	_page(rows.size())
	section_count.text="%d / %d"%[rows.size(),Peer.MAX_PLAYER_LISTINGS]
	section_detail.text=loc("NPC покупают только при наличии денег и интереса","NPCs buy only if interested and able to afford them")
	if rows.is_empty():
		_empty_peer(loc("Нет объявлений. Выбери предмет в инвентаре и нажми «Выставить на продажу».","No listings. Select an inventory item and choose List for sale."))
		if owns():
			var browse := Button.new()
			browse.text=loc("Открыть инвентарь","Open inventory")
			browse.size_flags_horizontal=Control.SIZE_SHRINK_BEGIN
			_style_market_action(browse,true,6,7)
			browse.pressed.connect(func(): _view("inventory"))
			list.add_child(browse)
		return
	for q in rows:
		var id := str(q["id"])
		var panel := PanelContainer.new()
		panel.add_theme_stylebox_override("panel",_surface(PANEL,EDGE,8,10))
		list.add_child(panel)
		var row := HBoxContainer.new()
		panel.add_child(row)
		var preview := TextureRect.new()
		preview.texture=_skin_texture(id)
		preview.custom_minimum_size=Vector2(78,48)
		preview.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
		preview.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		row.add_child(preview)
		var detail := VBoxContainer.new()
		detail.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		row.add_child(detail)
		var title := _label(str(Market.item(id).get("name",id)),15,INK)
		title.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
		detail.add_child(title)
		var demand := Peer.demand(ui.career,id,int(q["price"]))
		var info := _label(loc("Рынок $%d · ещё %d дн.\nИщут: %d · имеют деньги: %d","Market $%d · %d days left\nLooking: %d · can afford: %d")%[Market.price(ui.career,id),maxi(0,int(q["expires"])-int(ui.career.get("day",1))),demand["wanted"],demand["affordable"]],12,MUTED)
		info.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
		detail.add_child(info)
		var action_box := VBoxContainer.new()
		action_box.add_theme_constant_override("separation",4)
		row.add_child(action_box)
		var ask := _label("$%d"%int(q["price"]),19,ACCENT)
		ask.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
		action_box.add_child(ask)
		var button := Button.new()
		button.text=loc("Снять лот","Cancel listing")
		button.name="SkinCancel_"+id
		button.custom_minimum_size.y=32
		button.pressed.connect(_cancel_listing.bind(id))
		action_box.add_child(button)
