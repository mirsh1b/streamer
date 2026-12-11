extends RefCounted

# Public account route, not a person/owner search. Never reveal a hidden alt
# through the main account's presence, or substitute a different current match.
const Session = preload("res://scripts/identity_match_session.gd")
const Roster = preload("res://scripts/roster_lookup.gd")
const Accounts = preload("res://scripts/faceit_accounts.gd")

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

static func open(ui,id: String, match_id: String) -> bool:
	if not allowed(ui) or ui.active_page!="PROFILE" or ui.profile_id!=id: return false
	var target := find(ui.career,id,match_id)
	if target.is_empty(): return false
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
	return ui.active_page=="LIVE" and ui.live_watch==target["id"]

static func add_button(ui,parent: Control,id: String) -> Button:
	var target := find(ui.career,id)
	if target.is_empty(): return null
	var ru: bool=ui.ui_language=="ru"
	var caption := "▶ ПЕРЕЙТИ В МАТЧ" if ru else "▶ WATCH MATCH"
	var button: Button=ui._button(caption,func():
		if not open(ui,id,target["id"]) and allowed(ui) and ui.active_page=="PROFILE" and ui.profile_id==id:
			ui._show_page("PROFILE"),true)
	button.text=caption
	button.name="ProfileWatchLive"
	button.tooltip_text="Открыть текущий матч этого аккаунта в LIVE-центре" if ru else "Watch this account's current match in the LIVE center"
	button.disabled=not allowed(ui)
	parent.add_child(button)
	return button
