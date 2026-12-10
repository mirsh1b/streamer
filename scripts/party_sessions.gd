extends RefCounted
const Rules = preload("res://scripts/faceit_rules.gd")
const Accounts = preload("res://scripts/faceit_accounts.gd")
const Activity = preload("res://scripts/npc_activity.gd")
const Dialogue = preload("res://scripts/social_dialogue.gd")
const World = preload("res://scripts/faceit_world.gd")
const Calendar = preload("res://scripts/career_calendar.gd")
const Queue = preload("res://scripts/shared_faceit_queue.gd")
const Moderation = preload("res://scripts/faceit_moderation.gd")
const Portal = preload("res://scripts/faceit_portal.gd")
const Series = preload("res://scripts/party_series.gd")

static func state(c: Dictionary) -> Dictionary:
	var social := Rules.social(c)
	if not social.get("party_sessions") is Dictionary:
		social["party_sessions"] = {"plans":{},"stacks":{}}
	var s: Dictionary = social["party_sessions"]
	for key in ["plans","stacks","requests","breaks"]:
		if not s.get(key) is Dictionary: s[key] = {}
	return s

static func eligible(c: Dictionary,id: String) -> bool:
	var s := Rules.social(c)
	var p := Accounts.owner(c,id)
	if not id in s["friends"] or Rules.is_blocked(c,id) or id in s["muted"] or p.is_empty() or p.has("retired_day") or Moderation.banned(c,id): return false
	var b := Dialogue.bond(s,id)
	return int(b["trust"])>20 and int(b["tension"])<80 and not bool(p.get("faceit_no_account",false))

# Forecast only: future matches, fatigue and commitments may change availability.
static func next_slot(c: Dictionary,id: String,window: int = 0) -> int:
	if not eligible(c,id): return -1
	var now := Dialogue.minute(c)
	var p := Accounts.owner(c,id)
	var start := (floori(float(now)/30.0)+1)*30
	for at in range(start,now+1440*3,30):
		var day := floori(float(at)/1440.0)+1
		var minute := posmod(at,1440)
		if window>0 and (day!=int(c["day"])+window-1 or minute<1080): continue
		if minute<Calendar.MORNING or minute>=Calendar.NIGHT-45: continue
		if Activity.can_play(c,p,day,minute): return at
	return -1

static func schedule(c: Dictionary,id: String,window: int = 0,requested: int = 0) -> bool:
	if not Accounts.signed_in(c) or not eligible(c,id): return false
	var session := state(c)
	var plans: Dictionary = session["plans"]
	if int(session["requests"].get(id,-1))==int(c["day"]): return false
	if plans.has(id) or plans.size()>=4: return false
	var at := next_slot(c,id,window)
	if at<0: return false
	var target := Series.capacity(c,id,at,requested) if requested>0 else 0
	if requested>0 and target<=0: return false
	var s := Rules.social(c)
	var bond := Dialogue.bond(s,id)
	var chance := clampf(0.35+float(bond["trust"])*0.007+float(bond["chemistry"])*0.002-float(bond["tension"])*0.006,0.1,0.95)
	var day := int(c["day"])
	var roll := float(posmod((id+str(day)+"/appointment").hash(),1000))/1000.0
	session["requests"][id] = day
	if roll>=chance: return false
	plans[id] = {"at":at,"expires":at+90,"notified":false,"owns_invite":false,"target":target}
	return true

static func cancel(c: Dictionary,id: String) -> void:
	var plans: Dictionary = state(c)["plans"]
	if not plans.has(id): return
	var plan: Dictionary = plans[id]
	var social := Rules.social(c)
	if bool(plan.get("owns_invite",false)) and int(social["invite_expiry"].get(id,-1))==int(plan.get("invite_day",-2)):
		social["invites"].erase(id)
		social["invite_expiry"].erase(id)
	plans.erase(id)

# Activate before the first match can start; declining removes the pending agreement.
static func resolve_plan(c: Dictionary,id: String,accepted: bool) -> void:
	var social := Rules.social(c)
	if not social.has("party_sessions"): return
	var session := state(c)
	var plan: Dictionary = session["plans"].get(id,{})
	if plan.is_empty(): return
	var now := Dialogue.minute(c)
	if not accepted or now>=int(plan["expires"]) or not eligible(c,id):
		cancel(c,id)
		return
	if now<int(plan["at"]): return
	var target := int(plan.get("target",0))
	if target>0 and not Series.active(session).has(id) and Rules.presence(c,id) in ["ONLINE","ON BREAK",Queue.STATUS] and Rules.party_reason(c,id).is_empty():
		var n := Series.start(c,session,id,target)
		if n>0: Series.say(c,id,"Давай сыграем до %d матч(а)." % n,"Let’s play up to %d game(s)." % n)
	cancel(c,id)

