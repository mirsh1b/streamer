extends SceneTree
const DM = preload("res://scripts/cybershoke.gd")
const Calendar = preload("res://scripts/career_calendar.gd")
const Form = preload("res://scripts/player_form.gd")

func _initialize() -> void:
	call_deferred("_run")

func _snap(name: String) -> void:
	await process_frame
	await process_frame
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	assert(image!=null and not image.is_empty())
	assert(image.save_png(ProjectSettings.globalize_path("res://test-output/"+name+".png"))==OK)

func _run() -> void:
	var saves := root.get_node("SaveManager")
	var path := "user://dm_ui_probe_%d.json"%Time.get_ticks_usec()
	saves.set("save_path",path)
	var file := FileAccess.open(path,FileAccess.WRITE)
	assert(file!=null)
	file.store_string(JSON.stringify({"player_name":"DMProbe","elo":1550,"day":12,"preferred_role":"ENTRY","role_choice_confirmed":true}))
	file.close()
	root.mode = Window.MODE_WINDOWED
	root.size = Vector2i(1280,720)
	var game := (load("res://scenes/main.tscn") as PackedScene).instantiate() as Control
	game.set("preferences_path",path+".cfg")
	root.add_child(game)
	var deadline := Time.get_ticks_msec()+90000
	while not bool(game.get("startup_complete")) and Time.get_ticks_msec()<deadline:
		await process_frame
	assert(bool(game.get("startup_complete")))
	game.set("clock_running",false)
	game.call("_set_ui_preferences","ru",1.0,false,false)
	await process_frame
	var c: Dictionary = game.get("career")
	Calendar.state(c)["minute"] = 20*60
	Calendar.state(c)["energy"] = 100
	Form.ensure(c)["fatigue"] = 0.0
	game.call("_show_page","CYBERSHOKE")
	await process_frame
	var body := game.get("page_container") as Control
	assert(body.find_child("DMScoreboard",true,false)!=null)
	assert(body.find_child("DMAccess0",true,false) is Label)
	assert(body.find_child("DMMetrics0",true,false) is Label)
	assert((body.find_child("DMMetrics0",true,false) as Label).text.contains("ELO"))
	assert(body.find_child("DMSeats0",true,false).get_child_count()==20)
	assert((body.find_child("DMCount0",true,false) as Label).custom_minimum_size.x>=100)
	var count := body.find_child("DMCount0",true,false) as Label
	assert(count!=null and count.text.contains("PRO"))
	await _snap("dm-servers")
	# A completely full server is the worst-case layout; restore the real
	# simulation roster after exercising the visual fixture.
	var board := body.find_child("DMScoreboard",true,false) as Tree
	var sorter := body.find_child("DMRosterSort",true,false) as OptionButton
	assert(sorter.selected==1 and board.get_column_title(1)=="ELO")
	var server: Dictionary = DM.state(c)["servers"][int(game.get("dm_server"))]
	var original: Array = server["rows"]
	var full: Array = []
	for n in range(DM.CAPACITY):
		var player: Dictionary = c["faceit_players"][n].duplicate()
		player["elo"] = 1000+n*100
		full.append(DM.row(player,"AK-47"))
	server["rows"] = full
	var view := preload("res://scripts/cybershoke_ui.gd")
	view.refresh(game)
	await process_frame
	await process_frame
	assert(board.get_root().get_child_count()==20)
	assert(board.get_root().get_first_child().get_text(1)=="2900")
	var last := board.get_root().get_child(19)
	assert(last.get_text(1)=="1000")
	assert(last.get_icon(0).get_size()==Vector2(144,144))
	assert(last.get_icon_max_width(0)==24)
	board.scroll_to_item(last,true)
	await process_frame
	await process_frame
	assert(board.get_item_area_rect(last).end.y<=board.size.y,"All 20 DM rows must be reachable inside the table")
	var scroll := game.get("page_scroll") as ScrollContainer
	assert(board.get_global_rect().end.y<=scroll.get_global_rect().end.y,"Full DM scoreboard must be above the fold at 1280x720")
	await _snap("dm-full-20")
	board.scroll_to_item(board.get_root().get_first_child(),true)
	sorter.select(2)
	sorter.item_selected.emit(2)
	assert(board.get_root().get_first_child().get_text(1)=="1000")
	sorter.select(1)
	sorter.item_selected.emit(1)
	server["rows"] = original
	view.refresh(game)
	game.call("_dm_tab","RECORDS")
	await process_frame
	var filters := ["DMRecordMap","DMRecordWeapon","DMRecordPeriod","DMRecordLevel"]
	for key in filters:
		assert(body.find_child(key,true,false) is OptionButton)
	var map_picker := body.find_child("DMRecordMap",true,false) as OptionButton
	map_picker.select(2)
	map_picker.item_selected.emit(2)
	await _snap("dm-records")
	game.call("_dm_tab","PERSONAL")
	await process_frame
	assert(body.find_child("DMHistory",true,false)!=null)
	await _snap("dm-personal-empty")
	game.call("_dm_tab","SUBSCRIPTIONS")
	await process_frame
	assert(body.find_child("DMPlan_PREMIUM",true,false)!=null and body.find_child("DMPlan_ELITE",true,false)!=null)
	await _snap("dm-subscriptions")
	game.call("_dm_tab","SERVERS")
	var index := -1
	for i in range(DM.MAPS.size()):
		if DM.can_join(c,i) and DM.state(c)["servers"][i]["rows"].size()>=2:
			index = i
			break
	# A crowded evening may require the public queue; use the actual UI.
	if index<0:
		index = 0
	game.call("_dm_select",index)
	game.set("match_pacing_scale",0.05)
	game.call("_dm_enter",false)
	deadline = Time.get_ticks_msec()+90000
	while int(DM.state(c)["session"].get("minutes",0))<15 and Time.get_ticks_msec()<deadline:
		await process_frame
	assert(int(DM.state(c)["session"].get("minutes",0))>=15)
	assert((body.find_child("DMScoreboard",true,false) as Tree).columns==7)
	var rhythm := body.find_child("DMRhythm",true,false) as Label
	assert(rhythm!=null and rhythm.text.contains("Фокус"))
	await _snap("dm-connected")
	game.call("_dm_leave")
	deadline = Time.get_ticks_msec()+90000
	while bool(game.get("activity_busy")) and Time.get_ticks_msec()<deadline:
		await process_frame
	assert(not bool(game.get("activity_busy")))
	assert(DM.personal(c)["sessions"]>=1)
	game.call("_dm_tab","PERSONAL")
	await process_frame
	assert(body.find_child("DMHistory",true,false)!=null)
	assert(body.find_child("DMRhythmHistory",true,false) is Tree)
	await _snap("dm-personal")
	game.call("_dm_tab","ANALYTICS")
	await process_frame
	assert(body.find_child("DMOpponentAnalysis",true,false)!=null)
	assert(body.find_child("DMRivalries",true,false)!=null)
	assert(DM.opponent_analysis(c).get("ALL",[0,0])==[DM.personal(c)["k"],DM.personal(c)["d"]])
	await _snap("dm-analytics")
	print("PASS: actual CYBERSHOKE tabs, filters and training session")
	game.queue_free()
	await process_frame
	var music := root.get_node_or_null("Soundtrack")
	if music!=null and music.has_method("shutdown"):
		music.call("shutdown")
	quit()
