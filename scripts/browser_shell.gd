extends VBoxContainer

# A local browser shell: no external web requests, no duplicate simulations.
const SharedUI = preload("res://scripts/interface_ui.gd")
const Art = preload("res://scripts/visual_assets.gd")
const SITES := {
	"home": ["OVERVIEW", "Карьера", "Career"],
	"faceit": ["FACEIT", "FACEIT", "FACEIT"],
	"aim": ["AIM", "AIM Hub", "AIM Hub"],
	"messages": ["SOCIAL", "Сообщения", "Messages"],
	"team": ["CAREER", "Команды", "Teams"],
	"market": ["MARKET", "Рынок", "Market"],
	"scene": ["SCENE", "Про-сцена", "Pro scene"],
	"settings": ["MENU", "Настройки", "Settings"]
}
const ROUTES := {"OVERVIEW":"home","TRAINING":"home","CALENDAR":"home","AWARDS":"home","INBOX":"home","FACEIT":"faceit","LADDER":"faceit","STATS":"faceit","FACEIT_SEASON":"faceit","LIVE":"faceit","AIM":"aim","SOCIAL":"messages","CAREER":"team","ROSTER":"team","MARKET":"market","SCENE":"scene","CLUBS":"scene","PRO_STATS":"scene","TOURNAMENTS":"scene","MENU":"settings","PROFILE":"home"}
const VIEW_FIELDS := ["faceit_tab","aim_tab","social_tab","social_contact_id","profile_id","profile_tab","profile_return","ladder_filter","ladder_sort","ladder_search","ladder_page","stats_page"]
const BG := Color("#111318")
const PANEL := Color("#1c2028")
const BORDER := Color("#343b47")
const INK := Color("#e8ebf1")
const MUTED := Color("#a4adbc")
var game: Control
var state: Dictionary
var tabs: HBoxContainer
var tab_scroll: ScrollContainer
var address: LineEdit
var back: Button
var forward: Button
var reload: Button
var add: MenuButton
var links: HBoxContainer
var hint: Label
var _restoring := false
var _signature := ""
var _last_busy := false

func tr_ui(ru: String, en: String) -> String:
	return ru if game.get("ui_language")=="ru" else en

func setup(ui: Control, memory: Dictionary) -> void:
	game = ui
	state = memory
	if state.is_empty():
		state.merge({"tabs":{},"order":[],"active":"home"})
		for site in ["home","faceit","aim","team","messages","market"]:
			_ensure(site)
	name = "BrowserShell"
	theme = SharedUI.make_theme()
	add_theme_constant_override("separation",0)
	var frame := PanelContainer.new()
	frame.add_theme_stylebox_override("panel",SharedUI.surface(BG,BORDER,0))
	add_child(frame)
	var stack := VBoxContainer.new()
	stack.add_theme_constant_override("separation",4)
	frame.add_child(stack)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation",6)
	stack.add_child(top)
	tab_scroll = ScrollContainer.new()
	tab_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	tab_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	tab_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(tab_scroll)
	tabs = HBoxContainer.new()
	tabs.add_theme_constant_override("separation",3)
	tab_scroll.add_child(tabs)
	add = MenuButton.new()
	add.name = "BrowserNewTab"
	add.text = "+"
	add.tooltip_text = tr_ui("Открыть сайт","Open site")
	add.custom_minimum_size = Vector2(34,34)
	top.add_child(add)
	var popup := add.get_popup()
	var keys := SITES.keys()
	for i in range(keys.size()):
		popup.add_item(_title(keys[i]),i)
	popup.id_pressed.connect(func(i: int): open_site(str(keys[i])))
	var row := HBoxContainer.new()
	stack.add_child(row)
	back = _button("←",tr_ui("Назад","Back"),go.bind(-1)); back.name = "BrowserBack"; row.add_child(back)
	forward = _button("→",tr_ui("Вперёд","Forward"),go.bind(1)); forward.name = "BrowserForward"; row.add_child(forward)
	reload = _button("↻",tr_ui("Обновить страницу","Reload page"),refresh); reload.name = "BrowserReload"; row.add_child(reload)
	address = LineEdit.new()
	address.name = "BrowserAddress"
	address.custom_minimum_size.y = 34
	address.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	address.placeholder_text = "next-round.local/faceit"
	address.text_submitted.connect(_address_entered)
	row.add_child(address)
	row.add_child(_button("↗",tr_ui("Перейти","Go"),func(): _address_entered(address.text)))
	var bookmarks := ScrollContainer.new()
	bookmarks.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	bookmarks.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	stack.add_child(bookmarks)
	links = HBoxContainer.new()
	bookmarks.add_child(links)
	for site in SITES:
		var link := _button(_title(site),_title(site),open_site.bind(site))
		link.name = "BrowserBookmark_"+site
		links.add_child(link)
	hint = Label.new()
	hint.add_theme_color_override("font_color",MUTED)
	hint.hide()
	stack.add_child(hint)
	_update(true)