static func tick(c: Dictionary,party: Array) -> void:
	if not Accounts.signed_in(c): return
	var social := Rules.social(c)
	if not social.has("party_sessions") and party.is_empty(): return
	var session := state(c)
	var plans: Dictionary = session["plans"]
	var now := Dialogue.minute(c)
	Series.tick(c,session,party)
	for id in session["requests"].keys():
		if int(session["requests"][id])<int(c["day"]): session["requests"].erase(id)
	for raw in plans.keys():
		var id := str(raw)
		var plan: Dictionary = plans[id]
		if now>=int(plan["expires"]) or not eligible(c,id):
			cancel(c,id)
			continue
		if id in party:
			resolve_plan(c,id,true)
			continue
		if now<int(plan["at"]) or bool(plan["notified"]) or party.size()>=4 or social["invites"].size()>=3: continue
		if not Rules.party_accept_reason(c,id).is_empty(): continue
		var proposed := party.duplicate()
		proposed.append(id)
		if not Rules.validate_party(c,proposed).is_empty(): continue
		if not id in social["invites"]:
			social["invites"].append(id)
			social["invite_expiry"][id] = int(c["day"])+1
			plan["owns_invite"] = true
			plan["invite_day"] = int(c["day"])+1
			Series.say(c,id,"Я освободился, готов к нашей игре!","I’m free and ready for our game!")
		plan["notified"] = true
	var breaks: Dictionary = session["breaks"]
	for id in breaks.keys():
		if not id in party or not eligible(c,str(id)): breaks.erase(id)
	for raw in party:
		var id := str(raw)
		if not eligible(c,id): continue
		var status := Rules.presence(c,id,party)
		if status=="ON BREAK":
			breaks[id] = int(Activity.ledger(Accounts.owner(c,id))["until"])
		elif breaks.has(id):
			if now<=int(breaks[id])+120 and status in ["PARTY","ONLINE",Queue.STATUS] and Rules.party_reason(c,id).is_empty():
				Series.say(c,id,"Я вернулся с перерыва. Готов к следующей катке!","Back from my break. Ready for the next game!")
			breaks.erase(id)

static func break_wait_possible(c: Dictionary,party: Array) -> bool:
	var has_break := false
	for raw in party:
		var status := Rules.presence(c,str(raw),party)
		if not status in ["ON BREAK","ONLINE","PARTY",Queue.STATUS]: return false
		has_break = has_break or status=="ON BREAK"
	return has_break

static func wait_for_break(ui) -> void:
	if ui.match_busy or ui.activity_busy or ui.room_open or ui.planner_running or ui.clock_running or not break_wait_possible(ui.career,ui.party_ids): return
	ui.set_meta("party_waiting",ui.party_ids.duplicate())
	ui._toggle_clock()

static func finish_wait(ui) -> void:
	if not ui.has_meta("party_waiting"): return
	if not ui.clock_running or ui.get_meta("party_waiting")!=ui.party_ids or not break_wait_possible(ui.career,ui.party_ids):
		ui.remove_meta("party_waiting")
		if ui.clock_running: ui._pause_clock()

static func save_stack(c: Dictionary,title: String,members: Array) -> bool:
	var name := title.strip_edges()
	if name.length()<2 or name.length()>24 or members.is_empty() or members.size()>4: return false
	var stacks: Dictionary = state(c)["stacks"]
	if stacks.size()>=5 and not stacks.has(name): return false
	var owners := {}
	for raw in members:
		var id := str(raw)
		var owner := Accounts.owner_id(id)
		if owners.has(owner) or not eligible(c,id): return false
		owners[owner]=true
	if stacks.has(name): return false
	for existing in stacks.values():
		if same_members(existing["members"],members): return false
	stacks[name]={"members":members.duplicate(),"matches":0,"wins":0,"last_day":0}
	return true

static func same_members(a: Array,b: Array) -> bool:
	if a.size()!=b.size(): return false
	for id in a:
		if not id in b: return false
	return true

