extends CanvasLayer
const RoleDisplay = preload("res://scripts/role_choice.gd")

const World = preload("res://scripts/faceit_world.gd")
const Rules = preload("res://scripts/faceit_rules.gd")
const Art = preload("res://scripts/visual_assets.gd")
const Parties = preload("res://scripts/npc_parties.gd")
const INK := Color("#f1f0ee")
const MUTED := Color("#9b9ba2")
const ORANGE := Color("#ff651e")
const GREEN := Color("#73d6a0")
const PANEL := Color("#15243a")
const LINE := Color("#304d6c")
var game: Control
var entries: Array = []
var grid: GridContainer
var count_label: Label
var status_label: Label
var search: LineEdit
var filters: OptionButton
var scroll: ScrollContainer
var frame: PanelContainer
var overlay: Control

func tr2(en: String,ru: String) -> String:
	return ru if game.get("ui_language")=="ru" else en

func style(bg: Color,edge: Color,radius: int=8,margin: int=0) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color=bg
	s.border_color=edge
	s.set_border_width_all(1)
	s.set_corner_radius_all(radius)
	s.content_margin_left=margin
	s.content_margin_right=margin
	s.content_margin_top=margin
	s.content_margin_bottom=margin
	return s

func text_label(value: String,size: int,color: Color=INK) -> Label:
	var l := Label.new()
	l.text=value
	l.add_theme_color_override("font_color",color)
	l.add_theme_font_size_override("font_size",size)
	return l

func button(value: String,action: Callable,primary: bool=false) -> Button:
	var b := Button.new()
	b.text=value
	b.custom_minimum_size.y=36
	b.add_theme_font_size_override("font_size",13)
	b.add_theme_color_override("font_color",Color("#151515") if primary else INK)
	b.add_theme_color_override("font_hover_color",Color("#151515") if primary else INK)
	b.add_theme_stylebox_override("normal",style(ORANGE if primary else Color("#1d3048"),ORANGE if primary else LINE,6,9))
	b.add_theme_stylebox_override("hover",style(Color("#ff8b51") if primary else Color("#294461"),ORANGE,6,9))
	b.add_theme_stylebox_override("pressed",style(Color("#d24a14") if primary else Color("#303038"),ORANGE,6,9))
	b.add_theme_stylebox_override("disabled",style(Color("#14243a"),LINE,6,9))
	b.pressed.connect(action)
	return b

func build(ui: Control) -> void:
	game=ui
	name="NpcPartyBrowser"
	layer=90
	overlay=Control.new()
	add_child(overlay)
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var dim := ColorRect.new()
	dim.color=Color(0.025,0.025,0.035,0.85)
	overlay.add_child(dim)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	frame=PanelContainer.new()
	frame.add_theme_stylebox_override("panel",style(Color("#0d192a"),LINE,12,20))
	overlay.add_child(frame)
	frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	resize_panel()
	get_viewport().size_changed.connect(resize_panel)
	var layout := VBoxContainer.new()
	layout.add_theme_constant_override("separation",12)
	frame.add_child(layout)
	var header := HBoxContainer.new()
	layout.add_child(header)
	var heading := VBoxContainer.new()
	heading.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	header.add_child(heading)
	heading.add_child(text_label("FACEIT  /  EU CENTRAL  /  5V5",11,ORANGE))
	heading.add_child(text_label(tr2("Find your stack","Найди свою пати"),28))
	heading.add_child(text_label(tr2("Real friend groups · consent required","Живые группы друзей · вступление по согласию"),13,MUTED))
	var close:=button(tr2("Close ×","Закрыть ×"),queue_free)
	close.size_flags_vertical=Control.SIZE_SHRINK_BEGIN
	header.add_child(close)
	var tools := HBoxContainer.new()
	tools.add_theme_constant_override("separation",8)
	layout.add_child(tools)
	search=LineEdit.new()
	search.name="PartySearch"
	search.placeholder_text=tr2("Search nickname...","Поиск по нику...")
	search.custom_minimum_size.y=36
	search.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	search.add_theme_stylebox_override("normal",style(Color("#17283e"),LINE,6,10))
	search.text_changed.connect(func(_value: String): render())
	tools.add_child(search)
	filters=OptionButton.new()
	filters.name="PartyFilter"
	for value in [tr2("All parties","Все пати"),tr2("Friends","С друзьями"),tr2("Duos","Дуо"),tr2("Trios","Трио")]:
		filters.add_item(value)
	filters.custom_minimum_size=Vector2(145,36)
	filters.item_selected.connect(func(_index: int): render())
	tools.add_child(filters)
	tools.add_child(button(tr2("Refresh","Обновить"),reload))
	count_label=text_label("",12,MUTED)
	layout.add_child(count_label)
	scroll=ScrollContainer.new()
	scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_vertical=Control.SIZE_EXPAND_FILL
	layout.add_child(scroll)
	grid=GridContainer.new()
	grid.name="PartyCards"
	grid.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation",10)
	grid.add_theme_constant_override("v_separation",10)
	scroll.add_child(grid)
	status_label=text_label(tr2("Select a group to request access. Players may decline.","Выбери группу. Участники могут отказать."),13,MUTED)
	status_label.name="PartyRequestStatus"
	status_label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	status_label.custom_minimum_size.y=22
	layout.add_child(status_label)
	reload()
	search.grab_focus()

