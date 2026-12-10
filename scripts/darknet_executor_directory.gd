extends VBoxContainer

const Service = preload("res://scripts/darknet_service.gd")
const Data = preload("res://scripts/darknet_preview.gd")
const Badge = preload("res://scripts/faceit_level_badge.gd")
const Moderation = preload("res://scripts/faceit_moderation.gd")
const Shared = preload("res://scripts/interface_ui.gd")
const PAGE_SIZE := 4
const INK := Color("#eef0f5")
const DIM := Color("#a6adbb")
const GREEN := Color("#83d3a3")
const AMBER := Color("#eab875")
const RED := Color("#f35c66")
const CARD := Color("#22252e")
var site: Control
var rows: Array[Dictionary] = []
var grid: GridContainer
var summary: Label
var prev: Button
var next: Button
var search := ""
var sort_mode := 0
var status_mode := 0
var page := 0

# Public directory: anonymous claims, not verified FACEIT profile statistics.
static func roster(c: Dictionary) -> Array[Dictionary]:
	var s: Dictionary = c.get("darknet_service", {})
	var rep: Dictionary = s.get("reputation", {})
	var active: Dictionary = s.get("npc_active", {})
	var ids := {}
	for id in rep: ids[str(id)] = true
	for id in active: ids[str(id)] = true
	ids.erase("you")
	var people := {}
	for p in c.get("faceit_players", []):
		if p is Dictionary and ids.has(str(p.get("id", ""))): people[str(p["id"])] = p
	var aliases := {}
	var records: Dictionary = c.get("faceit_accounts", {}).get("npc", {})
	for a in records.values():
		if not a is Dictionary or bool(a.get("locked", false)) or bool(a.get("darknet_contract", false)): continue
		var owner := str(a.get("owner", ""))
		if ids.has(owner) and (not aliases.has(owner) or str(a.get("id", "")) < str(aliases[owner].get("id", ""))): aliases[owner] = a
	var result: Array[Dictionary] = []
	var day := int(c.get("day", 1))
	var month:=Service.Business.month_key(day)
	for id in ids:
		var p: Dictionary = people.get(id, {})
		var r: Dictionary = rep.get(id, {})
		var a: Dictionary = active.get(id, {})
		var own: Dictionary = p if not p.is_empty() and not p.has("retired_day") and not bool(p.get("faceit_no_account", false)) else aliases.get(id, {}) if not p.is_empty() and not p.has("retired_day") else {}
		var loan: Dictionary = records.get(str(a.get("slot", "")), {})
		var status := "idle"
		if p.is_empty() or p.has("retired_day"): status = "archived"
		elif Moderation.banned(c, str(id), day): status = "banned"
		elif Service.worker_tier(c, p) == "T1": status = "ineligible"
		elif not a.is_empty(): status = "busy"
		elif own.is_empty(): status = "no_account"
		elif Service.Work.paused(s,str(id),day): status = "paused"
		var advertised := Service.public_worker(c,p,int(own.get("elo",-1)))
		result.append({"alias":Data.alias(str(id)), "elo":advertised["claimed"], "tariff":advertised["tariff"], "matches":-1, "peak":-1, "rating":Service.rating({"reputation":rep}, str(id)), "done":int(r.get("done", 0)), "failed":int(r.get("failed", 0)), "earned":int(r.get("earned", 0)), "status":status, "order":a, "loan_elo":int(loan.get("elo", -1)), "repeat_clients":Service.repeat_clients(s,str(id)), "days_left":maxi(0, int(a.get("deadline", day))-day), "reviews":Service.Work.profile(s,str(id)).get("reviews",[]),"month_finance":Service.Business.totals(s,str(id),month),"year_finance":Service.Business.totals(s,str(id),month.substr(0,4))})
	return result

func _t(ru: String, en: String) -> String:
	return site.trn(ru, en)