static func record_match(c: Dictionary,party: Array,won: bool) -> void:
	if not Rules.social(c).has("party_sessions"): return
	var session := state(c)
	Series.record(session,party)
	for stack in session["stacks"].values():
		if same_members(stack["members"],party):
			stack["matches"] = int(stack["matches"])+1
			stack["wins"] = int(stack["wins"])+int(won)
			stack["last_day"] = int(c["day"])

static func invite_stack(c: Dictionary,name: String,party: Array) -> int:
	if not Accounts.signed_in(c): return 0
	var stack: Dictionary = state(c)["stacks"].get(name,{})
	var joined := 0
	for raw in stack.get("members",[]):
		var id := str(raw)
		if id in party or party.size()>=4 or not eligible(c,id): continue
		var proposed := party.duplicate()
		proposed.append(id)
		if not Rules.validate_party(c,proposed).is_empty() or not Rules.party_invite_reason(c,id).is_empty(): continue
		if Rules.request_party(c,id,true,false)!="PARTY INVITATION ACCEPTED": continue
		Queue.leave(c,id,Dialogue.minute(c))
		party.append(id)
		joined+=1
	return joined

static func candidates(c: Dictionary,query: String,role: String,availability: String = "ANY") -> Array:
	var result: Array = []
	var q := query.strip_edges().to_lower()
	var social := Rules.social(c)
	var elo := int(c.get("elo",650))
	var gap := Rules.party_gap(c)
	var live := Rules.live_owners(c) if availability=="ONLINE" else {}
	for p in c.get("faceit_players",[]):
		var id := str(p.get("id",""))
		var diff := absi(int(p.get("elo",650))-elo)
		if id in social["blocked"] or id in social["muted"] or Moderation.banned(c,id) or bool(p.get("faceit_no_account",false)) or p.has("retired_day") or diff>gap: continue
		var nickname := str(p.get("faceit_name",p.get("name",id)))
		if not q.is_empty() and not nickname.to_lower().contains(q): continue
		if role!="ANY" and str(p.get("preferred_role",""))!=role: continue
		if availability=="ONLINE" and Rules.presence(c,id,[],live) not in ["ONLINE",Queue.STATUS]: continue
		if availability in ["MORNING","DAY","NIGHT"] and Activity.chronotype(p)!=availability: continue
		result.append({"id":id,"name":nickname,"elo":int(p.get("elo",650)),"role":str(p.get("preferred_role","")),"score":diff-100*int(id in social["friends"])-mini(80,int(social["shared_matches"].get(id,{}).get("played",0))*10)})
	result.sort_custom(func(a,b): return int(a["score"])<int(b["score"]) if a["score"]!=b["score"] else str(a["id"])<str(b["id"]))
	return result.slice(0,20)

static func start_now(c: Dictionary,id: String,party: Array,requested: int) -> bool:
	if not Accounts.signed_in(c) or not id in party or not eligible(c,id): return false
	var s := state(c)
	if Series.active(s).has(id) or s["plans"].has(id) or int(s["requests"].get(id,-1))==int(c["day"]): return false
	if Rules.presence(c,id,party) not in ["PARTY","ONLINE","ON BREAK",Queue.STATUS] or not Rules.party_reason(c,id).is_empty(): return false
	if Series.capacity(c,id,Dialogue.minute(c),requested)<=0: return false
	var bond := Dialogue.bond(Rules.social(c),id)
	var day := int(c["day"])
	var chance := clampf(0.35+float(bond["trust"])*0.007+float(bond["chemistry"])*0.002-float(bond["tension"])*0.006,0.1,0.95)
	s["requests"][id] = day
	if float(posmod((id+str(day)+"/appointment").hash(),1000))/1000.0>=chance: return false
	var n := Series.start(c,s,id,requested)
	if n<=0: return false
	Series.say(c,id,"Договорились, сыграем до %d матч(а), если ничего не помешает." % n,"Agreed, up to %d game(s) if nothing comes up." % n)
	return true

static func refusal(ui,id: String,window: int) -> String:
	var c: Dictionary = ui.career
	var reason := Rules.party_invite_reason(c,id)
	var detail := Rules.presence_detail(c,id,Rules.presence(c,id))
	var next := next_slot(c,id,window)
	var alternative := next_slot(c,id) if next<0 and window>0 else next
	var text: String = ui._t(reason)+(" · "+detail if not detail.is_empty() else "") if not reason.is_empty() else Portal.words(ui,"Could not agree on the requested session","Не удалось договориться на выбранное время")
	if alternative>=0:
		text += " · "+Portal.words(ui,"Possible next window: ","Возможное окно: ")+time_text(alternative)
	else:
		text += " · "+Portal.words(ui,"No predicted opening in the next 3 days","Нет прогнозируемого окна в ближайшие 3 дня")
	return text