func resize_panel() -> void:
	var size := get_viewport().get_visible_rect().size
	var pad_x := maxf(12.0,(size.x-1120.0)/2.0)
	var pad_y := maxf(12.0,(size.y-740.0)/2.0)
	frame.offset_left=pad_x
	frame.offset_right=-pad_x
	frame.offset_top=pad_y
	frame.offset_bottom=-pad_y
	if is_instance_valid(grid):
		grid.columns=2 if size.x-2.0*pad_x>=850.0 else 1

func reload() -> void:
	entries.clear()
	var career: Dictionary=game.get("career")
	var profiles := {}
	for p in career.get("faceit_players",[]):
		profiles[str(p["id"])]=p
	for group in World.open_npc_parties(career):
		var players: Array=[]
		var total:=0
		var known:=0
		for id in group:
			if not profiles.has(id):
				continue
			var p: Dictionary=profiles[id]
			players.append(p)
			total+=int(p["elo"])
			known+=int(Rules.is_friend(career,id))
		if players.size()!=group.size():
			continue
		var average:=roundi(float(total)/players.size())
		var preview: Dictionary=Rules.join_party_preview(career,group)
		var reason:=str(preview.get("reason",""))
		entries.append({"ids":group,"players":players,"avg":average,"known":known,"reason":reason,"preview":preview,"distance":absi(average-int(career.get("elo",650)))})
	entries.sort_custom(func(a: Dictionary,b: Dictionary) -> bool:
		var available_a:=str(a["reason"]).is_empty()
		var available_b:=str(b["reason"]).is_empty()
		if available_a!=available_b:
			return available_a
		var preview_a: Dictionary=a.get("preview",{})
		var preview_b: Dictionary=b.get("preview",{})
		var chance_a:=float(preview_a.get("chance",0.0))
		var chance_b:=float(preview_b.get("chance",0.0))
		if chance_a!=chance_b:
			return chance_a>chance_b
		return int(a["known"])>int(b["known"]) if a["known"]!=b["known"] else int(a["distance"])<int(b["distance"]))
	render()

func render() -> void:
	for child in grid.get_children():
		grid.remove_child(child)
		child.queue_free()
	resize_panel()
	var visible_count:=0
	var term:=search.text.strip_edges().to_lower()
	for entry in entries:
		var players: Array=entry["players"]
		if filters.selected==1 and int(entry["known"])==0 or filters.selected==2 and players.size()!=2 or filters.selected==3 and players.size()!=3:
			continue
		if not term.is_empty() and not players.any(func(p: Dictionary) -> bool: return str(p["name"]).to_lower().contains(term)):
			continue
		visible_count+=1
		if visible_count<=40:
			add_card(entry)
	count_label.text=tr2("%d groups found  ·  available parties first","Найдено групп: %d  ·  сначала доступные пати") % visible_count
	if visible_count==0:
		grid.add_child(text_label(tr2("No groups match your filters. Try later or reset filters.","Нет подходящих групп. Сбрось фильтр или попробуй позже."),14,MUTED))
	elif visible_count>40:
		count_label.text+=tr2("  ·  first 40 shown","  ·  показаны первые 40")