func setup(parent_site: Control) -> void:
	site = parent_site
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_theme_constant_override("separation", 10)
	rows = roster(site.c)
	var s := Service.state(site.c)
	var memory: Dictionary = site.host.get_meta("darknet_executors", {})
	search = str(memory.get("search", ""))
	sort_mode = clampi(int(memory.get("sort", 0)), 0, 4)
	status_mode = clampi(int(memory.get("status", 0)), 0, 3)
	page = maxi(0, int(memory.get("page", 0)))
	site._label(self, _t("Исполнители DARKNET", "DARKNET executors"), 26)
	site._label(self, _t("Анонимные профили · ELO со слов исполнителя · реальные результаты заказов", "Anonymous profiles · self-reported Elo · actual order results"), 13, DIM)
	var totals := site._box(self, CARD) as VBoxContainer
	var stats := site._flow(totals) as HFlowContainer
	_metric(stats, _t("В каталоге", "Directory"), str(rows.size()), INK)
	_metric(stats, _t("Выполняют заказ", "On contract"), str(s["npc_active"].size()), AMBER)
	_metric(stats, _t("Моя репутация", "My reputation"), "%d/100" % Service.rating(s,"you"), GREEN)
	_metric(stats, _t("Мой заработок", "My earnings"), "$%d" % int(s["earned"]), GREEN)
	_metric(stats, _t("Повторные клиенты", "Repeat clients"), str(Service.repeat_clients(s,"you")), INK)
	_metric(stats, _t("Мои заказы", "My orders"), "%d / %d" % [s["completed"],s["cancelled"]], INK, _t("Выполнено / сорвано", "Completed / failed"))
	var filters := site._box(self) as VBoxContainer
	var controls := site._flow(filters) as HFlowContainer
	var field := LineEdit.new()
	field.name = "DarknetExecutorSearch"
	field.placeholder_text = _t("Поиск по анонимному ID", "Search anonymous ID")
	field.text = search
	field.custom_minimum_size.x = 220
	field.clear_button_enabled = true
	field.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	controls.add_child(field)
	var order := OptionButton.new()
	order.name = "DarknetExecutorSort"
	for name_text in [_t("По репутации", "Reputation"), _t("По ELO", "Elo"), _t("По заказам", "Completed orders"), _t("По заработку", "Earnings"), _t("По цене", "Lowest tariff")]: order.add_item(name_text)
	order.select(sort_mode)
	controls.add_child(order)
	var filter := OptionButton.new()
	filter.name = "DarknetExecutorStatus"
	for name_text in [_t("Все исполнители", "All executors"), _t("Без заказа", "No active order"), _t("В работе", "On contract"), _t("Недоступные", "Unavailable")]: filter.add_item(name_text)
	filter.select(status_mode)
	controls.add_child(filter)
	var nav := controls
	summary = site._label(nav, "", 13, DIM)
	summary.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	summary.autowrap_mode = TextServer.AUTOWRAP_OFF
	prev = site._button(nav, _t("Назад", "Previous"), _move.bind(-1))
	next = site._button(nav, _t("Далее", "Next"), _move.bind(1))
	grid = GridContainer.new()
	grid.name = "DarknetExecutorCards"
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	add_child(grid)
	field.text_changed.connect(func(value): search = value; page = 0; _refresh())
	order.item_selected.connect(func(value): sort_mode = value; page = 0; _refresh())
	filter.item_selected.connect(func(value): status_mode = value; page = 0; _refresh())
	resized.connect(_columns)
	_refresh()
	_columns()
	var history: Array = s.get("history", [])
	if not history.is_empty():
		var log_box := site._box(self) as VBoxContainer
		site._label(log_box, _t("Мои последние заказы", "My recent orders"), 18)
		for h in history.slice(0, 10):
			site._label(log_box, "%s · %d → %d ELO · %s · $%d" % [_t("Буст", "Boost") if h.get("kind") == "BOOST" else _t("Дебуст", "Deboost"), int(h.get("start", 0)), int(h.get("final_elo", 0)), str(h.get("status", "")), int(h.get("paid", 0))], 13)

