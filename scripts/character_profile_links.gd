extends RefCounted

const Stats = preload("res://scripts/pro_stats.gd")
const Accounts = preload("res://scripts/faceit_accounts.gd")
const WHITE := Color("#e2eaf3")
const MUTED := Color("#9aa9bb")
const CYAN := Color("#44d4de")

static func loc(ui, en: String, ru: String) -> String:
	return ru if ui.ui_language == "ru" else en

static func blocked(ui) -> bool:
	return ui.match_busy or ui.activity_busy or ui.planner_running or ui.dm_waiting or ui.room_open or ui.role_selecting

static func faceit_button(ui, parent: Control, p: Dictionary) -> void:
	var id := str(p["id"])
	var signed := Accounts.signed_in(ui.career)
	var unavailable := id != "you" and bool(p.get("faceit_no_account",false))
	var title := loc(ui,"Open my FACEIT","Мой FACEIT") if id == "you" else loc(ui,"Open FACEIT profile","Перейти в его FACEIT")
	if not signed:
		title = loc(ui,"Sign in to FACEIT","Войти в FACEIT")
	if unavailable:
		title = loc(ui,"No FACEIT account","Нет аккаунта FACEIT")
	var button: Button = ui._button(title,open_faceit.bind(ui,id,unavailable),true)
	button.name = "CharacterOpenFaceit"
	button.disabled = blocked(ui) or unavailable
	button.tooltip_text = loc(ui,"Open this exact player's FACEIT page","Открыть FACEIT именно этого игрока") if signed else loc(ui,"Sign in first to view FACEIT profiles","Сначала войдите в аккаунт FACEIT")
	if unavailable:
		button.tooltip_text = loc(ui,"This player has no FACEIT account","У игрока нет аккаунта FACEIT")
	parent.add_child(button)

static func open_faceit(ui, id: String, unavailable: bool = false) -> void:
	if unavailable or blocked(ui) or ui.active_page != "PROFILE" or ui.profile_id != id or ui.faceit_workspace:
		return
	if not Accounts.signed_in(ui.career):
		ui._faceit_enter_site()
		return
	# Same public account, no switching accounts or modifying match state.
	ui.faceit_workspace = true
	ui.faceit_login_required = false
	ui.faceit_tab = "PLAY"
	ui.profile_tab = "FACEIT"
	ui.profile_return = "LADDER"
	ui.profile_return_scroll = 0
	ui.clock_running = false
	ui.clock_accumulator = 0.0
	ui.social_notice = ""
	ui._show_page("PROFILE")

static func pro_card(ui, parent: Control, p: Dictionary, current_team: String) -> void:
	var id := str(p["id"])
	# A public smurf must not reveal the owner's professional identity.
	if bool(p.get("is_alias",false)) or id.begins_with("npc_alt_"):
		return
	var card: VBoxContainer = ui._card(parent,loc(ui,"PRO STATS · TEAM MATCHES","ПРО-СТАТИСТИКА · КОМАНДНЫЕ МАТЧИ"),"",0)
	card.name = "CharacterProStats"
	var played := Stats.player_maps(Stats.filtered(ui.career),id)
	var hint: Label = ui._label(loc(ui,"Official competitive maps only · available archive","Только официальные карты · доступный архив"),12,MUTED,false)
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	card.add_child(hint)
	var tags: Array[String] = [""]
	for entry in played:
		var tag := _team(entry)
		if not tag.is_empty() and not tags.has(tag):
			tags.append(tag)
	if not current_team.is_empty() and not tags.has(current_team):
		tags.append(current_team)
	var filter_row := HBoxContainer.new()
	filter_row.add_theme_constant_override("separation",10)
	card.add_child(filter_row)
	filter_row.add_child(ui._label(loc(ui,"TEAM","КОМАНДА"),13,MUTED,true))
	var choice := OptionButton.new()
	choice.name = "CharacterProTeamFilter"
	choice.custom_minimum_size.y = 30
	choice.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	choice.add_item(loc(ui,"All recorded teams","Все команды"))
	for tag in tags.slice(1):
		choice.add_item(tag + (loc(ui," · current"," · текущая") if tag == current_team else ""))
	choice.disabled = tags.size() == 1
	filter_row.add_child(choice)
	var metrics := VBoxContainer.new()
	metrics.name = "CharacterProMetrics"
	card.add_child(metrics)
	choice.item_selected.connect(func(index: int): _render(ui,metrics,played,tags[index]))
	# Keep all career records visible by default; filter any actual historical club.
	_render(ui,metrics,played,"")

static func _team(entry: Dictionary) -> String:
	var m: Dictionary = entry["match"]
	return str(m["a"] if int(entry["row"][Stats.SIDE]) == 0 else m["b"])

static func _render(ui, parent: Control, played: Array, tag: String) -> void:
	for child in parent.get_children():
		parent.remove_child(child)
		child.queue_free()
	var subset: Array = []
	for entry in played:
		if tag.is_empty() or _team(entry) == tag:
			subset.append(entry)
	parent.set_meta("pro_maps",subset.size())
	parent.set_meta("pro_team",tag)
	var s := Stats.player_summary(subset)
	if s.is_empty():
		var empty: Label = ui._label(loc(ui,"No official team maps recorded yet.","Официальных командных карт пока нет."),13,MUTED,false)
		empty.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		parent.add_child(empty)
		return
	var grid := HFlowContainer.new()
	grid.add_theme_constant_override("h_separation",8)
	grid.add_theme_constant_override("v_separation",8)
	parent.add_child(grid)
	var wr := 100.0 * float(s["wins"]) / float(s["maps"])
	for spec in [[loc(ui,"MAPS","КАРТЫ"),str(s["maps"])],["RATING","%.2f"%float(s["rating"])],["K/D","%.2f"%float(s["kd"])],["ADR","%.1f"%float(s["adr"])],["KAST","%.1f%%"%float(s["kast"])],["WR","%.1f%%"%wr]]:
		var tile := PanelContainer.new()
		tile.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tile.custom_minimum_size.x = 104
		tile.add_theme_stylebox_override("panel",ui._make_style(Color("#192733"),Color("#304553"),6))
		grid.add_child(tile)
		var inset := MarginContainer.new()
		for side in ["top","bottom","left","right"]:
			inset.add_theme_constant_override("margin_"+side,8)
		tile.add_child(inset)
		var cell := VBoxContainer.new()
		cell.add_theme_constant_override("separation",3)
		inset.add_child(cell)
		cell.add_child(ui._label(str(spec[0]),13,MUTED,true))
		cell.add_child(ui._label(str(spec[1]),23,CYAN if spec[0] == "RATING" else WHITE,true))
	parent.add_child(ui._label(("K / D / A: %d / %d / %d") % [s["kills"],s["deaths"],s["assists"]],12,MUTED,false))
