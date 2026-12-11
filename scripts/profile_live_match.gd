extends RefCounted

# Public account route, not a person/owner search. Never reveal a hidden alt
# through the main account's presence, or substitute a different current match.
const Session = preload("res://scripts/identity_match_session.gd")
const Roster = preload("res://scripts/roster_lookup.gd")
const Accounts = preload("res://scripts/faceit_accounts.gd")
const PIN := "profile_live_pin"

static func _current_person(c: Dictionary, id: String) -> Dictionary:
	if not id.begins_with("npc_"): return {}
	var roster: Variant=c.get("faceit_players",[])
	if not roster is Array: return {}
	var owner := Accounts.owner_id(id)
	var person := Roster.active(roster,owner)
	if person.is_empty() or person.has("retired_day") or bool(person.get("faceit_no_account",false)): return {}
	if id!=owner:
		var account := Session._dict(Session._dict(Session._dict(c.get("faceit_accounts")).get("npc")).get(id))
		if account.is_empty() or account.get("owner")!=owner: return {}
	return person

static func _contains(c: Dictionary, game: Dictionary, id: String, person: Dictionary) -> bool:
	var lobby := Session._dict(game.get("lobby"))
	var count := 0
	for side in ["ours","theirs"]:
		var team: Variant=lobby.get(side)
		if not team is Array: return false
		for member in team:
			if member is Dictionary and member.get("id")==id: count+=1
	return count==1 and Session.matches_npc(c,lobby,id,person)

# Read-only; no engine initialization, queue entry, clock or save mutation.
static func find(c: Dictionary, id: String, match_id: String = "") -> Dictionary:
	var person := _current_person(c,id)
	if person.is_empty(): return {}
	var state := Session._dict(c.get("live_faceit"))
	var found := {}
	var ids := {}
	for key in ["active","recent"]:
		var games: Variant=state.get(key,[])
		if not games is Array: continue
		for game in games:
			if not game is Dictionary or not game.get("id") is String or game["id"].is_empty(): continue
			ids[game["id"]]=int(ids.get(game["id"],0))+1
			if match_id.is_empty() and key=="recent": continue
			if not match_id.is_empty() and game["id"]!=match_id: continue
			if key=="active" and bool(game.get("finished",false)): continue
			if key=="recent" and not bool(game.get("finished",false)): continue
			if not _contains(c,game,id,person): continue
			if not found.is_empty(): return {} # ambiguous duplicate room
			found={"id":game["id"],"recent":key=="recent"}
	return found if not found.is_empty() and ids[found["id"]]==1 else {}

static func allowed(ui) -> bool:
	return not (ui.match_busy or ui.activity_busy or ui.planner_running or ui.role_selecting or ui.dm_waiting or ui.room_open or ui.faceit_login_required) and Accounts.signed_in(ui.career)

# A stable room ticket excludes scores/rounds, which evolve while watching.
# A reused serial with another seed or starting lobby is not the same room.
static func ticket(game: Dictionary) -> String:
	var lobby := Session._dict(game.get("lobby"))
	var stamp := Session._dict(lobby.get(Session.KEY))
	var teams := [[],[]]
	for side in range(2):
		var members: Variant=lobby.get("ours" if side==0 else "theirs",[])
		if not members is Array: return ""
		for member in members:
			var id := str(Session._dict(member).get("id",""))
			teams[side].append([id,Session._dict(stamp.get(id)).get("account_uid","")])
	return JSON.stringify([game.get("id"),game.get("seed"),game.get("started_at",-1),lobby.get("map"),teams]).sha256_text()

static func room(c: Dictionary, match_id: String) -> Dictionary:
	var state := Session._dict(c.get("live_faceit"))
	var found := {}
	for key in ["active","recent"]:
		var games: Variant=state.get(key,[])
		if not games is Array: continue
		for game in games:
			if not game is Dictionary or game.get("id")!=match_id: continue
			if not found.is_empty(): return {}
			found=game
	return found