func _columns() -> void:
	if is_instance_valid(grid): grid.columns = 2 if size.x >= 780 else 1

func _metric(parent: Control, heading: String, value: String, color: Color = INK, hint: String = "") -> void:
	var cell := VBoxContainer.new()
	cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cell.add_theme_constant_override("separation", 3)
	parent.add_child(cell)
	site._label(cell, heading, 12, DIM)
	var v: Label = site._label(cell, value, 19, color)
	v.tooltip_text = hint

func _move(delta: int) -> void:
	page += delta
	_refresh()

func _refresh() -> void:
	var visible_rows := rows.filter(func(r): return (search.strip_edges().is_empty() or str(r["alias"]).to_lower().contains(search.strip_edges().to_lower())) and (status_mode == 0 or (status_mode == 1 and r["status"] == "idle") or (status_mode == 2 and r["status"] == "busy") or (status_mode == 3 and not r["status"] in ["busy","idle"])))
	var key := str(["rating", "elo", "done", "earned", "tariff"][sort_mode])
	visible_rows.sort_custom(func(a,b): return (int(a[key]) < int(b[key]) if key=="tariff" else int(a[key]) > int(b[key])) if a[key] != b[key] else int(a["elo"] >= 0) > int(b["elo"] >= 0) if (a["elo"] >= 0) != (b["elo"] >= 0) else str(a["alias"]) < str(b["alias"]))
	var pages := maxi(1, ceili(float(visible_rows.size()) / PAGE_SIZE))
	page = clampi(page, 0, pages-1)
	summary.text = _t("Найдено: %d / %d · Страница %d из %d", "Found: %d / %d · Page %d of %d") % [visible_rows.size(), rows.size(), page+1, pages]
	prev.disabled = page == 0
	next.disabled = page+1 >= pages
	for child in grid.get_children():
		grid.remove_child(child)
		child.queue_free()
	for r in visible_rows.slice(page*PAGE_SIZE, (page+1)*PAGE_SIZE): _card(r)
	if visible_rows.is_empty(): site._label(grid, _t("Нет исполнителей по выбранным условиям.", "No executors match the filters."), 15, DIM)
	site.host.set_meta("darknet_executors", {"search":search,"sort":sort_mode,"status":status_mode,"page":page})
	Shared.stabilize_layout(grid)