func acceptance_tooltip(preview: Dictionary) -> String:
	var lines: Array[String]=[tr2("Each member decides independently; everyone must accept.","Каждый участник принимает решение отдельно — согласиться должны все.")]
	for member in preview.get("members",[]):
		if not member is Dictionary: continue
		var notes: Array[String]=[]
		notes.append(tr2("ELO %d · gap %d","ELO %d · разница %d") % [int(member.get("elo",0)),int(member.get("elo_gap",0))])
		if bool(member.get("current_teammate",false)):
			notes.append(tr2("current professional teammate","текущий товарищ по команде"))
			var team_bonus := float(member.get("team_bonus",0.0))
			if team_bonus>=0.001:
				notes.append(tr2("team chemistry +%.1f pp","командная связь +%.1f п.п.") % (team_bonus*100.0))
		if bool(member.get("friend",false)):
			notes.append(tr2("friendship L%d · %d days","дружба ур. %d · %d дн.") % [int(member.get("friendship_level",1)),int(member.get("friendship_days",0))])
			var friendship_bonus := float(member.get("friendship_bonus",0.0))
			if friendship_bonus>=0.001:
				notes.append(tr2("friendship +%.1f pp","дружба +%.1f п.п.") % (friendship_bonus*100.0))
		if float(member.get("vouch",0.0))>=0.005:
			notes.append(tr2("friend's vouch +%.1f pp","поручительство друга +%.1f п.п.") % (float(member.get("vouch",0.0))*100.0))
		var shared := int(member.get("shared_games",0))
		var rivals := int(member.get("rival_games",0))
		var contact_days := int(member.get("contact_days",0))
		if shared>0: notes.append(tr2("%d games together","совместных матчей: %d") % shared)
		if rivals>0: notes.append(tr2("%d games as opponents","встреч соперниками: %d") % rivals)
		if contact_days>0: notes.append(tr2("%d days in contact","дней общения: %d") % contact_days)
		notes.append(tr2("trust %d · chemistry %d · tension %d","доверие %d · химия %d · напряжение %d") % [int(member.get("trust",40)),int(member.get("chemistry",0)),int(member.get("tension",0))])
		if bool(member.get("friend",false)):
			var history_bonus := float(member.get("history_bonus",0.0))
			var personality_bonus := float(member.get("personality_bonus",0.0))+float(member.get("sociability_bonus",0.0))
			if history_bonus>=0.001:
				notes.append(tr2("shared history +%.1f pp","общая история +%.1f п.п.") % (history_bonus*100.0))
			if absf(personality_bonus)>=0.001:
				var sign := "+" if personality_bonus>0.0 else ""
				notes.append(tr2("personality %s%.1f pp","характер %s%.1f п.п.") % [sign,personality_bonus*100.0])
		var memory := float(member.get("memory",0.0))
		if shared+rivals+contact_days>0:
			if memory>=0.16: notes.append(tr2("remembers a good game","помнит хорошую игру"))
			elif memory<=-0.16: notes.append(tr2("remembers a poor game","помнит неудачную игру"))
			else: notes.append(tr2("match memory is fading","воспоминание о матче ослабевает"))
			if int(member.get("memory_age",-1))>=0:
				notes.append(tr2("impression %d days ago","впечатление %d дн. назад") % int(member.get("memory_age",0)))
		elif not bool(member.get("friend",false)):
			notes.append(tr2("no previous contact","раньше не встречались"))
		lines.append("%s — %.1f%%\n  %s" % [str(member.get("name","NPC")),float(member.get("chance",0.0))*100.0," · ".join(PackedStringArray(notes))])
	lines.append(tr2("Your reputation: %d/100. Elo and relationships are judged separately; match memory fades over time.","Твоя репутация: %d/100. ELO и отношения оцениваются отдельно, память о матчах постепенно ослабевает.") % int(preview.get("respect",0)))
	lines.append(tr2("Overall chance is the product of every member's individual chance.","Общий шанс — произведение индивидуальных шансов всех участников."))
	return "\n".join(PackedStringArray(lines))