static func clear_pin(ui) -> void:
	if ui.has_meta(PIN): ui.remove_meta(PIN)

static func pinned(ui) -> Dictionary:
	return Session._dict(ui.get_meta(PIN,{}))

static func pinned_game(ui) -> Dictionary:
	var pin := pinned(ui)
	if pin.is_empty(): return {}
	var game := room(ui.career,str(pin.get("id","")))
	return game if not game.is_empty() and ticket(game)==pin.get("ticket") else {}

static func select(ui,games: Array) -> Dictionary:
	if not pinned(ui).is_empty(): return pinned_game(ui)
	var selected: Dictionary=ui.live_world.find_game(ui.career,ui.live_watch) if not str(ui.live_watch).is_empty() else {}
	return games[0] if selected.is_empty() and not games.is_empty() else selected

# Read cached engine state only: opening a profile never creates/replays an engine.
static func preview(ui,game: Dictionary,id: String) -> String:
	var map_name := str(Session._dict(game.get("lobby")).get("map",""))
	var rounds := maxi(0,int(game.get("rounds",0)))
	var score := "0:0" if rounds==0 else ("%d р." if ui.ui_language=="ru" else "%d rnd")%rounds
	var engine: Variant=ui.live_world.simulators.get(str(game.get("id","")))
	if engine!=null:
		var r: Dictionary=engine.result
		if r.has("our_score") and r.has("enemy_score") and r.get("rounds",[]).size()==rounds:
			var own := false
			for p in game["lobby"].get("ours",[]):
				if p.get("id")==id: own=true; break
			score="%d:%d"%[r["our_score"] if own else r["enemy_score"],r["enemy_score"] if own else r["our_score"]]
	return "● LIVE · "+map_name+" · "+score

static func open(ui,id: String, match_id: String, expected_ticket: String = "") -> bool:
	if not allowed(ui) or ui.active_page!="PROFILE" or ui.profile_id!=id: return false
	var target := find(ui.career,id,match_id)
	if target.is_empty(): return false
	var game := room(ui.career,match_id)
	if game.is_empty() or (not expected_ticket.is_empty() and ticket(game)!=expected_ticket): return false
	var nickname := id
	for member in game["lobby"]["ours"]+game["lobby"]["theirs"]:
		if member.get("id")==id: nickname=str(member.get("name",id)); break
	ui.set_meta(PIN,{"id":match_id,"ticket":ticket(game),"player":id,"name":nickname})
	# The real LIVE center keeps watching this ID as rounds advance. Clear
	# unrelated list filters and locate the matching card's actual page.
	ui.live_filter="RECENT" if target["recent"] else "ALL"
	ui.set_meta("live_map_filter","ALL")
	ui.set_meta("live_elo_filter",0)
	var games: Array=ui.live_world.feed(ui.career,"RECENT") if target["recent"] else ui.live_world.all_games(ui.career)
	var page := 0
	for i in range(games.size()):
		if games[i].get("id")==target["id"]:
			page=floori(float(i)/4.0)
			break
	ui.set_meta("live_list_page",page)
	ui.remove_meta("live_inspected_match")
	ui.remove_meta("live_inspected_round")
	ui._watch_live(target["id"])
	var success: bool=ui.active_page=="LIVE" and ui.live_watch==target["id"]
	if not success: clear_pin(ui)
	return success

static func add_button(ui,parent: Control,id: String) -> Button:
	var target := find(ui.career,id)
	if target.is_empty(): return null
	var ru: bool=ui.ui_language=="ru"
	var game := room(ui.career,target["id"])
	if game.is_empty(): return null
	var expected := ticket(game)
	var caption := preview(ui,game,id)+("  › СМОТРЕТЬ" if ru else "  › WATCH")
	var button: Button=ui._button(caption,func():
		if not open(ui,id,target["id"],expected) and allowed(ui) and ui.active_page=="PROFILE" and ui.profile_id==id:
			ui._show_page("PROFILE"),true)
	button.text=caption
	button.name="ProfileWatchLive"
	button.tooltip_text="Открыть текущий матч этого аккаунта в LIVE-центре" if ru else "Watch this account's current match in the LIVE center"
	button.disabled=not allowed(ui)
	button.add_theme_font_size_override("font_size",12)
	fit_caption(button)
	parent.add_child(button)
	return button

