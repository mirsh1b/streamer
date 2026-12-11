extends SceneTree

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var saves := root.get_node("SaveManager")
	var path := "user://qa_browser_live_%d.json" % Time.get_ticks_usec()
	saves.set("save_path",path)
	var file := FileAccess.open(path,FileAccess.WRITE)
	file.store_string(JSON.stringify({"player_name":"LiveQA","elo":1550,"day":12,"calendar":{"minute":19*60,"energy":100}}))
	file.close()
	var game := (load("res://scenes/main.tscn") as PackedScene).instantiate() as Control
	game.set("preferences_path",path+".cfg")
	root.add_child(game)
	var boot_deadline := Time.get_ticks_msec()+120000
	while not bool(game.get("startup_complete")):
		if bool(game.get("startup_finished")) or Time.get_ticks_msec()>=boot_deadline:
			push_error("Career startup failed: "+str(game.get("startup_stage")))
			quit(1)
			return
		await process_frame
	assert(game.get("startup_complete"))
	game.call("_set_ui_preferences","ru",1.0,false,false)
	game.set("match_pacing_scale",0.08)
	var browser := game.get("browser_shell") as Control
	var c: Dictionary = game.get("career")
	var old_elo := int(c["elo"])
	var old_matches := int(c["matches"])
	var original_disk: Dictionary = saves.call("_read",path)
	assert(not original_disk.is_empty())
	browser.call("open_site","faceit")
	assert(game.get("faceit_login_required"))
	game.call("_run_match")
	assert(not game.get("match_busy"))
	game.call("_faceit_transition","switch","main")
	game.call("_run_match")
	await process_frame
	assert(game.get("match_busy"))
	assert(browser.get("notification_button").disabled)
	browser.call("open_site","aim")
	assert(game.get("active_page")=="FACEIT")
	game.call("_cancel_search")
	await process_frame
	assert(not game.get("match_busy") and not browser.get("notification_button").disabled)
	assert(int(c["matches"])==old_matches)
	game.call("_run_match")
	var deadline := Time.get_ticks_msec()+15000
	while game.get("pending_lobby").is_empty() and Time.get_ticks_msec()<deadline:
		await process_frame
	assert(not game.get("pending_lobby").is_empty(),"Queue failed")
	game.call("_accept_match")
	assert(game.get("role_selecting"))
	browser.call("open_inbox")
	assert(game.get("active_page")=="FACEIT")
	game.call("_confirm_roles")
	deadline = Time.get_ticks_msec()+60000
	while game.get("match_busy") and Time.get_ticks_msec()<deadline:
		# The match now pauses on real teammate incidents. Respond through
		# the same production handler as the dialog rather than timing out.
		if game.get("incident_waiting"):
			assert(is_instance_valid(game.find_child("MatchConflictOverlay",true,false)))
			game.call("_choose_incident","CALM")
		browser.call("open_site","aim")
		browser.call("go",-1)
		browser.call("open_inbox")
		assert(game.get("active_page")=="FACEIT")
		await create_timer(0.1).timeout
	assert(not game.get("match_busy"),"Match did not settle")
	await process_frame
	assert(int(c["matches"])==old_matches+1)
	assert(int(c["elo"])==old_elo+int(c["last_match"]["elo_delta"]))
	assert(saves.call("_read",path)==original_disk,"Match settlement wrote before the scheduled checkpoint")
	game.set("next_autosave_ms",Time.get_ticks_msec()-1)
	game.call("_periodic_checkpoint")
	assert(await saves.call("flush_queued_saves"),"Match checkpoint failed")
	var disk: Dictionary = saves.call("load_career")
	assert(int(disk["matches"])==old_matches+1 and int(disk["elo"])==int(c["elo"]))
	assert(not browser.get("notification_button").disabled)
	browser.call("open_site","aim")
	assert(game.get("active_page")=="AIM")
	print("PASS: real queue cancellation, lock through role negotiation and live match, one settlement, ELO saved, navigation restored; rounds=",c["last_match"]["rounds"].size(),"; ELO delta=",c["last_match"]["elo_delta"])
	game.queue_free()
	await process_frame
	quit()