func _card(r: Dictionary) -> void:
	var body := site._box(grid, CARD) as VBoxContainer
	body.name = "Executor_" + str(r["alias"])
	body.add_theme_constant_override("separation", 6)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 12)
	body.add_child(head)
	var elo := int(r["elo"])
	if elo >= 0: head.add_child(Badge.make(elo, site.host.ui_language == "ru", 52.0))
	var identity := VBoxContainer.new()
	identity.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	identity.add_theme_constant_override("separation", 3)
	head.add_child(identity)
	site._label(identity, str(r["alias"]), 20, INK)
	site._label(identity, _t("Уровень %d · %d ELO (заявлено)", "Level %d · %d Elo (claimed)") % [Badge.level(elo), elo] if elo >= 0 else _t("Нет данных об ELO", "No Elo data"), 15, AMBER)
	var status := str(r["status"])
	var statuses := {"idle":_t("Без заказа", "No active order"),"busy":_t("В работе", "On contract"),"banned":_t("Блокировка", "Suspended"),"archived":_t("Архив", "Archived"),"ineligible":_t("Недоступен", "Ineligible"),"no_account":_t("Нет аккаунта", "No account"),"paused":_t("Перерыв в работе", "On hiatus")}
	var status_color := AMBER if status == "busy" else RED if status == "banned" else GREEN if status == "idle" else DIM
	site._label(identity, "●  " + str(statuses[status]), 12, status_color)
	var meter := ProgressBar.new()
	meter.name = "ExecutorReputation"
	meter.max_value = 100
	meter.value = int(r["rating"])
	meter.show_percentage = false
	meter.custom_minimum_size.y = 8
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color("#383c48")
	bg.set_corner_radius_all(4)
	var fill := StyleBoxFlat.new()
	fill.bg_color = GREEN if int(r["rating"]) >= 60 else AMBER if int(r["rating"]) >= 40 else RED
	fill.set_corner_radius_all(4)
	meter.add_theme_stylebox_override("background", bg)
	meter.add_theme_stylebox_override("fill", fill)
	site._label(body, _t("Репутация · %d / 100", "Reputation · %d / 100") % int(r["rating"]), 13, DIM)
	body.add_child(meter)
	var metrics := site._flow(body) as HFlowContainer
	_metric(metrics, _t("Выполнено", "Completed"), str(r["done"]), GREEN)
	_metric(metrics, _t("Сорвано", "Failed"), str(r["failed"]), RED)
	_metric(metrics, _t("Повторные клиенты", "Repeat clients"), str(r["repeat_clients"]), INK)
	_metric(metrics, _t("Заработано", "Earned"), "$%d" % int(r["earned"]), INK)
	_metric(metrics, _t("За месяц", "This month"), "$%d" % int(r.get("month_finance",{}).get("earned",0)), GREEN)
	_metric(metrics, _t("За год", "This year"), "$%d" % int(r.get("year_finance",{}).get("earned",0)), GREEN)
	_metric(metrics, _t("Тариф от базового", "Base rate multiplier"), "%d%%" % int(r["tariff"]), INK, _t("Цена зависит от диапазона ELO", "Price depends on the Elo range"))
	site._label(body, _t("Пример: 2000 → 2100 ELO · $%d", "Example: 2000 → 2100 Elo · $%d") % Service.Policy.quote(Service.price(2000,2100),int(r["tariff"])), 12, DIM)
	var total := int(r["done"])+int(r["failed"])
	var detail := _t("Успешность: %d%%", "Completion rate: %d%%") % roundi(100.0*int(r["done"])/maxi(1,total)) if total > 0 else _t("Первый заказ / нет истории", "First order / no history")
	var a: Dictionary = r["order"]
	if not a.is_empty():
		var kind := _t("Буст", "Boost")
		detail = _t("%s · цель %d ELO · сейчас %s · осталось %d дн.", "%s · target %d Elo · now %s · %d days left") % [kind, int(a.get("target",0)), str(r["loan_elo"]) if int(r["loan_elo"]) >= 0 else "—", int(r["days_left"])]
	if a.is_empty() and int(r["peak"]) >= 0:
		detail += _t(" · Пик %d ELO", " · Peak %d Elo") % int(r["peak"])
	site._label(body, detail, 13, DIM)
	var shift: Dictionary=a.get("work_shift",{})
	if not a.is_empty() and not shift.is_empty():
		var start:=int(shift.get("start",-1))
		var finish:=int(shift.get("end",-1))
		if start<0: site._label(body,_t("Сегодня нет общей рабочей смены","No shared work shift today"),12,DIM)
		else: site._label(body,_t("План смены: %02d:%02d–%02d:%02d","Planned shift: %02d:%02d–%02d:%02d")%[floori(float(start)/60.0),start%60,floori(float(finish)/60.0),finish%60],12,DIM)
	var reviews: Array=r.get("reviews",[])
	if not reviews.is_empty():
		var toggle: Button=site._button(body,_t("История заказов", "Order history"),Callable())
		toggle.disabled=false
		var log_panel:=VBoxContainer.new()
		log_panel.hide()
		body.add_child(log_panel)
		for item in reviews.slice(0,6):
			site._label(log_panel,_t("День %d · %s · $%d", "Day %d · %s · $%d")%[int(item["day"]),_t("Выполнен","Completed") if bool(item["success"]) else _t("Не выполнен","Failed"),int(item["paid"])],12,GREEN if bool(item["success"]) else RED)
		toggle.pressed.connect(func():log_panel.visible=not log_panel.visible)
