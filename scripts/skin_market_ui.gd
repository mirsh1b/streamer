extends VBoxContainer
const SharedUI = preload("res://scripts/interface_ui.gd")
const MONEY := Color("#b4df68")
var rows_mode := false
var display_switch: Button
const Motion = preload("res://scripts/ui_motion.gd")
const Market = preload("res://scripts/skin_market.gd")
const Supply = preload("res://scripts/skin_supply.gd")
const SupplyCases = preload("res://scripts/skin_cases.gd")
const Catalog = preload("res://scripts/skin_catalog.gd")
const Peer = preload("res://scripts/skin_peer_market.gd")
const History = preload("res://scripts/skin_market_history.gd")
const PriceChart = preload("res://scripts/skin_price_chart.gd")
const CasePanel = preload("res://scripts/skin_case_ui.gd")
const ACCENT := Color("#66c0f4")
const INK := Color("#e8f3fc")
const MUTED := Color("#a7bed1")
const BG := Color("#101b29")
const PANEL := Color("#1b3044")
const EDGE := Color("#304960")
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
# Public collections only; no hidden account identities or synthetic copies.
var owned_index: Dictionary = {}
var owner_page := 0
const OWNER_PAGE_SIZE := 6
const REGISTRY_ACCENT := Color("#72d9e8")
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

func loc(ru: String,_en: String) -> String:
	return ru

func owns() -> bool:
	return str(person.get("id",""))=="you" and not AccountCases.account_uid(ui.career).is_empty()

