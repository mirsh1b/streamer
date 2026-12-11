extends SceneTree

const A = preload("res://scripts/player_attributes.gd")
const W = preload("res://scripts/faceit_world.gd")
const Simulator = preload("res://scripts/match_simulator.gd")

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var saves := root.get_node("SaveManager")
	var path := "user://talent_ui_%d.json" % Time.get_ticks_usec()
	saves.set("save_path",path)
	var file := FileAccess.open(path,FileAccess.WRITE)
	assert(file!=null)
	file.store_string(JSON.stringify({"player_name":"TalentQA","elo":1550,"day":12}))
	file.close()
	root.mode = Window.MODE_WINDOWED
	root.size = Vector2i(1600,900)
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
	var career: Dictionary = game.get("career")
	var lobby: Dictionary = W.make_lobby(career,[],"MIRAGE",4242)
	assert(not lobby.is_empty())
	var talent: Dictionary = {}
	var worker: Dictionary = {}
	var ordinary: Array = []
	for p in career["faceit_players"]:
		match A.prospect_kind(p):
			"TALENT":
				if talent.is_empty(): talent = p
			"WORKER":
				if worker.is_empty(): worker = p
			_:
				if ordinary.size()<7: ordinary.append(p)
	assert(not talent.is_empty() and not worker.is_empty() and ordinary.size()==7)
	var ranks := {}
	for p in ordinary+[talent,worker]:
		ranks[p["id"]] = ranks.size()+1
	# QA-only lineup containing both rare kinds. Matchmaking probabilities are
	# unchanged; use a fixed real match simulator seed for repeatability.
	lobby["ours"] = [lobby["ours"][0]]+W._snapshot([talent]+ordinary.slice(0,3),ranks,career)
	lobby["theirs"] = W._snapshot([worker]+ordinary.slice(3,7),ranks,career)
	lobby["party_groups"] = {}
	lobby["our_avg"] = W.average(lobby["ours"])
	lobby["enemy_avg"] = W.average(lobby["theirs"])
	var result: Dictionary = Simulator.new().simulate_match(career,"MIRAGE",4242,lobby)
	career["last_match"] = result
	game.call("_open_previous_room")
	assert(game.get("room_open"))
	for frame in range(5): await process_frame
	var board := game.find_child("FaceitLiveBoard",true,false) as Control
	assert(is_instance_valid(board))
	_check_badges(board,"ru")
	var badges := board.find_children("TalentBadge*","Label",true,false)
	for badge in badges: badge.hide()
	for frame in range(3): await process_frame
	await RenderingServer.frame_post_draw
	assert(root.get_texture().get_image().save_png("res://test-output/talent-control-without-badges.png")==OK)
	for badge in badges: badge.show()
	for frame in range(3): await process_frame
	await RenderingServer.frame_post_draw
	assert(root.get_texture().get_image().save_png("res://test-output/talent-match-ru.png")==OK)
	var teams := game.find_child("FaceitRoomOverview",true,false) as Control
	_check_badges(teams,"ru")
	game.call("_select_page_section","STATS")
	for frame in range(3): await process_frame
	var visible := 0
	for badge in game.find_children("TalentBadge*","Label",true,false):
		if badge.is_visible_in_tree(): visible += 1
	assert(visible==2)
	game.call("_set_ui_preferences","en",1.0,false,false)
	for frame in range(3): await process_frame
	board = game.find_child("FaceitLiveBoard",true,false) as Control
	_check_badges(board,"en")
	print("PASS: match prospect badges in scoreboard, roster and advanced stats; Russian and English")
	game.queue_free()
	await process_frame
	quit()

func _check_badges(parent: Control, language: String) -> void:
	assert(is_instance_valid(parent))
	var found := {}
	for node in parent.find_children("TalentBadge*","Label",true,false):
		found[node.text] = true
	assert(found.size()==2)
	assert(found.has(A.prospect_label("TALENT",language)) and found.has(A.prospect_label("WORKER",language)))