static func fit_caption(button: Button) -> void:
	var font := button.get_theme_font("font")
	var width := font.get_string_size(button.text,HORIZONTAL_ALIGNMENT_LEFT,-1,button.get_theme_font_size("font_size")).x
	button.custom_minimum_size.x=maxf(button.custom_minimum_size.x,ceilf(width+24.0))
	button.text_overrun_behavior=TextServer.OVERRUN_NO_TRIMMING

# The pin is a UI session only. Explicit exit returns to the ordinary feed.
static func release(ui) -> void:
	clear_pin(ui)
	ui.live_watch=""
	ui.live_filter="ALL"
	ui.set_meta("live_map_filter","ALL")
	ui.set_meta("live_elo_filter",0)
	ui.set_meta("live_list_page",0)
	ui._show_page("LIVE")

static func add_banner(ui,parent: Control,selected: Dictionary) -> Control:
	var pin := pinned(ui)
	if pin.is_empty(): return null
	var ru: bool=ui.ui_language=="ru"
	var final := not selected.is_empty() and bool(selected.get("finished",false))
	var accent := Color("#96a9bf") if final or selected.is_empty() else Color("#ff9357")
	var panel := PanelContainer.new()
	panel.name="ProfileLivePinnedBanner"
	panel.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	var style := StyleBoxFlat.new()
	style.bg_color=Color("#172333")
	style.border_color=accent.darkened(0.35)
	style.set_border_width_all(1)
	style.border_width_left=3
	style.set_corner_radius_all(7)
	style.content_margin_left=12
	style.content_margin_right=12
	style.content_margin_top=8
	style.content_margin_bottom=8
	panel.add_theme_stylebox_override("panel",style)
	parent.add_child(panel)
	var flow := HFlowContainer.new()
	flow.add_theme_constant_override("h_separation",10)
	flow.add_theme_constant_override("v_separation",5)
	panel.add_child(flow)
	var status := ("МАТЧ НЕДОСТУПЕН" if ru else "MATCH UNAVAILABLE") if selected.is_empty() else (("МАТЧ ЗАВЕРШЁН" if ru else "MATCH FINISHED") if final else ("● НАБЛЮДЕНИЕ" if ru else "● SPECTATING"))
	var label: Label=ui._label(status,12,accent,true)
	label.name="ProfileLivePinStatus"
	label.size_flags_vertical=Control.SIZE_SHRINK_CENTER
	flow.add_child(label)
	var name_label: Label=ui._label(str(pin.get("name","")),16,Color("#eff4fb"),true)
	name_label.size_flags_vertical=Control.SIZE_SHRINK_CENTER
	flow.add_child(name_label)
	if selected.is_empty():
		var note: Label=ui._label("Запись больше не доступна. Другой матч не будет открыт автоматически." if ru else "This recording is no longer available. No other match will open automatically.",12,Color("#acbacb"),false)
		flow.add_child(note)
	var back: Button=ui._button("‹ К ПРОФИЛЮ" if ru else "‹ PROFILE",func(): ui._open_profile(str(pin.get("player","")),"FACEIT"),false)
	back.name="ProfileLiveBack"
	back.disabled=not allowed(ui) or _current_person(ui.career,str(pin.get("player",""))).is_empty()
	fit_caption(back)
	flow.add_child(back)
	var exit: Button=ui._button("ВСЕ МАТЧИ" if ru else "ALL MATCHES",release.bind(ui),false)
	exit.name="ProfileLiveRelease"
	fit_caption(exit)
	flow.add_child(exit)
	return panel
