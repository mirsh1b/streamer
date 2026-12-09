extends Window
const Market = preload("res://scripts/skin_market.gd")
const Catalog = preload("res://scripts/skin_catalog.gd")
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

static func open_profile(host,p: Dictionary) -> void:
	if host.match_busy or host.activity_busy or host.room_open or host.planner_running: return
	if host.get_node_or_null("SkinCollection") != null: return
	var window = load("res://scripts/skin_market_ui.gd").new()
	window.name = "SkinCollection"
	host.add_child(window)
	window.setup(host,p)

func loc(ru: String,en: String) -> String:
	return ru if ui.ui_language=="ru" else en

func owns() -> bool:
	return str(person.get("id",""))=="you" and str(ui.career.get("faceit_accounts",{}).get("active","main"))=="main"

func setup(host: Control,p: Dictionary) -> void:
	ui = host
	person = p
	ui._pause_clock(false)
	title = loc("SKIN / MARKET · Инвентарь","SKIN / MARKET · Inventory")
	transient = true
	exclusive = true
	min_size = Vector2i(530,420)
	close_requested.connect(queue_free)
	root = VBoxContainer.new()
	add_child(root)
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.offset_left = 18
	root.offset_top = 18
	root.offset_right = -18
	root.offset_bottom = -18
	root.add_theme_constant_override("separation",10)
	var header := Label.new()
	header.text = str(person.get("name",""))+" / "+loc("КОЛЛЕКЦИЯ","COLLECTION")
	header.add_theme_font_size_override("font_size",24)
	root.add_child(header)
	var nav := HBoxContainer.new()
	root.add_child(nav)
	if owns():
		var own_button := Button.new()
		own_button.text = loc("Инвентарь","Inventory")
		own_button.pressed.connect(func():
			market_view = "inventory"
			refresh()
		)
		nav.add_child(own_button)
		var market_button := Button.new()
		market_button.text = loc("Торговая площадка","Market")
		market_button.pressed.connect(func():
			market_view = "market"
			refresh()
		)
		nav.add_child(market_button)
	summary = Label.new()
	summary.add_theme_color_override("font_color",Color("#b9f447"))
	root.add_child(summary)
	query = LineEdit.new()
	query.placeholder_text = loc("Поиск по названию","Search by name")
	query.text_changed.connect(func(_value: String): refresh())
	root.add_child(query)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	root.add_child(scroll)
	list = VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation",6)
	scroll.add_child(list)
	message = Label.new()
	message.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	root.add_child(message)
	confirm = ConfirmationDialog.new()
	confirm.confirmed.connect(_trade)
	add_child(confirm)
	refresh()
	popup_centered(Vector2i(760,640))

func refresh() -> void:
	var ids := Market.inventory(ui.career,person)
	summary.text = loc("Предметов: %d · Стоимость: $%d · Уважение: +%.1f","Items: %d · Value: $%d · Respect: +%.1f") % [ids.size(),Market.value(ids),Market.respect_value(Market.value(ids))]
	if owns(): summary.text += loc(" · Баланс: $%d"," · Balance: $%d") % Market.wallet(ui.career)
	for child in list.get_children():
		list.remove_child(child)
		child.queue_free()
	var shown: Array = ids
	if market_view=="market":
		shown = []
		for row in Catalog.ITEMS: shown.append(str(row["id"]))
		shown.sort_custom(func(a,b): return int(Market.item(a)["price"])<int(Market.item(b)["price"]))
	var count := 0
	for id in shown:
		var row := Market.item(str(id))
		if row.is_empty() or not str(row["name"]).to_lower().contains(query.text.to_lower()): continue
		count += 1
		var panel := HBoxContainer.new()
		panel.add_theme_constant_override("separation",12)
		list.add_child(panel)
		var preview := TextureRect.new()
		preview.custom_minimum_size = Vector2(116,70)
		preview.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		preview.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		for extension in ["png","jpg","webp"]:
			var path: String = "res://assets/skins/"+str(id)+"."+str(extension)
			if ResourceLoader.exists(path):
				preview.texture = load(path) as Texture2D
				break
		if preview.texture != null: panel.add_child(preview)
		else: preview.free()
		var details := VBoxContainer.new()
		details.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		panel.add_child(details)
		var name_label := Label.new()
		name_label.text = str(row["name"])
		name_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		name_label.add_theme_color_override("font_color",Color(str(row["color"])))
		details.add_child(name_label)
		var meta := Label.new()
		meta.text = "%s · %s · $%d" % [row["rarity"],row["wear"],row["price"]] if ui.ui_language=="ru" else "$%d" % int(row["price"])
		details.add_child(meta)
		if owns():
			var button := Button.new()
			button.text = loc("Купить","Buy") if market_view=="market" else loc("Продать $%d","Sell $%d") % Market.sell_price(str(id))
			button.disabled = market_view=="market" and (ids.has(id) or Market.wallet(ui.career)<int(row["price"]))
			button.pressed.connect(_confirm.bind(str(id)))
			panel.add_child(button)
		list.add_child(HSeparator.new())
	if count==0:
		var empty := Label.new()
		empty.text = loc("Нет предметов","No items")
		list.add_child(empty)

func _confirm(id: String) -> void:
	if not owns(): return
	pending = id
	var row := Market.item(id)
	confirm.dialog_text = (loc("Купить %s за $%d?","Buy %s for $%d?") % [row["name"],row["price"]]) if market_view=="market" else (loc("Продать %s за $%d? Комиссия 5%.","Sell %s for $%d? 5% fee.") % [row["name"],Market.sell_price(id)])
	confirm.popup_centered()

func _trade() -> void:
	if not owns() or pending.is_empty() or ui.match_busy or ui.activity_busy or ui.room_open or ui.planner_running: return
	var previous := Market.inventory(ui.career,person)
	var cash := Market.wallet(ui.career)
	var ok := Market.buy(ui.career,pending) if market_view=="market" else Market.sell(ui.career,pending)
	pending = ""
	if ok and not ui.get_node("/root/SaveManager").save_career(ui.career):
		Market.state(ui.career)["own"] = previous
		ui.career["pro_career"]["balance"] = cash
		ok = false
	message.text = loc("Операция сохранена.","Transaction saved.") if ok else loc("Операция не выполнена или сохранение недоступно.","Transaction or save failed.")
	refresh()
