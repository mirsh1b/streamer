extends SceneTree
const H = preload("res://scripts/npc_career_history.gd")

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var saves := root.get_node("SaveManager")
	var path := "user://npc_chronicle_qa_%d.json" % Time.get_ticks_usec()
	saves.set("save_path",path)
	var file := FileAccess.open(path,FileAccess.WRITE)
	file.store_string(JSON.stringify({"player_name":"ChronicleQA","elo":1550,"day":12}))
	file.close()
	root.mode=Window.MODE_WINDOWED
	root.size=Vector2i(1600,900)
	var game := (load("res://scenes/main.tscn") as PackedScene).instantiate() as Control
	game.set("preferences_path",path+".cfg")
	root.add_child(game)
	assert(game.get("startup_complete"))
	game.call("_set_ui_preferences","ru",1.0,false,false)
	var career: Dictionary = game.get("career")
	var p: Dictionary = career["faceit_players"][0]
	# Controlled QA record, not production history or fabricated save migration.
	p["career_chronicle"]={"version":1,"since":1,"samples":[[1,850,390],[8,960,402],[15,900,409],[22,1040,427],[29,1120,451]],"teams":[[1,""],[15,"QA CLUB"]],"best":[],"phases":[],"wages":1200,"prizes":200,"paid_day":29,"prize_events":{}}
	career["day"]=30
	p["elo"]=1150
	p["skill"]=46.0
	for key in p["development"]["attributes"]: p["development"]["attributes"][key]=46.0
	H.match_result(p,{"rating":2.1,"map":"MIRAGE","score":"13:9","kills":32,"deaths":12,"assists":7},29,"FACEIT")
	game.call("_open_career_page","FACEIT")
	game.call("_open_profile",str(p["id"]))
	game.call("_set_profile_tab","CAREER")
	assert(game.get("profile_tab")=="CAREER")
	for frame in range(5): await process_frame
	var panel := game.find_child("NPCCareerChronicle",true,false) as Control
	assert(is_instance_valid(panel) and panel.is_visible_in_tree())
	assert(panel.find_child("CareerEloGraph",true,false)!=null)
	assert(panel.find_child("CareerOvrGraph",true,false)!=null)
	var scroll := game.get("page_scroll") as ScrollContainer
	var outer := panel.get_parent().get_parent() as Control
	outer.hide()
	scroll.scroll_vertical=0
	for frame in range(5): await process_frame
	await RenderingServer.frame_post_draw
	assert(root.get_texture().get_image().save_png("res://test-output/npc-chronicle-before.png")==OK)
	outer.show()
	scroll.scroll_vertical=0
	for frame in range(5): await process_frame
	await RenderingServer.frame_post_draw
	assert(root.get_texture().get_image().save_png("res://test-output/npc-chronicle.png")==OK)
	assert(not scroll.get_h_scroll_bar().visible)
	scroll.scroll_vertical=roundi(outer.position.y+400.0)
	for frame in range(5): await process_frame
	await RenderingServer.frame_post_draw
	assert(root.get_texture().get_image().save_png("res://test-output/npc-chronicle-details.png")==OK)
	game.call("_set_ui_preferences","en",1.0,false,false)
	for frame in range(3): await process_frame
	assert(game.find_child("NPCCareerChronicle",true,false)!=null)
	print("PASS: NPC chronicle accessible from FACEIT, both graphs, language rebuild")
	game.queue_free()
	await process_frame
	quit()