static func time_text(at: int) -> String:
	return "%s %s" % [Calendar.date_text(floori(float(at)/1440.0)+1),Calendar.clock_text(posmod(at,1440))]

static func button(ui,parent: Control,title: String,callback: Callable,disabled: bool = false) -> Button:
	var b: Button = ui._button(title,callback,false)
	b.disabled = disabled
	parent.add_child(b)
	return b

static func panel(ui,parent: Control,accent: bool = false) -> VBoxContainer:
	var content := Portal.panel(ui,parent)
	var frame := content.get_parent().get_parent() as PanelContainer
	frame.add_theme_stylebox_override("panel",ui._make_style(Color("#22262d") if accent else Color("#191c21"),Color("#a65026") if accent else Color("#343a43"),8))
	return content

static func heading(ui,parent: Control,title: String,sub: String) -> void:
	Portal.line(ui,parent,title,20,Portal.WHITE,true)
	Portal.line(ui,parent,sub,12,Color("#a6b0bd"))

static func metric(ui,parent: Control,value: String,title: String) -> void:
	var tile := panel(ui,parent)
	Portal.line(ui,tile,value,23,Portal.WHITE,true)
	Portal.line(ui,tile,title,11,Color("#a6b0bd"))

static func player_row(ui,parent: Control,id: String,p: Dictionary,status: String) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation",10)
	parent.add_child(row)
	var identity := VBoxContainer.new()
	identity.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	identity.add_theme_constant_override("separation",2)
	row.add_child(identity)
	var profile: Button = ui._profile_button(id,str(p.get("faceit_name",p.get("name",id))),40,100)
	profile.add_theme_font_size_override("font_size",16)
	identity.add_child(profile)
	var detail := Rules.presence_detail(ui.career,id,status)
	var tint := Color("#83d6a5") if status in ["ONLINE","PARTY",Queue.STATUS] else Color("#ffb56e") if status in ["ON BREAK","IN MATCH"] else Color("#a6b0bd")
	Portal.line(ui,identity,"● "+ui._t(status)+(" · "+detail if not detail.is_empty() else ""),12,tint,true)
	var rank := VBoxContainer.new()
	rank.add_theme_constant_override("separation",1)
	row.add_child(rank)
	var rating := HBoxContainer.new()
	rank.add_child(rating)
	var elo := int(p.get("elo",0))
	rating.add_child(Portal.LevelBadge.make(elo,ui.ui_language=="ru",32))
	Portal.line(ui,rating,"%d ELO" % elo,15,Portal.WHITE,true)
	Portal.line(ui,rank,str(p.get("preferred_role","")),11,Color("#a6b0bd"),true)

static func series_progress(ui,parent: Control,entry: Dictionary) -> void:
	var progress := ProgressBar.new()
	progress.show_percentage = false
	progress.max_value = maxi(1,int(entry["target"]))
	progress.value = int(entry["played"])
	progress.custom_minimum_size.y = 7
	progress.add_theme_stylebox_override("background",ui._make_style(Color("#353c45"),Color("#353c45"),3))
	progress.add_theme_stylebox_override("fill",ui._make_style(Portal.ORANGE,Portal.ORANGE,3))
	parent.add_child(progress)