func add_card(entry: Dictionary) -> void:
	var panel:=PanelContainer.new()
	panel.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	panel.add_theme_stylebox_override("panel",style(PANEL,LINE,9,12))
	grid.add_child(panel)
	var body:=VBoxContainer.new()
	body.add_theme_constant_override("separation",7)
	panel.add_child(body)
	var top:=HBoxContainer.new()
	body.add_child(top)
	var title:=text_label(tr2("DUO","ДУО") if entry["ids"].size()==2 else tr2("TRIO","ТРИО"),14,ORANGE)
	title.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	top.add_child(title)
	var avg:=text_label(tr2("AVG %d ELO","СР. %d ELO") % int(entry["avg"]),15)
	top.add_child(avg)
	var players: Array=entry["players"]
	for i in range(players.size()):
		var p: Dictionary=players[i]
		var row:=HBoxContainer.new()
		row.add_theme_constant_override("separation",8)
		body.add_child(row)
		row.add_child(Art.view(Art.avatar(str(p["id"])),Vector2(36,36)))
		var info:=VBoxContainer.new()
		info.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		row.add_child(info)
		var nick:=text_label(str(p["name"]),16)
		nick.clip_text=true
		nick.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
		info.add_child(nick)
		var preferred := RoleDisplay.preferred(p)
		var role_label := text_label(preferred,12,RoleDisplay.ink(preferred))
		role_label.tooltip_text=RoleDisplay.hint(preferred,game.get("ui_language")=="ru",false)
		info.add_child(role_label)
		var sub:=tr2("Leader","Лидер") if i==0 else tr2("Member","Участник")
		if Rules.is_friend(game.get("career"),str(p["id"])):
			sub+=tr2(" · Your friend"," · Твой друг")
		info.add_child(text_label(sub,11,GREEN if i==0 else MUTED))
		var rating:=text_label("%d ELO" % int(p["elo"]),14,INK)
		rating.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
		row.add_child(rating)
	var group_trust := 0
	var group_games := 0
	var group_pairs := 0
	for i in range(players.size()):
		for j in range(i+1,players.size()):
			var pair_bond := Parties.bond(players[i],players[j])
			group_trust += int(pair_bond.get("trust",40))
			group_games += int(pair_bond.get("games",0))
			group_pairs += 1
	var average_trust := roundi(float(group_trust)/maxi(1,group_pairs))
	body.add_child(text_label(tr2("Group chemistry · avg trust %d/100 · %d pair games","Связь внутри группы · среднее доверие %d/100 · %d общих игр в парах") % [average_trust,group_games],12,MUTED))
	var preview: Dictionary=entry.get("preview",{})
	if str(entry["reason"]).is_empty():
		var chance := clampf(float(preview.get("chance",0.0)),0.0,1.0)
		var odds_color := GREEN if chance>=0.45 else (ORANGE if chance>=0.20 else MUTED)
		var odds := text_label(tr2("Overall chance to join: %.1f%%","Общий шанс вступления: %.1f%%") % (chance*100.0),13,odds_color)
		odds.tooltip_text=acceptance_tooltip(preview)
		body.add_child(odds)
		var member_odds: Array[String]=[]
		for member in preview.get("members",[]):
			if not member is Dictionary: continue
			var member_label := "%s — %.0f%%" % [str(member.get("name","NPC")),float(member.get("chance",0.0))*100.0]
			var signals: Array[String]=[]
			if bool(member.get("friend",false)):
				signals.append(tr2("friend L%d","друг ур.%d") % int(member.get("friendship_level",1)))
			if float(member.get("vouch",0.0))>=0.005:
				signals.append(tr2("vouched","есть поручительство"))
			var shared := int(member.get("shared_games",0))
			var rivals := int(member.get("rival_games",0))
			if shared>0: signals.append(tr2("%d together","вместе %d") % shared)
			if rivals>0: signals.append(tr2("%d rivals","соперники %d") % rivals)
			var memory := float(member.get("memory",0.0))
			if memory>=0.16: signals.append(tr2("good memory","хорошее впечатление"))
			elif memory<=-0.16: signals.append(tr2("bad memory","плохое впечатление"))
			if not signals.is_empty():
				member_label+=" · "+" / ".join(PackedStringArray(signals))
			member_odds.append(member_label)
		var breakdown := text_label(tr2("Responses: ","Отклик: ")+" · ".join(PackedStringArray(member_odds)),11,MUTED)
		breakdown.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
		breakdown.custom_minimum_size.y=28
		breakdown.tooltip_text=acceptance_tooltip(preview)
		body.add_child(breakdown)
	if players.size()==3:
		body.add_child(text_label(tr2("Joining makes 4 · invite a fifth to queue","После вступления — 4. Для поиска нужен пятый."),11,Color("#f1bc72")))
	var spacer:=Control.new()
	spacer.size_flags_vertical=Control.SIZE_EXPAND_FILL
	body.add_child(spacer)
	var reason:=str(entry["reason"])
	var join:=button(tr2("Request to join","Попроситься в пати") if reason.is_empty() else tr2("Unavailable","Недоступно"),request.bind(entry["ids"].duplicate()),reason.is_empty())
	join.name="PartyJoinButton"
	join.disabled=not reason.is_empty() or not game.get("party_ids").is_empty()
	if not reason.is_empty():
		var warning:=text_label(str(game.call("_t",reason)),11,Color("#f1bc72"))
		warning.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
		warning.custom_minimum_size.y=16
		body.add_child(warning)
		join.tooltip_text=str(game.call("_t",reason))
	body.add_child(join)

func request(members: Array) -> void:
	var current:=World.npc_party(game.get("career"),str(members[0]))
	if current!=members:
		status_label.text=tr2("Group changed. Pick a current party.","Состав изменился. Выбери актуальную пати.")
		reload()
		return
	game.call("_request_join_npc_party",str(members[0]))
	var result:=str(game.get("social_notice"))
	if result=="JOINED NPC PARTY":
		queue_free()
		return
	status_label.text=game.call("_t",result)
	status_label.add_theme_color_override("font_color",Color("#f1bc72"))
	reload()

func _input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		queue_free()