static func platform_theme() -> Theme:
	if _market_theme != null: return _market_theme
	var skin := SharedUI.make_theme().duplicate() as Theme
	SharedUI.apply_control_skin(skin,BG,PANEL,EDGE,ACCENT,INK,MUTED)
	for kind in ["Button","OptionButton"]:
		skin.set_stylebox("normal",kind,SharedUI.surface(PANEL,EDGE,6))
		skin.set_stylebox("hover",kind,SharedUI.surface(PANEL.lightened(0.10),ACCENT,6))
		var pressed := SharedUI.surface(Color("#225579"),ACCENT,6)
		skin.set_stylebox("pressed",kind,pressed)
		skin.set_stylebox("hover_pressed",kind,pressed)
		skin.set_stylebox("disabled",kind,SharedUI.surface(BG,EDGE,6))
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
	if not market_view in ["market","inventory","peer","offers","history","my_listings","cases","owned"]: market_view="market"
	if not embedded and market_view=="owned": market_view="inventory"
	layout_width = SharedUI.workspace_size(ui).x if embedded else minf(ui.get_viewport_rect().size.x,1080.0)
	wide_layout = embedded and layout_width>=1200.0
	compact_layout = layout_width<920.0
	selected_id = str(memory.get("selected",""))
	page_index = maxi(0,int(memory.get("page",0)))
	rows_mode = bool(memory.get("rows",wide_layout))
	root.add_theme_constant_override("separation",9)
	var header_row := HFlowContainer.new()
	header_row.add_theme_constant_override("h_separation",10)
	header_row.add_theme_constant_override("v_separation",4)
	if embedded:
		var banner := _panel(root,Color("#193956"),Color("#235075"),0)
		var gradient := GradientTexture2D.new()
		gradient.gradient=Gradient.new()
		gradient.gradient.colors=PackedColorArray([Color("#20547a"),Color("#183650"),Color("#102539")])
		gradient.gradient.offsets=PackedFloat32Array([0.0,0.54,1.0])
		var wash := TextureRect.new()
		wash.texture=gradient
		wash.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
		wash.mouse_filter=Control.MOUSE_FILTER_IGNORE
		banner.add_child(wash)
		var pad := MarginContainer.new()
		for side in ["left","right","top","bottom"]: pad.add_theme_constant_override("margin_"+side,16 if layout_width>=1500 else 10)
		banner.add_child(pad)
		pad.add_child(header_row)
	else: root.add_child(header_row)
	if embedded and wide_layout:
		var mark := RarityBadge.new()
		mark.custom_minimum_size=Vector2(62,58)
		mark.tint=ACCENT
		mark.mouse_filter=Control.MOUSE_FILTER_IGNORE
		header_row.add_child(mark)
	var brand := VBoxContainer.new()
	brand.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	brand.add_theme_constant_override("separation",1)

	header_row.add_child(brand)
	var header := Label.new()
	if embedded:
		brand.add_child(_label("STEAM    /    COUNTER-STRIKE 2",14,ACCENT))
	header.text="Торговая площадка" if embedded else str(person.get("name",""))+" / "+"КОЛЛЕКЦИЯ"
	header.add_theme_color_override("font_color",INK)
	header.add_theme_font_size_override("font_size",34 if embedded else 22)
	brand.add_child(header)
	if embedded:
		wallet_value=_metric(header_row,"КОШЕЛЁК",MONEY)
		collection_value=_metric(header_row,"КОЛЛЕКЦИЯ",INK)
		activity_value=_metric(header_row,"ЛОТЫ ИГРОКОВ",INK)
	var nav := HFlowContainer.new()
	nav.add_theme_constant_override("h_separation",5)
	nav.add_theme_constant_override("v_separation",4)
	if embedded: _panel(root,Color("#112234"),BG,3).add_child(nav)
	else: root.add_child(nav)
	if owns() or embedded:
		var own_button := Button.new()
		own_button.text = "Инвентарь"
		own_button.pressed.connect(func(): _view("inventory"))
		own_button.name="SkinMarketInventory"
		view_buttons["inventory"]=own_button
		nav.add_child(own_button)
		var market_button := Button.new()
		market_button.text = "Рынок"
		market_button.pressed.connect(func(): _view("market"))
		market_button.name="SkinMarketCatalog"
		view_buttons["market"]=market_button
		nav.add_child(market_button)
		if embedded:
			nav.move_child(market_button,0)
			var registry_button := Button.new()
			registry_button.name="SkinMarketOwned"
			registry_button.text="Коллекции"
			registry_button.pressed.connect(func(): _view("owned"))
			view_buttons["owned"]=registry_button
			nav.add_child(registry_button)
			nav.move_child(registry_button,1)
		var peer_button := Button.new()
		peer_button.text = "От игроков"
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
		cases_button.text="Кейсы"
		cases_button.pressed.connect(func(): _view("cases"))
		view_buttons["cases"]=cases_button
		nav.add_child(cases_button)
		inbox_button = Button.new()
		inbox_button.pressed.connect(func(): _view("offers"))
		inbox_button.name="SkinMarketOffers"
		view_buttons["offers"]=inbox_button
		nav.add_child(inbox_button)
		var history_button := Button.new()
		history_button.text="История"
		history_button.name="SkinMarketHistory"
		history_button.pressed.connect(func(): _view("history"))
		view_buttons["history"]=history_button
		nav.add_child(history_button)
	elif str(person.get("id",""))!="you" and not bool(person.get("is_alias",false)) and str(ui.career.get("faceit_accounts",{}).get("active","main"))=="main":
		var own_button := Button.new()
		own_button.text="Инвентарь"
		own_button.pressed.connect(func(): _view("inventory"))
		nav.add_child(own_button)
		var peer_button := Button.new()
		peer_button.text="Лоты игрока"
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
	query.placeholder_text = "Поиск: оружие или название скина"
	query.clear_button_enabled=true
	query.text = str(memory.get("query",""))
	query.text_changed.connect(func(_value: String):
		catalogue_scroll.scroll_vertical=0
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
	for caption in ["Название A–Z","Цена ↓","Цена ↑","Популярные"]: sort_picker.add_item(caption)
	sort_picker.tooltip_text="Сортировка каталога"
	sort_picker.item_selected.connect(func(_index: int):
		catalogue_scroll.scroll_vertical=0
		page_index=0
		refresh())
	sort_picker.name="SkinMarketSort"
	sort_picker.select(clampi(int(memory.get("sort",3 if embedded else 0)),0,3))
	filters.add_child(sort_picker)
	if embedded:
		query.custom_minimum_size.y=40
		query.add_theme_font_size_override("font_size",16)
		query.add_theme_stylebox_override("normal",_surface(BG,EDGE,3,9))
		sort_picker.custom_minimum_size=Vector2(172,40)
		display_switch=Button.new()
		display_switch.name="SkinMarketLayout"
		display_switch.custom_minimum_size=Vector2(110,40)
		display_switch.pressed.connect(func():
			rows_mode=not rows_mode
			catalogue_scroll.scroll_vertical=0
			refresh())
		filters.add_child(display_switch)
	category_picker=OptionButton.new()
	category_picker.name="SkinMarketCategory"
	for caption in ["Все предметы","Винтовки","AWP","Пистолеты","SMG","Тяжёлое","Ножи","Перчатки"]: category_picker.add_item(caption)
	category_picker.select(clampi(int(memory.get("category",0)),0,KINDS.size()-1))
	category_picker.item_selected.connect(func(_index: int):
		catalogue_scroll.scroll_vertical=0
		page_index=0
		refresh())

	affordable_picker=CheckButton.new()
	affordable_picker.name="SkinMarketAffordable"
	affordable_picker.text="По карману"
	affordable_picker.button_pressed=bool(memory.get("affordable",false))
	affordable_picker.toggled.connect(func(_pressed: bool):
		catalogue_scroll.scroll_vertical=0
		page_index=0
		refresh())

	var body := HBoxContainer.new()
	body.add_theme_constant_override("separation",14)
	body.size_flags_vertical=Control.SIZE_EXPAND_FILL
	if embedded: body.custom_minimum_size.y=clampf(ui.page_scroll.size.y-300.0,260.0,680.0)
	else: body.custom_minimum_size.y=240
	root.add_child(body)
	facet_panel=PanelContainer.new()
	facet_panel.name="SkinMarketFilters"
	facet_panel.add_theme_stylebox_override("panel",_surface(PANEL,EDGE,4,12))
	var facets: Container = VBoxContainer.new() if wide_layout else HFlowContainer.new()
	facet_panel.add_child(facets)
	if facets is VBoxContainer: facets.add_theme_constant_override("separation",10 if layout_width>=1500 else 6)
	else:
		facets.add_theme_constant_override("h_separation",6)
		facets.add_theme_constant_override("v_separation",4)
	if wide_layout:
		facet_panel.custom_minimum_size.x=245 if layout_width>=1500 else 206
		body.add_child(facet_panel)
	else:
		root.add_child(facet_panel)
		root.move_child(facet_panel,body.get_index())
	var facet_title := _label("ФИЛЬТРЫ",13,ACCENT)
	facets.add_child(facet_title)
	category_picker.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	facets.add_child(category_picker)
	rarity_picker=OptionButton.new()
	rarity_picker.name="SkinMarketRarity"
	for rarity in RARITIES: rarity_picker.add_item("Любая редкость" if str(rarity).is_empty() else _rarity(str(rarity)))
	rarity_picker.select(clampi(int(memory.get("rarity",0)),0,RARITIES.size()-1))
	rarity_picker.item_selected.connect(func(_value: int): _filter_changed())
	facets.add_child(rarity_picker)
	var min_label := _label("Цена от, $",12,MUTED)
	facets.add_child(min_label)
	price_min=_price_input("SkinMarketMinPrice",int(memory.get("min_price",0)))
	facets.add_child(price_min)
	var max_label := _label("Цена до, $",12,MUTED)
	max_label.tooltip_text="0 — без ограничения"
	facets.add_child(max_label)
	price_max=_price_input("SkinMarketMaxPrice",int(memory.get("max_price",0)))
	facets.add_child(price_max)
	stock_picker=CheckBox.new()
	stock_picker.name="SkinMarketInStock"
	stock_picker.text="В наличии"
	stock_picker.button_pressed=bool(memory.get("in_stock",false))
	stock_picker.toggled.connect(func(_value: bool): _filter_changed())
	facets.add_child(stock_picker)
	affordable_picker.text="По карману"
	facets.add_child(affordable_picker)
	favorite_picker=CheckBox.new()
	favorite_picker.name="SkinMarketFavorites"
	favorite_picker.text="Избранное"
	favorite_picker.button_pressed=bool(memory.get("favorites_only",false))
	favorite_picker.toggled.connect(func(_value: bool): _filter_changed())
	facets.add_child(favorite_picker)
	var reset := Button.new()
	reset.name="SkinMarketReset"
	reset.text="Сбросить"
	reset.pressed.connect(_reset_filters)
	facets.add_child(reset)
	if wide_layout:
		for field in [category_picker,rarity_picker,reset,price_min,price_max]:
			field.custom_minimum_size.y=36 if layout_width>=1500 else 30
	var center := VBoxContainer.new()
	center.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	center.size_flags_vertical=Control.SIZE_EXPAND_FILL
	body.add_child(center)
	center.add_theme_constant_override("separation",6)
	var section := _panel(center,Color("#142638"),EDGE,7)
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
	prev_button.tooltip_text="Предыдущая страница"
	prev_button.pressed.connect(func():
		catalogue_scroll.scroll_vertical=0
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
	next_button.tooltip_text="Следующая страница"
	next_button.pressed.connect(func():
		catalogue_scroll.scroll_vertical=0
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
	confirm.title="Подтверждение сделки"
	confirm.ok_button_text="Подтвердить"
	confirm.cancel_button_text="Отмена"
	confirm.confirmed.connect(_trade)
	add_child(confirm)
	listing_dialog=ConfirmationDialog.new()
	listing_dialog.title="Выставить предмет"
	listing_dialog.ok_button_text="Выставить"
	listing_dialog.cancel_button_text="Отмена"
	listing_dialog.confirmed.connect(_post_listing)
	add_child(listing_dialog)
	var listing_box := VBoxContainer.new()
	listing_dialog.add_child(listing_box)
	listing_box.add_child(_label("Цена лота, $ · 14 игровых дней",14,INK))
	listing_price=SpinBox.new()
	listing_price.name="SkinMarketListingPrice"
	listing_price.step=1
	listing_price.custom_minimum_size.x=290
	listing_box.add_child(listing_price)
	listing_demand=_label("",12,ACCENT)
	listing_demand.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	listing_box.add_child(listing_demand)
	listing_price.value_changed.connect(func(_value: float): _update_listing_demand())
	var listing_note := _label("Предмет останется в инвентаре до покупки. Продажа не гарантирована.",12,MUTED)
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
	var changed := market_view!=next
	if changed: catalogue_scroll.scroll_vertical=0
	market_view=next
	selected_id=""
	page_index=0
	owner_page=0
	refresh()
	if changed and Motion.enabled(ui):
		Motion.reveal(list,0.12,0.86)
		if is_instance_valid(inspector) and inspector.is_visible_in_tree():
			Motion.reveal(inspector,0.12,0.86)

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
		button.add_theme_font_size_override("font_size",16 if embedded and layout_width>=1500 else 14)
		_style_market_action(button,mode==market_view,4,8)
		if embedded:
			var active: bool=mode==market_view
			var tab_accent := REGISTRY_ACCENT if mode=="owned" else ACCENT
			var tab_style:=_surface(Color("#20343a") if active and mode=="owned" else (Color("#214d6b") if active else Color.TRANSPARENT),tab_accent if active else EDGE,3,7)
			tab_style.set_border_width_all(0)
			tab_style.border_width_bottom=3 if active else 1
			button.add_theme_stylebox_override("normal",tab_style)
			button.add_theme_stylebox_override("hover",_surface(Color("#285678"),EDGE,3,7))
			button.add_theme_color_override("font_hover_color",INK)
			button.add_theme_color_override("font_color",tab_accent if active else MUTED)
	owned_index=build_owned_index(ui.career) if market_view in ["owned","market"] else {}
	var ids := Market.inventory(ui.career,person)
	var collection_total := Market.value(ids,ui.career)
	_update_section()
	if embedded:
		wallet_value.text="$%d"%Market.wallet(ui.career) if owns() else "—"
		collection_value.text="$%d"%collection_total
		activity_value.text=str(Peer.listings(ui.career).size()+Peer.player_listings(ui.career).size())
	summary.text = "Предметов: %d · Стоимость: $%d · Уважение: +%.1f" % [ids.size(),collection_total,Market.respect_value(collection_total)]
	if owns() and not embedded: summary.text += " · Баланс: $%d" % Market.wallet(ui.career)
	summary.visible=not embedded or market_view=="inventory"
	var f := Market.finance(ui.career,person)
	finance_label.text = ""
	if not f.is_empty() and f.has("finance_version"):
		var styles := {"SAVER":"Экономный","COLLECTOR":"Коллекционер","BALANCED":"Умеренный","TRADER":"Трейдер","SPENDER":"Транжира","FAMILY":"Семьянин","GRINDER":"Хардворкер"}
		var goals := {"PC":"Обновить ПК","HOME":"Дом / быт","TRAVEL":"Путешествие","RESERVE":"Накопления"}
		var wish := Market.item(str(f.get("wish","")))
		finance_label.text = "Свободные деньги: $%d · %s · Цель: %s\nМечтает о: %s · Доходы: $%d · Расходы: $%d" % [int(f["balance"]),styles.get(f["style"],""),goals.get(f["life_goal"],""),wish.get("name","—"),int(f["salary"])+int(f["prizes"])+int(f["other_income"])+int(f["sold_skin"]),int(f["living"])+int(f["goals_spent"])+int(f["spent_skin"])]
		if int(f.get("case_count",0))>0:
			finance_label.text+="\nОткрыто кейсов: %d · Потрачено: $%d"%[int(f["case_count"]),int(f.get("case_spent",0))]
		if f.has("collection_goal"):
			finance_label.text += "\nЦель: $%d · Желанный размер коллекции: %d" % [int(f["goal_cost"]),int(f["collection_goal"])]
	elif owns() and market_view=="market":
		var market: Dictionary = ui.career.get("skin_market",{})
		finance_label.text = "Сделок за карьеру: %d · Оборот: $%d · Единый рынок NPC и игрока" % [int(market.get("transactions",0)),int(market.get("volume",0))]
	finance_label.visible = not finance_label.text.is_empty()
	page_grid=null
	for child in list.get_children():
		list.remove_child(child)
		child.queue_free()
	if is_instance_valid(inbox_button): inbox_button.text="Предложения (%d)" % (0 if Peer.friend_offer(ui.career).is_empty() else 1)
	if view_buttons.has("my_listings"): view_buttons["my_listings"].text="Мои лоты (%d)"%Peer.player_listings(ui.career).size()
	catalogue_scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_SHOW_NEVER if market_view=="cases" else ScrollContainer.SCROLL_MODE_DISABLED
	var catalogue_view := market_view in ["inventory","market","owned"]
	var registry := market_view=="owned"
	query.placeholder_text="Поиск скина или ника владельца" if registry else "Поиск: оружие или название скина"
	sort_picker.set_item_text(3,"Больше владельцев" if registry else "Популярные")
	stock_picker.text="Есть лоты" if registry else "В наличии у площадки"
	inspection_panel.add_theme_stylebox_override("panel",_surface(Color("#17252e") if registry else PANEL,Color("#365b67") if registry else EDGE,9,9))
	if not compact_layout: inspection_panel.custom_minimum_size.x=334 if layout_width>=1500 else (285 if registry and wide_layout else 256)
	if embedded:
		display_switch.visible=catalogue_view
		display_switch.text="▦  Сетка" if rows_mode else "☰  Список"
		display_switch.tooltip_text="Показать карточки" if rows_mode else "Показать список"
	inspection_panel.visible=catalogue_view
	facet_panel.visible=catalogue_view
	sort_picker.visible=catalogue_view
	query.visible=market_view not in ["offers","history","my_listings","cases"]
	toolbar.visible=query.visible or sort_picker.visible
	stock_picker.visible=market_view in ["market","owned"]
	affordable_picker.visible=market_view=="market"
	favorite_picker.visible=owns()
	if embedded and not owns():
		finance_label.text="Кейсы и инвентарь текущего аккаунта. Торговля пока доступна с основного."
		finance_label.visible=true
	if market_view=="cases":
		_page(0)
		if _cases_allowed():
			var cases := CasePanel.new()
			list.add_child(cases)
			cases.setup(ui,self)
		else: _empty_peer("Войди в Steam-аккаунт и заверши текущую активность.")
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
	if registry:
		shown=owned_index.keys()
		_add_registry_overview()
	elif market_view=="market":
		shown=[]
		for key in owned_index:
			var item: Dictionary=owned_index[key]
			if int(item["stock"])+int(item["npc_listed"])>0: shown.append(key)
	var needle := query.text.strip_edges().to_lower()
	var filtered: Array = shown.filter(func(key): return _registry_matches(str(key),needle)) if registry else filter_items(shown,needle)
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
		if registry and stock_picker.button_pressed and _registry_lots(owned_index[key])<=0: continue
		quotes[key]=price
		final_ids.append(key)
	filtered=final_ids
	var mode := sort_picker.selected
	var popular := History.popularity(ui.career) if mode==3 and not registry else {}
	filtered.sort_custom(func(a,b):
		if mode==0:
			var an := str(Market.item(str(a)).get("name",""))
			var bn := str(Market.item(str(b)).get("name",""))
			return str(a)<str(b) if an==bn else an<bn
		if mode==3 and registry:
			var ac: int=owned_index[a]["owners"].size()
			var bc: int=owned_index[b]["owners"].size()
			if ac!=bc: return ac>bc
		if mode==3 and not registry and int(popular.get(a,0))!=int(popular.get(b,0)): return int(popular.get(a,0))>int(popular.get(b,0))
		if quotes[a]==quotes[b]: return str(a)<str(b)
		return quotes[a]>quotes[b] if mode==1 else quotes[a]<quotes[b])
	_page(filtered.size())
	var visible_ids := filtered.slice(page_index*PAGE_SIZE,(page_index+1)*PAGE_SIZE)
	if not selected_id in visible_ids:
		selected_id = str(visible_ids[0]) if not visible_ids.is_empty() else ""
		owner_page=0
	var grid := GridContainer.new()
	grid.name="SkinMarketGrid"
	var available := layout_width-(184.0 if wide_layout else 0.0)-(inspection_panel.custom_minimum_size.x+20.0 if not compact_layout else 0.0)-64.0
	grid.columns=1 if rows_mode else clampi(floori((available+TILE_GAP)/float(TILE_WIDTH+TILE_GAP)),1,7)
	page_grid=grid
	grid.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation",TILE_GAP)
	grid.add_theme_constant_override("v_separation",5 if rows_mode else TILE_GAP)
	list.add_child(grid)
	for raw in visible_ids:
		var id := str(raw)
		grid.add_child(_tile(id,int(quotes[id]),ids))
	_fit_grid.call_deferred()
	_show_item(ids)
	if filtered.is_empty():
		inspection_panel.hide()
		_empty_catalogue(shown.is_empty(),low>high and high>0)
	_remember()

func _fit_grid() -> void:
	if not is_instance_valid(page_grid) or not is_instance_valid(catalogue_scroll): return
	var available := catalogue_scroll.size.x
	if available<=0: return
	var scrollbar := catalogue_scroll.get_v_scroll_bar()
	# Reserve the scrollbar even when it is hidden: row count must not oscillate.
	available-=maxf(14.0,scrollbar.get_combined_minimum_size().x)+4.0
	page_grid.columns=1 if rows_mode else clampi(floori((available+TILE_GAP)/float(TILE_WIDTH+TILE_GAP)),1,7)

func _update_section() -> void:
	var titles := {"owned":"Имеющиеся скины","market":"Предметы в продаже","inventory":"Коллекция","peer":"Лоты игроков","offers":"Входящие предложения","history":"История операций","my_listings":"Мои объявления","cases":"Кейсы и коллекции"}
	var descriptions := {"owned":"Реестр открытых коллекций · выбери предмет, чтобы увидеть владельцев","market":"Цены площадки в игровых долларах · предложения игроков в карточке","inventory":"Управляй коллекцией и выставляй предметы на продажу","peer":"Сравни цены, договаривайся с продавцами","offers":"Личные предложения от знакомых игроков","history":"Последние операции с предметами и игровыми деньгами","my_listings":"Активные лоты, срок действия и спрос","cases":"Игровые предметы · случайный результат"}
	section_title.text=str(titles.get(market_view,""))
	section_detail.text=str(descriptions.get(market_view,""))
	if market_view=="inventory" and str(person.get("id",""))!="you":
		section_detail.text="Предметы и стоимость коллекции игрока"
	section_count.text=""

func _remember() -> void:
	if embedded: ui.set_meta("skin_market_view_state",{"rows":rows_mode,"view":market_view,"selected":selected_id,"page":page_index,"query":query.text,"sort":sort_picker.selected,"category":category_picker.selected,"affordable":affordable_picker.button_pressed,"rarity":rarity_picker.selected,"min_price":roundi(price_min.value),"max_price":roundi(price_max.value),"in_stock":stock_picker.button_pressed,"favorites_only":favorite_picker.button_pressed})

func _select_item(id: String,ids: Array) -> void:
	if selected_id!=id: owner_page=0
	selected_id=id
	(inspector.get_parent() as ScrollContainer).scroll_vertical=0
	# Selecting a skin only updates two small UI regions, not the whole catalogue.
	if is_instance_valid(page_grid):
		for tile in page_grid.get_children():
			if tile is Button:
				var style := tile.get_theme_stylebox("normal") as StyleBoxFlat
				if style!=null:
					var active: bool = tile.name=="SkinTile_"+id
					style.set_border_width_all(2 if active else 1)
					style.border_width_top=3
					if rows_mode: style.border_width_top=1
					if rows_mode: style.border_width_left=4
					var tint := Color(str(Market.item(str(tile.name).trim_prefix("SkinTile_")).get("color","#777777")))
					style.border_color=(REGISTRY_ACCENT if market_view=="owned" else ACCENT) if active else tint.darkened(0.45)
	_show_item(ids)
	_remember()

# Optional art is packaged separately. The fallback describes rarity only.
class RarityBadge extends Control:
	var tint: Color
	func _draw() -> void:
		var r := minf(size.x,size.y)*0.43
		if r<1.0: return
		var c := size*0.5
		var top := c+Vector2.UP*r
		var left := c+Vector2(-0.88,-0.48)*r
		var right := c+Vector2(0.88,-0.48)*r
		var down := Vector2.DOWN*r
		draw_colored_polygon(PackedVector2Array([top,right,c,left]),tint.lightened(0.32))
		draw_colored_polygon(PackedVector2Array([left,c,c+down,left+down]),tint)
		draw_colored_polygon(PackedVector2Array([right,c,c+down,right+down]),tint.darkened(0.42))
		draw_polyline(PackedVector2Array([left,c,right]),Color("#101b29"),2.0,true)
		draw_line(c,c+down,Color("#101b29"),2.0,true)
		draw_line(left.lerp(top,0.48),c.lerp(right,0.48),Color("#101b29"),2.0,true)

func _show_art(target: TextureRect,id: String) -> void:
	target.texture=_skin_texture(id)
	if target.texture!=null: return
	var badge := RarityBadge.new()
	badge.tint=Color(str(Market.item(id).get("color","#66c0f4")))
	badge.mouse_filter=Control.MOUSE_FILTER_IGNORE
	target.add_child(badge)
	badge.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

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
		inspector.add_child(_label("Выбери предмет",16,MUTED))
		return
	if market_view=="owned":
		_show_registry_item()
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
	_show_art(image,id)
	image.custom_minimum_size=Vector2(0,156 if wide_layout else 96)
	if image.texture==null: display.tooltip_text="Изображение недоступно. Цвет значка показывает редкость."
	image.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	image.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	image.mouse_filter=Control.MOUSE_FILTER_IGNORE
	display.add_child(image)
	var price := Market.price(ui.career,id)
	var price_row := HBoxContainer.new()
	inspector.add_child(price_row)
	var price_label := _label("$%d"%price,25,MONEY)
	price_label.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	price_row.add_child(price_label)
	var stock_label := _label("В наличии: %d"%Market.stock(ui.career,id),12,MUTED)
	price_row.add_child(stock_label)
	stock_label.visible=market_view=="market"
	inspector.add_child(_label("История цены · 30 дней",14,INK))
	var samples := History.quotes(ui.career,id)
	if samples.size()>=2:
		var first := int(samples[0][1])
		var last := int(samples[-1][1])
		var change := (float(last)-first)/maxf(1.0,float(first))*100.0
		inspector.add_child(_label("$%d → $%d · %+.1f%%"%[first,last,change],12,ACCENT if change>=0 else Color("#f08484")))
		var chart := PriceChart.new()
		chart.name="SkinMarketPriceChart"
		chart.setup(samples)
		inspector.add_child(chart)
	else:
		var note := _label("История начнёт отображаться после двух завершённых игровых дней.",12,MUTED)
		note.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
		inspector.add_child(note)
	if owns():
		var action := Button.new()
		action.name="SkinMarketTradeAction"
		action.text="Купить · $%d"%price if market_view=="market" else "Продать · $%d"%Market.sell_price(id,ui.career)
		action.custom_minimum_size.y=38
		_style_market_action(action,true,4,8)
		action.add_theme_stylebox_override("normal",_surface(Color("#577c17"),Color("#83a830"),4,8))
		action.add_theme_stylebox_override("hover",_surface(Color("#709821"),MONEY,4,8))
		action.add_theme_color_override("font_color",Color.WHITE)
		action.add_theme_color_override("font_hover_color",Color.WHITE)
		action.disabled=market_view=="market" and (ids.has(id) or Market.wallet(ui.career)<price or Market.stock(ui.career,id)<=0)
		if market_view=="inventory" and not Supply.has(ui.career.get("skin_market",{}),SupplyCases.account_uid(ui.career),id):
			action.disabled=true
			action.tooltip_text="Старый предмет без подтверждённого происхождения; остаётся в коллекции."
		action.pressed.connect(_confirm.bind(id))
		inspector_footer.add_child(action)
		if market_view=="inventory":
			inspector_footer.add_child(_label("Мгновенная продажа · комиссия 5%",12,MUTED))
			var lot := Peer.player_listing(ui.career,id)
			var listing_button := Button.new()
			listing_button.name="SkinMarketListAction"
			listing_button.text="Выставить на продажу" if lot.is_empty() else "Снять лот · $%d"%int(lot["price"])
			listing_button.custom_minimum_size.y=34
			listing_button.disabled=not Supply.has(ui.career.get("skin_market",{}),SupplyCases.account_uid(ui.career),id)
			if listing_button.disabled: listing_button.tooltip_text="Можно продавать только скины из кейсов и дропов."
			if lot.is_empty(): listing_button.pressed.connect(_open_listing.bind(id))
			else: listing_button.pressed.connect(_cancel_listing.bind(id))
			inspector_footer.add_child(listing_button)
		elif action.disabled:
			var reason := "Уже в коллекции" if ids.has(id) else ("Нет в наличии" if Market.stock(ui.career,id)<=0 else "Недостаточно денег")
			SharedUI.set_button_hint(action,reason)
			inspector_footer.add_child(_label(reason,12,MUTED))
	if market_view=="market":
		var record: Dictionary=owned_index.get(id,{})
		if embedded and not record.is_empty():
			var owners_button := Button.new()
			owners_button.name="SkinMarketViewOwners"
			owners_button.text="Владельцы · %d"%record["owners"].size()
			owners_button.custom_minimum_size.y=34
			owners_button.pressed.connect(_browse_registry.bind(id))
			inspector_footer.add_child(owners_button)
		inspector.add_child(HSeparator.new())
		inspector.add_child(_label("Предложения от игроков",15,INK))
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
			bargain.text="Торг"
			bargain.disabled=not owns()
			bargain.pressed.connect(_browse_offers.bind(id))
			offer.add_child(bargain)
		if offers.is_empty(): inspector.add_child(_label("Нет активных лотов",12,MUTED))

func _confirm(id: String) -> void:
	if not _cases_allowed(): return
	pending_uid=AccountCases.account_uid(ui.career)
	ui._pause_clock(false)
	pending_peer={}
	pending = id
	pending_mode=market_view
	pending_amount=Market.price(ui.career,id) if pending_mode=="market" else Market.sell_price(id,ui.career)
	var row := Market.item(id)
	confirm.dialog_text = ("Купить %s за $%d?" % [row["name"],Market.price(ui.career,id)]) if market_view=="market" else ("Продать %s за $%d? Комиссия 5%." % [row["name"],Market.sell_price(id,ui.career)])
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
		message.text="Цена изменилась. Подтверди новую цену."
		refresh()
		return
	var market := Market.state(ui.career)
	AccountCases.account_inventory(ui.career)
	var previous := {"account_items":market.get("account_items",{}).duplicate(true),"earned_skin_owners":market.get("earned_skin_owners",{}).duplicate(true)}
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
	message.text = "Операция выполнена." if ok else "Операция не выполнена или сохранение недоступно."
	if ok and is_instance_valid(ui.browser_shell): ui.browser_shell.refresh_status()
	refresh()

func _page(count: int) -> void:
	var pages := maxi(1,ceili(float(count)/PAGE_SIZE))
	page_index=clampi(page_index,0,pages-1)
	page_label.text="%d–%d из %d  ·  %d / %d"%[page_index*PAGE_SIZE+1 if count>0 else 0,mini((page_index+1)*PAGE_SIZE,count),count,page_index+1,pages]
	section_count.text="Всего: %d"%count if market_view!="cases" else ""
	paging_bar.visible=pages>1
	prev_button.disabled=page_index==0
	next_button.disabled=page_index+1>=pages

func _panel(parent: Container,fill: Color=PANEL,border: Color=EDGE,padding: int=8) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	panel.add_theme_stylebox_override("panel",_surface(fill,border,8,padding))
	parent.add_child(panel)
	return panel

func _empty_peer(text: String) -> void:
	var panel := _panel(list,Color("#142638"),EDGE,12)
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
		_empty_peer("Торговля доступна на основном аккаунте.")
		return
	if market_view=="offers":
		var offer := Peer.friend_offer(ui.career)
		_page(0 if offer.is_empty() else 1)
		if offer.is_empty():
			_empty_peer("Нет новых предложений. Друзья присылают их редко.")
			return
		var text := _offer_text(offer)
		var offer_panel := _panel(list,Color("#1b3444"),Color("#38637b"),12)
		var offer_body := VBoxContainer.new()
		offer_panel.add_child(offer_body)
		offer_body.add_child(_label("ЛИЧНОЕ ПРЕДЛОЖЕНИЕ",12,ACCENT))
		var offer_text := _label(text,16,INK)
		offer_text.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
		offer_body.add_child(offer_text)
		var actions := HBoxContainer.new()
		offer_body.add_child(actions)
		var accept := Button.new()
		accept.text="Принять"
		_style_market_action(accept,true,6,7)
		accept.disabled= str(offer["kind"]) in ["SELL","SWAP"] and int(offer["amount"])>Market.wallet(ui.career)
		accept.pressed.connect(func(): _confirm_peer({"action":"friend","owner":offer["owner"],"offer":offer},text))
		actions.add_child(accept)
		var decline := Button.new()
		decline.text="Отклонить"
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
		_empty_peer("Нет активных объявлений. Проверяй в другие игровые дни.")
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
		_show_art(preview,key)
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
		info.text="Рынок $%d · %+.1f%% · ещё %d дн." % [quote,difference,maxi(0,int(q["expires"])-int(ui.career.get("day",1)))]
		if str(q.get("source",""))=="case": info.text+=" · Выпало из кейса"
		info.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
		info.add_theme_color_override("font_color",MUTED)
		info.add_theme_font_size_override("font_size",12)
		detail.add_child(info)
		if Peer.friend(ui.career,owner):
			var friend_label := Label.new()
			friend_label.text="Друг · готов к скидке"
			friend_label.add_theme_color_override("font_color",Color("#66c0f4"))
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
		amount.tooltip_text="Твоя предлагаемая цена"
		amount.custom_minimum_size.x=116
		actions.add_child(amount)
		var buy := Button.new()
		buy.text="Купить / торг"
		_style_market_action(buy,true,6,5)
		buy.disabled=key in ui.career.get("skin_market",{}).get("own",[])
		buy.pressed.connect(_negotiate.bind(owner,key,amount))
		actions.add_child(buy)
		var swap := Peer.swap_quote(ui.career,owner,key)
		if not swap.is_empty():
			var swap_button := Button.new()
			swap_button.text="Обмен с доплатой"
			swap_button.pressed.connect(func(): _confirm_peer({"action":"swap","owner":owner,"id":key,"want":swap["want"],"net":swap["net"]},_swap_text(key,str(swap["want"]),int(swap["net"]))))
			actions.add_child(swap_button)

func _swap_text(id: String,want: String,net: int) -> String:
	var adjustment := "Ты доплачиваешь $%d" % net if net>0 else ("Тебе доплатят $%d" % -net if net<0 else "Без доплаты")
	return "Получишь %s\nОтдашь %s\n%s" % [Market.item(id).get("name",id),Market.item(want).get("name",want),adjustment]

func _offer_text(q: Dictionary) -> String:
	var item_name := str(Market.item(str(q["id"])).get("name",q["id"]))
	var text := str(q["name"])+" · "+"Предложение друга"+"\n"
	match str(q["kind"]):
		"SELL": text+="Продаст тебе %s за $%d" % [item_name,q["amount"]]
		"BUY": text+="Купит у тебя %s за $%d" % [item_name,q["amount"]]
		"SWAP": text+=_swap_text(str(q["id"]),str(q["want"]),int(q["amount"]))
	return text+"\n"+"Действует до дня %d" % int(q["expires"])

func _negotiate(owner: String,key: String,amount: SpinBox) -> void:
	if not _peer_allowed(): return
	var q := Peer.listing(ui.career,owner)
	if q.is_empty() or str(q["id"])!=key:
		message.text="Лот уже недоступен."
		refresh()
		return
	var offered := roundi(amount.value)
	if offered<int(q["minimum"]):
		message.text="NPC отказался. Встречная цена: $%d. Нажми ещё раз, чтобы подтвердить." % int(q["minimum"])
		amount.value=int(q["minimum"])
		return
	if offered>Market.wallet(ui.career):
		message.text="Недостаточно денег."
		return
	_confirm_peer({"action":"buy","owner":owner,"id":key,"amount":offered},"Купить %s у %s за $%d?" % [Market.item(key).get("name",key),q["name"],offered])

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
	for key in ["own","recent","friend_offer","player_history","player_listings","earned_skin_owners"]: before[key]=market[key].duplicate(true)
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
	message.text="Сделка выполнена." if ok else "Сделка недоступна или сохранение не удалось."
	if ok and is_instance_valid(ui.browser_shell): ui.browser_shell.refresh_status()
	if ok and market_view=="offers": page_index=0
	refresh()

func _decline() -> void:
	var market := Market.state(ui.career)
	var old: Dictionary = market["friend_offer"].duplicate(true)
	if Peer.decline_friend(ui.career):
		if not ui.get_node("/root/SaveManager").stage_career(ui.career):
			market["friend_offer"]=old
			message.text="Не удалось сохранить."
		refresh()

func _style_market_action(button: Button, active: bool, radius: int, padding: int) -> void:
	var ink := Color("#092237") if active else INK
	button.add_theme_stylebox_override("normal",_surface(ACCENT if active else PANEL,ACCENT if active else EDGE,radius,padding))
	button.add_theme_stylebox_override("hover",_surface(ACCENT.lightened(0.10) if active else PANEL.lightened(0.10),ACCENT,radius,padding))
	var pressed := _surface(ACCENT.darkened(0.16) if active else Color("#225579"),ACCENT,radius,padding)
	button.add_theme_stylebox_override("pressed",pressed)
	button.add_theme_stylebox_override("hover_pressed",pressed)
	button.add_theme_stylebox_override("disabled",_surface(BG,EDGE,radius,padding))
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
	var metric_style := _surface(Color("#132b40"),EDGE,3,11)
	metric_style.border_width_bottom=2
	panel.add_theme_stylebox_override("panel",metric_style)
	panel.custom_minimum_size.x=153 if layout_width>=1500 else 120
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
	catalogue_scroll.scroll_vertical=0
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
	var registry := market_view=="owned"
	var accent := REGISTRY_ACCENT if registry else ACCENT
	tile.custom_minimum_size=Vector2(TILE_WIDTH,86 if rows_mode else (202 if registry else 172))
	tile.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	tile.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
	var selected := id==selected_id
	var rarity_color := Color(str(row.get("color","#777777")))
	var style := _surface((Color("#192932") if registry else Color("#182b3c")).lerp(rarity_color,0.08),accent if selected else EDGE,8,6)
	style.set_border_width_all(2 if selected else 1)
	style.border_width_top=3
	style.border_color=accent if selected else rarity_color.darkened(0.45)
	tile.add_theme_stylebox_override("normal",style)
	var hover := _surface((Color("#28434e") if registry else Color("#294c66")).lerp(rarity_color,0.12),accent,8,8)
	hover.border_width_top=3
	tile.add_theme_stylebox_override("hover",hover)
	tile.tooltip_text=str(row.get("name",id))+" · "+_wear(str(row.get("wear","")))
	tile.pressed.connect(_select_item.bind(id,ids))
	if rows_mode:
		_market_row(tile,id,row,price,rarity_color)
	else:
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
		picture.custom_minimum_size.y=76 if registry else 66
		picture.size_flags_vertical=Control.SIZE_FILL
		picture.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
		picture.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		_show_art(picture,id)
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
		var cost := _label(("≈$%d" if registry else "$%d")%price,19,MONEY)
		cost.mouse_filter=Control.MOUSE_FILTER_IGNORE
		cost.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		footer.add_child(cost)
		if registry:
			var record: Dictionary=owned_index.get(id,{})
			var owners: Array=record.get("owners",[])
			var copies := owners.size()+int(record.get("stock",0))
			var count := _label("×%d"%copies,12,INK)
			count.mouse_filter=Control.MOUSE_FILTER_IGNORE
			footer.add_child(count)
			var info := _label("%d влад. · %d лот."%[owners.size(),_registry_lots(record)],11,REGISTRY_ACCENT if _registry_lots(record)>0 else MUTED)
			info.mouse_filter=Control.MOUSE_FILTER_IGNORE
			info.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
			content.add_child(info)
			tile.tooltip_text+="\nЭкземпляров в открытом реестре: %d · владельцев: %d · лотов: %d"%[copies,owners.size(),_registry_lots(record)]
		elif market_view=="market":
			var record: Dictionary=owned_index.get(id,{})
			var stock := int(record.get("stock",0))
			var offers := int(record.get("npc_listed",0))
			var status := _label("×%d"%(stock+offers),11,ACCENT if stock+offers>0 else MUTED)
			status.mouse_filter=Control.MOUSE_FILTER_IGNORE
			status.tooltip_text="На площадке: %d · от игроков: %d"%[stock,offers]
			footer.add_child(status)
	if owns():
		var star := Button.new()
		star.name="SkinFavorite_"+id
		star.text="★" if History.favorite(ui.career,id) else "☆"
		star.tooltip_text="Избранное"
		star.add_theme_color_override("font_color",ACCENT if History.favorite(ui.career,id) else MUTED)
		star.add_theme_stylebox_override("normal",_surface(Color("#212632"),EDGE,5,2))
		tile.add_child(star)
		star.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
		star.offset_left=-26
		star.offset_right=-4
		star.offset_top=4
		star.offset_bottom=26
		if rows_mode:
			star.offset_top=28
			star.offset_bottom=56
		star.pressed.connect(_toggle_favorite.bind(id))
	return tile

func _toggle_favorite(id: String) -> void:
	if not owns() or not _peer_allowed() or Market.item(id).is_empty(): return
	var market := Market.state(ui.career)
	var before: Array = market["favorites"].duplicate()
	if not History.toggle(market,id): return
	if not ui.get_node("/root/SaveManager").stage_career(ui.career):
		market["favorites"]=before
		message.text="Не удалось сохранить избранное."
	refresh()

func _browse_offers(id: String) -> void:
	query.text=str(Market.item(id).get("name",id))
	_view("peer")

func _refresh_history() -> void:
	if not owns():
		_page(0)
		_empty_peer("История доступна на основном аккаунте.")
		return
	var records: Array = ui.career.get("skin_market",{}).get("player_history",[])
	_page(records.size())
	section_detail.text="Последние 60 личных сделок · только фактические операции"
	if records.is_empty():
		_empty_peer("Ты ещё не совершал сделок.")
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
		_show_art(image,id)
		image.custom_minimum_size=Vector2(76,46)
		image.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
		image.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		row.add_child(image)
		var detail := VBoxContainer.new()
		detail.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		row.add_child(detail)
		var kind := "Кейс" if entry.has("case") else ("Обмен" if not swap.is_empty() else ("Покупка" if received else "Продажа"))
		detail.add_child(_label(kind+" · "+"День %d"%int(entry.get("day",0)),12,MUTED))
		var name := _label(str(Market.item(id).get("name",id)),14,INK)
		name.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
		detail.add_child(name)
		if not swap.is_empty():
			var other := _label("Второй предмет: "+str(Market.item(swap).get("name",swap)),12,MUTED)
			other.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
			detail.add_child(other)
		if entry.has("case") and int(entry.get("payout",0))>0:
			detail.add_child(_label("Дубликат продан за $%d"%int(entry["payout"]),12,MUTED))
		var cash_amount := int(entry.get("amount",0))
		if entry.has("case"): cash_amount-=int(entry.get("payout",0))
		var cash_delta := -cash_amount if received else cash_amount
		var amount_text := "Оборот $%d"%int(entry.get("amount",0)) if not swap.is_empty() else (("−$%d"%-cash_delta) if cash_delta<0 else ("+$%d"%cash_delta if cash_delta>0 else "$0"))
		var amount := _label(amount_text,16,INK if not swap.is_empty() or cash_delta==0 else (Color("#f08484") if cash_delta<0 else ACCENT))
		amount.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
		row.add_child(amount)

func _open_listing(id: String) -> void:
	if not owns() or not _peer_allowed() or not id in Market.inventory(ui.career,person): return
	if Peer.player_listings(ui.career).size()>=Peer.MAX_PLAYER_LISTINGS:
		message.text="Достигнут лимит: 10 активных лотов."
		return
	ui._pause_clock(false)
	listing_id=id
	var price := Market.price(ui.career,id)
	listing_price.min_value=maxi(1,ceili(float(price)*0.95))
	listing_price.max_value=floori(float(price)*1.5)
	listing_price.value=price
	listing_dialog.title="Выставить: "+str(Market.item(id).get("name",id))
	_update_listing_demand()
	listing_dialog.popup_centered()

func _update_listing_demand() -> void:
	if listing_id.is_empty() or not is_instance_valid(listing_demand): return
	var demand := Peer.demand(ui.career,listing_id,roundi(listing_price.value))
	listing_demand.text="Ищут скин: %d · имеют деньги: %d\nОбычная цена: $%d"%[demand["wanted"],demand["affordable"],Market.price(ui.career,listing_id)]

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
	message.text="Лот опубликован на 14 дней." if ok else "Не удалось выставить предмет."
	refresh()

func _cancel_listing(id: String) -> void:
	if not owns() or not _peer_allowed(): return
	var market := Market.state(ui.career)
	var old: Dictionary=market["player_listings"].duplicate(true)
	var ok := Peer.cancel_player_listing(ui.career,id)
	if ok and not ui.get_node("/root/SaveManager").stage_career(ui.career):
		market["player_listings"]=old
		ok=false
	message.text="Лот снят. Предмет в инвентаре." if ok else "Лот недоступен или сохранение не удалось."
	refresh()

func _refresh_my_listings() -> void:
	var rows := Peer.player_listings(ui.career) if owns() else []
	_page(rows.size())
	section_count.text="%d / %d"%[rows.size(),Peer.MAX_PLAYER_LISTINGS]
	section_detail.text="NPC покупают только при наличии денег и интереса"
	if rows.is_empty():
		_empty_peer("Нет объявлений. Выбери предмет в инвентаре и нажми «Выставить на продажу».")
		if owns():
			var browse := Button.new()
			browse.text="Открыть инвентарь"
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
		_show_art(preview,id)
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
		var info := _label("Рынок $%d · ещё %d дн.\nИщут: %d · имеют деньги: %d"%[Market.price(ui.career,id),maxi(0,int(q["expires"])-int(ui.career.get("day",1))),demand["wanted"],demand["affordable"]],12,MUTED)
		info.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
		detail.add_child(info)
		var action_box := VBoxContainer.new()
		action_box.add_theme_constant_override("separation",4)
		row.add_child(action_box)
		var ask := _label("$%d"%int(q["price"]),19,ACCENT)
		ask.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
		action_box.add_child(ask)
		var button := Button.new()
		button.text="Снять лот"
		button.name="SkinCancel_"+id
		button.custom_minimum_size.y=32
		button.pressed.connect(_cancel_listing.bind(id))
		action_box.add_child(button)


# ----- Public ownership directory ------------------------------------------------
# The market uses one-copy-per-skin-ID inventories. A listing is a reference to
# an existing copy, not extra supply. Only the signed-in personal account is
# visible; NPC aliases and private account UIDs are never exposed here.
static func _registry_entry(index: Dictionary,id: String) -> Dictionary:
	if not index.has(id):
		index[id]={"owners":[],"stock":0,"npc_listed":0,"own_listed":0}
	return index[id]

static func _registry_add_owner(index: Dictionary,market: Dictionary,ids: Variant,owner: String,profile_id: String,nickname: String,archived: bool,listed: Dictionary,personal: bool=false) -> void:
	for raw in Market.clean(ids):
		var id := str(raw)
		var entry := _registry_entry(index,id)
		var price := int(listed.get(id,0))
		entry["owners"].append({"id":profile_id,"name":nickname,"archived":archived,"self":personal,"earned":Supply.has(market,owner,id),"ask":price})
		if price>0:
			var counter := "own_listed" if personal else "npc_listed"
			entry[counter]=int(entry[counter])+1

static func build_owned_index(career: Dictionary) -> Dictionary:
	var index := {}
	var market: Dictionary=career.get("skin_market",{}) if career.get("skin_market",{}) is Dictionary else {}
	var day := int(career.get("day",1))
	# Ignore pre-migration warehouse quantities rather than counting seeded supply.
	if int(market.get("earned_supply_version",0))>=1:
		var stock: Variant=market.get("stock",{})
		if stock is Dictionary:
			for raw in stock:
				var id := str(raw)
				var amount := maxi(0,int(stock[raw]))
				if amount>0 and not Market.item(id).is_empty(): _registry_entry(index,id)["stock"]=amount
	var lots := {}
	for lot in Peer.listings(career):
		var owner := str(lot.get("owner",""))
		var id := str(lot.get("id",""))
		if not owner.is_empty() and not id.is_empty() and int(lot.get("ask",0))>0:
			var by_item := {}
			by_item[id]=int(lot["ask"])
			lots[owner]=by_item
	var finance: Dictionary=market.get("npc",{}) if market.get("npc",{}) is Dictionary else {}
	var seen := {}
	var generations: Dictionary=career.get("npc_generations",{}) if career.get("npc_generations",{}) is Dictionary else {}
	var retired: Variant=generations.get("retired",{})
	var retired_rows: Array=retired.values() if retired is Dictionary else []
	for group in [career.get("faceit_players",[]),retired_rows]:
		if not group is Array: continue
		for p in group:
			if not p is Dictionary: continue
			var owner := str(p.get("id",""))
			if owner.is_empty() or owner=="you" or owner.begins_with("npc_alt_") or bool(p.get("is_alias",false)) or seen.has(owner): continue
			seen[owner]=true
			var record: Variant=finance.get(owner,{})
			if not record is Dictionary: continue
			var archived: bool = p.has("retired_day") or bool(p.get("retired",false)) or (retired is Dictionary and retired.has(owner))
			var nickname := str(p.get("faceit_name",p.get("name",owner)))
			_registry_add_owner(index,market,record.get("ids",[]),owner,owner,nickname,archived,{} if archived else lots.get(owner,{}))
	var uid := SupplyCases.account_uid(career)
	if not uid.is_empty():
		var own_ids: Variant=market.get("own",[]) if uid=="faceit_you_main" else market.get("account_items",{}).get(uid,[])
		var accounts: Dictionary=career.get("faceit_accounts",{})
		var active: String=str(accounts.get("active","main"))
		var account: Dictionary=accounts.get("own",{}).get(active,{})
		var nickname := str(account.get("name",career.get("player_name","ROOKIE")))
		var own_lots := {}
		if uid=="faceit_you_main":
			for lot in Peer.player_listings(career):
				var id := str(lot.get("id",""))
				if not id.is_empty() and int(lot.get("price",0))>0 and int(lot.get("expires",0))>day: own_lots[id]=int(lot["price"])
		_registry_add_owner(index,market,own_ids,uid,"you",nickname,false,own_lots,true)
	return index

static func _registry_lots(record: Dictionary) -> int:
	return int(record.get("stock",0))+int(record.get("npc_listed",0))+int(record.get("own_listed",0))

func _registry_matches(id: String,needle: String) -> bool:
	if needle.is_empty() or str(Market.item(id).get("name","")).to_lower().contains(needle): return true
	var record: Dictionary=owned_index.get(id,{})
	for owner in record.get("owners",[]):
		if str(owner.get("name","")).to_lower().contains(needle): return true
	return false

func _registry_stat(parent: Container,title: String,value: String,tint: Color) -> void:
	var panel := PanelContainer.new()
	panel.custom_minimum_size.x=116
	panel.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	var style := _surface(Color("#17262e"),Color("#36525d"),8,9)
	style.border_width_bottom=2
	style.border_color=tint.darkened(0.48)
	panel.add_theme_stylebox_override("panel",style)
	parent.add_child(panel)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation",1)
	panel.add_child(column)
	column.add_child(_label(title,11,MUTED))
	column.add_child(_label(value,24,tint))

func _add_registry_overview() -> void:
	var all_owners := {}
	var copies := 0
	var lots := 0
	for entry in owned_index.values():
		var owners: Array=entry["owners"]
		copies+=owners.size()
		lots+=_registry_lots(entry)
		for owner in owners: all_owners[str(owner["id"])]=true
	var metrics := HFlowContainer.new()
	metrics.name="SkinOwnedOverview"
	metrics.add_theme_constant_override("h_separation",6)
	metrics.add_theme_constant_override("v_separation",6)
	list.add_child(metrics)
	_registry_stat(metrics,"ВИДОВ СКИНОВ",str(owned_index.size()),REGISTRY_ACCENT)
	_registry_stat(metrics,"В КОЛЛЕКЦИЯХ",str(copies),INK)
	_registry_stat(metrics,"ВЛАДЕЛЬЦЕВ",str(all_owners.size()),INK)
	_registry_stat(metrics,"В ПРОДАЖЕ",str(lots),ACCENT)
	var note := _label("Открытые коллекции и текущий аккаунт · один лот не увеличивает число экземпляров.",12,MUTED)
	note.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	list.add_child(note)

func _browse_registry(id: String) -> void:
	if not embedded or Market.item(id).is_empty(): return
	_open_catalogue_item("owned",id)

func _open_catalogue_item(mode: String,id: String) -> void:
	market_view=mode
	selected_id=id
	page_index=0
	owner_page=0
	query.text=str(Market.item(id).get("name",id))
	category_picker.select(0)
	rarity_picker.select(0)
	price_min.set_value_no_signal(0)
	price_max.set_value_no_signal(0)
	stock_picker.set_pressed_no_signal(false)
	affordable_picker.set_pressed_no_signal(false)
	favorite_picker.set_pressed_no_signal(false)
	refresh()

func _show_registry_item() -> void:
	var id := selected_id
	var record: Dictionary=owned_index.get(id,{})
	if record.is_empty():
		inspector.add_child(_label("Предмет больше не доступен в реестре",14,MUTED))
		return
	var item := Market.item(id)
	var tint := Color(str(item.get("color","#ffffff")))
	var kicker := _label("РЕЕСТР КОЛЛЕКЦИЙ",11,REGISTRY_ACCENT)
	inspector.add_child(kicker)
	var title := _label(str(item.get("name",id)),21,INK)
	title.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	inspector.add_child(title)
	var detail := _label(_rarity(str(item.get("rarity","")))+" · "+_wear(str(item.get("wear",""))),12,tint)
	detail.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	inspector.add_child(detail)
	var stage := PanelContainer.new()
	var stage_style := _surface(Color("#111b24").lerp(tint,0.13),tint.darkened(0.48),9,5)
	stage_style.border_width_bottom=3
	stage.add_theme_stylebox_override("panel",stage_style)
	stage.clip_contents=true
	inspector.add_child(stage)
	var picture := TextureRect.new()
	_show_art(picture,id)
	picture.custom_minimum_size.y=118
	picture.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	picture.mouse_filter=Control.MOUSE_FILTER_IGNORE
	stage.add_child(picture)
	inspector.add_child(_label("ОЦЕНОЧНАЯ СТОИМОСТЬ",11,MUTED))
	inspector.add_child(_label("≈ $%d"%Market.price(ui.career,id),26,REGISTRY_ACCENT))
	var owners: Array=record["owners"].duplicate()
	var totals := HFlowContainer.new()
	totals.add_theme_constant_override("h_separation",6)
	totals.add_theme_constant_override("v_separation",6)
	inspector.add_child(totals)
	_registry_stat(totals,"ЭКЗЕМПЛЯРОВ",str(owners.size()+int(record["stock"])),INK)
	_registry_stat(totals,"ЛОТОВ",str(_registry_lots(record)),ACCENT)
	if int(record["stock"])>0:
		var stock_note := _label("На площадке без владельца: %d"%int(record["stock"]),12,MUTED)
		stock_note.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
		inspector.add_child(stock_note)
	inspector.add_child(HSeparator.new())
	inspector.add_child(_label("Владельцы · %d"%owners.size(),17,INK))
	var owner_query := query.text.strip_edges().to_lower()
	var prioritize_owner := not owner_query.is_empty() and not str(item.get("name",id)).to_lower().contains(owner_query)
	owners.sort_custom(func(a: Dictionary,b: Dictionary) -> bool:
		if prioritize_owner:
			var am := str(a["name"]).to_lower().contains(owner_query)
			var bm := str(b["name"]).to_lower().contains(owner_query)
			if am!=bm: return am
		if int(a["ask"])>0 and int(b["ask"])<=0: return true
		if int(a["ask"])<=0 and int(b["ask"])>0: return false
		if bool(a["self"])!=bool(b["self"]): return bool(a["self"])
		if bool(a["archived"])!=bool(b["archived"]): return not bool(a["archived"])
		var an := str(a["name"]).to_lower()
		var bn := str(b["name"]).to_lower()
		return str(a["id"])<str(b["id"]) if an==bn else an<bn)
	if owners.is_empty():
		var empty := _label("Экземпляры находятся на площадке. В открытых коллекциях владельцев нет.",12,MUTED)
		empty.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
		inspector.add_child(empty)
	var pages := maxi(1,ceili(float(owners.size())/OWNER_PAGE_SIZE))
	owner_page=clampi(owner_page,0,pages-1)
	if pages>1:
		var nav := HBoxContainer.new()
		inspector.add_child(nav)
		var previous := Button.new()
		previous.text="‹"
		previous.tooltip_text="Предыдущие владельцы"
		previous.custom_minimum_size=Vector2(34,30)
		previous.disabled=owner_page==0
		previous.pressed.connect(_step_owner_page.bind(-1))
		nav.add_child(previous)
		var indicator := _label("%d–%d / %d"%[owner_page*OWNER_PAGE_SIZE+1,mini((owner_page+1)*OWNER_PAGE_SIZE,owners.size()),owners.size()],12,MUTED)
		indicator.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
		indicator.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
		indicator.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		nav.add_child(indicator)
		var next := Button.new()
		next.text="›"
		next.tooltip_text="Следующие владельцы"
		next.custom_minimum_size=Vector2(34,30)
		next.disabled=owner_page>=pages-1
		next.pressed.connect(_step_owner_page.bind(1))
		nav.add_child(next)
	for owner in owners.slice(owner_page*OWNER_PAGE_SIZE,(owner_page+1)*OWNER_PAGE_SIZE):
		_add_registry_owner(owner)
	var offers := int(record["stock"])+int(record["npc_listed"])
	var browse := Button.new()
	browse.name="SkinOwnedGoToMarket"
	browse.text="На торговую площадку · %d"%offers if offers>0 else "Нет доступных предложений"
	browse.custom_minimum_size.y=38
	browse.disabled=offers<=0
	_style_market_action(browse,offers>0,7,7)
	browse.pressed.connect(_open_catalogue_item.bind("market",id))
	inspector_footer.add_child(browse)
	if int(record["own_listed"])>0:
		var my_lot := Button.new()
		my_lot.text="Мой выставленный лот"
		my_lot.pressed.connect(_view.bind("my_listings"))
		inspector_footer.add_child(my_lot)

func _step_owner_page(direction: int) -> void:
	owner_page=maxi(0,owner_page+direction)
	_show_item([])

func _add_registry_owner(owner: Dictionary) -> void:
	var ask := int(owner.get("ask",0))
	var personal := bool(owner.get("self",false))
	var legacy := not bool(owner.get("earned",false))
	var archived := bool(owner.get("archived",false))
	var tint := ACCENT if ask>0 else (Color("#d5aa73") if legacy else REGISTRY_ACCENT)
	var panel := PanelContainer.new()
	var style := _surface(Color("#202c34"),Color("#354d57"),7,6)
	style.border_width_left=3
	style.border_color=tint.darkened(0.52)
	panel.add_theme_stylebox_override("panel",style)
	inspector.add_child(panel)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation",3)
	panel.add_child(column)
	var nickname := str(owner["name"])
	var button: Button=ui._profile_button(str(owner["id"]),nickname,40,120,"FACEIT")
	button.custom_minimum_size.y=42
	button.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	button.add_theme_font_size_override("font_size",14)
	column.add_child(button)
	var status := "На продаже · $%d"%ask if ask>0 else ("Старый предмет · не для торговли" if legacy else ("Архивная коллекция" if archived else "В личной коллекции"))
	if personal: status="Мой скин · "+status
	var caption := _label(status,12,tint)
	caption.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	column.add_child(caption)

func _market_row(tile: Button,id: String,item: Dictionary,price: int,tint: Color) -> void:
	for state in ["normal","hover"]:
		var skin := tile.get_theme_stylebox(state) as StyleBoxFlat
		skin.border_width_top=1
		skin.border_width_left=4
		skin.set_corner_radius_all(3)
	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation",14)
	tile.add_child(line)
	line.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	line.offset_left=14
	line.offset_right=-40 if owns() else -14
	var art := TextureRect.new()
	art.custom_minimum_size.x=96 if wide_layout else 64
	_show_art(art,id)
	art.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	line.add_child(art)
	var info := VBoxContainer.new()
	info.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	info.alignment=BoxContainer.ALIGNMENT_CENTER
	line.add_child(info)
	var heading := _label(str(item.get("name",id)),18,INK)
	var sub := _label(_rarity(str(item.get("rarity","")))+"   ·   "+_wear(str(item.get("wear",""))),14,tint.lightened(0.25))
	for text in [heading,sub]:
		text.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
		info.add_child(text)
	if market_view!="inventory" and not compact_layout:
		var record: Dictionary=owned_index.get(id,{})
		var amount := _registry_lots(record) if market_view=="owned" else int(record.get("stock",0))+int(record.get("npc_listed",0))
		var count := _label("Лотов   %d"%amount,15,MUTED)
		count.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
		line.add_child(count)
	var value := _label(("≈ $%d" if market_view=="owned" else "$%d")%price,21,MONEY)
	value.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	value.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
	value.custom_minimum_size.x=86
	line.add_child(value)
	line.mouse_filter=Control.MOUSE_FILTER_IGNORE
	for child in line.find_children("*","Control",true,false): child.mouse_filter=Control.MOUSE_FILTER_IGNORE

func _empty_catalogue(no_supply: bool,invalid_range: bool) -> void:
	var panel := _panel(list,Color("#162b40"),EDGE,22)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation",24)
	panel.add_child(row)
	if no_supply and wide_layout:
		var art := TextureRect.new()
		if ResourceLoader.exists(CasePanel.ART_PATH):
			var source := load(CasePanel.ART_PATH) as Texture2D
			var atlas := AtlasTexture.new()
			atlas.atlas=source
			atlas.region=Rect2(0,source.get_height()*0.13,source.get_width()/3.0,source.get_height()*0.75)
			art.texture=atlas
		art.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
		art.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		art.custom_minimum_size=Vector2(256,210) if layout_width>=1500 else Vector2(194,168)
		if art.texture!=null: row.add_child(art)
		else: art.free()
	var box := VBoxContainer.new()
	box.alignment=BoxContainer.ALIGNMENT_CENTER
	box.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	box.add_theme_constant_override("separation",14)
	row.add_child(box)
	var title := "Ничего не найдено"
	var reason := "Измени запрос или сбрось фильтры, чтобы увидеть все предметы."
	if invalid_range:
		title="Проверь диапазон цен"
		reason="Минимальная цена выше максимальной. Укажи 0 в верхней границе, чтобы снять ограничение."
	elif no_supply:
		title="Пока нет лотов в продаже"
		reason="Лоты появятся, когда игроки выставят предметы на продажу. Пополнить коллекцию можно из кейсов и через дропы CYBERSHOKE."
		if market_view=="inventory":
			title="Инвентарь пуст"
			reason="Здесь появятся предметы из покупок, кейсов и дропов CYBERSHOKE."
		elif market_view=="owned":
			title="Публичных коллекций пока нет"
			reason="Когда появятся предметы, здесь можно будет посмотреть их владельцев и предложения."
	box.add_child(_label("COUNTER-STRIKE 2",13,ACCENT))
	for text in [_label(title,28,INK),_label(reason,17,MUTED)]:
		text.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
		box.add_child(text)
	var actions := HFlowContainer.new()
	actions.add_theme_constant_override("h_separation",10)
	box.add_child(actions)
	if invalid_range or not no_supply:
		_empty_action(actions,"Сбросить фильтры",_reset_filters)
	elif embedded or owns():
		_empty_action(actions,"Перейти к кейсам",_view.bind("cases"))
		if market_view=="market":
			_empty_action(actions,"Мой инвентарь",_view.bind("inventory"))
			if embedded: _empty_action(actions,"Коллекции",_view.bind("owned"))
		else: _empty_action(actions,"На рынок",_view.bind("market"))

func _empty_action(parent: Container,caption: String,callback: Callable) -> void:
	var button := Button.new()
	button.text=caption
	button.custom_minimum_size.y=42
	_style_market_action(button,parent.get_child_count()==0,3,11)
	button.pressed.connect(callback)
	parent.add_child(button)