func _button(value: String, tip: String, action: Callable, selected: bool = false) -> Button:
	var button := Button.new()
	button.text = value
	button.tooltip_text = tip
	button.custom_minimum_size = Vector2(34,30)
	button.add_theme_font_size_override("font_size",14)
	button.add_theme_stylebox_override("normal",SharedUI.surface(PANEL if selected else BG,Color("#65d9e3") if selected else BORDER,6))
	button.add_theme_stylebox_override("hover",SharedUI.surface(PANEL.lightened(0.10),BORDER,6))
	button.add_theme_color_override("font_color",INK)
	button.add_theme_color_override("font_hover_color",INK)
	button.pressed.connect(action)
	return button

func _title(site: String) -> String:
	return str(SITES[site][1 if game.get("ui_language")=="ru" else 2])

func _default(site: String) -> Dictionary:
	var page := str(SITES[site][0])
	return {"page":page,"workspace":site=="faceit","fields":{}}

func _ensure(site: String) -> void:
	if not state["tabs"].has(site):
		state["tabs"][site] = {"history":[_default(site)],"index":0}
		state["order"].append(site)

func _busy() -> bool:
	return bool(game.get("match_busy")) or bool(game.get("activity_busy")) or bool(game.get("planner_running"))

func _snapshot() -> Dictionary:
	var values := {}
	for field in VIEW_FIELDS:
		values[field] = game.get(field)
	return {"page":str(game.get("active_page")),"workspace":bool(game.get("faceit_workspace")),"fields":values}

func _route_site(route: Dictionary) -> String:
	if route["workspace"]:
		return "faceit"
	return str(ROUTES.get(route["page"],"home"))

# Called after native page navigation, including links inside the simulated sites.
func observe() -> void:
	if _restoring:
		return
	var route := _snapshot()
	var site := _route_site(route)
	_ensure(site)
	state["active"] = site
	var tab: Dictionary = state["tabs"][site]
	var current: Dictionary = tab["history"][tab["index"]]
	# Only route changes belong in history; filter updates and clock redraws do not.
	if current["page"]==route["page"] and current["workspace"]==route["workspace"] and (route["page"]!="PROFILE" or current["fields"].get("profile_id","you")==route["fields"].get("profile_id","you")):
		tab["history"][tab["index"]] = route
	else:
		tab["history"] = tab["history"].slice(0,int(tab["index"])+1)
		tab["history"].append(route)
		if tab["history"].size()>40:
			tab["history"].pop_front()
		tab["index"] = tab["history"].size()-1
	_update()

func open_site(site: String) -> void:
	if _busy() or not SITES.has(site):
		return
	_ensure(site)
	state["active"] = site
	_restore()

func close_site(site: String) -> void:
	if _busy() or site=="home" or not state["tabs"].has(site):
		return
	state["tabs"].erase(site)
	state["order"].erase(site)
	if state["active"]==site:
		state["active"] = "home"
		_restore()
	else:
		_update()

func go(step: int) -> void:
	if _busy():
		return
	var tab: Dictionary = state["tabs"][state["active"]]
	var next := clampi(int(tab["index"])+step,0,tab["history"].size()-1)
	if next!=int(tab["index"]):
		tab["index"] = next
		_restore()

