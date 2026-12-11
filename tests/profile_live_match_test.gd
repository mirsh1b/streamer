extends SceneTree

# Small read-only route test with actual match/lobby services. No career soak.
var checks := 0
var failures := 0
func check(ok: bool, label: String) -> void:
	checks+=1
	if not ok:
		failures+=1
		printerr("FAIL: ",label)

class TestUI extends Node:
	var career: Dictionary
	var live_world: Variant
	var match_busy := false
	var activity_busy := false
	var planner_running := false
	var role_selecting := false
	var dm_waiting := false
	var room_open := false
	var faceit_login_required := false
	var active_page := "PROFILE"
	var profile_id := "npc_1200"
	var live_filter := "FOLLOWING"
	var live_watch := ""
	var ui_language := "ru"
	var calls := 0
	func _watch_live(id: String) -> void:
		if live_world.find_game(career,id).is_empty(): return
		calls+=1
		live_watch=id
		active_page="LIVE"
	func _show_page(id: String) -> void: active_page=id
	func _button(caption: String,cb: Callable,_accent: bool) -> Button:
		var button:=Button.new()
		button.text=caption
		button.pressed.connect(cb)
		return button

func _initialize() -> void: call_deferred("_run")
func _run() -> void:
	var Watch: Script
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--watch-source="):
			var s:=GDScript.new()
			s.source_code=FileAccess.get_file_as_string(arg.trim_prefix("--watch-source="))
			if s.reload()!=OK or not s.can_instantiate(): printerr("FAIL: candidate compile"); quit(1); return
			Watch=s
	if Watch==null: Watch=load("res://scripts/profile_live_match.gd")
	var Data: Script=load("res://scripts/game_data.gd")
	var Schema: Script=load("res://scripts/save_schema.gd")
	var Accounts: Script=load("res://scripts/faceit_accounts.gd")
	var Batch: Script=load("res://scripts/npc_match_batch.gd")
	var Live: Script=load("res://scripts/live_faceit.gd")
	var c: Dictionary=Data.call("fresh_career")
	c["player_name"]="WatchQA"
	c["day"]=21
	c["faceit_players"]=[]
	for i in range(1200,1260):
		var id := "npc_%04d"%i
		c["faceit_players"].append({"id":id,"name":"QA_%d"%i,"elo":650+i-1200,"matches":0,"history":[],"skill":35.0,"career_life":{"club":""}})
	c=Schema.call("normalize",c)
	Accounts.call("state",c)
	var people: Array=c["faceit_players"]
	var live=Live.new()
	var state: Dictionary=live.state(c)
	for i in range(6):
		var job: Dictionary=Batch.call("job",people.slice(i*10,i*10+5),people.slice(i*10+5,i*10+10),"MIRAGE",12345+i,c)
		job["lobby"]["map"]="MIRAGE"
		state["active"].append({"id":str(i+1),"seed":job["seed"],"rounds":0,"lobby":job["lobby"],"finished":false})
	var ui:=TestUI.new()
	root.add_child(ui)
	ui.career=c
	ui.live_world=live
	var first: Dictionary=state["active"][0]
	var ticket: String=Watch.call("ticket",first)
	check(Watch.call("preview",ui,first,"npc_1200")=="● LIVE · MIRAGE · 0:0" and live.simulators.is_empty(),"zero score preview without engine creation")
	var sim=live.engine(first)
	sim.play_round()
	first["rounds"]=sim.result["rounds"].size()
	var expected_score: String="%d:%d"%[sim.result["our_score"],sim.result["enemy_score"]]
	check(Watch.call("preview",ui,first,"npc_1200").ends_with(expected_score),"preview actual cached engine score")
	check(Watch.call("ticket",first)==ticket,"advancing rounds does not change room ticket")
	live.simulators.clear()
	check(Watch.call("preview",ui,first,"npc_1200").ends_with("%d р."%first["rounds"]) and live.simulators.is_empty(),"uncached room shows round count without replay")
	var before:=c.duplicate(true)
	check(Watch.call("find",c,"npc_1200")=={"id":"1","recent":false},"actual account in actual lobby")
	check(Watch.call("find",c,"npc_1205").get("id")=="1","opponent side resolves")
	check(Watch.call("find",c,"npc_9999").is_empty(),"unknown player cannot watch")
	check(Watch.call("find",c,"npc_alt_1200_1").is_empty(),"hidden or nonexistent alt not disclosed")
	check(Watch.call("find",c,"npc_1200","2").is_empty(),"wrong game never selected")
	check(c==before,"lookup is read-only")
	var saved_uid: Variant=people[0].get("faceit_account_uid")
	people[0]["faceit_account_uid"]="replacement_uid"
	check(Watch.call("find",c,"npc_1200").is_empty(),"replaced account cannot watch old slot match")
	if saved_uid==null: people[0].erase("faceit_account_uid")
	else: people[0]["faceit_account_uid"]=saved_uid
	var collision: Dictionary=state["active"][1].duplicate(true)
	collision["id"]="1"
	state["recent"].append(collision)
	check(Watch.call("find",c,"npc_1200").is_empty(),"duplicate room ID rejected even for different participants")
	state["recent"].clear()
	var duplicate: Dictionary=state["active"][0].duplicate(true)
	duplicate["id"]="duplicate"
	state["active"].append(duplicate)
	check(Watch.call("find",c,"npc_1200").is_empty(),"ambiguous active rooms rejected")
	state["active"].pop_back()
	var box:=HBoxContainer.new()
	ui.add_child(box)
	ui.set_meta("live_map_filter","NUKE")
	ui.set_meta("live_elo_filter",250)
	ui.set_meta("live_inspected_match","2")
	ui.set_meta("live_inspected_round",9)
	var button: Button=Watch.call("add_button",ui,box,"npc_1200")
	if not is_instance_valid(button): printerr("FAIL: missing button"); quit(1); return
	check(button.name=="ProfileWatchLive" and button.text.contains("СМОТРЕТЬ") and not button.disabled,"actual localized enabled control")
	button.pressed.emit()
	check(ui.active_page=="LIVE" and ui.live_watch=="1" and ui.calls==1,"button selects exact live room")
	check(ui.live_filter=="ALL" and ui.get_meta("live_map_filter")=="ALL" and ui.get_meta("live_elo_filter")==0,"old filters reset")
	check(ui.get_meta("live_list_page")==1,"selected match card is on its real page")
	check(not ui.has_meta("live_inspected_round") and not ui.has_meta("live_inspected_match"),"old inspected round cleared")
	check(c==before,"watch does not change career or start matches")
	check(Watch.call("pinned",ui).get("id")=="1" and Watch.call("select",ui,[state["active"][1]])==first,"profile selection pinned despite unrelated filters")
	first["seed"]+=1
	check(Watch.call("select",ui,state["active"]).is_empty(),"reused room ID cannot hijack pinned view")
	first["seed"]-=1
	check(Watch.call("select",ui,state["active"])==first,"original room restored")
	ui.active_page="PROFILE"
	ui.room_open=true
	check(not Watch.call("open",ui,"npc_1200","1") and ui.calls==1,"do not interrupt personal room")
	ui.room_open=false
	var ended: Dictionary=state["active"].pop_front()
	ended["finished"]=true
	state["recent"].append(ended)
	check(Watch.call("find",c,"npc_1200").is_empty(),"finished game no longer advertises live button")
	button.pressed.emit()
	check(ui.live_filter=="RECENT" and ui.live_watch=="1" and ui.calls==2,"stale button opens same finished match")
	check(Watch.call("select",ui,state["active"])==ended,"pin retains original completed match")
	ui.active_page="PROFILE"
	state["recent"].clear()
	check(Watch.call("select",ui,state["active"]).is_empty(),"expired pin does not auto-select unrelated match")
	Watch.call("clear_pin",ui)
	check(Watch.call("select",ui,state["active"])==state["active"][0],"explicit unpin restores normal list selection")
	var reused: Dictionary=ended.duplicate(true)
	reused["finished"]=false
	reused["seed"]+=1
	state["active"].append(reused)
	button.pressed.emit()
	check(ui.calls==2 and ui.active_page=="PROFILE","stale button cannot open reused room with same participant")
	state["active"].pop_back()
	check(not Watch.call("open",ui,"npc_1200","1") and ui.calls==2 and ui.active_page=="PROFILE","expired room does not redirect")
	check(Watch.call("add_button",ui,box,"npc_1200")==null,"no fake button for offline account")
	# An alias is a separate public profile, never a shortcut from its owner.
	var alias_id: String="npc_alt_1200_1"
	c["faceit_accounts"]["npc"][alias_id]={"id":alias_id,"owner":"npc_1200","name":"AliasQA","account_uid":"alias_uid"}
	var game: Dictionary=ended.duplicate(true)
	game["finished"]=false
	game["lobby"]["ours"][0]["id"]=alias_id
	game["lobby"]["_identity_at_start"].erase("npc_1200")
	game["lobby"]["_identity_at_start"][alias_id]={"account_uid":"alias_uid","operator_id":"npc_1200","owner_id":"npc_1200","slot":alias_id,"nick":"AliasQA"}
	state["active"].append(game)
	check(Watch.call("find",c,"npc_1200").is_empty() and Watch.call("find",c,alias_id).get("id")=="1","only actual alias profile links to its room")
	ui.queue_free()
	await process_frame
	print("PROFILE LIVE MATCH: ",checks," checks; ",failures," failures")
	quit(0 if failures==0 else 1)
