extends SceneTree
const Position = preload("res://scripts/ct_positions.gd")
const Roles = preload("res://scripts/role_system.gd")
const World = preload("res://scripts/faceit_world.gd")
const Sim = preload("res://scripts/match_simulator.gd")
const MatchFormat = preload("res://scripts/match_score_rules.gd")
var game: Control

func _initialize() -> void:
	call_deferred("_run")

func frames() -> void:
	await process_frame
	await process_frame

func shot(name: String) -> void:
	if DisplayServer.get_name()=="headless": return
	await RenderingServer.frame_post_draw
	var dir := ProjectSettings.globalize_path("res://test-output")
	DirAccess.make_dir_recursive_absolute(dir)
	assert(root.get_texture().get_image().save_png(dir+"/position-"+name+".png")==OK)

func _run() -> void:
	var saves := root.get_node("SaveManager")
	var path := "user://qa_position_ui_%d.json" % Time.get_ticks_usec()
	saves.set("save_path",path)
	var file := FileAccess.open(path,FileAccess.WRITE)
	assert(file!=null)
	file.store_string(JSON.stringify({"player_name":"PositionQA","elo":1550,"day":12,"calendar":{"minute":19*60,"energy":100}}))
	file.close()
	root.mode=Window.MODE_WINDOWED
	root.size=Vector2i(1280,720)
	game=(load("res://scenes/main.tscn") as PackedScene).instantiate()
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
	# FACEIT is an authenticated local workspace; exercise its real account
	# gate before asserting the in-match role selector.
	var browser: Control=game.get("browser_shell")
	browser.call("open_site","faceit")
	await frames()
	var login := game.find_child("FaceitLogin_main",true,false) as Button
	assert(login!=null and not login.disabled,"FACEIT login control missing")
	login.pressed.emit()
	await frames()
	assert(not bool(game.get("faceit_login_required")))
	var c: Dictionary=game.get("career")
	var lobby: Dictionary=World.make_lobby(c,[],"MIRAGE",4242)
	assert(not lobby.is_empty())
	game.set("pending_lobby",lobby)
	game.set("match_busy",true)
	game.set("room_open",true)
	game.set("role_selecting",true)
	game.set("requested_role","AWP")
	game.set("insist_role",true)
	game.set("negotiation_context",{"seed":4242,"style":"BALANCED"})
	var body: Control=game.get("page_container")
	var fixed: Control=game.get("fixed_page_bar")
	var scroll: ScrollContainer=game.get("page_scroll")
	var checked := 0
	for map_name in Roles.POSITIONS:
		lobby["map"]=map_name
		game.set("requested_ct","")
		game.call("_refresh_role_preview")
		game.call("_show_page","FACEIT")
		await frames()
		for i in range(1,6):
			var picker := body.find_child("RoleCTPosition",true,false) as OptionButton
			assert(picker!=null and picker.item_count==6 and not picker.get_popup().get_item_tooltip(i).is_empty())
			picker.select(i)
			picker.item_selected.emit(i)
			await frames()
			var expected := str(Roles.positions(map_name)[i-1])
			assert(game.get("requested_ct")==expected)
			var requested := body.find_child("RequestedPositionHint",true,false) as Label
			assert(requested!=null and requested.text.contains(Position.hint(map_name,expected,true)))
			var assigned := body.find_child("AssignedPositionHint",true,false) as Label
			var assigned_position := str(game.get("role_preview")["ct"]["you"])
			assert(assigned!=null and assigned.text.contains(Position.short_hint(map_name,assigned_position,true)))
			var confirm := fixed.find_child("ConfirmMatchRoles",true,false) as Button
			assert(confirm!=null and confirm.is_visible_in_tree() and not confirm.disabled)
			assert(not scroll.get_h_scroll_bar().visible)
			checked+=1
	lobby["map"]="MIRAGE"
	game.set("requested_ct","WINDOW")
	game.call("_refresh_role_preview")
	game.call("_show_page","FACEIT")
	await frames()
	await shot("roles-720")
	Roles.prepare(lobby,"AWP",true,"WINDOW","MIRAGE",game.get("negotiation_context"))
	var sim := Sim.new()
	var result: Dictionary=sim.start_match(c,"MIRAGE",4242,lobby)
	var half_rounds := MatchFormat.half(MatchFormat.version_of(result))
	game.set("role_selecting",false)
	game.set("room_simulator",sim)
	game.set("room_result",result)
	game.set("room_round",0)
	game.set("room_stage","WARMUP")
	game.call("_show_page","FACEIT")
	game.call("_select_page_section","BOARD")
	await frames()
	var seen := {}
	var checked_rounds := 0
	var resized := false
	while not sim.finished:
		sim.play_round()
		var n: int=result["rounds"].size()
		game.set("room_round",n)
		game.set("room_stage","LIVE")
		game.call("_update_room_score")
		await frames()
		var side: String=result["rounds"][-1]["side"]
		var hint: Label=game.get("room_position_label")
		assert(hint!=null and hint.is_visible_in_tree())
		assert(hint.text.contains("Твоя позиция:" if side=="CT" else "Твоя роль:"))
		assert(hint.mouse_filter==Control.MOUSE_FILTER_IGNORE)
		var board:=body.find_child("FaceitLiveBoard",true,false) as Control
		assert(board!=null and not hint.get_global_rect().intersects(board.get_global_rect()))
		assert(scroll.get_global_rect().encloses(hint.get_global_rect()))
		assert(not str(game.get("room_note_label").text).contains("Твоя позиция:"))
		assert(not scroll.get_h_scroll_bar().visible)
		if not seen.has(side):
			seen[side]=true
			await shot("live-"+side+"-720")
		if n==half_rounds and not sim.finished:
			game.set("room_stage","HALFTIME · SIDE SWITCH")
			game.call("_update_room_score")
			await frames()
			assert(hint.text.begins_with("Следующий раунд · "))
			assert(hint.text.contains("Твоя роль:" if side=="CT" else "Твоя позиция:"))
			await shot("halftime-720")
			game.set("room_stage","LIVE")
			game.call("_update_room_score")
		if n==half_rounds+1 and not resized:
			root.size=Vector2i(1920,1080)
			await frames()
			game.call("_show_page","FACEIT")
			await frames()
			hint=game.get("room_position_label")
			assert(scroll.get_global_rect().encloses(hint.get_global_rect()))
			assert(not scroll.get_h_scroll_bar().visible)
			await shot("live-"+side+"-1080")
			resized=true
		checked_rounds+=1
	assert(seen.size()==2 and checked_rounds>=13)
	game.set("match_busy",false)
	game.call("_update_room_score")
	var hint: Label=game.get("room_position_label")
	assert(hint.text.contains("CT ") and hint.text.contains(" | T "))
	result.erase("position_model")
	game.call("_update_room_score")
	assert(not hint.visible,"Legacy results must not display new bonuses")
	print("PASS: position UI ",checked," selections; ",checked_rounds," actual rounds; both sides and no horizontal overflow")
	game.queue_free()
	await process_frame
	var music := root.get_node_or_null("Soundtrack")
	if music!=null and music.has_method("shutdown"):
		music.call("shutdown")
		await create_timer(0.2).timeout
	quit()
