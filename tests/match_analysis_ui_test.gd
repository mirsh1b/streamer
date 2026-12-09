extends SceneTree
const Analysis = preload("res://scripts/match_analysis.gd")
const Sim = preload("res://scripts/match_simulator.gd")

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var saves := root.get_node("SaveManager")
	var path := "user://qa_analysis_%d.json" % Time.get_ticks_usec()
	saves.set("save_path",path)
	var file := FileAccess.open(path,FileAccess.WRITE)
	assert(file!=null)
	file.store_string(JSON.stringify({"player_name":"AnalysisQA","elo":1550,"day":12,"calendar":{"minute":19*60,"energy":100}}))
	file.close()
	root.mode=Window.MODE_WINDOWED
	root.size=Vector2i(1280,720)
	var game := (load("res://scenes/main.tscn") as PackedScene).instantiate() as Control
	game.set("preferences_path",path+".cfg")
	root.add_child(game)
	assert(game.get("startup_complete"))
	game.call("_set_ui_preferences","ru",1.0,false,false)
	game.set("match_pacing_scale",0.08)
	var c: Dictionary=game.get("career")
	var old_matches:=int(c["matches"])
	game.call("_open_career_page","FACEIT")
	game.call("_run_match")
	var deadline:=Time.get_ticks_msec()+20000
	while game.get("pending_lobby").is_empty() and Time.get_ticks_msec()<deadline:
		await process_frame
	assert(not game.get("pending_lobby").is_empty())
	game.call("_accept_match")
	assert(game.get("role_selecting"))
	game.call("_confirm_roles")
	await process_frame
	var fixed: Control=game.get("fixed_page_bar")
	assert(fixed.find_child("PageSection_ANALYSIS",true,false)==null,"Do not analyze an unfinished match")
	deadline=Time.get_ticks_msec()+60000
	while game.get("match_busy") and Time.get_ticks_msec()<deadline:
		await process_frame
	assert(not game.get("match_busy") and int(c["matches"])==old_matches+1)
	var actual: Dictionary=c["last_match"]
	var report:=Analysis.analyze(actual)
	assert(report["valid"]==actual["rounds"].size())
	var restored: Dictionary=saves.call("load_career")
	assert(Analysis.analyze(restored["last_match"])==report)
	var tab:=fixed.find_child("PageSection_ANALYSIS",true,false) as Button
	assert(tab!=null and not tab.disabled)
	tab.pressed.emit()
	await process_frame
	await process_frame
	var body: Control=game.get("page_container")
	var card:=body.find_child("MatchAnalysis",true,false) as Control
	assert(card!=null and card.is_visible_in_tree())
	if DisplayServer.get_name()!="headless":
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://test-output"))
		await RenderingServer.frame_post_draw
		assert(root.get_texture().get_image().save_png("res://test-output/match-analysis-720.png")==OK)
	assert(not (game.get("page_scroll") as ScrollContainer).get_h_scroll_bar().visible)
	# Exercise a real recommendation even if the first match has no repeated
	# weakness. Replay a simulated result with the same lobby, never settle it.
	if report["recommendations"].is_empty():
		for seed in range(50):
			var candidate:=Sim.new().simulate_match(c,str(actual["map"]),seed,actual["lobby"])
			report=Analysis.analyze(candidate)
			if not report["recommendations"].is_empty():
				game.set("room_result",candidate)
				game.call("_show_page","FACEIT")
				await process_frame
				break
	assert(not report["recommendations"].is_empty())
	var focus:=str(report["recommendations"][0]["focus"])
	var button:=body.find_child("AnalysisTraining_"+focus.replace(" ","_"),true,false) as Button
	assert(button!=null and button.is_visible_in_tree() and not button.disabled)
	var day:=int(c["day"])
	var minute:=int(c["calendar"]["minute"])
	var elo:=int(c["elo"])
	var energy:=float(c["calendar"]["energy"])
	button.pressed.emit()
	await process_frame
	await process_frame
	assert(game.get("active_page")=="TRAINING" and not game.get("faceit_workspace"))
	var target:=body.find_child("TrainingStart_"+focus.replace(" ","_"),true,false) as Button
	assert(target!=null and target.is_visible_in_tree())
	assert(int(c["day"])==day and int(c["calendar"]["minute"])==minute and float(c["calendar"]["energy"])==energy)
	assert(int(c["matches"])==old_matches+1 and int(c["elo"])==elo)
	game.queue_free()
	await process_frame
	var music:=root.get_node_or_null("Soundtrack")
	if music!=null and music.has_method("shutdown"):
		music.call("shutdown")
		await create_timer(0.2).timeout
	print("PASS: live match, post-match tab, saved ledger, grounded recommendation, correct training route, no duplicate settlement")
	quit()