static func build(ui,parent: Control) -> void:
	var s := state(ui.career)
	var busy: bool = ui.match_busy or ui.activity_busy or ui.room_open or ui.planner_running or ui.clock_running
	var social := Rules.social(ui.career)
	var hero := panel(ui,parent,true)
	var overview: BoxContainer = HBoxContainer.new() if ui.page_scroll.size.x>=1180 else VBoxContainer.new()
	overview.add_theme_constant_override("separation",12)
	hero.add_child(overview)
	var introduction := VBoxContainer.new()
	introduction.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	overview.add_child(introduction)
	Portal.line(ui,introduction,"FACEIT  /  PARTY HUB",11,Portal.ORANGE,true)
	heading(ui,introduction,Portal.words(ui,"Find your next teammate","Центр напарников"),Portal.words(ui,"Plan a session, play together and build a lasting roster.","Планируйте совместные игры, развивайте сыгранность и собирайте свой состав."))
	var metrics := HFlowContainer.new()
	metrics.add_theme_constant_override("h_separation",8)
	metrics.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	metrics.size_flags_stretch_ratio = 1.65
	overview.add_child(metrics)
	metric(ui,metrics,"%d / 5" % (ui.party_ids.size()+1),Portal.words(ui,"Party players","Игроков в группе"))
	metric(ui,metrics,str(s.get("series",{}).size()),Portal.words(ui,"Active sessions","Активные серии"))
	metric(ui,metrics,str(s["plans"].size()),Portal.words(ui,"Upcoming sessions","Договорённости"))
	metric(ui,metrics,"%d / 5" % s["stacks"].size(),Portal.words(ui,"Saved stacks","Сохранённые стаки"))
	var columns: BoxContainer = HBoxContainer.new() if ui.page_scroll.size.x>=920 else VBoxContainer.new()
	columns.add_theme_constant_override("separation",10)
	parent.add_child(columns)
	var sessions := panel(ui,columns)
	if columns is HBoxContainer: (sessions.get_parent().get_parent() as Control).size_flags_stretch_ratio = 1.35
	heading(ui,sessions,Portal.words(ui,"Your teammates","Ваши напарники"),Portal.words(ui,"Choose a time and session length, then ask a friend.","Выберите время и число матчей, затем предложите игру другу."))
	var right := VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.add_theme_constant_override("separation",10)
	columns.add_child(right)
	var stacks := panel(ui,right)
	heading(ui,stacks,Portal.words(ui,"Saved rosters","Постоянные стаки"),Portal.words(ui,"Bring back familiar teammates.","Сохраняйте сыгранные составы и собирайте их снова."))
	var discovery := panel(ui,right)
	heading(ui,discovery,Portal.words(ui,"Discover players","Поиск напарников"),Portal.words(ui,"Find people with compatible Elo and schedules.","Найдите игроков с подходящим ELO и расписанием."))
	var options := HFlowContainer.new()
	options.add_theme_constant_override("h_separation",8)
	sessions.add_child(options)
	var window := OptionButton.new()
	for value in [Portal.words(ui,"Next available","Ближайшее свободное время"),Portal.words(ui,"Tonight","Сегодня вечером"),Portal.words(ui,"Tomorrow evening","Завтра вечером")]: window.add_item(value)
	window.custom_minimum_size.y = 36
	options.add_child(window)
	var amount := OptionButton.new()
	amount.name = "PartySeriesAmount"
	for n in range(1,5): amount.add_item(Portal.words(ui,"Up to %d games","До %d матчей") % n)
	amount.selected = 1
	amount.custom_minimum_size.y = 36
	options.add_child(amount)
	if not ui.social_notice.is_empty(): Portal.line(ui,sessions,ui.social_notice,12,Portal.ORANGE)
	var friends: Array = Rules.social(ui.career)["friends"].duplicate()
	friends.sort_custom(func(a,b):
		var left := 4*int(ui.party_ids.has(a))+2*int(s["plans"].has(a))
		var right_score := 4*int(ui.party_ids.has(b))+2*int(s["plans"].has(b))
		return left>right_score if left!=right_score else str(a)<str(b))
	var shown := 0
	for raw in friends:
		var id := str(raw)
		if not eligible(ui.career,id): continue
		var p := World.profile(ui.career,id)
		var status := Rules.presence(ui.career,id,ui.party_ids)
		shown += 1
		var entry := panel(ui,sessions,id in ui.party_ids or s["plans"].has(id))
		player_row(ui,entry,id,p,status)
		var history: Dictionary = social["shared_matches"].get(id,{})
		var played := int(history.get("played",0))
		var wins := int(history.get("wins",0))
		var bond := Dialogue.friendship(ui.career,social,id)
		Portal.line(ui,entry,Portal.words(ui,"%d shared games  ·  %d%% wins  ·  Friendship %d/4","%d совместных игр  ·  %d%% побед  ·  Дружба %d/4") % [played,roundi(100.0*wins/maxi(1,played)),int(bond["level"])],12,Color("#a6b0bd"))
		var series_text := Series.summary(s,id,ui.ui_language)
		if not series_text.is_empty():
			Portal.line(ui,entry,series_text,13,Portal.ORANGE,true)
			series_progress(ui,entry,s["series"][id])
		elif s["plans"].has(id):
			var plan: Dictionary = s["plans"][id]
			Portal.line(ui,entry,"Договорились: "+time_text(int(plan["at"]))+(" · до %d игр" % int(plan["target"]) if int(plan.get("target",0))>0 else ""),13,Portal.WHITE,true)
			button(ui,entry,"Отменить",func(): cancel(ui.career,id); ui._save_faceit_social(),busy)
		else:
			button(ui,entry,Portal.words(ui,"Agree on games now","Согласовать серию сейчас") if id in ui.party_ids else Portal.words(ui,"Schedule a session","Договориться о следующей игре"),func():
				var ok := start_now(ui.career,id,ui.party_ids,amount.selected+1) if id in ui.party_ids else schedule(ui.career,id,window.selected,amount.selected+1)
				ui.social_notice = Portal.words(ui,"Session agreed, subject to availability","Договорились, с учётом реальной доступности") if ok else refusal(ui,id,window.selected)
				ui._save_faceit_social(),busy or int(s["requests"].get(id,-1))==int(ui.career["day"]))
	if shown==0: Portal.line(ui,sessions,Portal.words(ui,"No eligible friends yet. Use discovery to meet players.","Пока нет доступных друзей. Найдите новых игроков через поиск."),13,Portal.MUTED)
	Portal.line(ui,sessions,Portal.words(ui,"Appointments are forecasts, not guarantees. NPCs retain their own commitments.","Время встречи — прогноз. NPC сохраняют свои дела, тренировки и отдых."),11,Portal.MUTED)
	if s["stacks"].is_empty(): Portal.line(ui,stacks,Portal.words(ui,"No saved roster yet. Save your current party below.","Пока нет сохранённых составов. Сохраните текущую группу ниже."),12,Portal.MUTED)
	var title := LineEdit.new()
	title.placeholder_text = "Название текущего состава"
	title.max_length = 24
	title.name = "PartyStackName"
	stacks.add_child(title)
	button(ui,stacks,"Сохранить текущий состав",func():
		ui.social_notice = "Состав сохранён" if save_stack(ui.career,title.text,ui.party_ids) else "Нужны друзья в пати, уникальное название и состав (до 5 стаков)"
		ui._save_faceit_social(),busy or ui.party_ids.is_empty())
	for raw in s["stacks"].keys():
		var name := str(raw)
		var entry := panel(ui,stacks,true)
		var stack: Dictionary = s["stacks"][name]
		Portal.line(ui,entry,name,17,Portal.WHITE,true)
		Portal.line(ui,entry,Portal.words(ui,"%d games · %d wins","%d игр · %d побед") % [stack["matches"],stack["wins"]],12,Portal.MUTED)
		var row := HFlowContainer.new()
		entry.add_child(row)
		for member in stack["members"]:
			var id := str(member)
			var p := World.profile(ui.career,id)
			button(ui,row,str(p.get("name",id))+" · "+ui._t(Rules.presence(ui.career,id,ui.party_ids)),ui._toggle_party.bind(true,id),busy or id in ui.party_ids or ui.party_ids.size()>=4 or not Rules.party_invite_reason(ui.career,id).is_empty())
		button(ui,entry,"Собрать стак",func():
			ui.social_notice = "Присоединились: %d. Остальные недоступны или отказались." % invite_stack(ui.career,name,ui.party_ids)
			ui._save_faceit_social(),busy)
		button(ui,entry,"Удалить",func(): s["stacks"].erase(name); ui._save_faceit_social(),busy)
	
	var search := LineEdit.new()
	search.placeholder_text = "Никнейм (необязательно)"
	search.name = "PartnerSearch"
	discovery.add_child(search)
	var role := OptionButton.new()
	for value in ["Любая роль","ENTRY","RIFLER","AWP","SUPPORT","IGL"]: role.add_item(value)
	discovery.add_child(role)
	var availability := OptionButton.new()
	for value in ["Любое расписание","В сети сейчас","Утренние игроки","Дневные игроки","Ночные игроки"]: availability.add_item(value)
	discovery.add_child(availability)
	var results := VBoxContainer.new()
	button(ui,discovery,"Найти игроков",func():
		for child in results.get_children(): results.remove_child(child); child.queue_free()
		for p in candidates(ui.career,search.text,"ANY" if role.selected==0 else role.get_item_text(role.selected),["ANY","ONLINE","MORNING","DAY","NIGHT"][availability.selected]):
			var id := str(p["id"])
			var result_card := panel(ui,results)
			player_row(ui,result_card,id,World.profile(ui.career,id),Rules.presence(ui.career,id))
		if results.get_child_count()==0: Portal.line(ui,results,"Никого не найдено",12,Portal.MUTED),busy)
	discovery.add_child(results)
	results.name = "PartnerSearchResults"
