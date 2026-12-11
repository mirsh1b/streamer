extends SceneTree
const Badge=preload("res://scripts/faceit_level_badge.gd")
const Rules=preload("res://scripts/faceit_rules.gd")
const World=preload("res://scripts/faceit_world.gd")
const Sim=preload("res://scripts/match_simulator.gd")
var game: Control

func _initialize() -> void:
	call_deferred("_run")

func frames() -> void:
	for i in range(5): await process_frame

func shot(name: String) -> void:
	if DisplayServer.get_name()=="headless": return
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://test-output"))
	await RenderingServer.frame_post_draw
	assert(root.get_texture().get_image().save_png("res://test-output/faceit-level-"+name+".png")==OK)

func _run() -> void:
	var thresholds: Array=Rules.LEVEL_MAX+Badge.EXTENDED_MAX
	assert(thresholds.size()==19)
	for i in range(thresholds.size()):
		assert(Badge.level(int(thresholds[i]))==i+1)
		assert(Badge.level(int(thresholds[i])+1)==i+2)
	for elo in [100,501,751,901,1051,1201,1351,1531,1751,2001,2151,2386,2621,2856,3001,3236,3471,3706,3941,4176]:
		var texture := Badge.texture(elo)
		assert(texture!=null and texture.get_size()==Vector2(144,144))
		assert(texture.get_image().has_mipmaps())
		assert(Badge.texture(elo)==texture,"One cached texture per level")
		var sample := Badge.make(elo,true,20.0)
		assert(sample.custom_minimum_size==Vector2(31,31))
		assert(sample.texture_filter==CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS)
		sample.free()
	assert(Badge.level(99999)==20 and Rules.level(99999)==10)
	assert(Badge.description(4000,true,1).contains("Challenger"))
	var saves:=root.get_node("SaveManager")
	var path:="user://qa_faceit_badges_%d.json"%Time.get_ticks_usec()
	saves.set("save_path",path)
	var file:=FileAccess.open(path,FileAccess.WRITE)
	assert(file!=null)
	file.store_string(JSON.stringify({"player_name":"BadgeQA","elo":1550,"day":12,"role_choice_confirmed":true,"preferred_role":"ENTRY"}))
	file.close()
	root.mode=Window.MODE_WINDOWED
	root.content_scale_size=Vector2i.ZERO
	root.size=Vector2i(1280,720)
	game=(load("res://scenes/main.tscn") as PackedScene).instantiate()
	game.set("preferences_path",path+".cfg")
	root.add_child(game)
	# Career boot now yields between restoration stages. Wait for the
	# actual terminal startup state, not just scene insertion.
	var boot_deadline := Time.get_ticks_msec()+90000
	while not bool(game.get("startup_finished")) and Time.get_ticks_msec()<boot_deadline:
		await process_frame
	if not bool(game.get("startup_complete")):
		push_error("Career startup failed: "+str(game.get("startup_stage")))
		game.queue_free()
		await process_frame
		quit(1)
		return
	await process_frame
	game.set("clock_running",false)
	game.call("_set_ui_preferences","ru",1.0,false,false)
	var career: Dictionary=game.get("career")
	var lobby: Dictionary=World.make_lobby(career,[],"MIRAGE",4242)
	assert(not lobby.is_empty())
	var values: Array=[730,890,1100,1250,1540,1800,2100,2300,3150,4200]
	for i in range(10):
		var p: Dictionary=lobby["ours" if i<5 else "theirs"][i%5]
		p["elo"]=values[i]
		p["rank"]=0
	var result: Dictionary=Sim.new().simulate_match(career,"MIRAGE",4242,lobby)
	career["last_match"]=result
	game.call("_open_previous_room")
	await frames()
	assert(game.get("page_sections")["OVERVIEW"].visible)
	var matchroom := game.find_child("FaceitRoomOverview",true,false)
	assert(matchroom.find_children("MatchroomProfile*","Button",true,false).size()==10)
	assert(game.get("room_score_label").text=="%d : %d"%[result["our_score"],result["enemy_score"]])
	assert(not (game.get("page_scroll") as ScrollContainer).get_h_scroll_bar().visible)
	await shot("room-720")
	game.call("_select_page_section","BOARD")
	await frames()
	var board:=game.find_child("FaceitLiveBoard",true,false) as Control
	assert(board!=null)
	var badges:=board.find_children("FaceitLevelBadge*","TextureRect",true,false)
	assert(badges.size()==10)
	var rows: Array=game.get("room_rows")
	var cells: Array=game.get("room_cells")
	for i in range(10):
		var badge:=rows[i].find_child("FaceitLevelBadge",true,false) as TextureRect
		assert(badge!=null and int(badge.get_meta("elo"))==values[i])
		assert(int(badge.get_meta("level"))==Badge.level(values[i]))
		assert(badge.size.x>=31 and badge.size.y>=31)
		assert(str(cells[i][0].text).contains(str(values[i])))
		assert(rows[i].is_ancestor_of(cells[i][0]))
		assert(not badge.get_global_rect().intersects(cells[i][0].get_global_rect()))
	assert(not (game.get("page_scroll") as ScrollContainer).get_h_scroll_bar().visible)
	for badge in badges: badge.hide()
	await frames()
	await shot("before-720")
	for badge in badges: badge.show()
	await frames()
	await shot("after-720")
	var teams:=game.find_child("FaceitRoomOverview",true,false)
	assert(teams!=null and teams.find_children("FaceitLevelBadge*","TextureRect",true,false).size()==10)
	root.size=Vector2i(1920,1080)
	await frames()
	await shot("after-1080")
	game.call("_select_page_section","OVERVIEW")
	await frames()
	await shot("room-1080")
	game.call("_select_page_section","STATS")
	await frames()
	var visible:=0
	var page: Control=game.get("page_container")
	for badge in page.find_children("FaceitLevelBadge*","TextureRect",true,false):
		if badge.is_visible_in_tree(): visible+=1
	assert(visible==10)
	await shot("stats-1080")
	print("PASS: all twenty badge assets; exact boundaries; ten historical match Elo badges; preserved row bindings; roster and stats")
	game.queue_free()
	await process_frame
	var music:=root.get_node_or_null("Soundtrack")
	if music!=null and music.has_method("shutdown"):
		music.call("shutdown")
		await create_timer(0.2).timeout
	quit()