func refresh() -> void:
	if not _busy():
		game.call("_show_page",str(game.get("active_page")))

func _restore() -> void:
	var tab: Dictionary = state["tabs"][state["active"]]
	var route: Dictionary = tab["history"][tab["index"]]
	_restoring = true
	game.set("faceit_workspace",bool(route["workspace"]))
	for field in route["fields"]:
		game.set(field,route["fields"][field])
	game.call("_show_page",str(route["page"]))
	_restoring = false
	tab["history"][tab["index"]] = _snapshot()
	_update()

func _address_entered(raw: String) -> void:
	if _busy():
		return
	var value := raw.strip_edges().to_lower().trim_prefix("https://").trim_prefix("http://").trim_prefix("next-round.local/").trim_suffix("/")
	var parts := value.split("/",false)
	if parts.is_empty() or not SITES.has(parts[0]) or parts.size()>2:
		hint.text = tr_ui("Это игровой браузер. Выбери сайт из закладок.","This is a game browser. Choose a site from bookmarks.")
		hint.show()
		return
	var site := str(parts[0])
	address.release_focus()
	if parts.size()==1:
		open_site(site)
	else:
		var page := str(parts[1]).to_upper()
		if not ROUTES.has(page) or (ROUTES[page]!=site and not (site=="faceit" and page in ["PROFILE","SOCIAL"])):
			hint.text = tr_ui("Страница не найдена","Page not found")
			hint.show()
			return
		game.set("faceit_workspace",site=="faceit")
		game.call("_show_page",page)
	address.release_focus()

func _update(force: bool = false) -> void:
	if not is_instance_valid(tabs):
		return
	var site: String = state["active"]
	var tab: Dictionary = state["tabs"][site]
	var route: Dictionary = tab["history"][tab["index"]]
	var signature := str(state["order"])+site
	if force or signature!=_signature:
		_signature = signature
		for child in tabs.get_children():
			tabs.remove_child(child)
			child.queue_free()
		for id in state["order"]:
			var tab_row := HBoxContainer.new()
			tab_row.add_theme_constant_override("separation",0)
			tabs.add_child(tab_row)
			var button := _button(_title(id),_title(id),open_site.bind(id),site==id)
			button.custom_minimum_size = Vector2(104,34)
			button.icon = Art.nav_icon(str(SITES[id][0]))
			button.add_theme_constant_override("icon_max_width",16)
			if site==id:
				var accent := Color("#ff782f") if id=="faceit" else (Color("#ba96ff") if id=="aim" else Color("#65d9e3"))
				var selected_style := SharedUI.surface(PANEL,accent,6)
				selected_style.border_width_bottom = 3
				button.add_theme_stylebox_override("normal",selected_style)
				button.add_theme_color_override("font_color",accent)
			button.name = "BrowserTab_"+str(id)
			tab_row.add_child(button)
			if id!="home":
				var close := _button("×",tr_ui("Закрыть вкладку","Close tab"),close_site.bind(id))
				close.custom_minimum_size = Vector2(24,34)
				close.name = "BrowserClose_"+str(id)
				tab_row.add_child(close)
	if not address.has_focus():
		address.text = "next-round.local/"+site
		if route["page"]!=SITES[site][0]:
			address.text += "/"+str(route["page"]).to_lower()
	hint.hide()
	_set_enabled()

func _set_enabled() -> void:
	var busy := _busy()
	var tab: Dictionary = state["tabs"][state["active"]]
	back.disabled = busy or int(tab["index"])==0
	forward.disabled = busy or int(tab["index"])>=tab["history"].size()-1
	reload.disabled = busy
	add.disabled = busy
	address.editable = not busy
	for node in tabs.find_children("*","Button",true,false)+links.find_children("*","Button",true,false):
		node.disabled = busy

func _process(_delta: float) -> void:
	if is_instance_valid(game) and _busy()!=_last_busy:
		_last_busy = _busy()
		_set_enabled()
